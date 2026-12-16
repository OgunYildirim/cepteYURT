package tr.gov.malatyayurt.malatya_yurt

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val wifiChannelName = "tr.gov.cepteyurt/wifi"
    private val locationReqCode = 4401
    private var pendingPermResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, wifiChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getWifiInfo" -> result.success(readWifiInfo())
                    "requestLocationPermission" -> requestWifiPermissions(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasLocationPermission(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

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

    private fun readWifiInfo(): Map<String, Any?> {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val network = cm.activeNetwork
        val caps = network?.let { cm.getNetworkCapabilities(it) }
        val isWifi = caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        val permGranted = hasLocationPermission()

        if (!isWifi) {
            return mapOf(
                "isWifi" to false,
                "permissionGranted" to permGranted,
                "ssid" to null,
            )
        }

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

        val cleanSsid = rawSsid
            ?.trim()
            ?.removePrefix("\"")
            ?.removeSuffix("\"")
            ?.takeIf { it.isNotEmpty() && !it.equals("<unknown ssid>", ignoreCase = true) }

        return mapOf(
            "isWifi" to true,
            "permissionGranted" to permGranted,
            "ssid" to cleanSsid,
        )
    }
}
