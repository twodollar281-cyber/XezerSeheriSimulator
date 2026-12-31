# Xəzər Şəhəri Simulator

3D açıq dünya şəhər simulyatoru. Layihə modullara ayrılıb və GitHub Pages üzərindən statik hostinq üçün hazırlanır.

## Fayl quruluşu
- `index.html` — oyun menyusu, HUD və idarəetmə elementləri
- `css/main.css` — vizual dizayn və mobil uyğunlaşma
- `js/game.js` — oyun dövrü, kamera, idarəetmə, tapşırıqlar, hava, iqtisadiyyat və HUD
- `js/world.js` — şəhər yolları, binalar, kənd, xidmət nöqtələri və ağaclar
- `js/actors.js` — oyunçu, insan NPC-lər, park edilmiş avtomobillər və trafik

## Hazırda köçürülmüş sistemlər
- 3D şəhər səhnəsi, yollar, binalar, kənd və sahil
- Oyunçu modeli, NPC-lərin hərəkəti və dialoqları
- Park edilmiş avtomobillər və hərəkətli trafik
- Avtomobilə minib-düşmə, sürətlənmə, yanacaq və toqquşma nəticəsində zədə
- Kuryer, taksi və mexanik tapşırıqları, mərhələli mükafat sistemi
- Market, restoran, xəstəxana, yanacaqdoldurma və avtoservis
- Gizli kolleksiya daşları və pul mükafatı
- Gecə-gündüz dövrü, yağış və duman
- Minimap, enerji göstəricisi, balans və avtomobil məlumatları
- Klaviatura, siçan kamerası və mobil toxunma düymələri

## İdarəetmə
WASD — hərəkət; Shift — qaçış; siçanı sürüşdür — kamera; F — avtomobilə min/düş; E — əlaqə/xidmət; P və ya Esc — pauza.

## İşə salma
GitHub Pages aktiv olduqda `index.html` açılır. Three.js CDN-dən yükləndiyi üçün internet bağlantısı lazımdır.

Qeyd: Bu mərhələ əvvəlki HTML prototipindəki əsas oyun sistemlərini ayrıca fayllara köçürən yeni baza tətbiqidir. Vizual və mexaniki uyğunluq üçün brauzerdə ayrıca sınaq və növbəti düzəlişlər lazımdır.
