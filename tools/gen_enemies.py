"""Pixel-art enemy sheet generator (native 48x72 / 48x48, exported at 2x).

Layout per sheet: 4x4 cells. Row 0 Idle, Row 1 Move, Row 2 Hit, Row 3 Death.
Every body part is drawn as a mask and shaded with a 3-tone ramp (light from the
top-left, like the courtyard torches), then the whole frame gets a coloured 1px
outline. Sprites face LEFT (the game flips them with flip_h).

Usage: python enemies.py <out_dir>
"""
import math
import sys
import numpy as np
from PIL import Image, ImageDraw

SCALE = 2


# ------------------------------------------------------------------ helpers
def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def shift(m, dx, dy):
    """out[y, x] = m[y - dy, x - dx] (zero padded)."""
    out = np.zeros_like(m)
    h, w = m.shape
    ys = slice(max(dy, 0), h + min(dy, 0))
    xs = slice(max(dx, 0), w + min(dx, 0))
    ys2 = slice(max(-dy, 0), h + min(-dy, 0))
    xs2 = slice(max(-dx, 0), w + min(-dx, 0))
    out[ys, xs] = m[ys2, xs2]
    return out


class Frame:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = np.zeros((h, w, 4), np.uint8)

    def part(self, draw_fn, ramp, shade=2, hl=1):
        """ramp = (highlight, base, shadow[, deep]) colours."""
        mimg = Image.new("L", (self.w, self.h), 0)
        draw_fn(ImageDraw.Draw(mimg))
        m = np.array(mimg) > 127
        if not m.any():
            return m
        layer = np.zeros_like(self.img)
        layer[m] = ramp[1]
        if shade:
            # pixels whose lower-right neighbour (shade px away) is outside -> shadow
            sh = m & ~shift(m, -shade, -shade)
            layer[sh] = ramp[2]
            if len(ramp) > 3:
                deep = m & ~shift(m, -1, -1) & sh
                layer[deep] = ramp[3]
        if hl:
            h = m & ~shift(m, hl, hl)
            layer[h] = ramp[0]
        self.img[m] = layer[m]
        return m

    def pixels(self, pts, col):
        for x, y in pts:
            if 0 <= x < self.w and 0 <= y < self.h:
                self.img[y, x] = col

    def glow(self, cx, cy, r, col):
        """Soft additive-looking glow, quantised to 2 alpha steps (pixel-art friendly)."""
        for y in range(max(0, cy - r), min(self.h, cy + r + 1)):
            for x in range(max(0, cx - r), min(self.w, cx + r + 1)):
                d = math.hypot(x - cx, y - cy)
                if d <= r and self.img[y, x, 3] == 0:
                    a = 110 if d < r * 0.55 else 55
                    self.img[y, x] = (col[0], col[1], col[2], a)

    def to_image(self):
        return Image.fromarray(self.img, "RGBA")


def outline(img, col):
    a = np.array(img)
    solid = a[:, :, 3] >= 200
    border = np.zeros_like(solid)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        border |= shift(solid, dx, dy)
    border &= a[:, :, 3] == 0
    a[border] = col
    return Image.fromarray(a, "RGBA")


