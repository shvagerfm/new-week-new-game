# Deck the Tree: інтро на початку рівня (фронт → вид зверху)

## Як виглядатиме інтро

1. **Фронт (≈1,5 с).** Звичайна сцена з горизонтом: нічне небо з місяцем, ряди ялин удалині, сніг. Попереду, ближче до нас, стоїть ельф обличчям до гравця й махає рукою. За ним, далі на галявині, стоїть порожня ялинка у відрі, без жодної прикраси.
2. **Поворот камери (≈1,2 с).** Камера піднімається й нахиляється вниз. Небо з місяцем їде вгору й зникає, ряди ялин стискаються до смужки й ховаються. Земля «розкладається» і стає видом згори. Ельф обертається спиною до нас, а ялинка з профілю перетворюється на кола ярусів згори. Між двома ракурсами є проміжний кадр під кутом ≈45°, щоб перехід не був просто зміною картинки.
3. **Вид зверху (гра).** Фон згори: сніжна галявина, верхівки ялин по краях. Ельф згори стоїть унизу, у центрі ярус, який крутиться. Звідси починається рівень.

Щоб перехід був об'ємний, а не просто зміна картинки, фони розбиті на **шари**: кожен рухається зі своєю швидкістю (паралакс). Ельфа спереду треба **частинами**, щоб рука махала по-справжньому.

## Як генерувати

- Той самий чат, де робились ельф і фони. Якщо чат новий, спершу встав **блок стилю** з `art-prompts-chatgpt.md` (розділ 0).
- Біля кожного промпту написано, що прикріпити як зразок (`elf.png`, `elf_top.png`, `bg_forest.png`, `tier_forest.png`). Тоді персонаж і кольори збігатимуться.
- Якщо маєш референс-відео, прикріпи 1–2 кадри з нього до промптів фону зверху (розділ 3) і допиши «match the camera angle and layout of the attached reference».
- **Жодного тексту**, усе з прозорим фоном, крім фонів. Готові файли клади в `art/intro/` гри (папку я створю), назви з таблиці.

## Список файлів

| Файл | Що це | Розмір |
| --- | --- | --- |
| **Фронт: фон шарами** | | |
| `front_sky.png` | Небо, зорі, місяць | 1080×1920 |
| `front_forest.png` | Ряди ялин на горизонті, небо прозоре | 1080×1080 |
| `front_ground.png` | Сніжна галявина спереду, верх прозорий | 1080×960 |
| **Фронт: персонажі** | | |
| `elf_front_body.png` | Ельф обличчям до нас, без правої руки | 1024×1024 |
| `elf_front_arm.png` | Права рука, що махає, окремо | 512×512 |
| `elf_front_blink.png` | (за бажанням) Голова з закритими очима | 512×512 |
| `tree_front_empty.png` | Порожня ялинка у відрі, профіль | 768×1152 |
| **Проміжний ракурс 45°** | | |
| `mid_ground.png` | Галявина під кутом 45° | 1080×1920 |
| `tree_mid_empty.png` | Ялинка під кутом 45° | 768×768 |
| `elf_mid.png` | Ельф напівобертом, 45° | 1024×1024 |
| **Вид зверху** | | |
| `bg_top_forest.png` | Фон гри згори, світ 1 | 1080×1920 |
| `top_trees_edge.png` | Верхівки ялин по краях, окремий шар | 1080×1920 |
| `tree_top_empty.png` | Уся порожня ялинка строго згори | 1024×1024 |
| `bg_top_<світ>.png` | (потім) Фони згори для світів 2–5 | 1080×1920 |

Ельф згори (`elf_top_*`) і яруси згори (`tier_*.png`) у нас уже є, їх не треба малювати заново.

---

## 1. Фронт: фон шарами

Прикріпи `bg_forest.png`, щоб кольори неба й снігу збіглися з грою.

### 1.1 `front_sky.png`
```
Background layer, vertical 9:16 (1080x1920), same palette as the attached background. Only the night sky: deep night-blue at the top fading to a softer blue near the bottom, scattered soft stars of different sizes, a few faint thin clouds, and a big pale glowing moon in the upper right with a soft halo. No trees, no ground, no horizon objects: just sky filling the whole image. Calm and uncluttered. No text.
```

