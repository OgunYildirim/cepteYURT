package tr.gov.malatyayurt.malatya_yurt

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.RingtoneManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Zamanlanmış yerel bildirimleri ve çamaşırhane/yurt giriş alarmlarını
 * uygulama kapalı veya arka plandayken bile Android bildirim tepsisine düşürür.
 */
class NotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return
        }

        val id = intent.getIntExtra(EXTRA_ID, (System.currentTimeMillis() and 0x7FFFFFFF).toInt())
        AlarmStore.remove(context, id)
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "cepteYURT"
        val body = intent.getStringExtra(EXTRA_BODY) ?: ""
        val isAlarm = intent.getBooleanExtra(EXTRA_IS_ALARM, false)

        val channelId = if (isAlarm) ALARM_CHANNEL_ID else ALERT_CHANNEL_ID
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm.getNotificationChannel(channelId) == null) {
            val ch = NotificationChannel(
                channelId,
                if (isAlarm) "cepteYURT Alarmlar & Zamanlayıcılar" else "cepteYURT Bildirimleri",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = if (isAlarm) {
                    "Çamaşırhane bitiş alarmları ve yurt giriş saati hatırlatıcıları"
                } else {
                    "Duyuru, mesaj, becayiş ve yönetim bildirimleri"
                }
                enableVibration(true)
            }
            nm.createNotificationChannel(ch)
        }

        nm.notify(id, buildNotification(context, channelId, id, title, body, isAlarm))
    }

    companion object {
        const val ALERT_CHANNEL_ID = "cepteyurt_alerts"
        const val ALARM_CHANNEL_ID = "cepteyurt_alarms"
        const val EXTRA_ID = "notif_id"
        const val EXTRA_TITLE = "notif_title"
        const val EXTRA_BODY = "notif_body"
        const val EXTRA_IS_ALARM = "notif_is_alarm"
        private const val BRAND_TEAL = 0xFF1F6E75.toInt()

        fun buildNotification(
            context: Context,
            channelId: String,
            id: Int,
            title: String,
            body: String,
            isAlarm: Boolean = false,
        ): Notification {
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val contentIntent = PendingIntent.getActivity(
                context,
                id,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val builder = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.drawable.ic_stat_cepteyurt)
                .setColor(BRAND_TEAL)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .setContentIntent(contentIntent)

            if (isAlarm) {
                builder.setCategory(NotificationCompat.CATEGORY_ALARM)
                builder.setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM))
                builder.setVibrate(longArrayOf(0, 350, 200, 350))
            }

            return builder.build()
        }
    }
}
