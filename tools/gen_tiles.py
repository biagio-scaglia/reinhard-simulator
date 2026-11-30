"""Royal courtyard tileset generator (32px native tiles, exported 2x = 64px).

Atlas: 8 columns x 4 rows. Coordinates are mirrored in ArenaTiles.gd.
Row 0: FLOOR_A FLOOR_B FLOOR_GOLD FOUND_A FOUND_B WALL_A WALL_B WALL_CRACK
Row 1: PILLAR_TOP PILLAR_MID PILLAR_BASE BALUSTRADE CORNICE TORCH WALL_MOSS VAULT
Row 2: WIN_TL WIN_TR BANNER_TOP CARPET_EDGE FOUND_TOP WALL_PLAQUE - -
Row 3: WIN_BL WIN_BR BANNER_BOT - - - - -

Usage: python tiles.py <out_png>
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

T = 32
COLS, ROWS = 8, 4
rng = np.random.default_rng(1337)


def hx(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


# palette (from the existing tileset, extended)
MORTAR = hx("161826")
STONE = [hx("282c45"), hx("2f3452"), hx("373d5e"), hx("3e4568")]
STONE_HL = hx("4d557d")
STONE_SH = hx("1d2033")
MARBLE = [hx("a5b2d9"), hx("8f9cc6"), hx("7883ab")]
MARBLE_HL = hx("d7e0f7")
MARBLE_SH = hx("5a6390")
GOLD = hx("e8bf5a")
GOLD_HL = hx("fff0a8")
GOLD_SH = hx("b88930")
GOLD_DK = hx("7a581c")
BLUE = hx("294294")
BLUE_HL = hx("3e62c4")
BLUE_SH = hx("1a2961")
RED = hx("a3233a")
RED_HL = hx("d24a5a")
RED_SH = hx("61142a")
NIGHT = hx("101a38")
NIGHT2 = hx("1b2b5c")
MOSS = hx("3f6b4a")
MOSS_HL = hx("5f9466")
FIRE = [hx("fff3a1"), hx("ff962e"), hx("d94826")]

atlas = Image.new("RGBA", (COLS * T, ROWS * T), (0, 0, 0, 0))


def tile(cx, cy):
    """Returns (image, draw) for a fresh tile; paste with put()."""
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def put(im, cx, cy):
    atlas.paste(im, (cx * T, cy * T))


def px(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


# ------------------------------------------------------------------ bricks
def bricks(im, d, seed, crack=False, moss=False, row_h=8, brick_w=16, y0=0, y1=T):
    r = np.random.default_rng(seed)
    d.rectangle([0, y0, T - 1, y1 - 1], fill=MORTAR)
    for row, y in enumerate(range(y0, y1, row_h)):
        off = (brick_w // 2) if row % 2 else 0
        for x in range(-off, T, brick_w):
            col = STONE[int(r.integers(0, len(STONE)))]
            bx0, bx1 = max(x, 0), min(x + brick_w - 2, T - 1)
            by0, by1 = y, min(y + row_h - 2, y1 - 1)
            if bx1 <= bx0:
                continue
            d.rectangle([bx0, by0, bx1, by1], fill=col)
            d.line([(bx0, by0), (bx1, by0)], fill=STONE_HL)       # top light
            d.line([(bx0, by1), (bx1, by1)], fill=STONE_SH)       # bottom shadow
            if x >= 0:
                d.line([(bx0, by0), (bx0, by1)], fill=STONE_HL if r.random() < 0.5 else col)
            # speckles
            for _ in range(int(r.integers(0, 3))):
                px(im, int(r.integers(bx0 + 1, bx1)) if bx1 - bx0 > 2 else bx0, int(r.integers(by0 + 1, by1 + 1)), STONE_SH)
    if crack:
        # diagonal hairline crack with one short branch
        pts = [(6, y0 + 3), (8, y0 + 6), (9, y0 + 9), (12, y0 + 12), (13, y0 + 15), (16, y0 + 18), (17, y0 + 21)]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            d.line([(ax, ay), (bx, by)], fill=MORTAR)
        d.line([(12, y0 + 12), (15, y0 + 11)], fill=MORTAR)
        for ax, ay in pts:
            px(im, ax + 1, ay, STONE_HL)
    if moss:
        for x in range(T):
            h = int(2 + 3 * abs(np.sin(x * 0.7 + seed)))
            for yy in range(y1 - h, y1):
                px(im, x, yy, MOSS if yy > y1 - h else MOSS_HL)
        for _ in range(6):
            px(im, int(r.integers(0, T)), int(r.integers(y1 - 9, y1 - 4)), MOSS)


for i, (cx, seed, crack, moss) in enumerate([(5, 11, False, False), (6, 23, False, False), (7, 37, True, False)]):
    im, d = tile(cx, 0)
    bricks(im, d, seed, crack=crack)
    put(im, cx, 0)
im, d = tile(6, 1)
bricks(im, d, 51, moss=True)
put(im, 6, 1)

# vault (dark ceiling bricks, used above the cornice)
im, d = tile(7, 1)
bricks(im, d, 77, row_h=8, brick_w=32)
arr = np.array(im).astype(int)
arr[:, :, :3] = (arr[:, :, :3] * 0.55).astype(int)
put(Image.fromarray(arr.astype(np.uint8), "RGBA"), 7, 1)

# foundations (big blocks, darker)
for cx, seed in ((3, 5), (4, 9)):
    im, d = tile(cx, 0)
    bricks(im, d, seed, row_h=16, brick_w=32)
    arr = np.array(im).astype(int)
    arr[:, :, :3] = (arr[:, :, :3] * 0.72).astype(int)
    put(Image.fromarray(arr.astype(np.uint8), "RGBA"), cx, 0)

# foundation top: gold-trimmed plinth just under the floor
im, d = tile(4, 2)
bricks(im, d, 15, row_h=16, brick_w=32)
arr = np.array(im).astype(int)
arr[:, :, :3] = (arr[:, :, :3] * 0.72).astype(int)
im = Image.fromarray(arr.astype(np.uint8), "RGBA")
d = ImageDraw.Draw(im)
d.rectangle([0, 0, T - 1, 3], fill=STONE_SH)
d.line([(0, 4), (T - 1, 4)], fill=GOLD_DK)
put(im, 4, 2)


# ------------------------------------------------------------------ floor
def marble_floor(seed, gold=False):
    im, d = tile(0, 0)
    r = np.random.default_rng(seed)
    # top walking surface (polished marble slab, 10px) + front face (stone)
    d.rectangle([0, 0, T - 1, 9], fill=MARBLE[1])
    d.line([(0, 0), (T - 1, 0)], fill=MARBLE_HL)
    d.line([(0, 1), (T - 1, 1)], fill=MARBLE[0])
    # veins
    x, y = int(r.integers(2, 28)), 3
    for _ in range(8):
        px(im, x, y, MARBLE[2])
        x = (x + int(r.integers(1, 3))) % T
        y = min(8, max(2, y + int(r.integers(-1, 2))))
    # reflections (moonlight)
    for _ in range(3):
        rx = int(r.integers(0, T - 4))
        d.line([(rx, 4), (rx + 2, 4)], fill=MARBLE_HL)
    d.line([(0, 9), (T - 1, 9)], fill=MARBLE_SH)
    d.line([(T - 1, 1), (T - 1, 9)], fill=MARBLE[2])  # slab seam
    # gold trim strip
    d.rectangle([0, 10, T - 1, 12], fill=GOLD)
    d.line([(0, 10), (T - 1, 10)], fill=GOLD_HL)
    d.line([(0, 12), (T - 1, 12)], fill=GOLD_SH)
    # front face blocks
    d.rectangle([0, 13, T - 1, T - 1], fill=STONE[1])
    d.line([(0, 13), (T - 1, 13)], fill=STONE_SH)
    d.line([(0, 22), (T - 1, 22)], fill=MORTAR)
    d.line([(15, 14), (15, 21)], fill=MORTAR)
    d.line([(7, 23), (7, T - 1)], fill=MORTAR)
    d.line([(23, 23), (23, T - 1)], fill=MORTAR)
    if gold:
        # inlaid royal medallion on the front face
        d.ellipse([11, 15, 20, 24], fill=GOLD_SH)
        d.ellipse([12, 16, 19, 23], fill=GOLD)
        d.line([(15, 17), (15, 22)], fill=GOLD_HL)
        d.line([(13, 19), (18, 19)], fill=GOLD_HL)
    return im


put(marble_floor(3), 0, 0)
put(marble_floor(8), 1, 0)
put(marble_floor(13, gold=True), 2, 0)

# carpet edge: royal red runner on the walking surface (overlay row above floor)
im, d = tile(3, 2)
d.rectangle([0, 26, T - 1, T - 1], fill=RED)
d.line([(0, 26), (T - 1, 26)], fill=GOLD)
d.line([(0, 27), (T - 1, 27)], fill=RED_HL)
for x in range(2, T, 6):
    px(im, x, 29, GOLD_SH)
put(im, 3, 2)


# ------------------------------------------------------------------ pillar
def pillar_shaft(d, y0, y1):
    d.rectangle([7, y0, 24, y1], fill=MARBLE[1])
    d.line([(7, y0), (7, y1)], fill=MARBLE_HL)
    d.line([(8, y0), (8, y1)], fill=MARBLE[0])
    for fx in (11, 15, 19):  # flutes
        d.line([(fx, y0), (fx, y1)], fill=MARBLE[2])
        d.line([(fx + 1, y0), (fx + 1, y1)], fill=MARBLE[0])
    d.line([(23, y0), (23, y1)], fill=MARBLE_SH)
    d.line([(24, y0), (24, y1)], fill=STONE_SH)


im, d = tile(1, 1)
bricks(im, d, 301)
pillar_shaft(d, 0, T - 1)
put(im, 1, 1)

im, d = tile(0, 1)  # capital
bricks(im, d, 302)
pillar_shaft(d, 18, T - 1)
d.rectangle([3, 4, 28, 9], fill=GOLD)
d.line([(3, 4), (28, 4)], fill=GOLD_HL)
d.line([(3, 9), (28, 9)], fill=GOLD_SH)
d.rectangle([5, 10, 26, 13], fill=MARBLE[0])
d.line([(5, 13), (26, 13)], fill=MARBLE_SH)
d.rectangle([6, 14, 25, 17], fill=GOLD_SH)
d.line([(6, 14), (25, 14)], fill=GOLD)
for vx in (5, 26):  # volutes
    d.ellipse([vx - 3, 8, vx + 2, 13], fill=GOLD)
    px(im, vx - 1, 10, GOLD_DK)
put(im, 0, 1)

im, d = tile(2, 1)  # base
bricks(im, d, 303)
pillar_shaft(d, 0, 18)
d.rectangle([5, 19, 26, 22], fill=GOLD)
d.line([(5, 19), (26, 19)], fill=GOLD_HL)
d.rectangle([3, 23, 28, T - 1], fill=MARBLE[1])
d.line([(3, 23), (28, 23)], fill=MARBLE_HL)
d.line([(28, 23), (28, T - 1)], fill=MARBLE_SH)
d.line([(3, T - 1), (28, T - 1)], fill=MARBLE_SH)
put(im, 2, 1)

# ------------------------------------------------------------------ balustrade (over wall bricks)
im, d = tile(3, 1)
bricks(im, d, 61)
d.rectangle([0, 8, T - 1, 11], fill=MARBLE[0])
d.line([(0, 8), (T - 1, 8)], fill=MARBLE_HL)
d.line([(0, 11), (T - 1, 11)], fill=MARBLE_SH)
for bx in (3, 11, 19, 27):  # balusters (vase shaped)
    d.rectangle([bx - 1, 12, bx + 2, T - 5], fill=MARBLE[1])
    d.ellipse([bx - 2, 17, bx + 3, 24], fill=MARBLE[1])
    d.line([(bx - 2, 19), (bx - 2, 22)], fill=MARBLE_HL)
    d.line([(bx + 3, 18), (bx + 3, 23)], fill=MARBLE_SH)
d.rectangle([0, T - 4, T - 1, T - 1], fill=MARBLE[2])
d.line([(0, T - 4), (T - 1, T - 4)], fill=MARBLE[0])
put(im, 3, 1)

# ------------------------------------------------------------------ cornice
im, d = tile(4, 1)
bricks(im, d, 71)
d.rectangle([0, 0, T - 1, 13], fill=STONE_SH)
d.rectangle([0, 14, T - 1, 18], fill=GOLD)
d.line([(0, 14), (T - 1, 14)], fill=GOLD_HL)
d.line([(0, 18), (T - 1, 18)], fill=GOLD_SH)
for x in range(1, T, 4):  # dentils
    d.rectangle([x, 19, x + 1, 21], fill=MARBLE[1])
    px(im, x, 19, MARBLE_HL)
d.line([(0, 22), (T - 1, 22)], fill=STONE_SH)
put(im, 4, 1)

# ------------------------------------------------------------------ torch sconce (over wall)
im, d = tile(5, 1)
bricks(im, d, 81)
d.rectangle([14, 14, 17, 24], fill=GOLD_SH)       # bracket
d.line([(14, 14), (14, 24)], fill=GOLD)
d.polygon([(11, 10), (20, 10), (18, 15), (13, 15)], fill=GOLD)
d.line([(11, 10), (20, 10)], fill=GOLD_HL)
d.rectangle([13, 24, 18, 26], fill=GOLD_DK)
d.polygon([(15, 1), (19, 6), (18, 10), (13, 10), (12, 6)], fill=FIRE[2])
d.polygon([(15, 3), (17, 7), (16, 10), (14, 10), (13, 7)], fill=FIRE[1])
d.line([(15, 6), (15, 9)], fill=FIRE[0])
put(im, 5, 1)

# wall plaque with sword (decor)
im, d = tile(5, 2)
bricks(im, d, 91)
d.rectangle([6, 6, 25, 25], fill=GOLD_SH)
d.rectangle([7, 7, 24, 24], fill=BLUE_SH)
d.line([(15, 9), (15, 22)], fill=MARBLE_HL)
d.line([(16, 9), (16, 22)], fill=MARBLE[1])
d.line([(12, 18), (19, 18)], fill=GOLD)
put(im, 5, 2)

# ------------------------------------------------------------------ gothic arched window (2x2 tiles)
win = Image.new("RGBA", (2 * T, 2 * T), (0, 0, 0, 0))
wd = ImageDraw.Draw(win)
# brick backdrop
for ox in (0, T):
    for oy in (0, T):
        b, bd = tile(0, 0)
        bricks(b, bd, 100 + ox + oy)
        win.paste(b, (ox, oy))
# frame
wd.rectangle([10, 22, 53, 60], fill=MARBLE[2])
wd.ellipse([10, 4, 53, 44], fill=MARBLE[2])
# glass: night sky gradient
glass = Image.new("RGBA", (2 * T, 2 * T), (0, 0, 0, 0))
gd = ImageDraw.Draw(glass)
gd.rectangle([13, 22, 50, 58], fill=255)
gd.ellipse([13, 7, 50, 42], fill=255)
mask = np.array(glass)[:, :, 0] > 0
arr = np.array(win)
for y in range(2 * T):
    t = y / (2 * T)
    c = tuple(int(NIGHT[i] * (1 - t) + NIGHT2[i] * t) for i in range(3)) + (255,)
    arr[y][mask[y]] = c
win = Image.fromarray(arr, "RGBA")
wd = ImageDraw.Draw(win)
# moon + stars
wd.ellipse([33, 15, 43, 25], fill=hx("eef3ff"))
wd.ellipse([36, 13, 46, 23], fill=NIGHT)  # crescent cut
for sx, sy in ((19, 18), (25, 30), (44, 38), (18, 46), (30, 50), (40, 28)):
    win.putpixel((sx, sy), hx("d7e0f7"))
# mullions & tracery
wd.line([(31, 8), (31, 58)], fill=MARBLE[1], width=2)
wd.line([(13, 34), (50, 34)], fill=MARBLE[1], width=1)
wd.arc([13, 7, 50, 42], 180, 360, fill=MARBLE[0], width=2)
wd.arc([16, 18, 31, 34], 180, 360, fill=MARBLE[1], width=1)
wd.arc([32, 18, 47, 34], 180, 360, fill=MARBLE[1], width=1)
# sill
wd.rectangle([7, 58, 56, 62], fill=MARBLE[0])
wd.line([(7, 58), (56, 58)], fill=MARBLE_HL)
wd.line([(7, 62), (56, 62)], fill=MARBLE_SH)
atlas.paste(win.crop((0, 0, T, T)), (0, 2 * T))
atlas.paste(win.crop((T, 0, 2 * T, T)), (T, 2 * T))
atlas.paste(win.crop((0, T, T, 2 * T)), (0, 3 * T))
atlas.paste(win.crop((T, T, 2 * T, 2 * T)), (T, 3 * T))

# ------------------------------------------------------------------ royal banner (1x2 tiles): winged sword crest
ban = Image.new("RGBA", (T, 2 * T), (0, 0, 0, 0))
b, bd = tile(0, 0)
bricks(b, bd, 200)
ban.paste(b, (0, 0))
b, bd = tile(0, 0)
bricks(b, bd, 201)
ban.paste(b, (0, T))
bd = ImageDraw.Draw(ban)
bd.rectangle([3, 2, 28, 4], fill=GOLD)                 # rod
bd.line([(3, 2), (28, 2)], fill=GOLD_HL)
px(ban, 2, 3, GOLD_SH); px(ban, 29, 3, GOLD_SH)
bd.polygon([(5, 5), (26, 5), (26, 54), (15, 61), (5, 54)], fill=RED)   # cloth
bd.line([(5, 5), (5, 54)], fill=RED_HL)
bd.line([(26, 5), (26, 54)], fill=RED_SH)
bd.line([(7, 6), (7, 53)], fill=GOLD)                    # gold borders
bd.line([(24, 6), (24, 53)], fill=GOLD)
bd.line([(7, 53), (15, 59)], fill=GOLD)
bd.line([(24, 53), (16, 59)], fill=GOLD)
for fy in (14, 30, 46):                                  # cloth folds
    bd.line([(10, fy), (10, fy + 6)], fill=RED_SH)
    bd.line([(21, fy + 3), (21, fy + 9)], fill=RED_SH)
# crest: vertical sword with wings
bd.line([(15, 14), (15, 42)], fill=MARBLE_HL)
bd.line([(16, 14), (16, 42)], fill=MARBLE[1])
px(ban, 15, 13, MARBLE_HL)
bd.rectangle([11, 36, 20, 37], fill=GOLD)                # guard
bd.rectangle([15, 38, 16, 42], fill=GOLD_SH)             # grip
bd.rectangle([14, 43, 17, 44], fill=GOLD)                # pommel
for side in (-1, 1):                                     # wings
    cx = 15 if side < 0 else 16
    def wx(dx):
        return cx + side * dx
    bd.polygon([(wx(1), 24), (wx(5), 19), (wx(9), 17), (wx(9), 20), (wx(7), 23), (wx(8), 24),
                (wx(6), 27), (wx(7), 28), (wx(4), 30), (wx(1), 29)], fill=GOLD)
    bd.line([(wx(2), 24), (wx(8), 18)], fill=GOLD_HL)       # leading edge
    bd.line([(wx(3), 27), (wx(6), 24)], fill=GOLD_SH)       # feather gaps
    bd.line([(wx(2), 29), (wx(5), 27)], fill=GOLD_SH)
atlas.paste(ban.crop((0, 0, T, T)), (2 * T, 2 * T))
atlas.paste(ban.crop((0, T, T, 2 * T)), (2 * T, 3 * T))

out = sys.argv[1] if len(sys.argv) > 1 else "arena_tileset.png"
big = atlas.resize((atlas.width * 2, atlas.height * 2), Image.NEAREST)
big.save(out)
big.resize((big.width * 2, big.height * 2), Image.NEAREST).save(out.replace(".png", "_preview.png"))
print("ok", big.size)
