"""Voxel "stud" eggs for Anime Aura Walls (all three worlds plus the paid Celestial egg).

Every egg is a grid of small cubes. Each visible cube face shows one embossed
stud from a generated texture atlas, so the eggs match the stud UI.

Run headless:
  blender -b --factory-startup --python tools/eggs/build_eggs.py -- <out_dir> [EggId ...]

Writes, per egg:
  <out>/<Egg>Egg.glb            mesh + embedded texture, 1 unit = 1 stud (top level: the approved upload folder)
  <out>/<Egg>Egg.fbx            same, FBX
  <out>/<Egg>/<Egg>_atlas.png   the stud atlas
  <out>/<Egg>/<Egg>_front.png, _three_quarter.png, _back.png   review renders
"""

import math
import os
import struct
import sys
import zlib

import bpy
import numpy as np

# ---------------------------------------------------------------- sizes

H = 26                 # body height in voxels (40 = the first, finer version)
S = H / 40.0           # design scale: distances below were authored at H = 40
VOXEL = 7.0 / H        # body is 7 studs tall
R = 0.355 * H          # max radius in voxels
TAPER = 0.13           # >0 makes the bottom wider than the top
N = 2 * math.ceil(R) + 9   # odd, so the egg is centred on a voxel column
CELL = 32              # atlas cell size in px


def sv(n, lo=1):
    """A voxel distance authored at H = 40, scaled to this H."""
    return max(lo, int(round(n * S)))


def egg_radius(zc):
    """Radius of the body at voxel-centre height zc (0..H)."""
    u = 2.0 * zc / H - 1.0
    if abs(u) >= 1:
        return 0.0
    return R * math.sqrt(1 - u * u) * (1 - TAPER * u)


def h01(x, y, z, salt=0):
    v = (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (salt * 2654435761)
    v = (v ^ (v >> 13)) * 1274126177
    return ((v ^ (v >> 16)) & 0xFFFF) / 65535.0


def rgb(r, g, b):
    return (r / 255.0, g / 255.0, b / 255.0)


# ---------------------------------------------------------------- grid

class Grid:
    """Voxel colours. Index (i, j, k) with k up. Centre coords: x = i - c, y = j - c."""

    def __init__(self):
        self.c = (N - 1) / 2.0
        self.vox = {}  # (i,j,k) -> colour tuple

    def xyz(self, i, j, k):
        return i - self.c, j - self.c, k + 0.5

    def inside(self, i, j, k):
        x, y, z = self.xyz(i, j, k)
        return math.hypot(x, y) <= egg_radius(z)

    def body(self):
        for k in range(H):
            for i in range(N):
                for j in range(N):
                    if self.inside(i, j, k):
                        self.vox[(i, j, k)] = None

    def shell(self):
        """Body voxels with an empty 6-neighbour (the visible ones)."""
        out = []
        for (i, j, k) in self.vox:
            for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
                if (i + d[0], j + d[1], k + d[2]) not in self.vox:
                    out.append((i, j, k))
                    break
        return out

    def surface_info(self, i, j, k):
        """theta (0 = front, -Y; increasing to +X), t (0 bottom .. 1 top)."""
        x, y, z = self.xyz(i, j, k)
        theta = math.atan2(x, -y)
        return theta, z / H

    def outward(self, i, j, k):
        """Unit outward normal of the ellipsoid-ish body at a voxel."""
        x, y, z = self.xyz(i, j, k)
        eps = 0.5
        r = math.hypot(x, y) or 1e-6
        dr = (egg_radius(z + eps) - egg_radius(z - eps)) / (2 * eps)
        n = (x / r, y / r, -dr)
        L = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2)
        return (n[0] / L, n[1] / L, n[2] / L)

    def raise_out(self, i, j, k, colour, steps=1, horizontal=False):
        """Coat a voxel outward by whole layers: fill each empty neighbour that faces
        away from the body. Gives the clean one-block relief of the reference."""
        front = [(i, j, k)]
        for _ in range(steps):
            nxt = []
            for (a, b, c) in front:
                n = self.outward(a, b, c)
                for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
                    if horizontal and d[2] != 0:
                        continue
                    if d[0] * n[0] + d[1] * n[1] + d[2] * n[2] < 0.45:
                        continue
                    key = (a + d[0], b + d[1], c + d[2])
                    if key not in self.vox:
                        self.vox[key] = colour
                        nxt.append(key)
            front = nxt

    def put(self, i, j, k, colour):
        self.vox[(i, j, k)] = colour

    def top_k(self, i, j):
        ks = [k for (a, b, k) in self.vox if a == i and b == j]
        return max(ks) if ks else None


