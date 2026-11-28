# Deck the Tree: промпти для меню та UI

Друга порція арту: головне меню, кнопки, панелі, мапа рівнів, бустери, HUD, екрани перемоги й поразки. Формат той самий, що й минулого разу: генеруєш, кладеш у `games/2026-w49-deck-the-tree/art/ui/` під назвою з таблиці, а я підключаю в код (цього разу знадобиться трохи коду, бо кнопки й панелі зараз намальовані стилями Godot).

## Як користуватись

1. Найкраще продовжити **той самий чат**, де робились ельф і яруси: стиль уже «прогрітий». Якщо чат новий, спершу встав блок стилю з `art-prompts-chatgpt.md`, а одразу за ним **UI-доповнення** (нижче).
2. **Жодного тексту на картинках.** Усі написи гра малює сама шрифтом, українською та англійською. ChatGPT плутає кирилицю, тому кнопки, банери й таблички мають бути порожніми. Єдиний виняток: логотип англійською (п. 1.2), і то за бажанням.
3. Кнопки й панелі робимо «розтяжними» (9-slice): рівний центр, усі прикраси лише по краях і кутах. Тоді одна картинка підходить для кнопки будь-якої ширини.
4. Набори іконок (аркуші) генеруй однією картинкою: так вони виходять однаковими за стилем. Розрізати їх на окремі файли я можу сам, тільки попроси ChatGPT рівну сітку з проміжками.
5. Прозорий фон скрізь, крім фону меню. Якщо прозорості немає, прибери фон, як минулого разу.

## Список файлів

| Файл | Що це | Розмір | Де в грі |
| --- | --- | --- | --- |
| **Меню** | | | |
| `bg_menu.png` | Фон головного меню | 1080×1920 | Головний екран |
| `logo_plate.png` | Декоративна табличка під назву (без тексту) | 1024×512 | Назва гри зверху меню |
| `logo_en.png` | Логотип «Deck the Tree» (за бажанням) | 1024×512 | Меню англійською, іконка магазину |
| `menu_tree.png` | Велика прикрашена ялинка для меню | 768×1152 | Центр меню |
| **Кнопки (9-slice)** | | | |
| `btn_red.png` | Основна кнопка | 384×160 | «Грати», «Далі», «Продовжити» |
| `btn_green.png` | Другорядна кнопка | 384×160 | «Рівні», «Ще раз», «Меню» |
| `btn_gold.png` | Кнопка реклами/бонусу | 384×160 | «Продовжити ▶», «×2 ▶» |
| `btn_disabled.png` | Неактивна кнопка | 384×160 | Будь-яка вимкнена кнопка |
| `btn_round.png` | Кругла кнопка під іконку | 192×192 | Пауза, звук, назад |
| `icons_ui.png` | Аркуш 12 білих іконок, сітка 4×3 | 1536×1152 | На круглих кнопках і поруч із текстом |
| **Панелі** | | | |
| `panel.png` | Вікно-панель (9-slice) | 768×768 | Перемога, поразка, пауза |
| `ribbon.png` | Стрічка-банер під заголовок (без тексту) | 1024×256 | Заголовки панелей і світів на мапі |
| **Мапа рівнів** | | | |
| `bg_map.png` | Фон мапи рівнів | 1080×1920 | Екран «Рівні» |
| `level_nodes.png` | Аркуш 4 кнопок рівня, сітка 4×1 | 1024×256 | Кнопки рівнів: відкритий, поточний, закритий, бос |
| `stars_small.png` | Аркуш 2 зірочок, сітка 2×1 | 256×128 | Оцінка рівня на мапі |
| **Бустери й HUD** | | | |
| `boosters.png` | Аркуш 5 іконок бустерів, сітка 5×1 | 1280×256 | Нижня панель бустерів |
| `booster_slot.png` | Підкладка під бустер (кругла плитка) | 256×256 | Під кожною іконкою бустера |
| `hud_plate.png` | Табличка зверху (9-slice) | 768×160 | «Рівень 5 · Ярус 1/2» і час |
| `boss_bar.png` | Рамка смуги здоров'я боса + заливка | 1024×256 | Над босом |
| `hud_icons.png` | Аркуш 4 малих іконок, сітка 4×1 | 512×128 | Годинник, цукерка, зірка-ціль, кулька (лічильник) |
| **Перемога / поразка** | | | |
| `stars_big.png` | Аркуш 2 великих зірок, сітка 2×1 | 512×256 | 1–3 зірки на екрані перемоги |
| `win_burst.png` | Сяйво-промені за ялинкою | 1024×1024 | Позаду ялинки на екрані перемоги |
| `fail_ornament.png` | Розбита кулька | 512×512 | Екран поразки |
| `confetti.png` | Аркуш 8 конфеті/сніжинок, сітка 4×2 | 512×256 | Частинки при перемозі |
| **Підказки** | | | |
| `hand.png` | Рука-підказка «торкнись» | 256×256 | Навчання на 1-му рівні |