def transform(img, angle=0.0, pivot=None, sx=1.0, sy=1.0, dx=0, dy=0):
    """Rotate (deg, ccw) around pivot and squash/stretch from the bottom centre."""
    w, h = img.size
    if sx != 1.0 or sy != 1.0:
        nw, nh = max(1, round(w * sx)), max(1, round(h * sy))
        scaled = img.resize((nw, nh), Image.NEAREST)
        canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        canvas.paste(scaled, ((w - nw) // 2, h - nh), scaled)
        img = canvas
    if angle:
        img = img.rotate(angle, resample=Image.NEAREST, center=pivot or (w // 2, h - 1))
    if dx or dy:
        canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        canvas.paste(img, (dx, dy), img)
        img = canvas
    return img


def dissolve(img, t, seed=3):
    """Remove pixels progressively (death fade), top first, with ordered noise."""
    a = np.array(img)
    h, w = a.shape[:2]
    rng = np.random.default_rng(seed)
    noise = rng.random((h, w))
    ygrad = 1.0 - np.arange(h)[:, None] / h  # top dissolves first
    kill = (noise * 0.6 + ygrad * 0.4) < t
    a[kill] = 0
    return Image.fromarray(a, "RGBA")


def sparkle(img, pts, col):
    a = np.array(img)
    for x, y in pts:
        for ddx, ddy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            xx, yy = x + ddx, y + ddy
            if 0 <= xx < a.shape[1] and 0 <= yy < a.shape[0]:
                a[yy, xx] = col if (ddx, ddy) == (0, 0) else (col[0], col[1], col[2], 150)
    return Image.fromarray(a, "RGBA")


# ------------------------------------------------------------------ palettes
STEEL = (hexc("eef3ff"), hexc("a9b7d6"), hexc("6a7697"), hexc("434b66"))
STEEL_D = (hexc("b9c5e2"), hexc("7d89aa"), hexc("4f5878"), hexc("343a52"))
GOLD = (hexc("fff1a8"), hexc("e8b84a"), hexc("a8732a"))
ROYAL = (hexc("5c7de0"), hexc("2f4aa8"), hexc("1d2c6e"), hexc("141c47"))
RED = (hexc("ff8a7a"), hexc("d8373f"), hexc("8e1d2e"))
WOOD = (hexc("c08a55"), hexc("8a5a33"), hexc("5a3720"))
STRAW = (hexc("ffe7a0"), hexc("e0b35a"), hexc("a8762f"))
BURLAP = (hexc("f2d9a6"), hexc("c9a56c"), hexc("8d6a3f"))
ROBE = (hexc("6b3f99"), hexc("43226b"), hexc("2a1347"), hexc("1b0c30"))
ROBE_IN = (hexc("2a1840"), hexc("1a0e2b"), hexc("100820"))
CRIMSON = (hexc("ff6b8b"), hexc("c0244e"), hexc("7a1233"))
SLIME = (hexc("c8f4ff"), hexc("4fb6ef"), hexc("2a6fc0"), hexc("1d4b94"))


def collapse_death(base, spark_col, pivot=(24, 71), spark_y=64):
    """Kneel -> slump -> crumple -> fading remains, all inside the cell."""
    return [
        transform(base, -6, pivot, sx=1.0, sy=0.9),
        transform(base, -10, pivot, sx=1.1, sy=0.66),
        dissolve(transform(base, -12, pivot, sx=1.2, sy=0.42), 0.15),
        sparkle(dissolve(transform(base, -12, pivot, sx=1.3, sy=0.22), 0.45),
                [(14, spark_y), (32, spark_y - 4), (23, spark_y - 9)], spark_col),
    ]


# ------------------------------------------------------------------ KNIGHT
def knight_frame(bob=0, step=0.0, arm=0.0, plume=0, guard=0):
    """Royal knight, 3/4 view facing left: shield arm forward, sword arm back."""
    f = Frame(48, 72)
    by = bob
    ay = int(round(arm * 4))
    sway = int(round(step * 2))
    LINING = (hexc("e0505c"), hexc("a3233a"), hexc("61142a"))
    BLADE = (hexc("ffffff"), hexc("d6deef"), hexc("8a96b6"))
    VOID = (hexc("0d0f1c"),) * 3
    LEATHER = (hexc("8a5a33"), hexc("5a3720"), hexc("3a2214"))
    # --- cape (behind everything): royal blue outside, crimson lining visible at the hem
    f.part(lambda d: d.polygon([(22, 23 + by), (36, 24 + by), (40 + sway, 60), (37 + sway, 66), (26 + sway, 66), (24, 40 + by)], fill=255), ROYAL)
    f.part(lambda d: d.polygon([(34 + sway, 58), (40 + sway, 60), (37 + sway, 66), (31 + sway, 66)], fill=255), LINING, shade=1)
    # --- sword arm (back) with longsword held low
    f.part(lambda d: d.rectangle([31, 29 + by + ay, 35, 41 + by + ay], fill=255), STEEL_D)
    f.part(lambda d: d.rectangle([30, 40 + by + ay, 36, 44 + by + ay], fill=255), STEEL_D, shade=1)
    f.part(lambda d: d.polygon([(34, 14 + by + ay - guard), (36, 10 + by + ay - guard), (38, 14 + by + ay - guard),
                                 (38, 40 + by + ay), (34, 40 + by + ay)], fill=255), BLADE, shade=1)
    f.pixels([(36, y) for y in range(15 + by + ay - guard, 38 + by + ay)], hexc("a9b4cf"))
    f.part(lambda d: d.rectangle([31, 40 + by + ay, 41, 41 + by + ay], fill=255), GOLD, shade=0)
    f.part(lambda d: d.rectangle([35, 42 + by + ay, 37, 46 + by + ay], fill=255), WOOD, shade=0)
    f.part(lambda d: d.ellipse([34, 46 + by + ay, 38, 49 + by + ay], fill=255), GOLD, shade=0)
    # --- legs: greaves with knee cops, sabatons; walk cycle lifts the back foot
    l_off = int(round(step * 3))
    for i, (lx, off) in enumerate(((18, -l_off), (26, l_off))):
        ramp = STEEL_D if i else STEEL
        lift = 1 if (off < 0 and step != 0) else 0
        f.part(lambda d, lx=lx, off=off, lift=lift: d.rectangle([lx + off, 48 + by, lx + off + 5, 66 - lift], fill=255), ramp)
        f.part(lambda d, lx=lx, off=off: d.ellipse([lx + off - 1, 54 + by, lx + off + 6, 59 + by], fill=255), ramp, shade=1)
        f.pixels([(lx + off + 2, 56 + by)], GOLD[1])
        f.part(lambda d, lx=lx, off=off, lift=lift: d.polygon([(lx + off - 3, 70 - lift), (lx + off + 6, 70 - lift),
                                                               (lx + off + 6, 65 - lift), (lx + off, 65 - lift)], fill=255), STEEL_D)
    # --- tassets
    f.part(lambda d: d.polygon([(17, 45 + by), (33, 45 + by), (34, 52 + by), (16, 52 + by)], fill=255), STEEL_D)
    # --- breastplate, tabard
    f.part(lambda d: d.polygon([(16, 25 + by), (33, 25 + by), (33, 46 + by), (16, 46 + by)], fill=255), STEEL)
    f.part(lambda d: d.polygon([(20, 29 + by), (31, 29 + by), (31, 53 + by), (25, 57 + by), (20, 53 + by)], fill=255), ROYAL)
    f.part(lambda d: d.line([(20, 29 + by), (20, 53 + by)], fill=255), GOLD, shade=0, hl=0)
    f.part(lambda d: d.line([(31, 29 + by), (31, 53 + by)], fill=255), GOLD, shade=0, hl=0)
    # winged-sword crest on the tabard (same emblem as the courtyard banners)
    f.pixels([(25, y + by) for y in range(32, 44)], hexc("eef3ff"))
    f.pixels([(23, 40 + by), (24, 40 + by), (26, 40 + by), (27, 40 + by)], GOLD[1])
    f.pixels([(23, 35 + by), (22, 34 + by), (21, 35 + by), (27, 35 + by), (28, 34 + by), (29, 35 + by),
              (22, 36 + by), (28, 36 + by)], GOLD[0])
    f.part(lambda d: d.rectangle([16, 44 + by, 33, 46 + by], fill=255), LEATHER, shade=0)
    f.part(lambda d: d.rectangle([23, 44 + by, 26, 46 + by], fill=255), GOLD, shade=0)
    # --- pauldrons (layered lames)
    for x0, ramp in ((12, STEEL), (28, STEEL_D)):
        f.part(lambda d, x0=x0: d.chord([x0, 22 + by, x0 + 10, 34 + by], 180, 360, fill=255), ramp)
        f.part(lambda d, x0=x0: d.rectangle([x0 + 1, 28 + by, x0 + 9, 30 + by], fill=255), ramp, shade=1)
        f.pixels([(x0 + 5, 25 + by)], GOLD[1])
    # --- gorget + great helm with grille visor and gold crest
    f.part(lambda d: d.rectangle([19, 22 + by, 30, 26 + by], fill=255), STEEL_D, shade=1)
    f.part(lambda d: d.rounded_rectangle([16, 6 + by, 31, 24 + by], radius=6, fill=255), STEEL)
    f.part(lambda d: d.polygon([(15, 13 + by), (24, 13 + by), (24, 20 + by), (17, 20 + by)], fill=255), VOID, shade=0, hl=0)
    for gx in (17, 19, 21):
        f.pixels([(gx, y + by) for y in range(14, 20)], STEEL[2])
    f.pixels([(18, 15 + by), (22, 15 + by)], hexc("bfe6ff"))
    f.part(lambda d: d.rectangle([23, 4 + by, 25, 24 + by], fill=255), GOLD, shade=0, hl=0)
    f.part(lambda d: d.line([(16, 21 + by), (31, 21 + by)], fill=255), GOLD, shade=0, hl=0)
    for rx, ry in ((28, 9), (28, 17), (29, 13)):
        f.pixels([(rx, ry + by)], STEEL[0])
    # --- plume (flows back)
    f.part(lambda d: d.polygon([(24, 5 + by), (27, 0 + by), (34 + plume, 1 + by), (39 + plume, 7 + by), (36 + plume, 10 + by), (30, 7 + by)], fill=255), RED)
    f.pixels([(29 + plume, 3 + by), (32 + plume, 4 + by), (35 + plume, 6 + by)], RED[2])
    # --- kite shield: blue field, gold rim, winged sword crest
    shield = [(5, 27 + by), (20, 27 + by), (20, 44 + by), (12, 54 + by), (5, 44 + by)]
    f.part(lambda d: d.polygon(shield, fill=255), ROYAL, shade=2)
    f.part(lambda d: d.polygon(shield, outline=255), GOLD, shade=0, hl=0)
    f.part(lambda d: d.line([(6, 28 + by), (19, 28 + by)], fill=255), GOLD, shade=0, hl=0)
    f.pixels([(12, y + by) for y in range(30, 46)], hexc("eef3ff"))
    f.pixels([(13, y + by) for y in range(30, 46)], hexc("a9b4cf"))
    f.pixels([(10, 42 + by), (11, 42 + by), (14, 42 + by), (15, 42 + by)], GOLD[1])
    for side in (-1, 1):
        cx = 12 if side < 0 else 13
        f.pixels([(cx + side * 2, 35 + by), (cx + side * 3, 34 + by), (cx + side * 4, 33 + by), (cx + side * 5, 33 + by),
                  (cx + side * 2, 36 + by), (cx + side * 3, 36 + by), (cx + side * 4, 35 + by), (cx + side * 3, 37 + by)], GOLD[0])
    f.pixels([(7, 30 + by), (7, 31 + by), (6, 32 + by)], hexc("8aa6ff"))
    return outline(f.to_image(), hexc("121424"))


def knight_sheet():
    frames = []
    frames += [knight_frame(bob=b, plume=p, guard=g) for b, p, g in ((0, 0, 0), (0, 1, 0), (1, 1, 1), (1, 0, 1))]
    frames += [knight_frame(bob=b, step=s, plume=1) for b, s in ((0, -1.0), (-1, 0.0), (0, 1.0), (-1, 0.0))]
    base = knight_frame()
    frames += [transform(base, -8, (24, 70), dx=-2), transform(base, -5, (24, 70), dx=-1),
               transform(base, -2, (24, 70)), base]
    frames += collapse_death(knight_frame(arm=1.0), hexc("dfe8ff"))
    return frames


# ------------------------------------------------------------------ DUMMY
def dummy_frame(bob=0, sway=0, straw_seed=0):
    f = Frame(48, 72)
    by = bob
    # post + base
    f.part(lambda d: d.rectangle([22, 44, 26, 68], fill=255), WOOD)
    f.part(lambda d: d.polygon([(12, 71), (36, 71), (32, 66), (16, 66)], fill=255), WOOD)
    f.part(lambda d: d.rectangle([17, 64, 31, 66], fill=255), WOOD, shade=1)
    # crossbar arms with straw tufts
    f.part(lambda d: d.rectangle([7, 31 + by, 41, 34 + by], fill=255), WOOD)
    for tx in (5, 39):
        f.part(lambda d, tx=tx: d.polygon([(tx, 29 + by), (tx + 5, 30 + by), (tx + 6, 36 + by), (tx, 37 + by), (tx - 2, 33 + by)], fill=255), STRAW)
    # burlap body
    f.part(lambda d: d.ellipse([14, 24 + by, 34, 52 + by], fill=255), BURLAP)
    f.part(lambda d: d.rectangle([14, 44 + by, 34, 46 + by], fill=255), WOOD, shade=0)  # rope belt
    # target
    f.part(lambda d: d.ellipse([18, 30 + by, 30, 42 + by], fill=255), (hexc("ffffff"), hexc("f2efe6"), hexc("c9c2b0")), shade=1)
    f.part(lambda d: d.ellipse([20, 32 + by, 28, 40 + by], fill=255), RED, shade=1)
    f.part(lambda d: d.ellipse([22, 34 + by, 26, 38 + by], fill=255), (hexc("ffffff"), hexc("f2efe6"), hexc("c9c2b0")), shade=0)
    f.part(lambda d: d.rectangle([23, 35 + by, 25, 37 + by], fill=255), RED, shade=0, hl=0)
    # straw sticking out at the bottom
    rng = np.random.default_rng(straw_seed)
    for i in range(6):
        x = 16 + i * 3 + int(rng.integers(0, 2))
        f.pixels([(x, 52 + by), (x + 1, 53 + by)], STRAW[1])
    # head
    hx = sway
    f.part(lambda d: d.ellipse([16 + hx, 8 + by, 32 + hx, 25 + by], fill=255), BURLAP)
    f.part(lambda d: d.rectangle([16 + hx, 4 + by, 32 + hx, 10 + by], fill=255), STEEL_D)  # bucket helmet
    f.part(lambda d: d.rectangle([15 + hx, 10 + by, 33 + hx, 11 + by], fill=255), STEEL, shade=0)
    f.part(lambda d: d.polygon([(24 + hx, 4 + by), (27 + hx, 0 + by), (29 + hx, 1 + by), (26 + hx, 5 + by)], fill=255), RED, shade=0)
    # stitched X eyes and mouth
    stitch = hexc("4a2f1c")
    for ex in (19 + hx, 26 + hx):
        f.pixels([(ex, 14 + by), (ex + 2, 14 + by), (ex + 1, 15 + by), (ex, 16 + by), (ex + 2, 16 + by)], stitch)
    f.pixels([(x, 20 + by) for x in range(20 + hx, 29 + hx, 2)], stitch)
    f.pixels([(x, 21 + by) for x in range(21 + hx, 29 + hx, 2)], stitch)
    return outline(f.to_image(), hexc("2a1a12"))


def dummy_sheet():
    frames = []
    frames += [dummy_frame(bob=b, sway=s) for b, s in ((0, 0), (0, 0), (1, 0), (1, 0))]
    frames += [transform(dummy_frame(sway=s), a, (24, 70)) for a, s in ((3, -1), (0, 0), (-3, 1), (0, 0))]
    base = dummy_frame()
    frames += [transform(dummy_frame(sway=1), -11, (24, 70)), transform(dummy_frame(sway=-1), 7, (24, 70)),
               transform(base, -3, (24, 70)), transform(base, 1, (24, 70))]
    frames += collapse_death(dummy_frame(sway=2), STRAW[0])
    return frames


# ------------------------------------------------------------------ CULTIST
def cultist_frame(bob=0, hem=0, staff=0, glow=1.0, eyes=True):
    f = Frame(48, 72)
    by = bob
    # staff behind (left hand forward)
    sy = staff
    f.part(lambda d: d.rectangle([10, 14 + by + sy, 12, 70], fill=255), WOOD, shade=1)
    # robe body: flared bell shape, hem ripples
    f.part(lambda d: d.polygon([(18, 22 + by), (30, 22 + by), (36, 50 + by), (39 + hem, 69), (9 - hem, 69), (12, 50 + by)], fill=255), ROBE)
    # inner robe / front opening
    f.part(lambda d: d.polygon([(22, 34 + by), (26, 34 + by), (29, 69), (19, 69)], fill=255), ROBE_IN, shade=0)
    # crimson trims down the front and hem
    f.part(lambda d: d.line([(21, 34 + by), (18, 69)], fill=255, width=1), CRIMSON, shade=0, hl=0)
    f.part(lambda d: d.line([(27, 34 + by), (30, 69)], fill=255, width=1), CRIMSON, shade=0, hl=0)
    f.part(lambda d: d.rectangle([10 - hem, 67, 38 + hem, 68], fill=255), CRIMSON, shade=0)
    for yy in range(38, 66, 5):  # rune stitches on the trim
        f.pixels([(24, yy + by)], CRIMSON[0])
    # sleeve + hand holding staff
    f.part(lambda d: d.polygon([(16, 28 + by), (22, 30 + by), (16, 42 + by), (10, 40 + by)], fill=255), ROBE)
    f.part(lambda d: d.ellipse([9, 37 + by + sy, 14, 42 + by + sy], fill=255), (hexc("d8c7e8"), hexc("a593bd"), hexc("6e5c88")), shade=1)
    # hood
    f.part(lambda d: d.polygon([(24, 3 + by), (33, 10 + by), (34, 24 + by), (29, 28 + by), (17, 28 + by), (14, 22 + by), (16, 10 + by)], fill=255), ROBE)
    f.part(lambda d: d.ellipse([16, 12 + by, 28, 27 + by], fill=255), (hexc("120a1c"), hexc("0b0614"), hexc("07030c")), shade=0, hl=0)
    if eyes:
        f.pixels([(19, 19 + by), (20, 19 + by), (24, 19 + by), (25, 19 + by)], hexc("ff4fd8"))
        f.pixels([(19, 18 + by), (25, 18 + by)], hexc("ffc2f2"))
    # staff head: crescent + mana orb
    f.part(lambda d: d.arc([5, 6 + by + sy, 17, 18 + by + sy], 120, 420, fill=255, width=2), GOLD, shade=0)
    f.part(lambda d: d.ellipse([8, 9 + by + sy, 14, 15 + by + sy], fill=255), (hexc("ffd6ff"), hexc("c46bff"), hexc("7a2fc0")), shade=1)
    if glow > 0:
        f.glow(11, 12 + by + sy, int(5 + 3 * glow), hexc("d080ff"))
    return outline(f.to_image(), hexc("0e0618"))


def cultist_sheet():
    frames = []
    frames += [cultist_frame(bob=b, hem=h, staff=s, glow=g) for b, h, s, g in ((0, 0, 0, 0.6), (-1, 1, -1, 1.0), (-1, 1, -1, 0.8), (0, 0, 0, 0.4))]
    frames += [cultist_frame(bob=b, hem=h, staff=s) for b, h, s in ((0, -1, 0), (-1, 1, 1), (0, 2, 0), (-1, 1, -1))]
    base = cultist_frame()
    frames += [transform(cultist_frame(eyes=False, glow=0), -12, (24, 70), dx=2), transform(base, -7, (24, 70), dx=1),
               transform(base, -3, (24, 70)), base]
    collapse = cultist_frame(eyes=False, glow=0)
    frames += [transform(collapse, 0, sy=0.85), transform(collapse, 0, sx=1.15, sy=0.55),
               transform(collapse, 0, sx=1.3, sy=0.28),
               sparkle(dissolve(transform(collapse, 0, sx=1.35, sy=0.14), 0.35), [(14, 64), (32, 60), (23, 56)], hexc("e3a0ff"))]
    return frames


# ------------------------------------------------------------------ SLIME (48x48)
def slime_frame(sx=1.0, sy=1.0, blink=False, core=0, look=0):
    f = Frame(48, 48)
    # body dome
    def body(d):
        d.chord([6, 14, 42, 58], 180, 360, fill=255)
        d.rectangle([6, 35, 42, 42], fill=255)
        d.ellipse([6, 38, 42, 46], fill=255)
    f.part(body, SLIME, shade=3)
    # darker translucent base band
    f.part(lambda d: d.ellipse([9, 41, 39, 46], fill=255), (SLIME[2], SLIME[2], SLIME[3]), shade=1, hl=0)
    # mana core crystal
    cy = 37 + core
    f.part(lambda d: d.polygon([(24, cy - 4), (27, cy), (24, cy + 4), (21, cy)], fill=255), GOLD, shade=1)
    f.pixels([(23, cy - 2)], hexc("ffffff"))
    f.pixels([(20, cy - 3), (28, cy + 2), (17, cy + 1)], (255, 240, 170, 150))  # floating mana motes
    # glossy highlights
    f.part(lambda d: d.ellipse([12, 19, 18, 24], fill=255), (hexc("ffffff"), hexc("e8fbff"), hexc("bdeeff")), shade=0, hl=0)
    f.pixels([(20, 18), (21, 18)], hexc("ffffff"))
    # eyes
    ex = look
    if blink:
        f.pixels([(15 + ex, 26), (16 + ex, 26), (17 + ex, 26), (30 + ex, 26), (31 + ex, 26), (32 + ex, 26)], hexc("0f2347"))
    else:
        for x0 in (15 + ex, 30 + ex):
            f.part(lambda d, x0=x0: d.rectangle([x0, 23, x0 + 2, 28], fill=255), (hexc("0f2347"),) * 3, shade=0, hl=0)
            f.pixels([(x0 + 1, 24)], hexc("ffffff"))
        # little smile
        f.pixels([(22 + ex, 30), (23 + ex, 31), (24 + ex, 31), (25 + ex, 30)], hexc("0f2347"))
    img = outline(f.to_image(), hexc("0e2a5a"))
    return transform(img, 0, sx=sx, sy=sy)


def slime_sheet():
    frames = []
    frames += [slime_frame(1.0, 1.0), slime_frame(1.04, 0.95, core=1), slime_frame(1.06, 0.92, core=1, blink=True), slime_frame(1.02, 0.97)]
    # hop: anticipate squash -> stretch up (lifted) -> land squash -> settle
    frames += [slime_frame(1.14, 0.84, look=-1), transform(slime_frame(0.86, 1.14, look=-1), 0, dy=-6),
               transform(slime_frame(0.94, 1.06, look=-1), 0, dy=-3), slime_frame(1.18, 0.8, look=-1)]
    frames += [slime_frame(1.32, 0.68, blink=True), slime_frame(0.84, 1.16, blink=True), slime_frame(1.1, 0.9), slime_frame(1.0, 1.0)]
    melt = slime_frame(1.0, 1.0, blink=True)
    frames += [transform(melt, 0, sx=1.2, sy=0.75), transform(melt, 0, sx=1.4, sy=0.45),
               transform(melt, 0, sx=1.55, sy=0.22),
               sparkle(dissolve(transform(melt, 0, sx=1.6, sy=0.12), 0.3), [(12, 40), (34, 38), (24, 34)], hexc("c8f4ff"))]
    return frames


# ------------------------------------------------------------------ export
def build_sheet(frames, cw, ch, path):
    sheet = Image.new("RGBA", (cw * 4, ch * 4), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.paste(fr, ((i % 4) * cw, (i // 4) * ch), fr)
    big = sheet.resize((sheet.width * SCALE, sheet.height * SCALE), Image.NEAREST)
    big.save(path)
    return big


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    sheets = [
        (knight_sheet(), 48, 72, "knight_sheet.png"),
        (dummy_sheet(), 48, 72, "dummy_sheet.png"),
        (cultist_sheet(), 48, 72, "cultist_sheet.png"),
        (slime_sheet(), 48, 48, "slime_sheet.png"),
    ]
    previews = []
    for frames, cw, ch, name in sheets:
        assert len(frames) == 16, name
        previews.append(build_sheet(frames, cw, ch, f"{out}/{name}"))
    # preview montage on a dark background
    W = sum(p.width for p in previews) + 10 * len(previews)
    H = max(p.height for p in previews)
    mont = Image.new("RGBA", (W, H), (34, 36, 54, 255))
    x = 0
    for p in previews:
        mont.alpha_composite(p, (x, 0))
        x += p.width + 10
    mont.save(f"{out}/preview.png")
    print("ok")
