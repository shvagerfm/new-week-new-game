# Deck the Tree: свої фони інтро для світів 2–5

Тепер у кожному світі 3D-інтро складається з трьох картинок:

| Файл | Що це | Де видно |
| --- | --- | --- |
| `bg_top_<світ>.png` | Фон **згори** (1080×1920) | Земля в 3D, по якій їде камера, **і фон самого рівня** (замінює `bg_<світ>.png` у грі, як у лісі) |
| `sky_<світ>.png` | Небо / задня стіна (1080×1920) | Над обрієм на початку інтро |
| `horizon_<світ>.png` | Смуга обрію (1080×1080, верх прозорий) | Стоїть на лінії обрію, низ ховається за землею |

Назви світів: `gingerbread`, `ice`, `workshop`, `square`. Файли клади в `art/intro/`. Код уже їх шукає: щойно картинка з'явиться, вона підхопиться сама, без змін у коді. Якщо якоїсь немає, лишається лісова.

## Як генерувати

- Той самий чат, де робився `bg_top_forest.png` (стиль уже «прогрітий»).
- До кожного `bg_top_*` прикріпи **`intro/bg_top_forest.png`** (ракурс і масштаб) і **фон цього світу `bg_<світ>.png`** (кольори й настрій).
- До `sky_*` і `horizon_*` прикріпи `bg_<світ>.png` і `intro/front_forest.png` (як лежить смуга обрію).
- **Жодного тексту.** У `horizon_*` все над предметами має бути прозорим.

**Важливо для `bg_top_*`:** центр і нижня половина мають лишатися спокійними й порожніми. Там крутиться ярус, а внизу стоять ельф і мішок. Усі деталі тримай по краях.

---

## Світ 2: пряникове містечко (`gingerbread`)

### `bg_top_gingerbread.png`
```
Background, vertical 9:16 (1080x1920), matching the camera angle and scale of the first attached top-down image: seen from HIGH ABOVE, looking almost straight down. A snowy town square in a gingerbread village at dusk, the ground only, no sky. Soft pink-lilac snow with gentle drifts, a faint curving cobblestone path peeking through the snow. A wide round open clearing fills the center and the lower half: calm and empty. Near the four edges and corners: the snowy ROOFTOPS of small gingerbread houses seen from above (icing on the roof edges, candy-cane chimneys, warm light spilling from a skylight), lollipop lamp posts seen from the top, little gumdrop bushes. Colours from the second attached image: lilac and pink dusk light, warm orange windows. Low contrast in the center, slightly darker at the edges. No characters, no text.
```

### `sky_gingerbread.png`
```
Background layer, vertical 9:16 (1080x1920), same palette as the attached gingerbread background. Only the dusk sky: deep violet at the top fading to soft pink and peach near the bottom, scattered faint stars, a big pale moon in the upper right. No houses, no ground: just sky filling the whole image. No text.
```

### `horizon_gingerbread.png`
```
Background layer, square 1:1 (1080x1080), transparent above the buildings. A row of small gingerbread houses with snowy icing roofs and warm glowing windows, seen from the front at eye level, on the horizon of the village: back row small and bluish-lilac, front row a little bigger. It covers only the bottom 40% of the image and runs the full width, edge to edge. Its bottom edge fades into soft pink snow mist. Everything above the roofs is fully transparent. Low contrast. No text.
```

## Світ 3: замерзле озеро (`ice`)

### `bg_top_ice.png`
```
Background, vertical 9:16 (1080x1920), matching the camera angle and scale of the first attached top-down image: seen from HIGH ABOVE, looking almost straight down. A frozen lake at night, the ground only, no sky. The middle is smooth blue-green ice with faint white cracks and skate marks, and a soft green reflection of the northern lights. A wide round open area fills the center and the lower half: calm and empty. Near the four edges and corners: a snowy shore with the snowy TOPS of dark fir trees seen from above, frosted reeds and a few snow-covered rocks at the ice edge. Colours from the second attached image: deep blue night, teal ice, green aurora glow. Low contrast in the center, darker at the edges. No characters, no text.
```

