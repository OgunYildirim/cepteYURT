package tr.gov.malatyayurt.malatya_yurt

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Cihaz yeniden başlatıldığında veya uygulama güncellendiğinde
 * bekleyen çamaşırhane/yurt alarmlarını AlarmManager'a tekrar kurar.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            AlarmStore.rescheduleAll(context)
        }
    }
}
