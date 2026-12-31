# Xəzər Şəhəri Simulator

Brauzerdə işləyən 3D açıq dünya şəhər simulyatoru.

## Layihə quruluşu
- `index.html` — səhifə və interfeys skeleti
- `css/main.css` — menyu, HUD və mobil görünüş
- `js/game.js` — Three.js səhnəsi, şəhər, oyunçu, kamera və avtomobil
- `js/ui.js` — menyu, pauza və toxunma idarəetməsi

## İdarəetmə
- **WASD / oxlar:** hərəkət
- **Siçanı sürüşdür:** kamera
- **F:** yaxınlıqdakı avtomobilə min / düş
- **ESC:** pauza
- Mobil: ekrandakı istiqamət düymələri

Three.js CDN-dən yüklənir; ilk açılış üçün internet bağlantısı tələb olunur.

## Hazırkı mərhələ
Bu, kodun modullara ayrılmış ilkin işlək bazasıdır. Mövcud köhnə HTML prototipindəki missiyalar, NPC davranışları, trafik, iqtisadiyyat və xəritə detalları növbəti mərhələlərdə ayrıca sistemlərə köçürüləcək. Hələ tam oyun versiyası və ya bütün funksiyaların saxlanıldığı yekun köçürmə deyil.
