package dev.edenpreview.eden

import android.app.*
import android.app.usage.UsageEvents.Event
import android.app.usage.UsageStatsManager
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

/** Counts the union of selected single-foreground intervals after explicit consent. */
internal class UsageClock(private val selected: Set<String>, private var cursor: Long) {
    private val active = mutableMapOf<String, String>()
    val selectedVisible get() = active.size == 1 && active.keys.first() in selected

    fun advance(to: Long): Long {
        val elapsed = to - cursor
        cursor = to
        return if (selectedVisible && elapsed > 0) elapsed else 0
    }

    fun resume(pkg: String, activity: String) { active[pkg] = activity }
    fun pause(pkg: String, activity: String) {
        if (active[pkg] == activity) active.remove(pkg)
    }
    fun clear() = active.clear()
}

class MonitoringService : Service() {
    companion object {
        var overlayFailed = false
            private set
        var running = false
            private set
    }

    private val handler = Handler(Looper.getMainLooper())
    private val windows by lazy { getSystemService(WindowManager::class.java) }
    private val notices by lazy { getSystemService(NotificationManager::class.java) }
    private var overlay: View? = null
    private var clock = UsageClock(emptySet(), 0)
    private var last = 0L
    private var notified = false
    private var serviceDate = ""
    private val reader get() = Intent(this, MainActivity::class.java)
        .setAction("eden.READ").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)

    override fun onBind(intent: Intent?) = null

    private fun notification(due: Boolean): Notification {
        val target = if (due) reader else Intent(this, MainActivity::class.java)
        val tap = PendingIntent.getActivity(this, if (due) 2 else 1, target,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        return Notification.Builder(this, if (due) "reading" else "tracking")
            .setSmallIcon(android.R.drawable.ic_menu_agenda)
            .setContentTitle(if (due) "Time to read" else "Eden · Daily plan")
            .setContentText(if (due) "Open your Bible to continue." else "Tap to manage app tracking.")
            .setContentIntent(tap).setOngoing(!due).setAutoCancel(due).build()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        notices.createNotificationChannel(NotificationChannel("tracking", "Tracking", NotificationManager.IMPORTANCE_LOW))
        notices.createNotificationChannel(NotificationChannel("reading", "Reading reminders", NotificationManager.IMPORTANCE_HIGH))
        startForeground(1, notification(false))
        handler.removeCallbacksAndMessages(null)
        clearPrompt()
        resetDate()
        serviceDate = plan.getString("date", "").orEmpty()
        last = System.currentTimeMillis()
        val previous = plan.getLong("checkpoint", 0)
        if (previous > 0 && last - previous > 2000L) plan.edit().putBoolean("incomplete", true).apply()
        plan.edit().putLong("checkpoint", last).apply()
        clock = UsageClock(plan.getStringSet("apps", emptySet()).orEmpty() - protectedPackages(), last)
        overlayFailed = false
        running = true
        tick()
        return START_NOT_STICKY
    }

    private fun tick() {
        try {
            if (!usageGranted || !plan.getBoolean("enabled", false)) {
                stopSelf()
                return
            }
            val now = System.currentTimeMillis()
            resetDate()
            val date = plan.getString("date", "").orEmpty()
            if (date != serviceDate) {
                serviceDate = date
                last = now
                clock = UsageClock(plan.getStringSet("apps", emptySet()).orEmpty() - protectedPackages(), now)
                clearPrompt()
            }
            val unlocked = getSystemService(PowerManager::class.java).isInteractive &&
                !getSystemService(KeyguardManager::class.java).isKeyguardLocked
            val released = plan.getBoolean("released", false)
            val limit = plan.getInt("minutes", 1) * 60000L
            var used = plan.getLong("used", 0)
            if (!unlocked || released || now < last || now - last > 10000) {
                clock.clear()
                clock.advance(now)
                clearPrompt()
            } else {
                val wasDue = used >= limit
                val delta = poll(now)
                if (delta > 0 && used < limit) {
                    used = minOf(limit, used + delta)
                    plan.edit().putLong("used", used).putLong("checkpoint", now).apply()
                }
                val due = used >= limit
                if (due && !wasDue && plan.getLong("read", 0) >= limit / 2) {
                    plan.edit().putBoolean("released", true).apply()
                    clearPrompt()
                } else if (due && clock.selectedVisible) {
                    if (!notified && alertsGranted) {
                        notices.notify(2, notification(true))
                        notified = true
                    }
                    if (Settings.canDrawOverlays(this) && !overlayFailed) showOverlay() else hideOverlay()
                } else {
                    hideOverlay()
                }
            }
            if (now - plan.getLong("checkpoint", 0) >= 15000L) {
                plan.edit().putLong("checkpoint", now).apply()
            }
            last = now
            handler.postDelayed({ tick() }, if (released) 5000 else 750)
        } catch (_: RuntimeException) {
            stopSelf()
        }
    }

    private fun poll(now: Long): Long {
        val events = getSystemService(UsageStatsManager::class.java).queryEvents(last, now)
        val event = Event()
        var delta = 0L
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            delta += clock.advance(event.timeStamp.coerceIn(last, now))
            val pkg = event.packageName.orEmpty()
            val activity = event.className.orEmpty()
            when (event.eventType) {
                Event.ACTIVITY_RESUMED -> clock.resume(pkg, activity)
                Event.ACTIVITY_PAUSED, Event.ACTIVITY_STOPPED -> clock.pause(pkg, activity)
                Event.KEYGUARD_SHOWN, Event.SCREEN_NON_INTERACTIVE -> clock.clear()
            }
        }
        return delta + clock.advance(now)
    }

    private fun showOverlay() {
        if (overlay != null) return
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(48, 48, 48, 48)
            setBackgroundColor(Color.rgb(16, 35, 20))
        }
        panel.addView(TextView(this).apply {
            text = "Eden · Time to read"
            textSize = 26f
            setTextColor(Color.WHITE)
        })
        panel.addView(TextView(this).apply {
            text = "You've reached your daily app limit."
            setPadding(0, 24, 0, 36)
            setTextColor(Color.WHITE)
        })
        fun button(label: String, action: () -> Unit) {
            panel.addView(Button(this).apply {
                text = label
                isAllCaps = false
                setOnClickListener { action() }
            })
        }
        button("Open Bible") {
            hideOverlay()
            runCatching { startActivity(reader) }.onFailure { overlayFailed = true }
        }
        val halfway = plan.getInt("minutes", 1) * 30000L
        if (plan.getLong("read", 0) >= halfway) button("Emergency exit") {
            if (plan.getLong("read", 0) < halfway || plan.getBoolean("released", false)) return@button
            plan.edit().putBoolean("released", true).putBoolean("emergency", true).apply()
            clearPrompt()
        }
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT, WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE, PixelFormat.OPAQUE
        )
        try {
            windows.addView(panel, params)
            overlay = panel
        } catch (_: RuntimeException) {
            overlayFailed = true
        }
    }

    private fun hideOverlay() {
        overlay?.let { runCatching { windows.removeViewImmediate(it) } }
        overlay = null
    }

    private fun clearPrompt() {
        hideOverlay()
        notices.cancel(2)
        notified = false
    }

    override fun onDestroy() {
        overlayFailed = false
        running = false
        handler.removeCallbacksAndMessages(null)
        clearPrompt()
        super.onDestroy()
    }
}
