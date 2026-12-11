"""Voxel "stud" training dummies for Anime Aura Walls (world 1: Sakura Village).

Nine dummies, one per training pad. They share one body plan (cross-plank foot,
post, straw torso with stub arms and fists, block head) and get more colourful
and detailed as the pad gets stronger:

  1 Straw  2 Rope  3 Wooden  4 Bamboo  5 Sakura  6 Ninja  7 Samurai  8 Oni  9 Celestial

Same pipeline as tools/eggs/build_eggs.py: a voxel grid, hidden faces culled,
each visible face mapped to one embossed-stud cell of a generated atlas.

Run headless:
  blender -b --factory-startup --python tools/dummies/build_dummies.py -- <out_dir> [Name ...]

Writes, per dummy:
  <out>/<Name>Dummy.glb / .fbx    1 unit = 1 stud, front at -Y (imports facing -Z)
  <out>/<Name>/...                atlas, review renders, stats
"""

import math
import os
import sys


import bpy
import numpy as np

VOXEL = 0.4    # studs per voxel: chunky blocks; a dummy is about 22 voxels (8.8 studs) tall
CELL = 32


def rgb(r, g, b):
    return (r / 255.0, g / 255.0, b / 255.0)


def h01(x, y, z, salt=0):
    v = ((x + 512) * 73856093) ^ ((y + 512) * 19349663) ^ ((z + 512) * 83492791) ^ (salt * 2654435761)
    v = (v ^ (v >> 13)) * 1274126177
    return ((v ^ (v >> 16)) & 0xFFFF) / 65535.0


def shade(c, f):
    return tuple(min(1.0, max(0.0, v * f)) for v in c)


def mix(c, d, t):
    return tuple(a + (b - a) * t for a, b in zip(c, d))


# ---------------------------------------------------------------- grid

class G:
    """Voxel colours keyed by integer (x, y, z); z up, front is -y, x is centred on 0."""

    def __init__(self):
        self.v = {}

    def box(self, x0, x1, y0, y1, z0, z1, c, only_empty=False):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    if only_empty and (x, y, z) in self.v:
                        continue
                    self.v[(x, y, z)] = c

    def put(self, x, y, z, c):
        self.v[(x, y, z)] = c

    def cut(self, x, y, z):
        self.v.pop((x, y, z), None)

    def paint(self, pred, c):
        for k in list(self.v):
            if pred(*k):
                self.v[k] = c

    def front_y(self, x, z):
        ys = [y for (a, y, b) in self.v if a == x and b == z]
        return min(ys) if ys else None

    def mirror_x(self, fn):
        """Call fn(sign) for both sides."""
        for s in (-1, 1):
            fn(s)


def chamfer(g, x0, x1, y0, y1, z0, z1):
    """Knock the four vertical corner columns off a box (a rounder block)."""
    for z in range(z0, z1 + 1):
        for x in (x0, x1):
            for y in (y0, y1):
                g.cut(x, y, z)


def disc_front(g, cx, cz, rings, y, plane="xz"):
    """A flat disc of concentric rings standing on the front (-y) at depth y.
    rings: [(radius, colour), ...] outermost first."""
    R = rings[0][0]
    for x in range(int(cx - R - 1), int(cx + R + 2)):
        for z in range(int(cz - R - 1), int(cz + R + 2)):
            d = math.hypot(x - cx, z - cz)
            col = None
            for r, c in rings:
                if d <= r:
                    col = c
            if col is not None:
                g.put(x, y, z, col)


def pattern_front(g, rows, palette, x_left, z_top, y):
    """Pixel art on the front plane: rows top to bottom, '.' is empty."""
    for r, line in enumerate(rows):
        for i, ch in enumerate(line):
            if ch != ".":
                g.put(x_left + i, y, z_top - r, palette[ch])


# ---------------------------------------------------------------- the body plan
#
# z  0      cross-plank foot          x / y -4..4, 3 wide
# z  1..4   post                      3 x 3
# z  5..12  torso                     x -4..4, y -2..2 (corners chamfered)
# z 10..11  arms out to x = +-6; fists x = +-7..8, z 9..12
# z 13..17  head                      x -2..2, y -2..2 (front face y = -2)
# z 18..    hat / crown / helmet (per design)
# Front is -y. A detail "proud" of the torso or head front sits at y = -3.

TORSO = (-4, 4, -2, 2, 5, 12)
HEAD = (-2, 2, -2, 2, 13, 17)
CHEST = 9  # centre height of the chest emblem


