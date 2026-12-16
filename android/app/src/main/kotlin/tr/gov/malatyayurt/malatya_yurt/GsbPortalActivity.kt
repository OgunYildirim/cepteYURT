package tr.gov.malatyayurt.malatya_yurt

import android.app.Activity
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.http.SslError
import android.os.Bundle
import android.view.Gravity
import android.view.ViewGroup
import android.webkit.SslErrorHandler
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import org.json.JSONObject

/**
 * Resmi GSB Wi-Fi yetkilendirme sayfasını (`https://wifi.gsb.gov.tr/`)
 * mobil veriye takılmadan aktif Wi-Fi ağı üzerinde açan yerel portal ekranı.
 *
 * Güvenlik ilkeleri:
 * - SSL hataları ASLA görmezden gelinmez (`handler.cancel()`).
 * - Bilgiler yalnızca cihazdaki Android KeyStore kasasından okunur; hiçbir dış sunucuya gönderilmez.
 * - Otomatik doldurma yalnızca `https://wifi.gsb.gov.tr` adresinde ve CAPTCHA yoksa çalışır.
 */
class GsbPortalActivity : Activity() {
    companion object {
        const val EXTRA_AUTO_FILL = "auto_fill"
        private const val PORTAL_URL = "https://wifi.gsb.gov.tr/"
    }

    private var webView: WebView? = null
    private var statusText: TextView? = null
    private var progressBar: ProgressBar? = null
    private var autoFilledOnce = false

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Mümkünse süreci doğrudan aktif Wi-Fi ağına bağla ki portal mobil veride takılmasın.
        bindProcessToWifiIfAvailable()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.WHITE)
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
        }

        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(Color.parseColor("#0F766E"))
            setPadding(24, 24, 24, 24)
        }

        val title = TextView(this).apply {
            text = "GSB Wi-Fi Bağlantısı"
            setTextColor(Color.WHITE)
            textSize = 17f
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }

        val closeBtn = Button(this).apply {
            text = "Kapat"
            setTextColor(Color.WHITE)
            setBackgroundColor(Color.TRANSPARENT)
            setOnClickListener { finish() }
        }
        header.addView(title)
        header.addView(closeBtn)

        val banner = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(Color.parseColor("#ECFEFF"))
            setPadding(24, 16, 24, 16)
        }

        progressBar = ProgressBar(this).apply {
            isIndeterminate = true
            layoutParams = LinearLayout.LayoutParams(44, 44).apply { rightMargin = 16 }
        }

        statusText = TextView(this).apply {
            text = "GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin..."
            setTextColor(Color.parseColor("#134E4A"))
            textSize = 13f
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        banner.addView(progressBar)
        banner.addView(statusText)

        val wv = WebView(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                0,
                1f,
            )
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.allowFileAccess = false
            settings.allowContentAccess = false
        }
        webView = wv

        val shouldAutoFill = intent.getBooleanExtra(EXTRA_AUTO_FILL, false)
        val creds = if (shouldAutoFill) GsbCredentialVault.load(this) else null

        wv.webViewClient = object : WebViewClient() {
            override fun onReceivedSslError(view: WebView?, handler: SslErrorHandler?, error: SslError?) {
                // SSL sertifika hataları asla atlanmaz.
                handler?.cancel()
                progressBar?.visibility = ProgressBar.GONE
                statusText?.text = "Güvenli bağlantı doğrulanamadı. GSB Wi-Fi ağına bağlı olduğunuzdan emin olun."
            }

            override fun onReceivedError(view: WebView?, request: WebResourceRequest?, error: WebResourceError?) {
                if (request?.isForMainFrame == true) {
                    progressBar?.visibility = ProgressBar.GONE
                    statusText?.text = "Giriş ekranı yüklenemedi. Mobil veriyi kapatıp tekrar deneyin."
                }
            }

            override fun onPageFinished(view: WebView?, url: String?) {
                val u = url ?: return
                progressBar?.visibility = ProgressBar.GONE
                if (u.startsWith("https://wifi.gsb.gov.tr") && creds != null && !autoFilledOnce) {
                    autoFilledOnce = true
                    statusText?.text = "Giriş bilgileri yalnızca cihazınızdan dolduruluyor..."
                    injectAutofillIfNoCaptcha(view, creds.first, creds.second)
                } else {
                    statusText?.text = "GSB Wi-Fi portalı hazır. Bilgileriniz tarafımızca görülmez."
                }
            }
        }

        root.addView(header)
        root.addView(banner)
        root.addView(wv)
        setContentView(root)

        wv.loadUrl(PORTAL_URL)
    }

    private fun injectAutofillIfNoCaptcha(view: WebView?, tc: String, password: String) {
        if (view == null) return
        val tcJson = JSONObject.quote(tc)
        val pwdJson = JSONObject.quote(password)
        val js = """
            (function() {
              var bodyText = (document.body && document.body.innerText || '').toLowerCase();
              var hasCaptcha = !!document.querySelector('iframe[src*="recaptcha"], iframe[src*="captcha"], .g-recaptcha, .h-captcha, img[src*="captcha"], input[name*="captcha"]');
              if (hasCaptcha) {
                return 'captcha';
              }
              var userField = document.querySelector('input[name*="username"], input[name*="j_username"], input[id*="username"], input[type="text"], input[type="number"], input[type="tel"]');
              var passField = document.querySelector('input[type="password"]');
              if (!userField || !passField) {
                return 'missing';
              }
              userField.value = $tcJson;
              userField.dispatchEvent(new Event('input', { bubbles: true }));
              userField.dispatchEvent(new Event('change', { bubbles: true }));
              passField.value = $pwdJson;
              passField.dispatchEvent(new Event('input', { bubbles: true }));
              passField.dispatchEvent(new Event('change', { bubbles: true }));
              var submitBtn = document.querySelector('button[type="submit"], input[type="submit"]');
              if (submitBtn) {
                submitBtn.click();
                return 'submitted';
              }
              return 'filled';
            })();
        """.trimIndent()
        view.evaluateJavascript(js) { res ->
            statusText?.text = when (res) {
                "\"captcha\"" -> "Doğrulama kodu (CAPTCHA) tespit edildi; lütfen ekrandan tamamlayın."
                "\"submitted\"" -> "GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin..."
                "\"filled\"" -> "Bilgileriniz dolduruldu; giriş butonuna dokunun."
                else -> "Giriş ekranı hazır; bilgilerinizi doğrudan sayfaya girebilirsiniz."
            }
        }
    }

    private fun bindProcessToWifiIfAvailable() {
        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            @Suppress("DEPRECATION")
            val wifiNet: Network? = cm.allNetworks.firstOrNull { net ->
                cm.getNetworkCapabilities(net)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
            }
            if (wifiNet != null) {
                cm.bindProcessToNetwork(wifiNet)
            }
        } catch (_: Exception) {
        }
    }

    override fun onDestroy() {
        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            cm.bindProcessToNetwork(null)
        } catch (_: Exception) {
        }
        webView?.destroy()
        webView = null
        super.onDestroy()
    }
}