def tangent_coords(g, centre_theta, centre_t, i, j, k):
    """Local 2D coords (a right, b up) in voxels of a shell voxel around a surface point."""
    zc = centre_t * H
    rc = egg_radius(zc)
    cx, cy = math.sin(centre_theta) * rc, -math.cos(centre_theta) * rc
    x, y, z = g.xyz(i, j, k)
    dx, dy, dz = x - cx, y - cy, z - zc
    # tangent right (increasing theta) and up
    ex = (math.cos(centre_theta), math.sin(centre_theta), 0.0)
    a = dx * ex[0] + dy * ex[1]
    b = dz
    # reject the far side
    nx, ny = math.sin(centre_theta), -math.cos(centre_theta)
    depth = dx * nx + dy * ny
    return a, b, depth


def stamp(g, shell, pattern, palette, centre_theta, centre_t, raise_steps=1, scale=1.0):
    """Paint a pixel-art pattern onto the surface. pattern rows top->bottom, '.' = skip."""
    rows = len(pattern)
    cols = len(pattern[0])
    for (i, j, k) in shell:
        a, b, depth = tangent_coords(g, centre_theta, centre_t, i, j, k)
        if abs(depth) > 3:
            continue
        col = int(math.floor(a / scale + cols / 2.0))
        row = int(math.floor(rows / 2.0 - b / scale))
        if 0 <= row < rows and 0 <= col < cols:
            ch = pattern[row][col]
            if ch == ".":
                continue
            colour = palette[ch]
            if raise_steps:
                g.vox[(i, j, k)] = colour
                g.raise_out(i, j, k, colour, raise_steps)
            else:
                g.vox[(i, j, k)] = colour


def upright(g, pattern, palette, thick, x_off=0):
    """Stand a pixel-art pattern on top of the egg in the x-z plane, facing front.
    The bottom row rests on the egg; its columns are extended down to the surface."""
    ci = int(round(g.c))
    rows, cols = len(pattern), len(pattern[0])
    base = g.top_k(ci, ci) + 1
    j0 = ci - thick // 2
    for r, line in enumerate(pattern):
        k = base + (rows - 1 - r)
        for c, ch in enumerate(line):
            if ch == ".":
                continue
            i = ci - cols // 2 + c + x_off
            for j in range(j0, j0 + thick):
                g.put(i, j, k, palette[ch])
                if r == rows - 1:
                    kk = k - 1
                    while kk > 0 and (i, j, kk) not in g.vox:
                        g.put(i, j, kk, palette[ch])
                        kk -= 1


# ---------------------------------------------------------------- designs

SAKURA = [
    "..P..",
    "PPpPP",
    "PpYpP",
    ".PPP.",
    ".P.P.",
]


def design_starter(g):
    cream = rgb(250, 241, 214)
    cream_top = rgb(255, 249, 232)
    cream_low = rgb(240, 224, 190)
    speck_a = rgb(255, 182, 200)
    speck_b = rgb(214, 180, 140)
    shell = g.shell()
    for (i, j, k) in g.vox:
        _, t = g.surface_info(i, j, k)
        g.vox[(i, j, k)] = cream_top if t > 0.78 else (cream_low if t < 0.18 else cream)
    for (i, j, k) in shell:
        _, t = g.surface_info(i, j, k)
        r = h01(i, j, k, 7)
        if 0.12 < t < 0.9 and r < 0.035:
            g.vox[(i, j, k)] = speck_a if h01(i, j, k, 3) < 0.5 else speck_b
    # a simple pink dotted band round the middle
    for (i, j, k) in shell:
        theta, t = g.surface_info(i, j, k)
        if abs(t * H - 0.46 * H) < 0.6:
            g.vox[(i, j, k)] = speck_a if int((theta + math.pi) / (2 * math.pi) * sv(32)) % 2 == 0 else cream