def base(g, P, arms=True, fists=True, head=True):
    wood, wood_d = P["wood"], P["wood_d"]
    g.box(-4, 4, -1, 1, 0, 0, wood)
    g.box(-1, 1, -4, 4, 0, 0, wood)
    for s in (-1, 1):  # darker plank ends
        g.box(4 * s, 4 * s, -1, 1, 0, 0, wood_d)
        g.box(-1, 1, 4 * s, 4 * s, 0, 0, wood_d)
    g.box(-1, 1, -1, 1, 1, 4, wood_d)

    x0, x1, y0, y1, z0, z1 = TORSO
    g.box(x0, x1, y0, y1, z0, z1, P["body"])
    chamfer(g, x0, x1, y0, y1, z0, z1)
    # straw courses: a darker row every third layer
    g.paint(lambda x, y, z: z0 <= z <= z1 and (z - z0) % 3 == 2 and abs(x) <= 4 and abs(y) <= 2, P["body_d"])
    if arms:
        for s in (-1, 1):
            g.box(5 * s, 6 * s, -1, 1, 10, 11, P.get("arm", P["body"]))
            if fists:
                g.box(7 * s, 8 * s, -1, 1, 9, 12, P.get("fist", P["body"]))
    if head:
        x0, x1, y0, y1, z0, z1 = HEAD
        g.box(x0, x1, y0, y1, z0, z1, P.get("head", P["body"]))
        g.cut(-2, 2, 17)
        g.cut(2, 2, 17)
        g.cut(-2, -2, 17)
        g.cut(2, -2, 17)


def eyes(g, c, z=15, xs=(-1, 1), y=-2):
    for x in xs:
        g.put(x, y, z, c)


def cuffs(g, c):
    for s in (-1, 1):
        g.box(6 * s, 6 * s, -1, 1, 10, 11, c)


def ring(g, z, c, half_x=4, half_y=2):
    """A band one voxel proud of a box of half-size (half_x, half_y) at height z."""
    for x in range(-half_x - 1, half_x + 2):
        for y in range(-half_y - 1, half_y + 2):
            ex, ey = abs(x) == half_x + 1, abs(y) == half_y + 1
            if (ex or ey) and not (ex and ey):
                g.put(x, y, z, c)


def straw_hat(g, P, band):
    g.box(-4, 4, -4, 4, 18, 18, P["hat"])
    chamfer(g, -4, 4, -4, 4, 18, 18)
    g.box(-2, 2, -2, 2, 19, 20, P["hat_d"])
    chamfer(g, -2, 2, -2, 2, 19, 20)
    g.paint(lambda x, y, z: z == 19 and (abs(x) == 2 or abs(y) == 2), band)
    g.put(0, 0, 21, P["hat"])


def target(g, outer, inner, z=CHEST, y=-3):
    disc_front(g, 0, z, [(3.5, inner), (2.5, outer), (1.5, inner), (0.75, outer)], y)


# ---------------------------------------------------------------- designs

RED = rgb(232, 48, 52)
WHITE = rgb(248, 246, 240)
BLACK = rgb(34, 30, 40)
GOLD = rgb(255, 200, 56)
GOLD_D = rgb(214, 150, 30)

STRAW = dict(body=rgb(232, 200, 120), body_d=rgb(204, 166, 88), wood=rgb(138, 84, 50), wood_d=rgb(104, 60, 36),
             hat=rgb(240, 214, 146), hat_d=rgb(220, 188, 116))


def d_straw(g):
    """The basic one: straw, a sun hat with a red band, a red and white target."""
    base(g, STRAW)
    eyes(g, BLACK)
    straw_hat(g, STRAW, RED)
    target(g, RED, WHITE)


def d_rope(g):
    """Golden straw bound with rope, a hachimaki headband, a blue target."""
    P = dict(STRAW, body=rgb(242, 204, 100), body_d=rgb(216, 168, 64))
    rope = rgb(250, 240, 214)
    base(g, P)
    for z in (6, 11):
        ring(g, z, rope)
    cuffs(g, rope)
    eyes(g, BLACK)
    ring(g, 16, WHITE, 2, 2)
    g.put(0, -3, 16, RED)
    g.box(-1, -1, 3, 4, 14, 16, WHITE)  # headband tails
    g.box(1, 1, 3, 4, 13, 15, WHITE)
    g.box(-1, 1, -1, 1, 18, 18, P["body_d"])  # straw tuft
    g.put(0, 0, 19, P["body"])
    target(g, rgb(52, 140, 246), WHITE)


