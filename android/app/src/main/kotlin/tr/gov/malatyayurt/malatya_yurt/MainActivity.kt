package tr.gov.malatyayurt.malatya_yurt

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.app.NotificationCompat
import android.location.Location
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.Uri
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import java.net.Inet4Address
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val wifiChannelName = "tr.gov.cepteyurt/wifi"
    private val notifChannelName = "tr.gov.cepteyurt/notifications"
    private val notifChannelId = "cepteyurt_alerts"
    private val locationReqCode = 4401
    private val notifReqCode = 4402
    private var pendingPermResult: MethodChannel.Result? = null
    private var pendingNotifPermResult: MethodChannel.Result? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ensureNotificationChannel()
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, notifChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> requestNotificationPermission(result)
                    "showNotification" -> {
                        val id = call.argument<Int>("id") ?: (System.currentTimeMillis() and 0x7FFFFFFF).toInt()
                        val title = call.argument<String>("title") ?: "cepteYURT"
                        val body = call.argument<String>("body") ?: ""
                        showSystemNotification(id, title, body)
                        result.success(true)
                    }
                    "scheduleNotification" -> {
                        val id = call.argument<Int>("id") ?: (System.currentTimeMillis() and 0x7FFFFFFF).toInt()
                        val title = call.argument<String>("title") ?: "cepteYURT"
                        val body = call.argument<String>("body") ?: ""
                        val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong() ?: System.currentTimeMillis()
                        val isAlarm = call.argument<Boolean>("isAlarm") ?: false
                        scheduleSystemNotification(id, title, body, triggerAtMillis, isAlarm)
                        result.success(true)
                    }
                    "cancelNotification" -> {
                        val id = call.argument<Int>("id") ?: 0
                        cancelScheduledNotification(id)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, wifiChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getWifiInfo" -> readWifiAndLocation(result)
                    "requestLocationPermission" -> requestWifiPermissions(result)
                    "openLocationSettings" -> {
                        startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(true)
                    }
                    "openAppSettings" -> {
                        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = Uri.fromParts("package", packageName, null)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    "openWifiSettings" -> {
                        startActivity(Intent(Settings.ACTION_WIFI_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(true)
                    }
                    "hasGsbPortalCreds" -> result.success(GsbCredentialVault.hasCreds(this))
                    "saveGsbPortalCreds" -> {
                        val tc = call.argument<String>("tc")?.trim().orEmpty()
                        val pwd = call.argument<String>("password").orEmpty()
                        if (tc.length != 11 || pwd.isEmpty()) {
                            result.success(false)
                        } else {
                            result.success(GsbCredentialVault.save(this, tc, pwd))
                        }
                    }
                    "clearGsbPortalCreds" -> {
                        GsbCredentialVault.clear(this)
                        result.success(true)
                    }
                    "openGsbPortal" -> {
                        val autoFill = call.argument<Boolean>("autoFill") ?: false
                        val intent = Intent(this, GsbPortalActivity::class.java).apply {
                            putExtra(GsbPortalActivity.EXTRA_AUTO_FILL, autoFill)
                        }
                        startActivity(intent)
                        result.success(true)
                    }
                    "connectGsbPortalSilent" -> {
                        val tc = call.argument<String>("tc")
                        val pwd = call.argument<String>("password")
                        GsbSilentConnector.connect(this, tcOverride = tc, passwordOverride = pwd) { payload ->
                            result.success(payload)
                        }
                    }
                    "getDetectedDormMeta" -> {
                        val prefs = getSharedPreferences(GsbPortalActivity.META_PREFS, Context.MODE_PRIVATE)
                        result.success(
                            mapOf(
                                "portalDormName" to prefs.getString(GsbPortalActivity.KEY_PORTAL_DORM, null),
                                "portalLocationLabel" to prefs.getString(GsbPortalActivity.KEY_PORTAL_LOCATION, null),
                            ),
                        )
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasLocationPermission(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun isLocationServiceEnabled(): Boolean {
        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            lm.isLocationEnabled
        } else {
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        }
    }

    private fun requestWifiPermissions(result: MethodChannel.Result) {
        if (hasLocationPermission()) {
            result.success(true)
            return
        }
        pendingPermResult?.success(false)
        pendingPermResult = result
        val perms = mutableListOf(
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            perms.add(Manifest.permission.NEARBY_WIFI_DEVICES)
        }
        ActivityCompat.requestPermissions(this, perms.toTypedArray(), locationReqCode)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == locationReqCode) {
            val granted = hasLocationPermission()
            pendingPermResult?.success(granted)
            pendingPermResult = null
        } else if (requestCode == notifReqCode) {
            val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
            } else {
                true
            }
            pendingNotifPermResult?.success(granted)
            pendingNotifPermResult = null
        }
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(notifChannelId) == null) {
                val ch = NotificationChannel(
                    notifChannelId,
                    "cepteYURT Bildirimleri",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Duyuru, mesaj, becayiş, yemek saati ve arıza bildirimleri"
                    enableVibration(true)
                }
                nm.createNotificationChannel(ch)
            }
        }
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(true)
            return
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            result.success(true)
            return
        }
        pendingNotifPermResult?.success(false)
        pendingNotifPermResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            notifReqCode,
        )
    }

    private fun showSystemNotification(id: Int, title: String, body: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return
        }
        ensureNotificationChannel()
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pending = PendingIntent.getActivity(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notif = NotificationCompat.Builder(this, notifChannelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pending)
            .build()
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(id, notif)
    }

    private fun scheduleSystemNotification(
        id: Int,
        title: String,
        body: String,
        triggerAtMillis: Long,
        isAlarm: Boolean,
    ) {
        ensureNotificationChannel()
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, NotificationReceiver::class.java).apply {
            putExtra(NotificationReceiver.EXTRA_ID, id)
            putExtra(NotificationReceiver.EXTRA_TITLE, title)
            putExtra(NotificationReceiver.EXTRA_BODY, body)
            putExtra(NotificationReceiver.EXTRA_IS_ALARM, isAlarm)
        }
        val pi = PendingIntent.getBroadcast(
            this,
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

    private fun cancelScheduledNotification(id: Int) {
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, NotificationReceiver::class.java)
        val pi = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pi != null) {
            am.cancel(pi)
            pi.cancel()
        }
    }

    private fun readSsid(caps: NetworkCapabilities?): String? {
        var rawSsid: String? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val wifiInfo = caps?.transportInfo as? WifiInfo
            rawSsid = wifiInfo?.ssid
        }
        if (rawSsid == null || rawSsid == WifiManager.UNKNOWN_SSID) {
            val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            @Suppress("DEPRECATION")
            rawSsid = wm.connectionInfo?.ssid
        }
        return rawSsid
            ?.trim()
            ?.removePrefix("\"")
            ?.removeSuffix("\"")
            ?.takeIf { it.isNotEmpty() && !it.equals("<unknown ssid>", ignoreCase = true) }
    }

    private fun bestLastKnownLocation(lm: LocationManager): Location? {
        if (!hasLocationPermission()) return null
        val providers = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            providers.add(LocationManager.FUSED_PROVIDER)
        }
        providers.add(LocationManager.GPS_PROVIDER)
        providers.add(LocationManager.NETWORK_PROVIDER)
        providers.add(LocationManager.PASSIVE_PROVIDER)

        var best: Location? = null
        for (p in providers) {
            try {
                val loc = lm.getLastKnownLocation(p) ?: continue
                if (best == null || loc.time > best.time) {
                    best = loc
                }
            } catch (_: SecurityException) {
            } catch (_: IllegalArgumentException) {
            }
        }
        return best
    }

    private fun readBssid(caps: NetworkCapabilities?): String? {
        var raw: String? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val wifiInfo = caps?.transportInfo as? WifiInfo
            raw = wifiInfo?.bssid
        }
        if (raw.isNullOrBlank() || raw == "02:00:00:00:00:00") {
            val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            @Suppress("DEPRECATION")
            raw = wm.connectionInfo?.bssid
        }
        val clean = raw?.trim()?.lowercase()?.replace('-', ':')
        return clean?.takeIf {
            it.isNotEmpty() && it != "02:00:00:00:00:00" && it != "00:00:00:00:00:00"
        }
    }

    private fun readIpv4NetworkInfo(cm: ConnectivityManager, network: Network?): Pair<String?, String?> {
        if (network == null) return null to null
        return try {
            val lp = cm.getLinkProperties(network)
            val localIp = lp?.linkAddresses
                ?.map { it.address }
                ?.firstOrNull { it is Inet4Address && !it.isLoopbackAddress }
                ?.hostAddress
            val gatewayIp = lp?.routes
                ?.firstOrNull { it.isDefaultRoute && it.gateway is Inet4Address }
                ?.gateway
                ?.hostAddress
            localIp to gatewayIp
        } catch (_: Exception) {
            null to null
        }
    }

    private fun buildWifiResult(
        isWifi: Boolean,
        permGranted: Boolean,
        locEnabled: Boolean,
        ssid: String?,
        bssid: String?,
        localIp: String?,
        gatewayIp: String?,
        lat: Double?,
        lng: Double?,
    ): Map<String, Any?> {
        val prefs = getSharedPreferences(GsbPortalActivity.META_PREFS, Context.MODE_PRIVATE)
        return mapOf(
            "isWifi" to isWifi,
            "permissionGranted" to permGranted,
            "locationServiceEnabled" to locEnabled,
            "ssid" to ssid,
            "bssid" to bssid,
            "localIp" to localIp,
            "gatewayIp" to gatewayIp,
            "portalDormName" to prefs.getString(GsbPortalActivity.KEY_PORTAL_DORM, null),
            "portalLocationLabel" to prefs.getString(GsbPortalActivity.KEY_PORTAL_LOCATION, null),
            "lat" to lat,
            "lng" to lng,
        )
    }

    private fun readWifiAndLocation(result: MethodChannel.Result) {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val network = cm.activeNetwork
        val caps = network?.let { cm.getNetworkCapabilities(it) }
        val isWifi = caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        val permGranted = hasLocationPermission()
        val locEnabled = isLocationServiceEnabled()
        val ssid = if (isWifi && permGranted && locEnabled) readSsid(caps) else null
        val bssid = if (isWifi && permGranted && locEnabled) readBssid(caps) else null
        val (localIp, gatewayIp) = if (isWifi) readIpv4NetworkInfo(cm, network) else (null to null)

        if (!permGranted || !locEnabled) {
            result.success(buildWifiResult(isWifi, permGranted, locEnabled, ssid, bssid, localIp, gatewayIp, null, null))
            return
        }

        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val last = bestLastKnownLocation(lm)
        val isFresh = last != null && (System.currentTimeMillis() - last.time) < 5 * 60 * 1000L

        if (isFresh || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.success(buildWifiResult(isWifi, true, true, ssid, bssid, localIp, gatewayIp, last?.latitude, last?.longitude))
            return
        }

        val provider = when {
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) -> LocationManager.GPS_PROVIDER
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && lm.isProviderEnabled(LocationManager.FUSED_PROVIDER) -> LocationManager.FUSED_PROVIDER
            else -> null
        }

        if (provider == null) {
            result.success(buildWifiResult(isWifi, true, locEnabled, ssid, bssid, localIp, gatewayIp, last?.latitude, last?.longitude))
            return
        }

        var replied = false
        val cancelSignal = CancellationSignal()
        val timeoutRunnable = Runnable {
            if (!replied) {
                replied = true
                cancelSignal.cancel()
                result.success(buildWifiResult(isWifi, true, true, ssid, bssid, localIp, gatewayIp, last?.latitude, last?.longitude))
            }
        }
        mainHandler.postDelayed(timeoutRunnable, 4500L)

        try {
            lm.getCurrentLocation(
                provider,
                cancelSignal,
                ContextCompat.getMainExecutor(this),
            ) { loc ->
                if (!replied) {
                    replied = true
                    mainHandler.removeCallbacks(timeoutRunnable)
                    val finalLoc = loc ?: last
                    result.success(buildWifiResult(isWifi, true, true, ssid, bssid, localIp, gatewayIp, finalLoc?.latitude, finalLoc?.longitude))
                }
            }
        } catch (_: Exception) {
            if (!replied) {
                replied = true
                mainHandler.removeCallbacks(timeoutRunnable)
                result.success(buildWifiResult(isWifi, true, true, ssid, bssid, localIp, gatewayIp, last?.latitude, last?.longitude))
            }
        }
    }
}