def design_blossom(g):
    pink_top = rgb(255, 214, 230)
    pink = rgb(255, 176, 208)
    pink_low = rgb(240, 128, 176)
    branch = rgb(122, 74, 58)
    branch_hi = rgb(156, 98, 74)
    petal = rgb(255, 250, 252)
    petal_pk = rgb(255, 204, 222)
    centre = rgb(255, 214, 92)
    leaf = rgb(126, 210, 110)
    leaf_dk = rgb(76, 166, 82)
    shell = g.shell()
    for (i, j, k) in g.vox:
        _, t = g.surface_info(i, j, k)
        g.vox[(i, j, k)] = pink_top if t > 0.7 else (pink_low if t < 0.25 else pink)
    # spiral branch (like a garland), raised one voxel
    band = []
    for (i, j, k) in shell:
        theta, t = g.surface_info(i, j, k)
        period = 13.0 * S
        s = (t * H - (theta / (2 * math.pi)) * period) % period
        if 0.1 < t < 0.86 and s < 1.25:
            band.append((i, j, k))
    for (i, j, k) in band:
        col = branch_hi if h01(i, j, k, 5) < 0.35 else branch
        g.vox[(i, j, k)] = col
        g.raise_out(i, j, k, col, 1)
    # flowers along and around the branch
    flowers = [(-0.35, 0.36), (0.95, 0.5), (2.2, 0.64), (-1.6, 0.6), (2.9, 0.28),
               (-2.6, 0.42), (1.5, 0.22), (-0.9, 0.18)]
    pal = {"P": petal, "p": petal_pk, "Y": centre}
    for th, t in flowers:
        stamp(g, g.shell(), SAKURA, pal, th, t, raise_steps=1)
    # topper: an upright sakura sprig standing on the top, facing front
    sprig = [
        "...P...",
        ".PPpPP.",
        "PPpYpPP",
        ".PYYYP.",
        "PPpYpPP",
        ".PP.PP.",
        "L..B..L",
        ".LLBLL.",
        "..BBB..",
    ]
    upright(g, sprig, {"P": petal, "p": petal_pk, "Y": centre, "B": branch, "L": leaf}, 2)


def design_shrine(g):
    white = rgb(250, 248, 244)
    white_lo = rgb(232, 228, 222)
    red = rgb(222, 56, 52)
    red_dk = rgb(180, 36, 40)
    black = rgb(40, 34, 40)
    straw = rgb(236, 200, 120)
    straw_dk = rgb(196, 152, 82)
    paper = rgb(255, 255, 255)
    gold = rgb(255, 204, 64)
    shell = g.shell()
    rope_t = 0.66
    for (i, j, k) in g.vox:
        _, t = g.surface_info(i, j, k)
        if t > rope_t:
            g.vox[(i, j, k)] = white
        elif t < 0.13:
            g.vox[(i, j, k)] = black
        elif t < 0.18:
            g.vox[(i, j, k)] = red_dk
        else:
            g.vox[(i, j, k)] = red
    # shimenawa rope: raised twisted band
    for (i, j, k) in shell:
        theta, t = g.surface_info(i, j, k)
        if abs(t * H - rope_t * H) < 1.1:
            a = int((theta + math.pi) / (2 * math.pi) * sv(64))
            col = straw if (a + k) % 2 == 0 else straw_dk
            g.vox[(i, j, k)] = col
            g.raise_out(i, j, k, col, 1, horizontal=True)
    # shide paper zigzags hanging under the rope
    zig = [
        "PPPP",
        "PPP.",
        ".PPP",
        "PPP.",
        ".PP.",
    ]
    for n in range(6):
        th = -math.pi + (n + 0.5) * (2 * math.pi / 6)
        stamp(g, g.shell(), zig, {"P": paper}, th, rope_t - 0.17, raise_steps=1)
    # gold dots below the white (shrine trim)
    for (i, j, k) in g.shell():
        theta, t = g.surface_info(i, j, k)
        if abs(t * H - 0.155 * H) < 0.5 and int((theta + math.pi) / (2 * math.pi) * sv(24)) % 2 == 0:
            g.vox[(i, j, k)] = gold
    # topper: a small torii gate (kasagi with upturned ends, plaque, nuki, posts)
    torii = [
        "K.........K",
        "KKKKKKKKKKK",
        ".RRRRRRRRR.",
        "..R.GGG.R..",
        "RRRRRRRRRRR",
        "..R.....R..",
        "..R.....R..",
        "..D.....D..",
    ]
    upright(g, torii, {"K": black, "R": red, "G": gold, "D": red_dk}, 2)