def d_wooden(g):
    """A polished wooden training post: iron bands, three pegs, a painted face."""
    P = dict(body=rgb(222, 138, 64), body_d=rgb(196, 112, 46), wood=rgb(120, 72, 44), wood_d=rgb(92, 52, 32),
             head=rgb(234, 156, 82), arm=rgb(176, 104, 50))
    base(g, P, fists=False)
    iron = rgb(126, 136, 156)
    for z in (5, 12):
        ring(g, z, iron)
    for s in (-1, 1):
        g.box(7 * s, 7 * s, -1, 0, 10, 11, iron)
    g.box(0, 0, -5, -3, 7, 7, P["arm"])  # low front peg
    g.put(0, -6, 7, iron)
    eyes(g, BLACK)
    for x in (-2, 2):
        g.put(x, -2, 16, BLACK)  # brows
    g.box(-1, 1, -2, -2, 14, 14, rgb(150, 66, 40))
    g.box(-1, 1, -1, 1, 18, 18, BLACK)  # topknot
    g.put(0, 0, 19, BLACK)
    g.put(0, 0, 20, RED)
    disc_front(g, 0, CHEST, [(2.5, GOLD), (1.5, rgb(150, 66, 40)), (0.75, GOLD)], -3)


def d_bamboo(g):
    """Green bamboo with pale nodes, a wide leaf kasa, a green target."""
    green, node = rgb(118, 212, 70), rgb(214, 240, 122)
    P = dict(body=green, body_d=green, wood=rgb(90, 164, 60), wood_d=rgb(70, 134, 46),
             head=rgb(134, 222, 84), arm=green, fist=rgb(134, 222, 84))
    base(g, P)
    for z in (5, 8, 12):
        ring(g, z, node)
    g.paint(lambda x, y, z: 1 <= z <= 4 and abs(x) <= 1 and abs(y) <= 1 and z == 3, node)
    eyes(g, BLACK)
    leaf, leaf_d = rgb(64, 196, 96), rgb(44, 160, 76)
    g.box(-5, 5, -5, 5, 18, 18, leaf_d)
    chamfer(g, -5, 5, -5, 5, 18, 18)
    g.box(-3, 3, -3, 3, 19, 19, leaf)
    chamfer(g, -3, 3, -3, 3, 19, 19)
    g.box(-1, 1, -1, 1, 20, 20, leaf_d)
    g.put(0, 0, 21, node)
    for s in (-1, 1):  # leaf sprigs at the shoulders
        g.put(5 * s, 0, 13, leaf)
        g.put(6 * s, 0, 14, leaf)
    target(g, rgb(36, 150, 70), WHITE)


SAKURA_FLOWER = [
    ".P.P.",
    "PPWPP",
    ".WYW.",
    "PPWPP",
    ".P.P.",
]


def d_sakura(g):
    """Cherry pink with white trim, a blossom crown and a sakura flower crest."""
    pink, pink_d = rgb(255, 160, 204), rgb(240, 118, 176)
    petal, yellow = rgb(255, 120, 182), rgb(255, 222, 70)
    P = dict(body=pink, body_d=pink_d, wood=rgb(124, 54, 72), wood_d=rgb(94, 38, 56),
             head=rgb(255, 200, 224), arm=pink, fist=rgb(255, 200, 224))
    base(g, P)
    for z in (5, 12):
        ring(g, z, WHITE)
    cuffs(g, WHITE)
    eyes(g, rgb(96, 30, 64))
    for x in (-2, 2):
        g.put(x, -2, 14, rgb(255, 120, 160))  # blush
    pattern_front(g, SAKURA_FLOWER, {"P": petal, "W": WHITE, "Y": yellow}, -2, CHEST + 2, -3)
    g.box(-1, 1, -1, 1, 18, 18, petal)  # flower on top
    g.put(0, 0, 18, yellow)
    for x, y in ((-2, -2), (2, -2), (-2, 2), (2, 2)):
        g.put(x, y, 18, WHITE)
    g.put(0, 0, 19, petal)
    for s in (-1, 1):
        g.put(8 * s, 0, 13, petal)  # petals off the fists


