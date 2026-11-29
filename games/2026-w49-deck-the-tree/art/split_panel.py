"""Splits art/ui/panel.png into a clean 9-slice frame, the snow cap and the
holly corner, so the decorations never stretch with the panel."""
import colorsys, sys
from PIL import Image, ImageFilter, ImageChops

src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGBA")
W, H = im.size
px = im.load()

def hsv(p):
    h, s, v = colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)
    return h * 360, s, v

# --- frame: mirrored bottom corners on top, a clean middle row in between
bot = im.crop((0, 296, W, 374))
mid = im.crop((0, 297, W, 298)).resize((W, 24))
frame = Image.new("RGBA", (W, bot.height * 2 + mid.height))
frame.paste(bot.transpose(Image.FLIP_TOP_BOTTOM), (0, 0))
frame.paste(mid, (0, bot.height))
frame.paste(bot, (0, bot.height + mid.height))
frame.save(f"{out}/panel_frame.png")

# --- snow cap with icicles
band_h = 86
snow = Image.new("L", (W, band_h), 0)
sp = snow.load()
for y in range(band_h):
    for x in range(W):
        p = px[x, y]
        if p[3] < 8:
            continue
        h, s, v = hsv(p)
        if (s < 0.32 and v > 0.5) or (170 < h < 240 and s < 0.6 and v > 0.55):
            sp[x, y] = 255
# drop specks (the yellow ball's highlight etc.) outside the main body
grown = snow.filter(ImageFilter.MaxFilter(5))
mask = Image.new("L", (W, band_h), 0)
mp = mask.load()
gp = grown.load()
for y in range(band_h):
    for x in range(W):
        if not gp[x, y]:
            continue
        p = px[x, y]
        if p[3] < 8:
            continue
        h, s, v = hsv(p)
        navy = 190 < h < 240 and v < 0.5 and s > 0.6
        gold = 20 < h < 60 and s > 0.55 and v > 0.45
        green = 60 < h < 170 and s > 0.3
        red = (h < 15 or h > 340) and s > 0.6 and v > 0.4
        if navy or gold or green or red:
            continue
        mp[x, y] = p[3]
# keep the outline on the top edge only where it touches snow
mask = ImageChops.darker(mask, snow.filter(ImageFilter.MaxFilter(5)))
# keep only big pieces (the cap and its icicles), not stray specks
mp = mask.load()
seen = set()
for y0 in range(band_h):
    for x0 in range(W):
        if mp[x0, y0] < 40 or (x0, y0) in seen:
            continue
        comp, stack = [], [(x0, y0)]
        seen.add((x0, y0))
        while stack:
            x, y = stack.pop()
            comp.append((x, y))
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < W and 0 <= ny < band_h and (nx, ny) not in seen and mp[nx, ny] >= 40:
                    seen.add((nx, ny))
                    stack.append((nx, ny))
        if len(comp) < 60:
            for x, y in comp:
                mp[x, y] = 0
# faint pixels that are not next to a kept one go too
keep = mask.point(lambda a: 255 if a >= 40 else 0).filter(ImageFilter.MaxFilter(3))
mask = ImageChops.darker(mask, keep)
cap = im.crop((0, 0, W, band_h))
cap.putalpha(ImageChops.darker(mask, cap.getchannel("A")))
bbox = cap.getbbox()
cap = cap.crop(bbox)
cap.save(f"{out}/panel_snow.png")
print("snow bbox", bbox)

# --- holly with two baubles in the top left corner
hx0, hy0, hx1, hy1 = 0, 44, 96, 140
holly = im.crop((hx0, hy0, hx1, hy1))
hp = holly.load()
for y in range(holly.height):
    for x in range(holly.width):
        p = hp[x, y]
        if p[3] < 8:
            continue
        h, s, v = hsv(p)
        X, Y = x + hx0, y + hy0
        navy = 190 < h < 240 and v < 0.5
        frame_side = X < 34 and Y > 118 and 15 < h < 60
        frame_top = Y < 62 and X > 70 and 15 < h < 60
        snowy = s < 0.25 and v > 0.6 and Y < 64
        if navy or frame_side or frame_top or snowy:
            hp[x, y] = (0, 0, 0, 0)
holly.save(f"{out}/panel_holly.png")
print("holly", (hx0, hy0))
