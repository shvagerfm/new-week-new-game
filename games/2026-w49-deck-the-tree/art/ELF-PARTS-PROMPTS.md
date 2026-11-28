# Ельф згори: промпти для ChatGPT (версія 2)

Ельф тепер стоїть унизу екрана **спиною до нас**, і ми дивимося на нього **згори й трохи ззаду**, як на лучницю в референсі. Він дивиться вгору екрана, на ялинку, і кидає кульки вперед від себе.

ChatGPT малює лише нерухомі картинки. Увесь рух я анімую в Godot: тіло дихає, рука замахується й кидає, при перемозі ельф підстрибує з піднятими руками, при програші опускає голову.

**Як генерувати:** у тому ж чаті, де робився перший `elf.png`. Прикріпи `elf.png` як зразок персонажа (одяг, кольори, стиль). Якщо чат новий, спершу встав блок стилю з `art-prompts-chatgpt.md` (розділ 0).

Порядок такий: **крок 1** дає цілого ельфа в новому ракурсі. З нього **крок 2** робить аркуш частин. Якщо аркуш не вийде, є **крок 2Б**: кожна частина окремо.

---

## Крок 1. Цілий ельф згори → `elf_top.png`

```
Using the attached elf as the character reference (same outfit, colors and style), draw him from a NEW camera angle for a top-down mobile game: we look at him from above and slightly behind, about 60 degrees down, like a character in a top-down action game. He stands with his BACK to the viewer and faces the TOP of the image, towards a target far ahead.

We mostly see: the top and back of the tall floppy red hat with white fur trim and pompom (the hat tip flops back towards us), both pointy ears sticking out sideways, a bit of hair at the back of the neck, shoulders and back of the green tunic, the brown belt seen from behind, and the curly green shoes with bells peeking out at the bottom. No face visible.

His right arm (on the right side of the image) is held forward and up towards the top of the image with an open cupped hand, ready to toss a ball (draw no ball). His left arm hangs relaxed at his side.

Centered, transparent background, square 1:1, the elf fills about 70% of the height. No shadow on the ground.
```

## Крок 2. Аркуш частин → `elf_parts_sheet.png`

```
Now take that exact top-down elf (same angle, same scale, same style) apart into a cut-out animation parts sheet for a 2D game rig, like a paper-doll puppet.

Square 1:1 image, transparent background. Arrange these separate pieces in a loose grid with LOTS of empty space between them (no piece may touch or overlap another):

1. HEAD: the head seen from above and behind: the hat with fur trim and pompom, both ears, the back of the hair. No neck, no body.
2. BODY: shoulders, back of the tunic, belt and the shoes peeking out below, seen from the same angle. No head and no arms: a rounded neck stub on top and empty rounded shoulder joints on both sides.
3. THROWING ARM (right arm): green sleeve from a rounded shoulder end to an open cupped hand, pointing straight towards the TOP of the image, palm up as if holding a ball (no ball). Shoulder end at the bottom.
4. FREE ARM (left arm): green sleeve from a rounded shoulder end to a relaxed hand, hanging straight towards the BOTTOM of the image. Shoulder end at the top.

All pieces at exactly the same scale as in the whole elf. Each piece has a clean outline on all sides, including the rounded joint ends (so they can overlap the body when rotated). No shadows, no text, no labels.
```

## Крок 2Б. Кожна частина окремо (якщо аркуш не вийшов)

Спершу один раз напиши: `Use the top-down elf you just drew as the exact reference for the next images: same angle (from above and behind), same scale, same style. Each image: one isolated piece on a transparent background, centered, square 1:1, nothing else.`

| Файл | Промпт |
|---|---|
| `elf_top_head.png` | `Only the HEAD from above and behind: hat with fur trim and pompom, both ears, back of the hair. No neck, no body.` |
| `elf_top_body.png` | `Only the BODY from above and behind: shoulders, back of the tunic, belt, shoes peeking out below. No head and no arms: a rounded neck stub on top and rounded empty shoulder joints on both sides.` |
| `elf_top_arm_throw.png` | `Only the RIGHT ARM: green sleeve from a rounded shoulder end to an open cupped hand, pointing straight up towards the top of the image, palm up as if holding a ball (no ball). Shoulder end at the bottom.` |
| `elf_top_arm_free.png` | `Only the LEFT ARM: green sleeve from a rounded shoulder end to a relaxed hand, hanging straight down. Shoulder end at the top.` |

---

## Як я це анімую

- **Спокій:** тіло ледь «дихає», помпон на шапці погойдується, кулька лежить у руці.
- **Кидок:** рука з кулькою відходить трохи назад, тобто вниз екрана, і різко викидається вперед, а тіло повертається на кілька градусів і подається вперед. Кулька летить з руки, і рука повертається на місце.
- **Перемога:** ельф підстрибує, обидві руки летять угору.
- **Програш:** голова опускається, руки повисають, ельф ледь осідає.

Кидок спрацьовує одразу після дотику, затримки не буде.

**Що з цим зробити:** поклади файли поруч з іншими артами гри (`art/`) або просто напиши «готово». Я заберу їх і зберу ельфа. Поки нових частин немає, у грі лишається нинішній ельф, і він уже дихає та підстрибує при кидку.
