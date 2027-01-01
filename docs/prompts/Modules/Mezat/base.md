# Modules / Mezat / base.md

## Modül Amacı
Öğrenciler arası satılık & kiralık eşya pazarı (`MezatScreen`, `MezatFormScreen`); 3 seviyeli yurt kapsamı, ortak `Filtre` penceresi ve uygulama içi sohbet.

## PDD Temel Promptu
```text
`MezatScreen` ve `MezatFormScreen` modülünü şu şekilde oluştur:
1. **Arama & Forum Tarzı Filtreleme:** Üstte arama çubuğu + aktif filtre sayısı rozetli `Filtre` butonu ve altında tek satırlık özet (`Tüm Yurtlar • Tümü`). `Mezat Filtresi` penceresinde `Yurt Kapsamı`, `İlan Türü` (`Tümü / Satılık / Kiralık`) ve `Kategori` seçilir.
2. **İlan Oluşturma (`MezatFormScreen`):** İlan türü & kategori, "Kimler Görebilsin?" (`Tümü`, `Kız/Erkek Yurtları`, `Yurdum`), ürün bilgileri, fiyat/kira periyodu + hızlı fiyat çipleri, en fazla 3 fotoğraf ve `TrustScoreWarningBanner`.
3. **Tek Aksiyon Butonu:** Boş durumda ikinci ilan ver butonu gösterilmez; yalnızca sağ altta `CompactActionFab` (`İlan Ver`) yer alır.
4. **Gerçekçi Veri (`seed_realistic_mezat.sql`):** Canlı veritabanında troll kayıtlar temizlenerek gerçekçi yurt eşyası ilanları yüklenir.
```

## Kapsam Dışı
- Uygulama içi online ödeme, kredi kartı, sanal POS veya emanet (escrow) tahsilat sistemi bulunmaz; öğrenciler yalnızca sohbet üzerinden anlaşır.
- İlanlarda açık telefon numarası paylaşımı zorunlu tutulmaz.
- Aynı ekranda hem boş durum hem de yüzen buton şeklinde çift `İlan Ver` butonu yer almaz.
- Gerçek dışı/troll test verileri canlı veritabanında tutulmaz.
