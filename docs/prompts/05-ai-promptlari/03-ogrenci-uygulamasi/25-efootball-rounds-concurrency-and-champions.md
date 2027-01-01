# Prompt 25 — eFootball Tur Takvimi, Atomik Eşzamanlılık & Kalıcı Şampiyonlar (`0022`)

## Bağlam
eFootball Mobile turnuvası canlıya hazır hale getirildi: tur tarihleri (`D+1` ve `00:00` sonrası `Bugün`), Admin kontrollü tur başlatma, sahte oda kodu itirazı (SS zorunlu), Supabase satır kilidi (`version` + atomik RPC) ve kalıcı önceki turnuva şampiyonları eklendi.

## Prompt
```text
eFootball Turnuvası modülünü ve Admin yönetimini aşağıdaki kurallarla güncelle:

1. **Katılım, İptal & Başlatma:**
   - Öğrenci Güven Skoru > 50 şartıyla katılır; eşleşmeler başlamadan `Başvurumu İptal Et` yapabilir.
   - Kontenjan dolmazsa Admin `Mevcut Katılımcılarla Başlat` diyebilir; kayıt açıkken sahte `gamerTag` sahiplerini çıkarıp güven skoru cezası verebilir.

2. **Tur Zamanlaması & Bildirimler:**
   - 1. Tur her zaman başlangıç gününün ertesi gününe (`D + 1`) atanır ve tüm katılımcılara bildirim gider.
   - Sonraki turlar (2., 3., …), önceki turdaki tüm maç ve itirazlar sonuçlanana kadar kilitli kalır; tamamlanınca Admin panelinde `<Tur> Turunu Başlat` aktif olur (00:00 sonrası aynı gün `Bugün` veya `Yarın` seçilir) ve o turun oyuncularına push bildirim gider.

3. **Sahte Oda Kodu İtirazı, Zorunlu SS & Eşzamanlılık (`0022`):**
   - Misafir oyuncu oda kodu girildikten sonra `Oda Geçersiz / Bulunamadı İtirazı` açabilir (SS yüklemek zorunludur).
   - `InteractiveViewer` eleme ağacında `boundaryMargin: EdgeInsets.zero` ve `minScale: fitScale` ile sağ/sol kenar zıplamasını düzelt.
   - `supabase/migrations/0022_efootball_concurrency_and_rounds.sql` ile `efootball_tournaments.version` ve `FOR UPDATE` satır kilidini kullanan `save_efootball_tournament_atomic` RPC'sini oluştur; `EfootballNotifier` çakışma anında güncel veriyi çekip işlemi tekrar uygulasın.

4. **Kalıcı Şampiyonlar & Admin Temizliği:**
   - `AdminContentTab` içindeki eski `Yarışma Odası & Kazananlar` kartını ve `YAKINDA` kartlarındaki `ÜCRETLİ` etiketini kaldır.
   - Final maçı bittiğinde 1. olan şampiyonu (`@gamerTag`, ad, turnuva adı, tarih) `EfChampionRecord` olarak `pastChampions` listesine kaydet (turnuva sıfırlansa bile korunsun); öğrenci `GENEL` sekmesinde `Daha Önceki Turnuva Kazananları` kartını ve Admin panelinde 5. sekme olarak `Kazananlar` sekmesini göster.
```

## Kabul Kriterleri
- Önceki tur bitmeden sonraki tur başlatılamaz.
- Eşzamanlı yazmalar `save_efootball_tournament_atomic` üzerinden versiyon çakışması olmadan işlenir.
- Tüm eFootball birim ve widget testleri dahil `69/69` test geçer.
