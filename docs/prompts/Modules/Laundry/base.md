# Modules / Laundry / base.md

## Modül Amacı
Her yurttaki çamaşır ve kurutma makinelerinin (yurt kapasitesine göre 1–17+ makine) canlı doluluk, kalan süre ve arıza durumunun anlık takibi.

## PDD Temel Promptu
```text
`LaundryScreen` modülünü şu şekilde oluştur:
1. **Canlı Makine Listesi:** Seçili/kayıtlı yurttaki tüm makineleri (`Boş`, `Çalışıyor • X dk kaldı`, `Arızalı`) durum rozetleriyle listele; Supabase Realtime ile anlık güncelle.
2. **Atomik Başlatma:** Öğrenci boş bir makineyi başlattığında sunucu tarafında atomik kilit (`start_laundry_machine`) çalışır; aynı makineye 200 eşzamanlı istek gelse bile yalnızca 1 öğrenci başarılı olur.
3. **Süre Bitimi & Admin Kontrolü:** Makine süresi dolduğunda öğrenciye hatırlatma bildirimi gidebilir; Admin panelinden yurt bazlı makine adedi ve arıza durumu yönetilebilir.
```

## Kapsam Dışı
- Öğrenci başka yurtların çamaşır veya kurutma makinelerini listeleyemez ve başlatamaz.
- Çamaşırhane kullanımı için ücretli ödeme/jeton satın alma sistemi bulunmaz.
- Makineyi başlatan öğrencinin kimliği herkese açık makine kartında gösterilmez.
