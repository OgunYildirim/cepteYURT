package tr.gov.malatyayurt.malatya_yurt

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject

/**
 * Zamanlanmış yerel bildirim/alarmları SharedPreferences'ta saklar ve
 * cihaz yeniden başlatıldığında (BOOT_COMPLETED) AlarmManager'a tekrar kurar.
 */
object AlarmStore {
    private const val PREFS_NAME = "cepteyurt_scheduled_alarms"

    fun scheduleAndPersist(
        context: Context,
        id: Int,
        title: String,
        body: String,
        triggerAtMillis: Long,
        isAlarm: Boolean,
    ) {
        val json = JSONObject().apply {
            put("id", id)
            put("title", title)
            put("body", body)
            put("triggerAtMillis", triggerAtMillis)
            put("isAlarm", isAlarm)
        }
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(id.toString(), json.toString())
            .apply()

        scheduleAlarmManager(context, id, title, body, triggerAtMillis, isAlarm)
    }

    fun cancelAndRemove(context: Context, id: Int) {
        remove(context, id)
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, NotificationReceiver::class.java)
        val pi = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pi != null) {
            am.cancel(pi)
            pi.cancel()
        }
    }

    fun remove(context: Context, id: Int) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(id.toString())
            .apply()
    }

    fun rescheduleAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val all = prefs.all
        if (all.isEmpty()) return

        val now = System.currentTimeMillis()
        val editor = prefs.edit()
        var changed = false

        for ((key, value) in all) {
            val raw = value as? String ?: continue
            try {
                val obj = JSONObject(raw)
                val id = obj.getInt("id")
                val title = obj.optString("title", "cepteYURT")
                val body = obj.optString("body", "")
                val triggerAt = obj.getLong("triggerAtMillis")
                val isAlarm = obj.optBoolean("isAlarm", false)

                if (triggerAt <= now) {
                    editor.remove(key)
                    changed = true
                } else {
                    scheduleAlarmManager(context, id, title, body, triggerAt, isAlarm)
                }
            } catch (_: Exception) {
                editor.remove(key)
                changed = true
            }
        }
        if (changed) editor.apply()
    }

    private fun scheduleAlarmManager(
        context: Context,
        id: Int,
        title: String,
        body: String,
        triggerAtMillis: Long,
        isAlarm: Boolean,
    ) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, NotificationReceiver::class.java).apply {
            putExtra(NotificationReceiver.EXTRA_ID, id)
            putExtra(NotificationReceiver.EXTRA_TITLE, title)
            putExtra(NotificationReceiver.EXTRA_BODY, body)
            putExtra(NotificationReceiver.EXTRA_IS_ALARM, isAlarm)
        }
        val pi = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val safeAt = maxOf(triggerAtMillis, System.currentTimeMillis() + 500L)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, safeAt, pi)
            } else {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, safeAt, pi)
            }
        } catch (_: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, safeAt, pi)
        }
    }
}
