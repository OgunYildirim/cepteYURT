# Modules / Meals / base.md

## Modül Amacı
10 yurdun günlük kahvaltı ve akşam yemeği menüleri, düzenlenebilir yıldız puanlama, nerede yedin anketi, saat pencereli günlük yorumlar ve zamanlanmış push bildirimleri.

## PDD Temel Promptu
```text
`MealsScreen` modülünü aşağıdaki özelliklerle oluştur:
1. **Takvim & Tema Uyumu:** Ayın günlerini yatay kaydırmalı kartlarla göster; seçili olmayan kartlar koyu modda `surfaceContainerHigh`, açık modda `surface` ve seçili kart aktif tema rengi (`scheme.primary`) ile yüksek kontrastlı olsun.
2. **Öğün & Puanlama:** Kahvaltı / Akşam Yemeği geçişi, yemek listesi, sonradan değiştirilebilir 1–5 yıldız puanlama ve "Yemekhaneden Yedim / Dışarıdan Yedim" yüzdelik anketi.
3. **Saat Pencereli Yorumlar:** `activeMealCommentKind`: `06:00–16:00` arası yalnızca kahvaltı yorumları, `16:00–23:00` arası yalnızca akşam yemeği yorumları açık; `23:00–06:00` arası kapalıdır.
4. **Push Bildirim Cron (`0012`):** Sabah (`07:15`) kahvaltı ve öğleden sonra (`15:50`) akşam yemeği menüsü için kullanıcılara günde en fazla 1'er kez tekil bildirim gönderilir.
```

## Kapsam Dışı
- Yemekhaneden online yemek siparişi, paket servis veya ödeme/cüzdan altyapısı bulunmaz.
- Öğrenci ekranında ayrı bir "Talep – İstek" sekmesi yer almaz.
- Yemekhane yorumları sabit saat pencereleri dışında veya `trust_score <= 50` iken yazma modunda açılmaz.