### 1.2 `front_forest.png`
```
Background layer, square 1:1 (1080x1080), transparent background above the trees. Two or three rows of snowy fir trees on the horizon of a winter forest at night, seen from the front at eye level: the back row small, dark and bluish, the front row a little bigger with snow on the branches. The tree line covers only the bottom 45% of the image and runs across the full width, edge to edge, so it can sit on a horizon. Its bottom edge fades into soft white snow mist. Everything above the treetops is fully transparent. Low contrast, slightly soft, so characters in front stand out. No text.
```

### 1.3 `front_ground.png`
```
Background layer, wide (1080x960), transparent at the top. A snowy forest clearing seen from the front at eye level: smooth soft snow in gentle drifts, light blue shadows, a few tiny sparkles, a soft hilly horizon line at the very top of the snow area. The snow fills the bottom 85% of the image. Everything above the snow line is fully transparent. Keep the middle area calm and empty: two characters will stand on it. A couple of small snowy bushes only at the far left and right edges. No text.
```

## 2. Фронт: персонажі

### 2.1 `elf_front_body.png`: ельф, що вітається (без правої руки)
Прикріпи `elf.png`.
```
Using the attached elf as the exact character reference (same face, hat, ears, outfit, colors, style), draw him standing in full height, FRONT VIEW, facing the viewer, happy and welcoming: big open smile, eyes looking at the viewer, cheeks a bit rosy, the tall floppy hat tilted slightly to one side. His left arm (on the right side of the image) rests on his hip. His RIGHT arm (on the left side of the image) is NOT drawn at all: the sleeve ends cleanly at the shoulder, as if the arm is a separate cut-out piece. Feet slightly apart, standing on the ground line at the very bottom.

For a cut-out animation rig: clean, closed outline around the shoulder opening. Centered, square 1:1, transparent background, figure fills about 85% of the height. No ground shadow. No text.
```

### 2.2 `elf_front_arm.png`: рука, що махає
Прикріпи щойно отриманий `elf_front_body.png`.
```
For the same elf, same scale and style: ONLY his right arm, as a separate cut-out piece. Green sleeve with the same cuff, a hand with the palm open towards the viewer, fingers spread in a friendly wave. The arm is straight and points UP, the shoulder end at the bottom of the image, rounded so it can rotate under the body piece, the hand at the top. Centered, square 1:1, transparent background, the arm fills about 80% of the height. No text.
```
Анімую сам: рука гойдається біля плеча туди-сюди, ельф трохи підстрибує й нахиляє голову.

### 2.3 `elf_front_blink.png` (за бажанням)
```
For the same front-view elf: only his head (with hat and ears), same scale, position and angle as on the full body, but with the eyes closed in two happy curved lines. Transparent background, square 1:1. No text.
```
Це для моргання: ставлю поверх голови на кілька кадрів.

### 2.4 `tree_front_empty.png`: порожня ялинка
```
Sprite, vertical 2:3 (768x1152): a tall cartoon Christmas fir tree, FRONT VIEW at eye level, completely UNDECORATED: no ornaments, no lights, no garland, no star on top. Just green needles with soft snow on the branch tips. The tree is clearly built from separate tiers (3 to 5 skirts, each a little narrower than the one below, with a visible gap of shadow between them), so its tiers can be read from far away. It stands in a red wooden bucket with a white snowflake pattern (the same bucket as our tree), a short brown trunk visible between the bucket and the lowest tier. The very top is a small pointed tip, ready for a star later.

Centered, transparent background, fills about 90% of the height. No ground shadow. No text.
```

## 3. Вид зверху

Прикріпи `elf_top.png` і `tier_forest.png`, щоб ракурс і хвоя збіглися з грою.

### 3.1 `bg_top_forest.png`: фон гри згори
```
Background, vertical 9:16 (1080x1920): the same snowy forest clearing at night, but now seen from HIGH ABOVE, the camera looking almost straight down (about 75 degrees), matching the angle of the attached top-down elf. No sky, no horizon. The whole image is ground: soft snow with gentle wind ripples and drifts, cool blue moonlight from the upper right, a few faint footprints leading from the bottom center towards the middle. A wide round open clearing fills the center and the lower half: completely calm and empty, because a spinning tree tier sits in the middle and the elf stands at the bottom. Near the four edges and corners: the snowy TOPS of fir trees seen from above (star-shaped green crowns with snow, darker and slightly blurred as if closer to the camera), a few small rocks and bushes poking out of the snow. Low contrast in the center, slightly darker vignette at the edges. No characters, no text.
```