def design_shogun(g):
    lacquer = rgb(46, 48, 86)
    lacquer_lo = rgb(34, 34, 62)
    helm = rgb(32, 32, 50)
    gold = rgb(255, 206, 72)
    gold_dk = rgb(222, 160, 40)
    lace = rgb(222, 44, 56)
    sun = rgb(236, 52, 60)
    helm_t = 0.6
    for (i, j, k) in g.vox:
        _, t = g.surface_info(i, j, k)
        g.vox[(i, j, k)] = helm if t > helm_t else (lacquer_lo if t < 0.16 else lacquer)
    shell = g.shell()
    # lamellar armour: gold trim every 7 rows, red lacing stitches between
    for (i, j, k) in shell:
        theta, t = g.surface_info(i, j, k)
        if 0.08 < t < helm_t - 0.05:
            row = k % sv(7)
            a = int((theta + math.pi) / (2 * math.pi) * sv(36))
            if row == 0:
                g.vox[(i, j, k)] = gold
            elif row == sv(7) // 2 and a % 3 == 0:
                g.vox[(i, j, k)] = lace
    # helmet ridges (suji)
    for (i, j, k) in shell:
        theta, t = g.surface_info(i, j, k)
        if helm_t + 0.04 < t < 0.95:
            a = (theta + math.pi) / (2 * math.pi) * 8
            if abs(a - round(a)) < 0.09:
                g.vox[(i, j, k)] = gold_dk
    # helmet brim: a clean gold ring two blocks proud, dark band under it
    for (i, j, k) in g.shell():
        _, t = g.surface_info(i, j, k)
        dz = t * H - helm_t * H
        if -0.5 <= dz < 0.5 + sv(1):
            g.vox[(i, j, k)] = gold
            g.raise_out(i, j, k, gold, sv(2), horizontal=True)
        elif -0.5 - sv(2) <= dz < -0.5:
            g.vox[(i, j, k)] = helm
            g.raise_out(i, j, k, helm, 1, horizontal=True)
    # red sun mon on the front of the armour, inside a gold ring
    sun_pat = [
        ".GGG.",
        "GRRRG",
        "GRRRG",
        "GRRRG",
        ".GGG.",
    ]
    stamp(g, g.shell(), sun_pat, {"R": sun, "G": gold}, 0.0, 0.33, raise_steps=1)
    # crescent maedate: a solid gold plate in front of the helmet, horns past the top
    ci = g.c
    zc = int(H * (helm_t + 0.13))
    front_y = min(y for (i, j, k) in g.vox for (x, y, z) in [g.xyz(i, j, k)]
                  if abs(x) < sv(3) and zc - 1 <= k <= zc + sv(14))
    jf = int(round(front_y + ci)) - 1
    for xi in range(-sv(15), sv(15) + 1):
        for zi in range(0, sv(21)):
            inner = math.hypot(xi * 0.95, zi - 15.0 * S) < 14.5 * S
            outer = math.hypot(xi * 1.05, zi - 17.0 * S) < 13.8 * S
            if inner and not outer:
                i = int(math.floor(xi + ci + 0.5))
                col = gold if (xi * 7 + zi * 3) % 9 else gold_dk
                g.put(i, jf, zc + zi, col)
                g.put(i, jf + 1, zc + zi, gold_dk)
    # small gold mount joining the crest to the helmet
    for zi in range(-1, 2):
        for xi in (-1, 0, 1):
            i = int(math.floor(xi + ci + 0.5))
            j = jf + 1
            while (i, j, zc + zi) not in g.vox and j < N:
                g.put(i, j, zc + zi, gold_dk)
                j += 1
    # gold knob on top
    ti = int(round(ci))
    b = g.top_k(ti, ti)
    g.put(ti, ti, b + 1, gold)
    for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        g.put(ti + di, ti + dj, b + 1, gold_dk)
    g.put(ti, ti, b + 2, gold)