Разом 24 файли. Аркуші я розріжу сам.

---

## 0. UI-доповнення до блоку стилю

```
Now we are making the menus and UI for the same game, in exactly the same style as the elf, the ornament and the tree tiers. Extra rules for every UI image:

- Absolutely no text, letters, numbers or symbols that look like writing, anywhere. Buttons, banners and plates are blank; the game writes on them.
- UI pieces are seen straight from the front, flat and symmetrical, centered, with a fully transparent background (PNG with alpha), nothing else in the frame.
- Stretchable pieces (buttons, panels, plates): the middle area is one plain smooth color or soft gradient with no pattern, so it can stretch. All decoration (snow, frost, trims, sparkles) stays only along the edges and in the corners.
- Icons: simple bold silhouettes in white with a thin soft shadow, readable at 48 px, no outline color, consistent stroke weight.
- Sprite sheets: every item the same size, evenly spaced in a strict grid with generous transparent gaps between cells, nothing crossing into a neighbouring cell.

Reply "ready".
```

---

## 1. Головне меню

### 1.1 `bg_menu.png`

```
Background, vertical 9:16 (1080x1920): the cozy heart of a Christmas village at night, seen from a little above. A snowy town square with a few small timber houses with glowing warm windows and string lights at the sides and far back, a starry deep-blue sky with a pale moon and soft falling snow. The center of the image (from 20% to 75% of the height) is calm, open and slightly darker, because a big tree and the logo will be placed there. The bottom 25% is smooth, flat, empty snow where buttons will sit. Soft depth blur, low contrast so UI stands out. No characters, no tree in the middle, no text.
```

### 1.2 `logo_plate.png` (без тексту)

```
UI sprite, wide 2:1: a blank festive title plate for the game's name. A rounded, slightly arched wooden sign painted deep red, with a thick gold rim, a fluffy snow cap along the top edge, a sprig of fir and two small ornaments (red and gold) hanging from the left corner, a little holly with berries on the right corner. The face of the sign is completely empty and plain for the title text. Front view, symmetrical overall, centered, transparent background.
```

### 1.2a `logo_en.png` (за бажанням)

```
Game logo, wide 2:1, transparent background: the words "Deck the Tree" in a playful, chunky, rounded festive display font, cream-white letters with a thick red outline and a darker red drop shadow, a soft layer of snow on top of the letters, a small golden star on top of the letter "T" of "Tree". Spell it exactly: D-e-c-k  t-h-e  T-r-e-e. Nothing else in the image.
```

Якщо ChatGPT помилиться в літерах, не мучся: гра напише назву шрифтом на `logo_plate.png`.

### 1.3 `menu_tree.png`

```
Sprite, portrait 2:3: a big, fully decorated Christmas tree seen from the front, the hero of the main menu. Five clear tiers of fir branches, each tier hung with round ornaments in red, gold, blue, silver, purple and pink (the same glossy ornaments as before), a warm string of fairy lights, light snow on the branch tips, and a big shining golden star on top with a soft glow. A short brown trunk in a little wooden tub with a red bow. The elf is NOT in this image. Centered, the whole tree fits with a small margin, transparent background.
```

---

## 2. Кнопки

Важливо: усі кнопки однакової форми, щоб у грі виглядали як один набір. Центр рівний, без тексту.

### 2.1 `btn_red.png`

