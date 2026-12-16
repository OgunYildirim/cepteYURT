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
import android.os.Handler
import android.os.Looper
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
        const val META_PREFS = "cepteyurt_gsb_meta"
        const val KEY_PORTAL_DORM = "portal_dorm_name"
        const val KEY_PORTAL_LOCATION = "portal_location_label"
        private const val PORTAL_URL = "https://wifi.gsb.gov.tr/"
    }

    private var webView: WebView? = null
    private var statusText: TextView? = null
    private var progressBar: ProgressBar? = null
    private var autoFilledOnce = false
    private var lastActionsRequestedOnce = false
    private var dormCapturedThisVisit = false
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pollAttempts = 0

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
                if (u.startsWith("https://wifi.gsb.gov.tr") && !dormCapturedThisVisit) {
                    extractDormMetaReadOnly(view)
                }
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

    /**
     * Resmi GSB Wi-Fi portalında:
     * 1) `Son Hareketler Listesi` / `Last Actions List` tablosu açıksa `Yurt Adı` sütununu
     *    (kişisel veri olmadan) cihaz içi `cepteyurt_gsb_meta` alanına kaydeder.
     * 2) Ana sayfa oturumu açıksa (`Son Hareketler Listesi` butonu görünüyorsa) bir kez
     *    otomatik açıp `Yurt Adı` bilgisini okur ve kullanıcıyı `Ana Sayfa`ya geri döndürür.
     * 3) `Location :` etiketi doluysa yedek olarak onu da okur.
     *
     * Ad-soyad, T.C. Kimlik No, şifre, giriş saati, kota veya çerez ASLA okunmaz/saklanmaz.
     */
    private fun extractDormMetaReadOnly(view: WebView?, returnHomeAfterTable: Boolean = false) {
        if (view == null) return
        val clickBtn = !lastActionsRequestedOnce
        val js = """
            (function() {
              function norm(s) {
                return (s || '')
                  .replace(/İ/g, 'i').replace(/I/g, 'i').replace(/ı/g, 'i')
                  .replace(/Ğ/g, 'g').replace(/ğ/g, 'g').replace(/Ü/g, 'u').replace(/ü/g, 'u')
                  .replace(/Ş/g, 's').replace(/ş/g, 's').replace(/Ö/g, 'o').replace(/ö/g, 'o')
                  .replace(/Ç/g, 'c').replace(/ç/g, 'c')
                  .toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
              }
              function sanitize(s) {
                var v = (s || '').replace(/\d{6,}/g, '').replace(/\s+/g, ' ').trim();
                if (v.length < 4) return '';
                var lv = v.toLowerCase();
                if (lv.indexOf('primefaces') !== -1 || lv.indexOf('{') !== -1) return '';
                return v.slice(0, 120);
              }
              // 1. Önce Son Hareketler Listesi tablosundaki "Yurt Adı" sütununu kontrol et.
              var tables = document.querySelectorAll('table');
              for (var t = 0; t < tables.length; t++) {
                var ths = tables[t].querySelectorAll('th');
                var dormIdx = -1;
                for (var h = 0; h < ths.length; h++) {
                  var hn = norm(ths[h].innerText || ths[h].textContent || '');
                  if (hn.indexOf('yurt') !== -1 || hn.indexOf('dorm') !== -1) {
                    dormIdx = h;
                    break;
                  }
                }
                if (dormIdx >= 0) {
                  var rows = tables[t].querySelectorAll('tbody tr');
                  for (var r = 0; r < rows.length; r++) {
                    var tds = rows[r].querySelectorAll('td');
                    if (tds.length > dormIdx) {
                      var dormVal = sanitize(tds[dormIdx].innerText || tds[dormIdx].textContent || '');
                      if (dormVal) {
                        var wentHome = false;
                        if (${if (returnHomeAfterTable) "true" else "false"}) {
                          var allBtns = document.querySelectorAll('button');
                          for (var b = 0; b < allBtns.length; b++) {
                            var bl = norm(allBtns[b].innerText || allBtns[b].textContent || '');
                            if (bl === 'ana sayfa' || bl === 'main page') {
                              allBtns[b].click();
                              wentHome = true;
                              break;
                            }
                          }
                        }
                        return JSON.stringify({ source: 'history', dorm: dormVal, location: '', clickedHome: wentHome });
                      }
                    }
                  }
                }
              }
              // 2. Oturum açıksa "Son Hareketler Listesi" butonunu bir kez otomatik tıkla.
              var hasPwd = !!document.querySelector('input[type="password"]');
              if (!hasPwd && ${if (clickBtn) "true" else "false"}) {
                var btns = document.querySelectorAll('button[id^="servisUpdateForm:"]');
                for (var i = 0; i < btns.length; i++) {
                  var txt = norm(btns[i].innerText || btns[i].textContent || '');
                  if (txt.indexOf('son hareket') !== -1 || txt.indexOf('last action') !== -1) {
                    btns[i].click();
                    return JSON.stringify({ source: 'clicked_history', dorm: '', location: '' });
                  }
                }
              }
              // 3. Ana sayfada Location : etiketi doluysa yedek olarak oku.
              var locationVal = '';
              var labels = document.querySelectorAll('label.myinfo, span.myinfo');
              for (var k = 0; k < labels.length; k++) {
                var ltxt = (labels[k].innerText || '').trim();
                var m = ltxt.match(/location\s*:\s*(.+)/i);
                if (m && m[1]) {
                  locationVal = sanitize(m[1]);
                  break;
                }
              }
              return JSON.stringify({ source: 'main', dorm: '', location: locationVal });
            })();
        """.trimIndent()
        view.evaluateJavascript(js) { raw ->
            if (raw.isNullOrBlank() || raw == "null") return@evaluateJavascript
            try {
                val unquoted = org.json.JSONTokener(raw).nextValue() as? String ?: return@evaluateJavascript
                val obj = JSONObject(unquoted)
                val source = obj.optString("source")
                val dorm = obj.optString("dorm").trim().takeIf { it.isNotEmpty() }
                val location = obj.optString("location").trim().takeIf { it.isNotEmpty() }
                val prefs = getSharedPreferences(META_PREFS, Context.MODE_PRIVATE).edit()
                if (dorm != null) prefs.putString(KEY_PORTAL_DORM, dorm)
                if (location != null) prefs.putString(KEY_PORTAL_LOCATION, location)
                prefs.apply()

                if (dorm != null && source == "history") {
                    dormCapturedThisVisit = true
                    statusText?.text = "Yurt bilgisi GSB Wi-Fi’den alındı: $dorm"
                } else if (source == "clicked_history") {
                    lastActionsRequestedOnce = true
                    pollAttempts = 0
                    scheduleHistoryPoll(view)
                } else if (returnHomeAfterTable && !dormCapturedThisVisit && pollAttempts < 5) {
                    scheduleHistoryPoll(view)
                }
            } catch (_: Exception) {
            }
        }
    }

    private fun scheduleHistoryPoll(view: WebView?) {
        if (view == null || dormCapturedThisVisit || pollAttempts >= 5) return
        pollAttempts += 1
        mainHandler.postDelayed({
            if (webView != null && !dormCapturedThisVisit && !isFinishing && !isDestroyed) {
                extractDormMetaReadOnly(view, returnHomeAfterTable = true)
            }
        }, 700L)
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
        mainHandler.removeCallbacksAndMessages(null)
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
