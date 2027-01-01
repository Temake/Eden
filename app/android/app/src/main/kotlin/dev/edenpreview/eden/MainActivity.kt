package dev.edenpreview.eden

import android.Manifest
import android.app.AppOpsManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.telecom.TelecomManager
import android.view.inputmethod.InputMethodManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.time.LocalDate

internal val Context.plan get() = getSharedPreferences("eden", Context.MODE_PRIVATE)
internal val Context.usageGranted get() =
    getSystemService(AppOpsManager::class.java).unsafeCheckOpNoThrow(
        AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName
    ) == AppOpsManager.MODE_ALLOWED
internal val Context.alertsGranted get() =
    getSystemService(NotificationManager::class.java).areNotificationsEnabled() &&
        getSystemService(NotificationManager::class.java)
            .getNotificationChannel("reading")?.importance != NotificationManager.IMPORTANCE_NONE

internal fun Context.resetDate() {
    val today = LocalDate.now().toString()
    val previous = plan.getString("date", "").orEmpty()
    if (today <= previous) return
    val editor = plan.edit()
    if (previous.isNotEmpty() && plan.contains("minutes")) {
        val summary = org.json.JSONObject()
            .put("date", previous)
            .put("read", plan.getLong("read", 0))
            .put("used", plan.getLong("used", 0))
            .put("minutes", plan.getInt("minutes", 1))
            .put("emergency", plan.getBoolean("emergency", false))
            .put("released", plan.getBoolean("released", false))
            .put("incomplete", plan.getBoolean("incomplete", false))
        editor.putString("day.$previous", summary.toString())
    }
    if (plan.contains("nextMinutes")) {
        editor.putInt("minutes", plan.getInt("nextMinutes", 1))
            .putStringSet("apps", plan.getStringSet("nextApps", emptySet()))
            .remove("nextMinutes").remove("nextApps")
    }
    editor.putString("date", today).putLong("used", 0).putLong("read", 0)
        .remove("checkpoint").remove("incomplete").remove("emergency")
        .putBoolean("released", false).apply()
}

internal fun Context.protectedPackages(): Set<String> {
    val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
    return buildSet {
        add(packageName)
        add("android")
        add("com.android.systemui")
        add("com.android.settings")
        add("com.android.phone")
        add("com.android.server.telecom")
        add("com.android.emergency")
        add("com.android.incallui")
        add("com.android.permissioncontroller")
        add("com.google.android.permissioncontroller")
        add("com.android.packageinstaller")
        add("com.google.android.packageinstaller")
        packageManager.resolveActivity(Intent("android.content.pm.action.REQUEST_PERMISSIONS"), 0)
            ?.activityInfo?.packageName?.let { add(it) }
        add(getSystemService(TelecomManager::class.java).defaultDialerPackage.orEmpty())
        add(getSystemService(TelecomManager::class.java).systemDialerPackage.orEmpty())
        packageManager.queryIntentActivities(home, 0).forEach { add(it.activityInfo.packageName) }
        getSystemService(InputMethodManager::class.java).enabledInputMethodList.forEach { add(it.packageName) }
    }
}

class MainActivity : FlutterActivity() {
    private var reading = false
    private var resumed = false
    private var started = 0L

    private fun updateReading() {
        val now = android.os.SystemClock.elapsedRealtime()
        val elapsed = now - started
        val sinceMidnight = java.time.LocalTime.now().toNanoOfDay() / 1000000L
        if (started > 0 && elapsed in 1..30000 && plan.contains("minutes")) {
            val goal = plan.getInt("minutes", 1) * 60000L
            val credit = plan.getLong("read", 0) + minOf(elapsed, sinceMidnight)
            if (plan.getLong("read", 0) == 0L && credit > 0L) DailyReminder.clear(this)
            val editor = plan.edit().putLong("read", credit)
            if (credit >= goal) editor.putBoolean("released", true)
            editor.apply()
        }
        started = if (reading && resumed && hasWindowFocus() && !getSystemService(android.app.KeyguardManager::class.java).isKeyguardLocked) now else 0
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        resetDate()
        updateReading()
        DailyReminder.sync(this)
        // Reopen an enabled plan after a process restart or an APK update.
        // Stopped plans and reader-only mode always require explicit setup.
        if (!MonitoringService.running && plan.getBoolean("enabled", false) &&
            !plan.getStringSet("apps", emptySet()).isNullOrEmpty() && usageGranted &&
            (Settings.canDrawOverlays(this) || alertsGranted)) {
            runCatching { startForegroundService(service) }
                .onFailure { plan.edit().putBoolean("incomplete", true).apply() }
        }
    }

    override fun onPause() {
        resumed = false
        updateReading()
        super.onPause()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        updateReading()
    }