### `sky_ice.png`
```
Background layer, vertical 9:16 (1080x1920), same palette as the attached frozen lake background. Only the night sky: deep navy at the top, lighter blue near the bottom, a wide soft ribbon of green-teal northern lights across the upper half, faint stars. No trees, no ground: just sky filling the whole image. No text.
```

### `horizon_ice.png`
```
Background layer, square 1:1 (1080x1080), transparent above the trees. Two rows of dark snowy fir trees on the far shore of a frozen lake at night, seen from the front at eye level, the back row small and bluish, the front row a little bigger. It covers only the bottom 40% of the image and runs the full width. Its bottom edge fades into pale blue ice mist. Everything above the treetops is fully transparent. Low contrast. No text.
```

## Світ 4: майстерня Санти (`workshop`)

Тут «небо» — це задня стіна кімнати, а «обрій» — лінія, де стіна сходиться з підлогою.

### `bg_top_workshop.png`
```
Background, vertical 9:16 (1080x1920), matching the camera angle and scale of the first attached top-down image: seen from HIGH ABOVE, looking almost straight down. The wooden floor of Santa's cosy workshop, warm light. Long honey-coloured floor planks, a big round soft cream rug in the middle. A wide round open area fills the center and the lower half: calm and empty. Near the four edges and corners, seen from the top: a workbench with tools and half-made wooden toys, a toy train on a small track, gift boxes with ribbons, a rocking horse, wood shavings on the floor, the warm glow of a fireplace at one side. Colours from the second attached image: warm red, honey wood, orange firelight. Low contrast in the center, darker at the edges. No characters, no text.
```

### `sky_workshop.png`
```
Background layer, vertical 9:16 (1080x1920), same palette as the attached workshop background. The back wall of Santa's workshop seen straight on: warm red wooden planks, a round window high on the right showing a snowy night, wooden beams across the top. The lower part of the wall is plain and calm. No floor, no furniture in the lower third. No text.
```

### `horizon_workshop.png`
```
Background layer, square 1:1 (1080x1080), transparent above the objects. Along the bottom of the back wall of Santa's workshop, seen from the front at eye level: a low row of shelves with toys, a brick fireplace with a glowing fire, stacked gift boxes, a rocking horse. It covers only the bottom 40% of the image and runs the full width. Its bottom edge sits flat, as where the wall meets the floor. Everything above the objects is fully transparent. No text.
```

## Світ 5: новорічна площа (`square`)

### `bg_top_square.png`
```
Background, vertical 9:16 (1080x1920), matching the camera angle and scale of the first attached top-down image: seen from HIGH ABOVE, looking almost straight down. A snowy town square on New Year's night, the ground only, no sky. Fresh snow over paving stones, strings of warm fairy lights lying across the snow, scattered confetti and a few sparkler sparks. A wide round open area fills the center and the lower half: calm and empty. Near the four edges and corners: snowy ROOFTOPS and chimneys of old town houses seen from above, a market stall roof, street lamps seen from the top glowing warm. Colours from the second attached image: deep blue night, warm golden lights, small colourful firework reflections. Low contrast in the center, darker at the edges. No characters, no text.
```

### `sky_square.png`
```
Background layer, vertical 9:16 (1080x1920), same palette as the attached New Year background. Only the night sky: deep blue at the top, lighter near the bottom, a big pale moon in the upper right, a few colourful fireworks bursting in the upper half, faint stars. No houses, no ground: just sky filling the whole image. No text.
```

### `horizon_square.png`
```
Background layer, square 1:1 (1080x1080), transparent above the buildings. A row of old town houses with snowy roofs, lit windows, strings of fairy lights and a clock tower, seen from the front at eye level on the far side of a town square at night. It covers only the bottom 40% of the image and runs the full width. Its bottom edge fades into soft blue snow mist. Everything above the roofs is fully transparent. Low contrast. No text.
```
