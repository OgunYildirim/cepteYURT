# Modules / Student / authz.md

## Yetkilendirme & Güvenlik Promptu
```text
Öğrenci modülü için erişim ve yetkilendirme kurallarını uygula:
1. **Rol İzolasyonu:** `AuthGate` yalnızca `UserRole.student` ve `is_blocked == false` profillerini `StudentShell`'e yönlendirir; Admin hesapları `StudentShell`'i göremez.
2. **Kayıt & Yurt Kilidi:** İlk kayıtta GSB Wi-Fi + Malatya GPS zorunludur; yurt seçildikten sonra öğrenci profilinden yurdunu doğrudan değiştiremez (yalnızca `Talep Et` ile Admin onayına gönderir).
3. **Okuyucu Modu (`trust_score <= 50`):** Güven skoru 50 ve altına düşen öğrenci tüm modülleri okuyabilir ancak `guardTrustAction` ile hiçbir yeni içerik/yorum/mesaj/başvuru gönderemez.
4. **Kişisel Veri & Hesap Silme:** Öğrenci yalnızca kendi profilini düzenleyebilir, `deleteAccount()` (`delete_my_account` RPC) ile kendi hesabını kalıcı olarak silebilir.
```