DESIGNS = {
    "Starter": design_starter,
    "Blossom": design_blossom,
    "Shrine": design_shrine,
    "Shogun": design_shogun,
}


# ---------------------------------------------------------------- world 2 / 3 / paid designs

def _gradient(g, top, mid, low, t_top=0.72, t_low=0.22):
    for (i, j, k) in g.vox:
        _, t = g.surface_info(i, j, k)
        g.vox[(i, j, k)] = top if t > t_top else (low if t < t_low else mid)


def _band(g, t_mid, half, colour_fn, steps=1):
    """Raised horizontal band round the egg; colour_fn(theta, i, j, k) -> colour or None."""
    for (i, j, k) in g.shell():
        theta, t = g.surface_info(i, j, k)
        if abs(t * H - t_mid * H) < half:
            col = colour_fn(theta, i, j, k)
            if col is None:
                continue
            g.vox[(i, j, k)] = col
            if steps:
                g.raise_out(i, j, k, col, steps, horizontal=True)


def _specks(g, colours, rate, lo=0.1, hi=0.92, salt=17):
    for (i, j, k) in g.shell():
        _, t = g.surface_info(i, j, k)
        if lo < t < hi and h01(i, j, k, salt) < rate:
            g.vox[(i, j, k)] = colours[int(h01(i, j, k, salt + 1) * len(colours)) % len(colours)]


def design_cloud(g):
    sky_top = rgb(196, 226, 255)
    sky = rgb(150, 200, 255)
    sky_low = rgb(110, 168, 240)
    cloud = rgb(255, 255, 255)
    cloud_lo = rgb(226, 236, 250)
    _gradient(g, sky_top, sky, sky_low)
    # puffy cloud ring: a wavy raised band whose height bobs round the egg
    for (i, j, k) in g.shell():
        theta, t = g.surface_info(i, j, k)
        wave = 0.06 * math.cos(theta * 5)
        if 0.24 + wave < t < 0.36 + wave + 0.04 * max(0, math.cos(theta * 5)):
            col = cloud if h01(i, j, k, 4) < 0.7 else cloud_lo
            g.vox[(i, j, k)] = col
            g.raise_out(i, j, k, col, 1)
    # small drifting clouds up high
    puff = [
        ".CC.",
        "CCCC",
    ]
    for th, t in ((0.4, 0.66), (2.4, 0.6), (-1.9, 0.7)):
        stamp(g, g.shell(), puff, {"C": cloud}, th, t, raise_steps=1)
    topper = [
        "..CC...",
        ".CCCCC.",
        "CCCCCCC",
        ".cccccc",
    ]
    upright(g, topper, {"C": cloud, "c": cloud_lo}, 3)


def design_thunder(g):
    gold_top = rgb(255, 236, 120)
    gold = rgb(255, 214, 60)
    storm = rgb(70, 76, 110)
    storm_lo = rgb(48, 52, 80)
    bolt = rgb(255, 255, 220)
    cyan = rgb(120, 232, 255)
    for (i, j, k) in g.vox:
        _, t = g.surface_info(i, j, k)
        g.vox[(i, j, k)] = gold_top if t > 0.75 else (gold if t > 0.42 else (storm if t > 0.15 else storm_lo))
    # zig-zag lightning band on the boundary
    for (i, j, k) in g.shell():
        theta, t = g.surface_info(i, j, k)
        a = (theta + math.pi) / (2 * math.pi) * 10
        zig = abs((a % 1) - 0.5) * 2          # 0..1 triangle wave
        if abs(t - (0.38 + 0.08 * zig)) < 0.035:
            g.vox[(i, j, k)] = bolt
            g.raise_out(i, j, k, bolt, 1)
    _specks(g, [cyan], 0.03, lo=0.12, hi=0.36)
    topper = [
        "...BBB",
        "..BBB.",
        ".BBBBB",
        "...BB.",
        "..BB..",
        "..B...",
    ]
    upright(g, topper, {"B": gold}, 2)


