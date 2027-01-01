package dev.edenpreview.eden

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.time.ZonedDateTime

class DailyReminder : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        sync(context)
    }

    companion object {
        private const val CHANNEL = "evening"
        private const val ID = 31

        fun clear(context: Context) {
            context.getSystemService(NotificationManager::class.java).cancel(ID)
        }

        fun sync(context: Context) {
            val prefs = context.plan
            val alarms = context.getSystemService(AlarmManager::class.java)
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val alarm = PendingIntent.getBroadcast(context, ID, Intent(context, DailyReminder::class.java), flags)
            if (!prefs.contains("minutes") || !prefs.getBoolean("dailyReminder", true)) {
                alarms.cancel(alarm)
                clear(context)
                return
            }
            val now = ZonedDateTime.now()
            val today = now.toLocalDate().toString()
            val evening = now.withHour(20).withMinute(0).withSecond(0).withNano(0)
            val next = if (now < evening) evening else evening.plusDays(1)
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.toInstant().toEpochMilli(), alarm)
            val readToday = prefs.getString("date", "") == today && prefs.getLong("read", 0) > 0
            if (now < evening || readToday || prefs.getString("remindedOn", "") == today) return
            val notices = context.getSystemService(NotificationManager::class.java)
            if (!notices.areNotificationsEnabled()) return
            notices.createNotificationChannel(NotificationChannel(CHANNEL, "Daily reading", NotificationManager.IMPORTANCE_DEFAULT))
            if (notices.getNotificationChannel(CHANNEL)?.importance == NotificationManager.IMPORTANCE_NONE) return
            val open = Intent(context, MainActivity::class.java).setAction("eden.READ")
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val notice = Notification.Builder(context, CHANNEL)
                .setSmallIcon(android.R.drawable.ic_menu_agenda)
                .setContentTitle("A moment for Scripture")
                .setContentText("You haven’t read in Eden today. Pick up where you left off.")
                .setContentIntent(PendingIntent.getActivity(context, ID, open, flags))
                .setAutoCancel(true)
                .setTimeoutAfter(todayEnd(now))
                .build()
            try {
                notices.notify(ID, notice)
                prefs.edit().putString("remindedOn", today).apply()
            } catch (_: SecurityException) {
                // Notification permission may have changed since the check.
            }
        }

        private fun todayEnd(now: ZonedDateTime): Long =
            now.toLocalDate().plusDays(1).atStartOfDay(now.zone).toInstant().toEpochMilli() -
                now.toInstant().toEpochMilli()
    }
}
