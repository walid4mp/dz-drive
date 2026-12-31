# تنظيم المشروع

| الطلب | المكان الحالي |
|---|---|
| scripts | `scripts/` |
| multiplayer | `scripts/net.gd`, `scripts/voice.gd` |
| phone | `scripts/phone.gd` (الاتصال والصوت والحفظ)، `scripts/phone_ui.gd` (الواجهة)، الخادم `tools/relay/phone.js` |
| npcs | `scripts/crowd.gd`, `scripts/traffic.gd`, `scripts/police.gd`, `scripts/dialect.gd` |
| vehicles / motorcycles | `veh/`, `scripts/car_vis.gd`, `scripts/car_open.gd` (الأبواب) |
| characters / clothing / animations | `human/`, `scripts/human.gd` |
| maps / roads / buildings / cities | `oran/`, `alger/`, `constantine/`, `annaba/`, `guelma/`, `dz/`, `scripts/geo.gd`, `scripts/decks.gd` (الجسور), `scripts/world.gd`, `scripts/landmarks.gd` |
| ui | `scripts/main.gd`, `scripts/hud.gd`, `scripts/ui.gd`, `scripts/map_view.gd` |
| النقل المهني | `scripts/heavy.gd`, `rig.gd`, `trailer.gd`, `jobs.gd`, `bus_line.gd`, `depots.gd`, `yard.gd`, `work.gd`, `company.gd`, `road_life.gd`, `claims.gd`, `rig_net.gd`, `timetable.gd` (مواعيد الحافلات), `fleet_trucks.gd` (شاحنات الشركة على الطرق), `rental.gd` (الكراء) |
| الخريطة والانتقال | `scripts/map_screen.gd`, `places.gd`, `teleport.gd`, `prev/` (صور الأماكن من اللعبة) |
| مكتبة كون | `scripts/books.gd`, `books/`، المحل في `scripts/shops.gd`، التوليد `tools/books.py` |
| الطريق السريع | `scripts/motorway.gd` (المسار والمناطق)، `mw_life.gd` (الأشغال ونقاط الشرطة)، `zigzag.gd` (المرور القريب)، `shaders/mway.gdshader` |
| السماء والنبات والدخان | `shaders/sky2.gdshader`, `leaf.gdshader`, `smoke.gdshader`, `flare.gdshader`, `wear.gdshaderinc`؛ الصور من `tools/clouds.py`, `nature_tex.py`, `plates.py` |
| ازدحام الشوارع | `scripts/pulse.gd` |
| missions | `scripts/play.gd` |
| audio / shaders / resources | `snd/`, `shaders/`, `data/`, `fonts/`, `tex/` |
| tests / docs | `tests.tscn`, `scripts/tests.gd`, `docs/` |

لم تُنقل الملفات إلى أسماء المجلدات المقترحة لأن المسارات مستعملة في كل السكربتات؛ النقل عمل منفصل.
