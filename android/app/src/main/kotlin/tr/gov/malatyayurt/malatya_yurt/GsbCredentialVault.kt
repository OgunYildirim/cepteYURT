package tr.gov.malatyayurt.malatya_yurt

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import org.json.JSONObject
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * GSB Wi-Fi T.C. Kimlik No ve şifresini yalnızca cihaz içinde,
 * Android KeyStore (`AES/GCM/NoPadding`) ile şifreli olarak saklar.
 * Bu veriler uygulama sunucusuna (Supabase vb.) asla gönderilmez.
 */
object GsbCredentialVault {
    private const val PREF_NAME = "cepteyurt_gsb_vault"
    private const val KEY_ALIAS = "cepteyurt_gsb_vault_key"
    private const val KEY_CIPHER = "cipher"
    private const val KEY_IV = "iv"
    private const val TRANSFORMATION = "AES/GCM/NoPadding"

    private fun getOrCreateKey(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = ks.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }

    fun hasCreds(context: Context): Boolean {
        val prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
        return !prefs.getString(KEY_CIPHER, null).isNullOrEmpty() &&
            !prefs.getString(KEY_IV, null).isNullOrEmpty()
    }

    fun save(context: Context, tc: String, password: String): Boolean {
        return try {
            val payload = JSONObject().put("tc", tc).put("pwd", password).toString()
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
            val encrypted = cipher.doFinal(payload.toByteArray(Charsets.UTF_8))
            context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE).edit()
                .putString(KEY_CIPHER, Base64.encodeToString(encrypted, Base64.NO_WRAP))
                .putString(KEY_IV, Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
                .apply()
            true
        } catch (_: Exception) {
            false
        }
    }

    fun load(context: Context): Pair<String, String>? {
        return try {
            val prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            val cipherB64 = prefs.getString(KEY_CIPHER, null) ?: return null
            val ivB64 = prefs.getString(KEY_IV, null) ?: return null
            val cipherBytes = Base64.decode(cipherB64, Base64.NO_WRAP)
            val ivBytes = Base64.decode(ivB64, Base64.NO_WRAP)
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(128, ivBytes))
            val raw = String(cipher.doFinal(cipherBytes), Charsets.UTF_8)
            val obj = JSONObject(raw)
            val tc = obj.optString("tc", "")
            val pwd = obj.optString("pwd", "")
            if (tc.isEmpty() || pwd.isEmpty()) null else Pair(tc, pwd)
        } catch (_: Exception) {
            null
        }
    }

    fun clear(context: Context) {
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE).edit().clear().apply()
    }
}