def design_tempest(g):
    deep = rgb(70, 110, 230)
    blue = rgb(110, 160, 255)
    pale = rgb(170, 205, 255)
    wind = rgb(240, 250, 255)
    wind_c = rgb(140, 240, 255)
    _gradient(g, pale, blue, deep)
    # three swirling wind ribbons spiralling up
    for (i, j, k) in g.shell():
        theta, t = g.surface_info(i, j, k)
        period = 11.0 * S
        s = (t * H * 1.0 + (theta / (2 * math.pi)) * period * 3) % period
        if 0.1 < t < 0.9 and s < 1.3:
            col = wind if h01(i, j, k, 9) < 0.75 else wind_c
            g.vox[(i, j, k)] = col
            g.raise_out(i, j, k, col, 1)
    topper = [
        "WWWWWWW",
        ".WWWWW.",
        "..WWW..",
        "...W...",
        "..W....",
    ]
    upright(g, topper, {"W": wind}, 2)


def design_rift(g):
    violet_top = rgb(170, 110, 255)
    violet = rgb(120, 60, 200)
    violet_low = rgb(70, 30, 130)
    crack = rgb(120, 255, 240)
    crack_hi = rgb(220, 255, 250)
    _gradient(g, violet_top, violet, violet_low, t_top=0.75, t_low=0.25)
    # glowing cracks: random-walk lines across the surface
    shell = set(g.shell())
    for n in range(7):
        th = -math.pi + n * (2 * math.pi / 7) + 0.3
        t = 0.2 + 0.6 * h01(n, 3, 5, 21)
        for step in range(sv(20)):
            zc = t * H
            rc = egg_radius(zc)
            x, y = math.sin(th) * rc, -math.cos(th) * rc
            i, j, k = int(round(x + g.c)), int(round(y + g.c)), int(zc)
            best = None
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1):
                    if (i + di, j + dj, k) in shell:
                        best = (i + di, j + dj, k)
            if best:
                g.vox[best] = crack_hi if step % 4 == 0 else crack
            th += 0.12 * (1 if h01(n, step, 1, 22) < 0.5 else -0.6)
            t += 0.03 * (1 if h01(n, step, 2, 23) < 0.6 else -1)
            t = min(0.85, max(0.12, t))
    topper = [
        "..C..",
        ".CcC.",
        ".CcC.",
        "CCcCC",
        ".CCC.",
    ]
    upright(g, topper, {"C": crack, "c": crack_hi}, 2)


def design_eclipse(g):
    night = rgb(40, 34, 70)
    night_lo = rgb(26, 22, 48)
    night_top = rgb(60, 52, 100)
    gold = rgb(255, 206, 72)
    gold_dk = rgb(214, 150, 40)
    disc = rgb(16, 14, 28)
    _gradient(g, night_top, night, night_lo, t_top=0.78, t_low=0.2)
    _specks(g, [rgb(255, 240, 200)], 0.02)
    # gold ring band (two blocks proud)
    _band(g, 0.3, 0.6, lambda th, i, j, k: gold if int((th + math.pi) / (2 * math.pi) * sv(40)) % 3 else gold_dk, 1)
    # eclipse emblem on the front: dark disc in a gold corona
    sun = [
        "..GGG..",
        ".GDDDG.",
        "GDDDDDG",
        "GDDDDDG",
        "GDDDDDG",
        ".GDDDG.",
        "..GGG..",
    ]
    stamp(g, g.shell(), sun, {"G": gold, "D": disc}, 0.0, 0.58, raise_steps=1)
    topper = [
        ".GGG.",
        "GG...",
        "G....",
        "GG...",
        ".GGG.",
    ]
    upright(g, topper, {"G": gold}, 2)


def design_cosmos(g):
    teal = rgb(70, 230, 210)
    violet = rgb(110, 70, 220)
    deep = rgb(40, 30, 110)
    ring = rgb(255, 220, 120)
    ring_lo = rgb(230, 170, 80)
    for (i, j, k) in g.vox:
        _, t = g.surface_info(i, j, k)
        g.vox[(i, j, k)] = teal if t > 0.7 else (violet if t > 0.35 else deep)
    _specks(g, [rgb(255, 255, 255), rgb(255, 240, 160)], 0.05, lo=0.05, hi=0.95)
    # planet ring: a flat ring two blocks proud, slightly tilted
    for (i, j, k) in g.shell():
        theta, t = g.surface_info(i, j, k)
        tilt = 0.05 * math.sin(theta)
        if abs(t - (0.46 + tilt)) < 0.03:
            col = ring if int((theta + math.pi) * 6) % 2 else ring_lo
            g.vox[(i, j, k)] = col
            g.raise_out(i, j, k, col, sv(3), horizontal=True)
    topper = [
        "...S...",
        "..SSS..",
        "SSSSSSS",
        ".SSSSS.",
        "..S.S..",
    ]
    upright(g, topper, {"S": ring}, 2)


