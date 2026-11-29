# Deck the Tree: вікно з окремих частин

Модальне вікно (перемога, поразка, пауза) тепер складається з трьох окремих картинок, тому сніг і гілка з кульками більше не розтягуються, хоч яке високе вікно:

| Файл | Що це | Як малюється |
| --- | --- | --- |
| `ui/panel_frame.png` | Порожня рамка: золотий обідок, темно-синій центр, без прикрас | 9-slice: кути цілі, сторони й центр тягнуться |
| `ui/panel_snow.png` | Шапка снігу з бурульками | Ширина = 91% ширини вікна, пропорції зберігаються |
| `ui/panel_holly.png` | Гілка ялини з червоною та золотою кулькою | Лівий верхній кут, 26% ширини вікна, пропорції зберігаються |
| `ornament_cap.png` | Тільки золотий ковпачок кульки | Малюється поверх пофарбованої кульки, щоб ковпачок лишався золотим |

Зараз ці файли вирізані зі старого `panel.png` скриптом `art/split_panel.py` (і `ornament_cap.png` з `ornament.png`), тож вони в низькій роздільності. Якщо захочеш чіткіші, згенеруй нові за промптами нижче й поклади в `art/ui/` (ковпачок у `art/`) під тими ж назвами. Код нічого міняти не треба: розміри рахуються від ширини вікна.

Як і раніше: той самий чат, що для UI (стиль уже «прогрітий»), **жодного тексту**, прозорий фон.

## 1. `panel_frame.png` (768×384)

```
UI sprite, wide 2:1: an empty window frame for game popups, front view. Rounded rectangle with a thick polished gold rim (same gold as the buttons, soft highlight along the top edge, darker gold at the bottom) and a deep night-blue (#13263a) inside. The rim has the same thickness on all four sides and all four corners are identical. Nothing else: no snow, no icicles, no fir, no ornaments, no pattern. The blue inside is one flat smooth color so it can stretch. Transparent background, no text.
```

## 2. `panel_snow.png` (1024×256)

```
UI sprite, wide 4:1: a long fluffy cap of fresh snow, the kind that lies on top of a sign or a window frame, seen from the front. Soft puffy lumps along the top, a fairly straight bottom edge, a thin dark-brown outline like the rest of the UI. Three small glassy icicles hang from the bottom edge: one near the left third, two close together near the right end. The ends are rounded. Only the snow and icicles, isolated, transparent background, no frame under it, no text.
```

## 3. `panel_holly.png` (512×512)

```
UI sprite, square: a corner decoration for a window frame. A small sprig of fir needles fanning down and to the left, with two shiny Christmas baubles hanging on thin gold strings: a red one on top and a slightly smaller gold one below and to the right. Same cartoon style, thin dark outline. Isolated, transparent background, nothing else, no text.
```

## 4. `ornament_cap.png` (за бажанням, 128×128)

```
Game sprite, square: only the gold cap and hanging loop of a Christmas bauble, in exactly the same place and size as on the bauble sprite (the cap sits at the top centre, the ball itself is NOT drawn). Transparent background.
```

Простіше попросити ChatGPT зробити кульку двома шарами (біла куля окремо, ковпачок окремо) на тій самій картинці 128×128.
