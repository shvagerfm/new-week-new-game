# Deck the Tree: промпти, партія 3

Що малюємо:
1. Ельф, що плаче, для вікна програшу.
2. Мішок з іграшками поруч з ельфом.
3. Ялинка-результат, яка крутиться як 3D.
4. Та сама ялинка в куточку зліва вгорі.

**Як генерувати:** у тому ж чаті, де робились попередні арти. Якщо чат новий, спершу встав блок стилю з `art-prompts-chatgpt.md` (розділ 0). Для пунктів 1 і 2 прикріпи як зразок `elf.png` (ельф спереду) або `elf_top.png` (ельф згори), як вказано біля промпту.

Готові файли клади в `art/` гри, як і раніше, і напиши «готово».

---

## Як буде зроблена ялинка, що крутиться

ChatGPT не вміє намалювати серію кадрів обертання, у яких ялинка однакова з усіх боків: на кожному кадрі гілки й кульки були б різні. Тому ялинку я зберу **справжньою 3D-моделлю в Godot**, а для цього від ChatGPT потрібні лише текстури («шкірки»):

- **Яруси:** конуси, обтягнуті безшовною текстурою хвої з рваним краєм знизу.
- **Кульки:** ті самі кольори, якими гравець влучав у цьому рівні. Вони висять на своїх місцях, і коли ялинка крутиться, задні темнішають і ховаються за ярусом.
- **Гірлянда:** світлячки, що блимають.
- **Зірка нагорі:** окремий спрайт, який завжди дивиться на нас.
- **Підставка:** відро, обтягнуте своєю текстурою.

Ця сама модель стоїть і **в куточку зліва вгорі**. Вона повільно крутиться, а яруси, які ще не пройдені, показуються прозорим силуетом. Зібраний ярус «вилітає» і стає на місце. Тому пункти 3 і 4 використовують ті самі текстури.

Godot 3D працює і в браузері, і на Android, тож тут обмежень немає.

---

## 1. Ельф плаче → `elf_cry.png`

Прикріпи `elf.png` (ельф спереду).

```
Using the attached elf as the exact character reference (same face, hat, ears, outfit, colors and style), draw him CRYING, upper body only: from the top of the hat down to the middle of the belly, cut off cleanly at the bottom edge of the image, front view, facing the viewer.

Big, funny, cartoon crying, cute rather than tragic: eyes squeezed shut into upside-down arcs, two thick streams of tears flowing down from the eyes like little waterfalls, a wobbly wide-open mouth with a visible tongue, eyebrows raised in the middle, a little red nose, cheeks flushed. The tall floppy hat droops down sadly over one side. Both hands are raised up near the face, holding the two halves of a broken shiny red Christmas ornament, with a few small glass shards falling.

Centered, square 1:1, transparent background, the figure fills about 85% of the width. No text.
```

Окремо, для анімації сліз (я пускатиму їх краплями):

```
Sprite: a single cartoon tear drop, light blue with a white glossy highlight and a thin darker blue outline, the classic drop shape with the point at the top. Centered, square 1:1, fills 70% of the frame, transparent background.
```
→ `tear.png`

Як оживлю: ельф схлипує (плечі ходять угору-вниз), голова тремтить, сльози капають і розлітаються бризками.

## 2. Мішок з іграшками біля ельфа

Прикріпи `elf_top.png`, щоб ракурс збігся з ельфом. Три стани: кількість кульок у мішку зменшується разом з кульками, що лишились на ярусі.

**`sack_full.png`**
```
Same camera angle and style as the attached top-down elf: seen from above and slightly behind, about 60 degrees down. Draw an open Santa-style sack sitting on the snow: thick red velvet with a white fur trim around the open top and a golden rope tie loosely hanging on one side. The sack is FULL and overflowing with shiny round Christmas ornament balls in red, gold, blue, silver, purple and pink, a few with small gold caps visible, plus a candy cane and a small wrapped gift peeking out. Soft, plump fabric folds.

Centered, square 1:1, transparent background, the sack fills about 80% of the frame. No shadow on the ground.
```