def design_celestial(g):
    cream_top = rgb(255, 252, 236)
    cream = rgb(255, 240, 200)
    gold_low = rgb(255, 200, 90)
    gold = rgb(255, 206, 72)
    gold_dk = rgb(220, 150, 40)
    white = rgb(255, 255, 255)
    _gradient(g, cream_top, cream, gold_low, t_top=0.7, t_low=0.2)
    _band(g, 0.2, 0.6, lambda th, i, j, k: gold, 1)
    # gold stars round the middle
    star = [
        "..S..",
        ".SSS.",
        "SSSSS",
        ".S.S.",
    ]
    for n in range(5):
        stamp(g, g.shell(), star, {"S": gold}, -math.pi + (n + 0.5) * (2 * math.pi / 5), 0.48, raise_steps=1)
    # little white wings on the sides
    wing = [
        "WWW.",
        "WWWW",
        ".WWW",
        "..WW",
    ]
    for th in (math.pi / 2, -math.pi / 2):
        stamp(g, g.shell(), wing, {"W": white}, th, 0.7, raise_steps=1)
    halo = [
        ".GGGGG.",
        "G.....G",
        ".GGGGG.",
    ]
    upright(g, halo, {"G": gold_dk}, 2)


DESIGNS.update({
    "Cloud": design_cloud,
    "Thunder": design_thunder,
    "Tempest": design_tempest,
    "Rift": design_rift,
    "Eclipse": design_eclipse,
    "Cosmos": design_cosmos,
    "Celestial": design_celestial,
})


# ---------------------------------------------------------------- atlas

def shade(c, f):
    return tuple(min(1.0, max(0.0, v * f)) for v in c)


def mix(c, d, t):
    return tuple(a + (b - a) * t for a, b in zip(c, d))


def draw_cell(img, x0, y0, c):
    """One studded face. img is HxWx3 float, origin top-left."""
    s = CELL
    img[y0:y0 + s, x0:x0 + s] = c
    edge = shade(c, 0.9)
    img[y0:y0 + 2, x0:x0 + s] = mix(c, (1, 1, 1), 0.18)       # lit top edge
    img[y0:y0 + s, x0:x0 + 2] = mix(c, (1, 1, 1), 0.10)       # lit left edge
    img[y0 + s - 2:y0 + s, x0:x0 + s] = edge                  # dark bottom edge
    img[y0:y0 + s, x0 + s - 2:x0 + s] = edge                  # dark right edge
    a, b = 9, 23  # stud square
    img[y0 + a + 1:y0 + b + 1, x0 + a + 1:x0 + b + 1] = shade(c, 0.80)  # cast shadow
    img[y0 + a:y0 + b, x0 + a:x0 + b] = mix(c, (1, 1, 1), 0.08)
    img[y0 + a:y0 + a + 2, x0 + a:x0 + b] = mix(c, (1, 1, 1), 0.6)
    img[y0 + a:y0 + b, x0 + a:x0 + a + 2] = mix(c, (1, 1, 1), 0.42)
    img[y0 + b - 2:y0 + b, x0 + a:x0 + b] = shade(c, 0.66)
    img[y0 + a:y0 + b, x0 + b - 2:x0 + b] = shade(c, 0.70)


def write_png(path, img):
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


# ---------------------------------------------------------------- mesh

FACES = {
    (1, 0, 0): [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)],
    (-1, 0, 0): [(0, 1, 0), (0, 0, 0), (0, 0, 1), (0, 1, 1)],
    (0, 1, 0): [(1, 1, 0), (0, 1, 0), (0, 1, 1), (1, 1, 1)],
    (0, -1, 0): [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)],
    (0, 0, 1): [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)],
    (0, 0, -1): [(0, 1, 0), (1, 1, 0), (1, 0, 0), (0, 0, 0)],
}