def d_ninja(g):
    """Navy wraps, a red obi and scarf, an eye slit, a silver shuriken."""
    navy, navy_d = rgb(56, 66, 128), rgb(40, 48, 98)
    red = rgb(240, 44, 66)
    P = dict(body=navy, body_d=navy_d, wood=rgb(70, 50, 44), wood_d=rgb(50, 36, 32),
             head=navy, arm=navy, fist=rgb(66, 78, 146))
    base(g, P)
    ring(g, 7, red)
    cuffs(g, red)
    g.box(-2, 2, -2, -2, 15, 15, rgb(248, 208, 164))  # eye slit
    eyes(g, BLACK)
    g.box(-1, 1, -3, -3, 16, 16, rgb(206, 216, 232))  # forehead plate
    g.put(0, -3, 16, rgb(150, 160, 182))
    ring(g, 13, red, 2, 2)  # scarf
    g.box(1, 1, 3, 3, 9, 12, red)
    g.box(2, 2, 4, 4, 7, 10, red)
    star = ["..S..", ".SSS.", "SSKSS", ".SSS.", "..S.."]
    pattern_front(g, star, {"S": rgb(216, 224, 238), "K": BLACK}, -2, CHEST + 2, -3)


def d_samurai(g):
    """Red lacquer armour laced in gold, shoulder plates, a kabuto with a gold crest."""
    red, red_d = rgb(226, 44, 48), rgb(180, 28, 36)
    P = dict(body=red, body_d=GOLD_D, wood=rgb(62, 44, 50), wood_d=rgb(42, 30, 34),
             head=rgb(248, 208, 164), arm=BLACK, fist=red)
    base(g, P)
    ring(g, 5, BLACK)
    for s in (-1, 1):  # sode
        g.box(5 * s, 6 * s, -2, 2, 11, 12, red)
        g.box(5 * s, 6 * s, -2, 2, 12, 12, GOLD)
    # kabuto
    g.box(-3, 3, -3, 3, 17, 18, BLACK)
    chamfer(g, -3, 3, -3, 3, 17, 18)
    g.box(-2, 2, -2, 2, 19, 19, BLACK)
    g.put(0, 0, 20, GOLD)
    for s in (-1, 1):
        g.box(3 * s, 3 * s, -1, 2, 14, 16, BLACK)
        g.box(3 * s, 3 * s, -1, 2, 14, 14, GOLD)
    pattern_front(g, ["G.....G", "GG...GG", ".GGGGG."], {"G": GOLD}, -3, 21, -4)
    g.put(0, -4, 18, RED)
    g.box(-2, 2, -3, -3, 13, 13, red_d)  # menpo
    g.put(0, -3, 13, WHITE)
    eyes(g, BLACK)
    disc_front(g, 0, CHEST, [(2.5, GOLD), (1.5, red_d), (0.75, GOLD)], -3)


def d_oni(g):
    """A blue oni: gold horns, white mane, glowing eyes, fangs, a tiger-stripe belt."""
    blue, blue_d = rgb(72, 140, 248), rgb(48, 106, 218)
    yel = rgb(255, 210, 40)
    P = dict(body=blue, body_d=blue, wood=rgb(66, 40, 72), wood_d=rgb(46, 26, 52),
             head=blue, arm=blue, fist=rgb(96, 162, 255))
    base(g, P)
    for z in (5, 6):
        ring(g, z, yel)
    g.paint(lambda x, y, z: 5 <= z <= 6 and (abs(x) == 5 or abs(y) == 3) and (x + y + z) % 3 == 0, BLACK)
    cuffs(g, yel)
    g.box(-3, 3, -1, 3, 18, 18, WHITE)  # mane
    g.box(-2, 2, 1, 3, 19, 19, WHITE)
    for s in (-1, 1):
        g.box(2 * s, 2 * s, -1, -1, 18, 19, GOLD)
        g.box(3 * s, 3 * s, -1, -1, 20, 21, GOLD)
        g.put(3 * s, -1, 22, WHITE)
    g.box(-2, 2, -3, -3, 16, 16, blue_d)  # brow
    for x in (-1, 1):
        g.put(x, -2, 15, rgb(255, 238, 80))
    g.box(-1, 1, -2, -2, 13, 13, rgb(122, 20, 44))
    for x in (-1, 1):
        g.put(x, -3, 13, WHITE)
        g.put(x, -3, 12, WHITE)
    flame = ["..R..", ".RRR.", ".ROR.", "RROOR", ".ROR."]
    pattern_front(g, flame, {"R": rgb(244, 50, 62), "O": rgb(255, 164, 40)}, -2, CHEST + 2, -3)