```
UI sprite, wide 12:5 (e.g. 1200x500): a blank pill-shaped game button, glossy Christmas red, seen from the front. A soft lighter red highlight along the top third, a darker red bottom edge giving a little 3D thickness (like a pressable button), a thin warm gold outline, and a small cap of fluffy snow resting on the top-left corner only. The middle of the button is plain and empty for text. Transparent background.
```

### 2.2 `btn_green.png`

```
Same blank pill button as the red one, identical shape, size, highlight, thickness and snow cap, but evergreen green (#2f7d4a) with a gold outline. Transparent background.
```

### 2.3 `btn_gold.png`

```
Same blank pill button, identical shape, size and snow cap, but shiny warm gold with a slightly brighter glow and two tiny twinkle sparkles on the right edge, a darker amber bottom edge. Transparent background.
```

### 2.4 `btn_disabled.png`

```
Same blank pill button, identical shape and size, but muted cool grey-blue, matte, no sparkles and no snow, slightly flatter. Transparent background.
```

### 2.5 `btn_round.png`

```
UI sprite, square 1:1: a blank round game button in the same style as the pill buttons: glossy Christmas red disc with a gold outline, a darker red bottom edge for thickness, a soft top highlight and a small snow cap on the top-left. The center is empty for an icon. Transparent background.
```

### 2.6 `icons_ui.png`: аркуш 12 іконок (сітка 4×3)

```
Sprite sheet, 4 columns x 3 rows, 12 equal square cells with wide transparent gaps: simple bold WHITE UI icons with a soft subtle shadow, each centered in its cell, same stroke weight. Row 1: pause (two vertical bars), play (triangle), sound on (speaker with waves), sound off (speaker with a small x). Row 2: back arrow (pointing left), retry (circular arrow), home (little house), next (arrow pointing right). Row 3: padlock (closed), video/ad (a small film-screen with a play triangle), gear (settings), globe (language). No text, transparent background.
```

---

## 3. Панелі

### 3.1 `panel.png`

```
UI sprite, square 1:1: a blank window panel for game popups. Rounded rectangle, deep night-blue (#13263a) inside with a very soft vertical gradient, a thick polished gold frame, a fluffy snow layer along the whole top edge with a few small icicles hanging from it, and a sprig of fir with one red and one gold ornament on the top-left corner. The inner area is completely plain and empty. Front view, transparent background.
```

### 3.2 `ribbon.png`

```
UI sprite, wide 4:1: a blank festive ribbon banner for titles, the classic shape with a straight central band and folded tails at both ends. Satin Christmas red with a thin gold edge on both long sides, soft folds and highlights, a little snow on top of the band. The central band is plain and empty for text. Symmetrical, front view, transparent background.
```

---

## 4. Мапа рівнів

### 4.1 `bg_map.png`

```
Background, vertical 9:16 (1080x1920): a calm, soft winter landscape for a level-select screen. Gentle snowy hills and a few small fir trees along the left and right edges, a frozen stream winding from bottom to top, a soft dusk-blue sky fading to deep blue at the top with a few stars. The whole middle area is very calm and low in detail, because a grid of round level buttons will sit on top. Low contrast, slightly blurred. No text, no characters.
```

### 4.2 `level_nodes.png`: 4 кнопки рівня (сітка 4×1)

```
Sprite sheet, 4 columns x 1 row, 4 equal square cells with transparent gaps: round level buttons shaped like Christmas ornament balls seen from the front, each with a small gold cap on top, glossy, center left plain and empty for a number (no numbers!).
Cell 1 (open): shiny red ornament ball.
Cell 2 (current level): shiny gold ornament ball with a soft warm glow ring around it.
Cell 3 (locked): matte frosted grey-blue ornament ball covered in a thin layer of frost, slightly darker.
Cell 4 (boss): a larger-looking deep purple and gold ornament ball with a small golden star on the cap and a faint menacing glow.
Same size and same camera for all four. Transparent background.
```

### 4.3 `stars_small.png` (сітка 2×1)

```
Sprite sheet, 2 columns x 1 row, 2 equal square cells with a transparent gap: small rating stars. Cell 1: a filled shiny golden five-pointed star with a soft highlight. Cell 2: the same star shape, empty, as a dark translucent slot with a thin grey-blue outline. Transparent background.
```

---

## 5. Бустери та HUD

### 5.1 `boosters.png`: 5 іконок (сітка 5×1)