### 3.2 `top_trees_edge.png`: верхівки ялин окремим шаром
```
The same top-down view and style as the background: ONLY the ring of fir tree tops along the four edges and corners of a vertical 9:16 frame (1080x1920), seen from above: star-shaped snowy crowns of different sizes, the biggest in the corners. The whole center (about 70% of the width and 75% of the height) is fully transparent. Transparent background. No text.
```
Цей шар під час переходу наїжджає з країв швидше за землю, і від цього з'являється глибина.

### 3.3 `tree_top_empty.png`: уся ялинка строго згори
```
Sprite, square 1:1: the same undecorated Christmas tree, now seen from DIRECTLY ABOVE. We see its tiers as concentric rings of fir needles: the widest bottom tier as the outer ring, each higher tier a smaller ring on top of it casting a soft shadow on the one below, and the small pointed tip in the exact center. Snow on the needle tips. No ornaments, no lights, no star. Same needle style and colors as the attached top-down tier. Centered, transparent background, the outer ring fills about 95% of the width. No text.
```
Вона потрібна для моменту, коли камера вже згори, а гра ще не почалась. Потім я наближаю камеру до нижнього ярусу, і він стає першим ярусом гри.

## 4. Проміжний ракурс (45°)

Ці три картинки роблять перехід плавним: на півдорозі фронт тане, а 45° проступає. Генеруй **після** фронту й виду зверху і прикріплюй обидва варіанти як зразки.

### 4.1 `mid_ground.png`
```
Background, vertical 9:16 (1080x1920): the same snowy forest clearing at night, the camera now halfway between eye level and top-down: about 45 degrees down. The horizon with the dark fir tree line is near the very top of the image, with only a thin strip of night sky above it; the rest is snowy ground receding into the distance, wide and calm in the center. Same palette and moonlight as the attached front and top-down backgrounds. No characters, no text.
```

### 4.2 `tree_mid_empty.png`
```
Sprite, square 1:1: the same undecorated tree in its red bucket, seen from about 45 degrees above: the tiers look like stacked round skirts, we see their tops as ovals and a bit of their sides. Same style. Centered, transparent background. No ornaments, no text.
```

### 4.3 `elf_mid.png`
Прикріпи `elf_front_body.png` і `elf_top.png`.
```
The same elf, halfway through turning around: seen from about 45 degrees above, three-quarter BACK view, his body turned away from us towards the top-left, head turned so we see one ear, a cheek and the side of his smile, one arm still raised in a little wave. Same outfit and style as the two attached images. Centered, square 1:1, transparent background. No text.
```

## 5. Фони згори для інших світів (потім)

Той самий промпт, що 3.1, тільки заміни середнє речення на опис світу:

- `bg_top_gingerbread.png`: «…around the edges: gingerbread house roofs with icing and gumdrops seen from above, candy-cane lamp posts…»
- `bg_top_ice.png`: «…the clearing is a frozen lake: smooth blue ice with white cracks and snow along its shore; around the edges: snowy fir tops and icy rocks…»
- `bg_top_workshop.png`: «…a wooden workshop floor seen from above: warm planks, scattered wrapped gifts, ribbons and toy parts near the edges…»
- `bg_top_square.png`: «…a cobblestone town square covered with snow, seen from above: festive lamp posts and market stall roofs with string lights around the edges…»

---

## Що зроблю в коді, коли арт буде готовий

- Сцена-інтро перед першим кидком: шари фону з паралаксом, ельф махає (рука на шарнірі, підскок, моргання), порожня ялинка.
- Камера «піднімається»: фронтові шари з'їжджають і стискаються, на півдорозі проступає ракурс 45°, потім вид зверху. Верхівки ялин наїжджають з країв, ельф перетворюється на ельфа згори, ялинка згори наближається до першого ярусу.
- Інтро ≈3 с, тап пропускає. На повторах рівня показується коротка версія або взагалі не показується.
- Ігровий фон міняється на фон згори (`bg_top_<світ>`), поки немає файлу для світу, лишається поточний.