    private var openReader = false
    private val service get() = Intent(this, MonitoringService::class.java)

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == "eden.READ") openReader = true
    }

    private fun availableApps(): Map<String, String> {
        val query = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val excluded = protectedPackages()
        return packageManager.queryIntentActivities(query, 0)
            .filter { it.activityInfo.packageName !in excluded }
            .associate { it.activityInfo.packageName to it.loadLabel(packageManager).toString() }
    }

    private fun snapshot(): Map<String, Any> {
        resetDate()
        updateReading()
        val reader = openReader
        openReader = false
        return mapOf(
            "date" to plan.getString("date", "").orEmpty(),
            "emergency" to plan.getBoolean("emergency", false),
            "incomplete" to plan.getBoolean("incomplete", false),
            "nextMinutes" to plan.getInt("nextMinutes", 0),
            "nextApps" to plan.getStringSet("nextApps", emptySet()).orEmpty().toList(),
            "overlayFailed" to MonitoringService.overlayFailed,
            "configured" to plan.contains("minutes"),
            "minutes" to plan.getInt("minutes", 1),
            "apps" to plan.getStringSet("apps", emptySet()).orEmpty().toList(),
            "enabled" to plan.getBoolean("enabled", false),
            "active" to MonitoringService.running,
            "released" to plan.getBoolean("released", false),
            "read" to plan.getLong("read", 0),
            "used" to plan.getLong("used", 0),
            "usage" to usageGranted,
            "overlay" to Settings.canDrawOverlays(this),
            "dailyReminder" to plan.getBoolean("dailyReminder", true),
            "dailyAllowed" to getSystemService(NotificationManager::class.java).let {
                it.areNotificationsEnabled() && it.getNotificationChannel("evening")?.importance != NotificationManager.IMPORTANCE_NONE
            },
            "alerts" to alertsGranted,
            "openReader" to reader
        )
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        openReader = intent.action == "eden.READ"
        MethodChannel(engine.dartExecutor.binaryMessenger, "eden/monitor").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "reading" -> {
                        reading = call.arguments == true
                        updateReading()
                        result.success(null)
                    }
                    "state" -> result.success(snapshot())
                    "apps" -> result.success(availableApps())
                    "permission" -> {
                        when (call.arguments) {
                            "usage" -> startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                            "overlay" -> startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")))
                            "alerts" -> {
                                if (Build.VERSION.SDK_INT >= 33 && !plan.getBoolean("asked", false)) {
                                    plan.edit().putBoolean("asked", true).apply()
                                    requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 20)
                                } else {
                                    startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
                                }
                            }
                        }
                        result.success(null)
                    }
                    "history" -> result.success(plan.all.entries
                        .filter { it.key.startsWith("day.") }
                        .sortedByDescending { it.key }.map { it.value.toString() })
                    "dailyReminder" -> {
                        plan.edit().putBoolean("dailyReminder", call.arguments == true).apply()
                        DailyReminder.sync(this)
                        result.success(snapshot())
                    }
                    "delete" -> {
                        reading = false
                        started = 0L
                        stopService(service)
                        plan.edit().clear().apply()
                        DailyReminder.sync(this)
                        result.success(snapshot())
                    }
                    "save" -> {
                        val minutes = requireNotNull(call.argument<Int>("minutes"))
                        require(minutes in 1..1440)
                        val apps = call.argument<List<String>>("apps").orEmpty().toSet()
                        val enable = call.argument<Boolean>("enable") == true
                        if (enable) {
                            require(apps.isNotEmpty() && availableApps().keys.containsAll(apps))
                            require(usageGranted && (Settings.canDrawOverlays(this) || alertsGranted))
                        }
                        resetDate()
                        val editor = plan.edit()
                        val alreadySet = plan.getStringSet("apps", emptySet()).orEmpty().isNotEmpty()
                        if (alreadySet && enable) {
                            if (minutes != plan.getInt("minutes", 1) || apps != plan.getStringSet("apps", emptySet())) {
                                editor.putInt("nextMinutes", minutes).putStringSet("nextApps", apps)
                            } else {
                                editor.remove("nextMinutes").remove("nextApps")
                            }
                        } else if (!alreadySet) {
                            editor.putInt("minutes", minutes).putStringSet("apps", if (enable) apps else emptySet())
                            val credit = plan.getLong("read", 0)
                            editor.putBoolean("released", credit >= minutes * 60000L)
                        }
                        editor.putBoolean("enabled", enable).apply()
                        DailyReminder.sync(this)
                        if (enable && !MonitoringService.running) startForegroundService(service)
                        if (!enable) stopService(service)
                        result.success(snapshot())
                    }
                    "stop", "release", "emergency" -> {
                        if (call.method != "stop") {
                            val goal = plan.getInt("minutes", 1) * 60000L
                            require(plan.getLong("used", 0) >= goal && !plan.getBoolean("released", false))
                            require(plan.getLong("read", 0) >= goal / 2)
                            plan.edit().putBoolean("released", true)
                                .putBoolean("emergency", call.method == "emergency").apply()
                        } else {
                            plan.edit().putBoolean("enabled", false).remove("checkpoint").apply()
                            stopService(service)
                        }
                        result.success(snapshot())
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("monitor", error.message, null)
            }
        }
    }
}