**`sack_half.png`**
```
The exact same sack, same angle, size and position in the frame, but only half full: a few ornament balls visible inside the open top, the fabric slightly sagging. Everything else identical.
```

**`sack_empty.png`**
```
The exact same sack, same angle, size and position in the frame, but empty: the top opening shows the dark inside of the sack, the fabric slumped and crumpled. Everything else identical.
```

Як оживлю: мішок легенько «дихає». Під час кидка з нього вистрибує кулька й летить ельфові в руку. Коли кульок меншає, міняється стан мішка.

## 3–4. Текстури для 3D-ялинки

Усі текстури **безшовні по горизонталі**: правий край має продовжувати лівий, бо текстура обгортається навколо конуса. Якщо стик буде помітний, я підправлю його сам.

**`tree_needles.png`**: хвоя для ярусів (головна текстура)
```
A seamless, horizontally tileable texture of dense fir-tree branches for wrapping around a cone-shaped Christmas tree tier, seen from the side. Rows of overlapping soft fir branches with their tips pointing DOWN and slightly outward, layered like scales, evergreen palette (#1f5a36, #2f7d4a, #49a061) with lighter tips, a light dusting of snow on the tops of a few branches. The BOTTOM 15% of the image is a ragged, spiky fringe of branch tips with a fully transparent background below and between the tips; the rest of the image is completely filled, with no transparency. The left and right edges must continue each other perfectly. Even lighting, no strong shadows from one side, no ornaments, no lights. Wide 2:1 image.
```

Варіанти для світів (за бажанням; без них я просто тонуватиму головну текстуру під світ):

| Файл | Що додати до промпту вище |
|---|---|
| `tree_needles_gingerbread.png` | `Same texture, but the branch tips are frosted with thick white icing like on gingerbread cookies, warm cinnamon accents.` |
| `tree_needles_ice.png` | `Same texture, but frozen: pale teal-blue needles covered with frost and tiny icicles hanging from the tips.` |
| `tree_needles_workshop.png` | `Same texture, with a thin red-and-white candy-cane ribbon spiralling diagonally across the branches (it must tile too).` |
| `tree_needles_square.png` | `Same texture, with a thin gold tinsel garland running diagonally across the branches (it must tile too).` |

**`tree_bark.png`**: стовбур
```
A seamless, tileable texture of warm brown tree bark with vertical grooves, cartoon style with clean shapes, soft and friendly, no moss. Square 1:1, fully filled, no transparency. All four edges must tile.
```

**`tree_pot.png`**: відро-підставка
```
A seamless, horizontally tileable texture for a round Christmas-tree bucket: glossy red painted metal with two thin gold stripes near the top and bottom edges and a repeating pattern of small white snowflakes in between. Wide 4:1 image, fully filled, no transparency. The left and right edges must continue each other perfectly.
```

**`tree_star.png`**: зірка-верхівка
```
Sprite: a golden five-pointed Christmas tree topper star, front view, chunky and puffy with soft rounded points, glossy gold with a warm inner glow, a few tiny sparkles around it, and a short gold spike at the bottom that would slot onto the tree top. Centered, square 1:1, transparent background, the star fills 80% of the frame.
```

**`tree_light.png`**: вогник гірлянди (необов'язково)
```
Sprite: a single small round glowing fairy-light bulb, warm white-gold core with a soft round glow fading to transparent. Centered, square 1:1, transparent background.
```

---

## Що буде в грі

- **Програш:** замість розбитої кульки у вікні плаче ельф, і з нього капають сльози.
- **Під час гри:** поруч з ельфом стоїть мішок. З кожним кидком кульок у ньому меншає.
- **Зліва вгорі:** маленька 3D-ялинка повільно крутиться. Готові яруси стоять з твоїми кульками, а ті, що ще попереду, видно прозорим силуетом.
- **Перемога:** та сама ялинка велика, крутиться у вікні результату, на ній горить гірлянда й сяє зірка.