def d_celestial(g):
    """The top pad: white and gold, cyan gems, small gold wings, a crown and a halo."""
    white, cyan = rgb(252, 248, 238), rgb(80, 230, 255)
    P = dict(body=white, body_d=GOLD, wood=GOLD, wood_d=GOLD_D, head=white, arm=white, fist=GOLD)
    base(g, P)
    for z in (5, 12):
        ring(g, z, GOLD)
    cuffs(g, cyan)
    for s in (-1, 1):  # wings on the back
        g.box(2 * s, 4 * s, 3, 3, 9, 11, GOLD)
        g.box(3 * s, 6 * s, 3, 3, 11, 13, rgb(255, 230, 124))
        g.box(5 * s, 7 * s, 3, 3, 13, 14, GOLD)
    eyes(g, cyan)
    g.box(-1, 1, -3, -3, 16, 16, GOLD)
    g.put(0, -3, 16, cyan)
    g.box(-2, 2, -2, 2, 18, 18, GOLD)  # crown
    for x, y in ((-2, -2), (0, -2), (2, -2), (-2, 2), (2, 2), (-2, 0), (2, 0), (0, 2)):
        g.put(x, y, 19, GOLD)
    g.put(0, -2, 20, cyan)
    for x in range(-4, 5):
        for y in range(-4, 5):
            if 2.6 <= math.hypot(x, y) <= 3.6:
                g.put(x, y, 22, rgb(255, 238, 140))
    disc_front(g, 0, CHEST, [(3.5, GOLD), (2.5, rgb(255, 238, 140)), (1.5, cyan), (0.75, WHITE)], -3)
    for x, z in ((-4, CHEST), (4, CHEST), (0, 5)):
        g.put(x, -4, z, GOLD)


DESIGNS = {
    "Straw": d_straw,
    "Rope": d_rope,
    "Wooden": d_wooden,
    "Bamboo": d_bamboo,
    "Sakura": d_sakura,
    "Ninja": d_ninja,
    "Samurai": d_samurai,
    "Oni": d_oni,
    "Celestial": d_celestial,
}


# ---------------------------------------------------------------- atlas + mesh

def draw_cell(img, x0, y0, c):
    """One face: flat colour edge to edge (no border lines, so neighbouring
    blocks read as one continuous surface) with a soft classic stud."""
    s = CELL
    img[y0:y0 + s, x0:x0 + s] = c
    a, b = 10, 22  # stud square
    img[y0 + a + 1:y0 + b + 1, x0 + a + 1:x0 + b + 1] = shade(c, 0.9)   # soft cast shadow
    img[y0 + a:y0 + b, x0 + a:x0 + b] = mix(c, (1, 1, 1), 0.05)
    img[y0 + a:y0 + a + 1, x0 + a:x0 + b] = mix(c, (1, 1, 1), 0.32)  # lit top edge
    img[y0 + a:y0 + b, x0 + a:x0 + a + 1] = mix(c, (1, 1, 1), 0.22)  # lit left edge
    img[y0 + b - 1:y0 + b, x0 + a:x0 + b] = shade(c, 0.84)
    img[y0 + a:y0 + b, x0 + b - 1:x0 + b] = shade(c, 0.86)


def write_png(path, img):
    import struct
    import zlib
    h, w, _ = img.shape
    data = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    raw = b"".join(b"\x00" + data[y].tobytes() for y in range(h))

    def chunk(tag, payload):
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", zlib.crc32(tag + payload) & 0xFFFFFFFF)

    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)))
        f.write(chunk(b"IDAT", zlib.compress(raw, 9)))
        f.write(chunk(b"IEND", b""))


FACES = {
    (1, 0, 0): [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)],
    (-1, 0, 0): [(0, 1, 0), (0, 0, 0), (0, 0, 1), (0, 1, 1)],
    (0, 1, 0): [(1, 1, 0), (0, 1, 0), (0, 1, 1), (1, 1, 1)],
    (0, -1, 0): [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)],
    (0, 0, 1): [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)],
    (0, 0, -1): [(0, 1, 0), (1, 1, 0), (1, 0, 0), (0, 0, 0)],
}


