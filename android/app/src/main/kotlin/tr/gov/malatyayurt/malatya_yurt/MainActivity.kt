package tr.gov.malatyayurt.malatya_yurt

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val wifiChannelName = "tr.gov.cepteyurt/wifi"
    private val locationReqCode = 4401
    private var pendingPermResult: MethodChannel.Result? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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

    private fun readWifiAndLocation(result: MethodChannel.Result) {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val network = cm.activeNetwork
        val caps = network?.let { cm.getNetworkCapabilities(it) }
        val isWifi = caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        val permGranted = hasLocationPermission()
        val locEnabled = isLocationServiceEnabled()
        val ssid = if (isWifi && permGranted && locEnabled) readSsid(caps) else null

        if (!permGranted || !locEnabled) {
            result.success(
                mapOf(
                    "isWifi" to isWifi,
                    "permissionGranted" to permGranted,
                    "locationServiceEnabled" to locEnabled,
                    "ssid" to ssid,
                    "lat" to null,
                    "lng" to null,
                ),
            )
            return
        }

        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val last = bestLastKnownLocation(lm)
        val isFresh = last != null && (System.currentTimeMillis() - last.time) < 5 * 60 * 1000L

        if (isFresh || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.success(
                mapOf(
                    "isWifi" to isWifi,
                    "permissionGranted" to true,
                    "locationServiceEnabled" to true,
                    "ssid" to ssid,
                    "lat" to last?.latitude,
                    "lng" to last?.longitude,
                ),
            )
            return
        }

        val provider = when {
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) -> LocationManager.GPS_PROVIDER
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && lm.isProviderEnabled(LocationManager.FUSED_PROVIDER) -> LocationManager.FUSED_PROVIDER
            else -> null
        }

        if (provider == null) {
            result.success(
                mapOf(
                    "isWifi" to isWifi,
                    "permissionGranted" to true,
                    "locationServiceEnabled" to locEnabled,
                    "ssid" to ssid,
                    "lat" to last?.latitude,
                    "lng" to last?.longitude,
                ),
            )
            return
        }

        var replied = false
        val cancelSignal = CancellationSignal()
        val timeoutRunnable = Runnable {
            if (!replied) {
                replied = true
                cancelSignal.cancel()
                result.success(
                    mapOf(
                        "isWifi" to isWifi,
                        "permissionGranted" to true,
                        "locationServiceEnabled" to true,
                        "ssid" to ssid,
                        "lat" to last?.latitude,
                        "lng" to last?.longitude,
                    ),
                )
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
                    result.success(
                        mapOf(
                            "isWifi" to isWifi,
                            "permissionGranted" to true,
                            "locationServiceEnabled" to true,
                            "ssid" to ssid,
                            "lat" to finalLoc?.latitude,
                            "lng" to finalLoc?.longitude,
                        ),
                    )
                }
            }
        } catch (_: Exception) {
            if (!replied) {
                replied = true
                mainHandler.removeCallbacks(timeoutRunnable)
                result.success(
                    mapOf(
                        "isWifi" to isWifi,
                        "permissionGranted" to true,
                        "locationServiceEnabled" to true,
                        "ssid" to ssid,
                        "lat" to last?.latitude,
                        "lng" to last?.longitude,
                    ),
                )
            }
        }
    }
}
