package tr.gov.malatyayurt.malatya_yurt

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.http.SslError
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.webkit.SslErrorHandler
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import org.json.JSONObject
import org.json.JSONTokener

/**
 * Kullanıcıyı tarayıcıya veya ham portal ekranına yönlendirmeden
 * `https://wifi.gsb.gov.tr/` oturumunu uygulama içinde sessizce açar
 * ve **Son Hareketler Listesi** tablosundan yalnızca **`Yurt Adı`** bilgisini okur.
 *
 * Güvenlik ve gizlilik ilkeleri:
 * - SSL hataları ASLA atlanmaz (`handler.cancel()`).
 * - CAPTCHA algılanırsa işlem durdurulur ve kullanıcı bilgilendirilir (asla atlatılmaz).
 * - T.C. Kimlik No ve şifre yalnızca cihazdaki `AndroidKeyStore` kasasından okunur;
 *   hiçbir dış sunucuya veya log'a gönderilmez.
 */
object GsbSilentConnector {
    private const val PORTAL_URL = "https://wifi.gsb.gov.tr/"
    private const val TIMEOUT_MS = 22_000L

    private var activeWebView: WebView? = null
    private var activeHandler: Handler? = null
    private var finished = false

    @SuppressLint("SetJavaScriptEnabled")
    fun connect(
        activity: Activity,
        tcOverride: String? = null,
        passwordOverride: String? = null,
        callback: (Map<String, Any?>) -> Unit,
    ) {
        activity.runOnUiThread {
            cleanup(activity)
            finished = false

            val creds = if (!tcOverride.isNullOrBlank() && !passwordOverride.isNullOrEmpty()) {
                tcOverride.trim() to passwordOverride
            } else {
                GsbCredentialVault.load(activity)
            }

            val cm = activity.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            @Suppress("DEPRECATION")
            val wifiNet: Network? = cm.allNetworks.firstOrNull { net ->
                cm.getNetworkCapabilities(net)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
            }
            if (wifiNet != null) {
                try {
                    cm.bindProcessToNetwork(wifiNet)
                } catch (_: Exception) {
                }
            }

            val handler = Handler(Looper.getMainLooper())
            activeHandler = handler
            var autoFilledOnce = false
            var historyClicked = false
            var sessionKickCount = 0
            var pollCount = 0

            fun finish(
                status: String,
                connected: Boolean,
                message: String,
                dormName: String? = null,
            ) {
                if (finished) return
                finished = true
                handler.removeCallbacksAndMessages(null)
                cleanup(activity)
                callback(
                    mapOf(
                        "status" to status,
                        "connected" to connected,
                        "message" to message,
                        "dormName" to dormName,
                    ),
                )
            }

            handler.postDelayed(
                {
                    finish(
                        status = "timeout",
                        connected = false,
                        message = "GSB Wi-Fi portalı yanıt vermedi. Mobil veriyi kapatıp tekrar deneyin.",
                    )
                },
                TIMEOUT_MS,
            )

            val wv = WebView(activity).apply {
                visibility = View.INVISIBLE
                settings.javaScriptEnabled = true
                settings.domStorageEnabled = true
                settings.allowFileAccess = false
                settings.allowContentAccess = false
            }
            activeWebView = wv

            val decor = activity.window.decorView as? ViewGroup
            decor?.addView(wv, ViewGroup.LayoutParams(1, 1))

            fun inspectPage(view: WebView?) {
                if (view == null || finished) return
                val canFill = creds != null && !autoFilledOnce
                val canClickHistory = !historyClicked
                val canKickSession = sessionKickCount < 3
                val tcJson = JSONObject.quote(creds?.first.orEmpty())
                val pwdJson = JSONObject.quote(creds?.second.orEmpty())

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
                      // 1. Son Hareketler Listesi tablosu açıksa Yurt Adı değerini oku.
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
                                return JSON.stringify({ state: 'history_ok', dorm: dormVal });
                              }
                            }
                          }
                        }
                      }
                      // 2. Oturum açıksa "Son Hareketler Listesi" butonunu bir kez aç.
                      var passField = document.querySelector('input[type="password"]');
                      if (!passField) {
                        var btns = document.querySelectorAll('button[id^="servisUpdateForm:"]');
                        for (var i = 0; i < btns.length; i++) {
                          var txt = norm(btns[i].innerText || btns[i].textContent || '');
                          if (txt.indexOf('son hareket') !== -1 || txt.indexOf('last action') !== -1) {
                            if (${if (canClickHistory) "true" else "false"}) {
                              btns[i].click();
                              return JSON.stringify({ state: 'clicked_history', dorm: '' });
                            }
                            return JSON.stringify({ state: 'wait_history', dorm: '' });
                          }
                        }
                      }
                      // 2b. Başka cihazda aktif oturum uyarısı / onay penceresi varsa sormadan sonlandır.
                      if (${if (canKickSession) "true" else "false"}) {
                        var pageText = norm(document.body ? (document.body.innerText || '') : '');
                        var hasMultiSession = pageText.indexOf('aktif oturum') !== -1 ||
                          pageText.indexOf('baska bir cihaz') !== -1 ||
                          pageText.indexOf('baska cihaz') !== -1 ||
                          pageText.indexOf('maksimum') !== -1 ||
                          pageText.indexOf('oturumunuz bulunmaktadir') !== -1 ||
                          pageText.indexOf('oturumu sonlandir') !== -1;

                        // Görünür PrimeFaces onay diyaloğu varsa Evet / Devam / Sonlandır tıkla
                        var dialogs = document.querySelectorAll('.ui-confirm-dialog, .ui-dialog');
                        for (var d = 0; d < dialogs.length; d++) {
                          var st = window.getComputedStyle(dialogs[d]);
                          if (st && st.display !== 'none' && st.visibility !== 'hidden') {
                            var dBtns = dialogs[d].querySelectorAll('button, a, input[type="button"], input[type="submit"]');
                            for (var db = 0; db < dBtns.length; db++) {
                              var dt = norm(dBtns[db].innerText || dBtns[db].textContent || dBtns[db].value || '');
                              if (dt.indexOf('evet') !== -1 || dt.indexOf('sonlandir') !== -1 || dt.indexOf('kapat') !== -1 || dt.indexOf('devam') !== -1 || dt.indexOf('onayla') !== -1) {
                                dBtns[db].click();
                                return JSON.stringify({ state: 'kicked_other_session', dorm: '' });
                              }
                            }
                          }
                        }

                        // Sayfa içindeki "Oturumu Sonlandır" / "Diğer Oturumu Kapat" butonunu tıkla
                        var allBtns = document.querySelectorAll('button, a, input[type="button"], input[type="submit"]');
                        for (var b = 0; b < allBtns.length; b++) {
                          var bt = norm(allBtns[b].innerText || allBtns[b].textContent || allBtns[b].value || '');
                          if (bt.indexOf('sonlandir') !== -1 ||
                              bt.indexOf('oturumu kapat') !== -1 ||
                              bt.indexOf('oturum kapat') !== -1 ||
                              bt.indexOf('diger oturum') !== -1 ||
                              (hasMultiSession && (bt.indexOf('cikis') !== -1 || bt.indexOf('evet') !== -1 || bt.indexOf('devam') !== -1))) {
                            allBtns[b].click();
                            return JSON.stringify({ state: 'kicked_other_session', dorm: '' });
                          }
                        }
                      }
                      // 3. Hata mesajı varsa (çoklu oturum değilse) auth_error dön.
                      var errEl = document.querySelector('.ui-messages-error, .ui-growl-item');
                      if (errEl && passField) {
                        var et = norm(errEl.innerText || '');
                        var isMultiErr = et.indexOf('aktif oturum') !== -1 || et.indexOf('baska') !== -1 || et.indexOf('maksimum') !== -1;
                        if (!isMultiErr && (et.indexOf('hata') !== -1 || et.indexOf('yanlis') !== -1 || et.indexOf('gecersiz') !== -1 || et.indexOf('invalid') !== -1 || et.indexOf('wrong') !== -1)) {
                          return JSON.stringify({ state: 'auth_error', dorm: '' });
                        }
                      }
                      // 4. CAPTCHA kontrolü — asla atlatma.
                      var hasCaptcha = !!document.querySelector('iframe[src*="recaptcha"], iframe[src*="captcha"], .g-recaptcha, .h-captcha, img[src*="captcha"], input[name*="captcha"]');
                      if (hasCaptcha && passField) {
                        return JSON.stringify({ state: 'captcha', dorm: '' });
                      }
                      // 5. Giriş formu varsa cihazdaki şifreli bilgilerle bir kez doldur.
                      if (passField && ${if (canFill) "true" else "false"}) {
                        var userField = document.querySelector('input[name*="username"], input[name*="j_username"], input[id*="username"], input[type="text"], input[type="number"], input[type="tel"]');
                        if (!userField) return JSON.stringify({ state: 'waiting', dorm: '' });
                        userField.value = $tcJson;
                        userField.dispatchEvent(new Event('input', { bubbles: true }));
                        userField.dispatchEvent(new Event('change', { bubbles: true }));
                        passField.value = $pwdJson;
                        passField.dispatchEvent(new Event('input', { bubbles: true }));
                        passField.dispatchEvent(new Event('change', { bubbles: true }));
                        var submitBtn = document.querySelector('button[type="submit"], input[type="submit"]');
                        if (submitBtn) {
                          submitBtn.click();
                          return JSON.stringify({ state: 'submitted', dorm: '' });
                        }
                      }
                      return JSON.stringify({ state: passField ? 'need_creds' : 'waiting', dorm: '' });
                    })();
                """.trimIndent()

                view.evaluateJavascript(js) { raw ->
                    if (finished || raw.isNullOrBlank() || raw == "null") return@evaluateJavascript
                    try {
                        val unquoted = JSONTokener(raw).nextValue() as? String ?: return@evaluateJavascript
                        val obj = JSONObject(unquoted)
                        val state = obj.optString("state")
                        val dorm = obj.optString("dorm").trim().takeIf { it.isNotEmpty() }

                        when (state) {
                            "history_ok" -> {
                                if (dorm != null) {
                                    activity.getSharedPreferences(GsbPortalActivity.META_PREFS, Context.MODE_PRIVATE)
                                        .edit()
                                        .putString(GsbPortalActivity.KEY_PORTAL_DORM, dorm)
                                        .apply()
                                }
                                finish(
                                    status = if (autoFilledOnce) "connected" else "already_connected",
                                    connected = true,
                                    message = "GSB Wi-Fi bağlantısı sağlandı.",
                                    dormName = dorm,
                                )
                            }
                            "clicked_history" -> {
                                historyClicked = true
                                pollCount = 0
                                handler.postDelayed({ inspectPage(view) }, 650L)
                            }
                            "wait_history" -> {
                                pollCount += 1
                                if (pollCount >= 6) {
                                    val saved = activity.getSharedPreferences(GsbPortalActivity.META_PREFS, Context.MODE_PRIVATE)
                                        .getString(GsbPortalActivity.KEY_PORTAL_DORM, null)
                                    finish(
                                        status = if (autoFilledOnce) "connected" else "already_connected",
                                        connected = true,
                                        message = "GSB Wi-Fi bağlantısı sağlandı.",
                                        dormName = saved,
                                    )
                                } else {
                                    handler.postDelayed({ inspectPage(view) }, 650L)
                                }
                            }
                            "kicked_other_session" -> {
                                sessionKickCount += 1
                                autoFilledOnce = false
                                handler.postDelayed({ inspectPage(view) }, 800L)
                            }
                            "submitted" -> {
                                autoFilledOnce = true
                                handler.postDelayed({ inspectPage(view) }, 1400L)
                            }
                            "captcha" -> finish(
                                status = "captcha",
                                connected = false,
                                message = "GSB Wi-Fi doğrulama kodu (CAPTCHA) istedi; bir süre sonra tekrar deneyin.",
                            )
                            "auth_error" -> finish(
                                status = "auth_error",
                                connected = false,
                                message = "T.C. Kimlik No veya GSB Wi-Fi şifresi hatalı görünüyor.",
                            )
                            "need_creds" -> if (creds == null) {
                                finish(
                                    status = "need_creds",
                                    connected = false,
                                    message = "İlk bağlantı için T.C. Kimlik No ve GSB Wi-Fi şifrenizi girin.",
                                )
                            }
                            "waiting" -> {
                                pollCount += 1
                                if (pollCount < 10) {
                                    handler.postDelayed({ inspectPage(view) }, 800L)
                                }
                            }
                        }
                    } catch (_: Exception) {
                    }
                }
            }

            wv.webViewClient = object : WebViewClient() {
                override fun onReceivedSslError(view: WebView?, errHandler: SslErrorHandler?, error: SslError?) {
                    errHandler?.cancel()
                    finish(
                        status = "ssl_error",
                        connected = false,
                        message = "Güvenli bağlantı doğrulanamadı. GSB Wi-Fi ağına bağlı olduğunuzdan emin olun.",
                    )
                }

                override fun onReceivedError(view: WebView?, request: WebResourceRequest?, error: WebResourceError?) {
                    if (request?.isForMainFrame == true) {
                        finish(
                            status = "offline",
                            connected = false,
                            message = "GSB Wi-Fi portalına ulaşılamadı. Mobil veriyi kapatıp tekrar deneyin.",
                        )
                    }
                }

                override fun onPageFinished(view: WebView?, url: String?) {
                    if (url != null && url.startsWith("https://wifi.gsb.gov.tr")) {
                        inspectPage(view)
                    }
                }
            }

            wv.loadUrl(PORTAL_URL)
        }
    }

    private fun cleanup(activity: Activity) {
        try {
            activeHandler?.removeCallbacksAndMessages(null)
        } catch (_: Exception) {
        }
        activeHandler = null
        try {
            val wv = activeWebView
            activeWebView = null
            if (wv != null) {
                (wv.parent as? ViewGroup)?.removeView(wv)
                wv.stopLoading()
                wv.destroy()
            }
        } catch (_: Exception) {
        }
        try {
            val cm = activity.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            cm.bindProcessToNetwork(null)
        } catch (_: Exception) {
        }
    }
}