def build(name, out_dir):
    g = G()
    DESIGNS[name](g)
    final = {}
    for (x, y, z), c in g.v.items():
        final[(x, y, z)] = tuple(round(v, 4) for v in c)  # no per-block noise: one flat surface

    colours = sorted(set(final.values()))
    index = {c: n for n, c in enumerate(colours)}
    per_row = math.ceil(math.sqrt(len(colours)))
    size = 1
    while size < per_row * CELL:
        size *= 2
    per_row = size // CELL
    img = np.zeros((size, size, 3), dtype=np.float32)
    for c, n in index.items():
        draw_cell(img, (n % per_row) * CELL, (n // per_row) * CELL, c)
    os.makedirs(out_dir, exist_ok=True)
    atlas_path = os.path.join(out_dir, f"{name}_atlas.png")
    write_png(atlas_path, img)

    verts, faces, uvs = [], [], []
    min_z = min(z for (_, _, z) in final)
    inset = 0.75 / size
    for (x, y, z), c in final.items():
        n = index[c]
        u0 = (n % per_row) * CELL / size + inset
        u1 = ((n % per_row) + 1) * CELL / size - inset
        v1 = 1 - (n // per_row) * CELL / size - inset
        v0 = 1 - ((n // per_row) + 1) * CELL / size + inset
        quad_uv = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        for d, corners in FACES.items():
            if (x + d[0], y + d[1], z + d[2]) in final:
                continue
            b = len(verts)
            for cx, cy, cz in corners:
                verts.append(((x + cx - 0.5) * VOXEL, (y + cy - 0.5) * VOXEL, (z - min_z + cz) * VOXEL))
            faces.append((b, b + 1, b + 2, b + 3))
            uvs.extend(quad_uv)

    mesh = bpy.data.meshes.new(f"{name}Dummy")
    mesh.from_pydata(verts, [], faces)
    uv = mesh.uv_layers.new(name="UVMap")
    for li, loop in enumerate(mesh.loops):
        uv.data[li].uv = uvs[loop.vertex_index]
    mesh.update()
    ob = bpy.data.objects.new(f"{name}Dummy", mesh)
    bpy.context.scene.collection.objects.link(ob)

    mat = bpy.data.materials.new(f"{name}DummyMat")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(atlas_path)
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.6
    ob.data.materials.append(mat)

    xs = [k[0] for k in final]
    stats = {"name": name, "voxels": len(final), "tris": len(faces) * 2, "colours": len(colours),
             "atlas": size, "size_studs": [round(v, 2) for v in ob.dimensions],
             "symmetric_x": all((-x, y, z) in final for (x, y, z) in final),
             "x_range": [min(xs), max(xs)]}
    return ob, stats


def render(ob, out_dir, name):
    from mathutils import Vector
    s = bpy.context.scene
    s.render.engine = "BLENDER_WORKBENCH"
    s.render.resolution_x = 520
    s.render.resolution_y = 640
    s.view_settings.view_transform = "Standard"
    sh = s.display.shading
    sh.light = "STUDIO"
    sh.color_type = "TEXTURE"
    sh.show_cavity = False
    sh.show_specular_highlight = True
    if s.world is None:
        s.world = bpy.data.worlds.new("W")
    s.world.color = (0.82, 0.86, 0.9)
    for o in s.objects:
        if o.type == "MESH":
            o.hide_render = o is not ob
    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 70
    cam = bpy.data.objects.new("Cam", cam_data)
    s.collection.objects.link(cam)
    s.camera = cam
    dims = ob.dimensions
    ctr = Vector((0, 0, dims.z / 2))
    dist = max(dims.z, dims.x) * 3.0
    for v, d in {"front": Vector((0, -1, 0.22)), "three_quarter": Vector((0.75, -1, 0.45)), "back": Vector((0.3, 1, 0.3))}.items():
        cam.location = ctr + d.normalized() * dist
        cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = os.path.join(out_dir, f"{name}_{v}.png")
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)


def export(ob, out_dir, name):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(out_dir, f"{name}Dummy.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_yup=True,
                              export_draco_mesh_compression_enable=False)
    bpy.ops.export_scene.fbx(filepath=os.path.join(out_dir, f"{name}Dummy.fbx"), use_selection=True,
                             apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                             add_leaf_bones=False, bake_anim=False, path_mode="COPY", embed_textures=True)


def main():
    import json
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_root = argv[0] if argv else os.path.join(os.path.dirname(__file__), "out")
    names = argv[1:] or list(DESIGNS)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in names:
        out_dir = os.path.join(out_root, name)
        ob, stats = build(name, out_dir)
        render(ob, out_dir, name)
        export(ob, out_root, name)
        with open(os.path.join(out_dir, f"{name}_stats.json"), "w") as f:
            json.dump(stats, f, indent=1)
        print("DUMMY", json.dumps(stats))


main()