def build(name, out_dir):
    g = Grid()
    g.body()
    DESIGNS[name](g)

    # per-voxel colour noise like the reference's checker of shades
    final = {}
    for (i, j, k), c in g.vox.items():
        c = c or (1, 0, 1)
        r = h01(i, j, k, 11)
        f = 1.07 if r < 0.22 else (0.93 if r > 0.8 else 1.0)
        final[(i, j, k)] = tuple(round(v, 4) for v in shade(c, f))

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
    min_k = min(k for (_, _, k) in final)
    inset = 0.75 / size
    for (i, j, k), c in final.items():
        n = index[c]
        u0 = (n % per_row) * CELL / size + inset
        u1 = ((n % per_row) + 1) * CELL / size - inset
        v1 = 1 - (n // per_row) * CELL / size - inset
        v0 = 1 - ((n // per_row) + 1) * CELL / size + inset
        quad_uv = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        for d, corners in FACES.items():
            if (i + d[0], j + d[1], k + d[2]) in final:
                continue
            base = len(verts)
            for cx, cy, cz in corners:
                verts.append(((i + cx - g.c - 0.5) * VOXEL, (j + cy - g.c - 0.5) * VOXEL, (k - min_k + cz) * VOXEL))
            faces.append((base, base + 1, base + 2, base + 3))
            uvs.extend(quad_uv)

    mesh = bpy.data.meshes.new(f"{name}Egg")
    mesh.from_pydata(verts, [], faces)
    uv = mesh.uv_layers.new(name="UVMap")
    for li, loop in enumerate(mesh.loops):
        uv.data[li].uv = uvs[loop.vertex_index]
    mesh.update()
    ob = bpy.data.objects.new(f"{name}Egg", mesh)
    bpy.context.scene.collection.objects.link(ob)
    # weld shared corners so the surface is one closed shell per colour boundary-free mesh
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.to_mesh(mesh)
    bm.free()

    mat = bpy.data.materials.new(f"{name}EggMat")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(atlas_path)
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.6
    ob.data.materials.append(mat)

    tris = len(faces) * 2
    stats = {"name": name, "voxels": len(final), "faces": len(faces), "tris": tris,
             "colours": len(colours), "atlas": size,
             "size_studs": [round(v, 2) for v in ob.dimensions]}
    return ob, stats


# ---------------------------------------------------------------- review renders

def render(ob, out_dir, name):
    s = bpy.context.scene
    s.render.engine = "BLENDER_WORKBENCH"
    s.render.resolution_x = 520
    s.render.resolution_y = 640
    s.render.film_transparent = False
    s.view_settings.view_transform = "Standard"
    sh = s.display.shading
    sh.light = "STUDIO"
    sh.color_type = "TEXTURE"
    sh.show_cavity = False
    sh.show_object_outline = False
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
    from mathutils import Vector
    ctr = Vector((0, 0, dims.z / 2))
    dist = max(dims.z, dims.x) * 3.0
    views = {"front": Vector((0, -1, 0.22)), "three_quarter": Vector((0.75, -1, 0.45)), "back": Vector((0.2, 1, 0.3))}
    for v, d in views.items():
        cam.location = ctr + d.normalized() * dist
        cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = os.path.join(out_dir, f"{name}_{v}.png")
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)


def export(ob, out_dir, name):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(out_dir, f"{name}Egg.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_yup=True,
                              export_draco_mesh_compression_enable=False)
    bpy.ops.export_scene.fbx(filepath=os.path.join(out_dir, f"{name}Egg.fbx"), use_selection=True,
                             apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                             add_leaf_bones=False, bake_anim=False, path_mode="COPY", embed_textures=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_root = argv[0] if argv else os.path.join(os.path.dirname(__file__), "out")
    names = argv[1:] or list(DESIGNS)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import json
    for name in names:
        out_dir = os.path.join(out_root, name)
        ob, stats = build(name, out_dir)
        render(ob, out_dir, name)
        export(ob, out_root, name)
        with open(os.path.join(out_dir, f"{name}_stats.json"), "w") as f:
            json.dump(stats, f, indent=1)
        print("EGG", json.dumps(stats))


main()