```
Sprite sheet, 5 columns x 1 row, 5 equal square cells with transparent gaps: colorful power-up icons for the game, chunky and glossy in the same style, each centered in its cell, readable at 64 px. Order:
1. SLOW: a small hourglass made of ice, with blue sand and a snowflake on it.
2. SHIELD: a round shield, silver-blue with a gold rim and a snowflake emblem.
3. AIM: a red-and-white target/crosshair ring with a small golden star in the center.
4. MAGNET: a classic red horseshoe magnet with silver tips pulling a small ornament.
5. FIRE: a bright orange-yellow flame wrapped around a small red ornament ball.
No text, no numbers, transparent background.
```

### 5.2 `booster_slot.png`

```
UI sprite, square 1:1: a blank round tile to put a power-up icon on: a slightly recessed disc of dark night-blue with a soft inner shadow, a thin gold ring around it and a little snow on the top edge. Center empty. Transparent background.
```

### 5.3 `hud_plate.png`

```
UI sprite, wide ~5:1: a blank stretchable top bar plate for the game HUD: a rounded rectangle of semi-dark night-blue with a thin gold outline and a soft fluffy snow line along the top edge only. The middle is plain and empty for text. Transparent background.
```

### 5.4 `boss_bar.png`

```
UI sprite, wide 4:1, transparent background, two parts stacked with a clear gap between them:
Top: the frame of a boss health bar, a long rounded empty slot with a dark inside, a thick gold frame, and a small golden star with an angry little face on the left end of the frame.
Bottom: the matching fill strip that goes inside the slot, glossy red with a lighter top highlight, the same length and height as the inner slot.
No text.
```

### 5.5 `hud_icons.png` (сітка 4×1)

```
Sprite sheet, 4 columns x 1 row, 4 equal square cells with transparent gaps: tiny HUD icons, chunky, glossy, readable at 32 px. 1: a small round alarm clock (gold). 2: a wrapped red-and-white candy. 3: a golden five-pointed star with a soft glow (the target star). 4: a small red ornament ball on a pin (counter icon). Transparent background.
```

---

## 6. Перемога й поразка

### 6.1 `stars_big.png` (сітка 2×1)

```
Sprite sheet, 2 columns x 1 row, 2 equal square cells with a gap: big reward stars for the win screen. Cell 1: a large shiny golden five-pointed star with rounded points, strong highlights, a soft warm glow and two tiny sparkles. Cell 2: the same star shape as an empty dark translucent slot with a thin grey-blue outline and no glow. Transparent background.
```

### 6.2 `win_burst.png`

```
UI sprite, square 1:1: a soft radial burst of warm golden light rays coming from the center, with a gentle glow in the middle and a few small twinkling sparkles, fading to fully transparent at the edges. Meant to sit behind a Christmas tree on a victory screen. Transparent background.
```

### 6.3 `fail_ornament.png`

```
Sprite, square 1:1: a sad broken Christmas ornament: a red glass ornament ball cracked in two halves lying apart, with the gold cap fallen off, a few small shiny shards, and a tiny cute sad face on one half (simple dots and a frown). Cartoony, not dramatic. Transparent background.
```

### 6.4 `confetti.png` (сітка 4×2)

```
Sprite sheet, 4 columns x 2 rows, 8 equal square cells with transparent gaps, small festive particles for a celebration: row 1: a red curled ribbon piece, a gold star confetti, a green square confetti, a blue circle confetti. Row 2: a white snowflake, a silver tinsel strand, a pink heart confetti, a tiny gold sparkle. Transparent background.
```

---

## 7. Підказки

### 7.1 `hand.png`

```
UI sprite, square 1:1: a friendly cartoon tutorial hand in a green elf glove with a white fur cuff, index finger pointing down as if tapping the screen, two small curved "tap" lines next to the fingertip. Transparent background, no text.
```

---

## Шрифт (не з ChatGPT)

Написи робимо шрифтом з кирилицею. Пропоную **Rubik** або **Nunito** (обидва з Google Fonts, ліцензія OFL, мають кирилицю) для кнопок і тексту, і **Lobster** чи **Pacifico** (теж з кирилицею, OFL) для назви «Прикрась ялинку» на `logo_plate.png`. Скажи, що подобається, і я додам у гру.
