# PDD Tasarım Sistemi Promptu — `ComponentsAndShells.md` (Aura Bileşenleri ve UX Kuralları)

## Amaç
Tüm ekranlarda tekrar eden başlık, navigasyon, filtre, kart ve aksiyon butonu bileşenlerini tek standartta toplayarak görsel karmaşayı ve çift buton hatalarını önlemek.

## PDD Promptu
```text
Ortak UI bileşenlerini şu standartlara göre tasarla:

1. **Kabuk Bileşenleri:**
   - `AuraHeader` (`AuraStyle`: `leftSweep`, `rightSwoop`, `centerArch`, `diagonalGlow`): Üstte çift katmanlı dalgalı/auralı başlık alanı (`height: 84`, koyu temada `Colors.black` ile `%22` koyulaştırma + radyal ışıltı küresi); sohbet ekranında geri (`←`) butonu solda, başlık desenli kartın üstünde, aksiyon menüsü (`⋮`) sağda yer alır.
   - `NotchDock`: 4 sekmeli alt navigasyon çubuğu (`Ana Sayfa`, `Hizmetler`, `Meydan`, `Profil`) ve orta hızlı aksiyon düğmesi. Sabitlenen kısayollar, izin sayacı ve notlar widget'ı kullanılmaz.

2. **Filtre ve Aksiyon Kuralları:**
   - **Kapsül Cinsiyet/Kapsam Filtreleri:** `Tüm Yurtlar`, `Erkek Yurtları` / `Kız Yurtları` (cinsiyet ikonlu, sağında sayı etiketi olmadan), `Sadece Yurdum` — Toplu Forum ve Mezat ekranlarında birebir aynı şık tasarımda kullanılır.
   - **Tek Aksiyon Butonu Kuralı:** Boş durum ekranında ve ekranın köşesinde aynı anda iki adet `İlan Ver` veya `Yeni Form` butonu gösterilmez; kullanıcı odaklı tek, tutarlı aksiyon butonu kullanılır.

3. **Kompakt Forum ve Yorum Kartları:**
   - Forum yorum kartları kompakt ve az yer kaplayacak şekilde tasarlanır.
   - Alt yanıtlar varsayılan olarak gizlidir; `Cevapla` butonunun hemen sağındaki `Yanıtları gör (N)` butonuna tıklandığında açılır.
```

## İlgili Referanslar
- `Screens/StudentShell.md`
- `Screens/ForumScreen.md`
- `Screens/MezatScreen.md`
- `Screens/ChatScreen.md`
