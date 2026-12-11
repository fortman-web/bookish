# Shared templates for Anime Aura Walls pets (stud-voxel box rig, see lib/studlib.py).
# Units: metres, Z up, front = -Y, left = +X. Each pet file sets NAME, STUDS, PALETTE, BONES, HEAD,
# build(K), CLIPS and PREVIEW; these helpers build the shared anatomy so every pet in the set matches.
#
# Palette jobs (same on every pet): L = light tops/caps, M = main (~70%), S = side steps,
# D = underside, plus EY eye, IR iris, WH shine, PK blush, NS nose. Accents are per pet.
import math

S, TAU = math.sin, math.tau
EASE = lambda u: u * u * (3 - 2 * u)

# ---------------------------------------------------------------- rigs

HP = (0, -0.40, 0.80)   # quadruped neck pivot (head scale 1.35 round it, as the approved fox)


def quad_rig(tail=3, horns=False):
    bones = [('root', (0, 0, 0), (0, 0, 0.3), None),
             ('body', (0, 0.05, 0.5), (0, 0.05, 0.8), 'root'),
             ('head', HP, (0, -0.40, 1.2), 'body')]
    if tail >= 1:
        bones.append(('tail1', (0, 0.45, 0.62), (0, 0.80, 0.66), 'body'))
    if tail >= 2:
        bones.append(('tail2', (0, 0.80, 0.66), (0, 0.98, 1.00), 'tail1'))
    if tail >= 3:
        bones.append(('tail3', (0, 0.98, 1.00), (0, 0.98, 1.36), 'tail2'))
    for s, sx in (('L', 1), ('R', -1)):
        bones += [(f'ear.{s}', (0.21 * sx, -0.55, 1.22), (0.24 * sx, -0.55, 1.50), 'head'),
                  (f'leg.{s}', (0.18 * sx, -0.24, 0.34), (0.18 * sx, -0.24, 0.0), 'body'),
                  (f'hind.{s}', (0.18 * sx, 0.30, 0.34), (0.18 * sx, 0.30, 0.0), 'body')]
    head = dict(scale=1.35, pivot=HP, bones=('head', 'ear.L', 'ear.R'))
    return bones, head


BIRD_HP = (0, -0.05, 0.93)


def bird_rig():
    bones = [('root', (0, 0, 0), (0, 0, 0.3), None),
             ('body', (0, 0.0, 0.5), (0, 0.0, 0.85), 'root'),
             ('head', (0, -0.05, 0.95), (0, -0.05, 1.4), 'body'),
             ('tail', (0, 0.40, 0.42), (0, 0.62, 0.34), 'body')]
    for s, sx in (('L', 1), ('R', -1)):
        bones += [(f'wing.{s}', (0.50 * sx, -0.2, 0.86), (0.50 * sx, 0.4, 0.86), 'body'),
                  (f'leg.{s}', (0.19 * sx, -0.10, 0.22), (0.19 * sx, -0.10, 0.0), 'root')]
    return bones, dict(scale=1.35, pivot=BIRD_HP, bones=('head',))


def chain_rig(points, head_pivot, head_scale=1.3, extra=()):
    """Serpents / fish: root -> seg1..segN along `points`, head on seg1."""
    bones = [('root', (0, 0, 0), (0, 0, 0.3), None)]
    parent = 'root'
    for i in range(len(points) - 1):
        n = f'seg{i + 1}'
        bones.append((n, points[i], points[i + 1], parent))
        parent = n
    bones.append(('head', head_pivot, (head_pivot[0], head_pivot[1] - 0.3, head_pivot[2] + 0.2), parent))
    bones += list(extra)
    names = ('head',) + tuple(b[0] for b in extra if b[3] == 'head')
    return bones, dict(scale=head_scale, pivot=head_pivot, bones=names)


# ---------------------------------------------------------------- face

def eyes(K, y, z, bone='head', dx=(0.09, 0.24), h=0.17, iris='IR', blush=True, look='cute'):
    """Front face at plane y (negative). Dark block, iris, 2 shines, proud of the face; blush below."""
    span = K.span
    x0, x1 = dx
    for sx in (1, -1):
        if look == 'angry':   # brow cuts the top inner corner
            span(y - 0.02, y, x0 * sx, x1 * sx, z, z + h * 0.8, 'EY', bone)
            span(y - 0.02, y, (x0 + 0.06) * sx, x1 * sx, z + h * 0.8, z + h, 'EY', bone)
        elif look == 'happy':  # closed ^ arcs
            span(y - 0.02, y, x0 * sx, x1 * sx, z + h * 0.45, z + h * 0.65, 'EY', bone)
            span(y - 0.02, y, (x0 + 0.03) * sx, (x1 - 0.03) * sx, z + h * 0.65, z + h * 0.85, 'EY', bone)
            if blush:
                span(y - 0.015, y, (x1 + 0.0) * sx, (x1 + 0.06) * sx, z - 0.10, z - 0.04, 'PK', bone)
            continue
        else:
            span(y - 0.02, y, x0 * sx, x1 * sx, z, z + h, 'EY', bone)
        span(y - 0.025, y - 0.02, (x0 + 0.03) * sx, (x1 - 0.04) * sx, z + 0.01, z + h * 0.42, iris, bone)
        span(y - 0.03, y - 0.02, (x1 - 0.08) * sx, (x1 - 0.03) * sx, z + h - 0.07, z + h - 0.02, 'WH', bone)
        span(y - 0.03, y - 0.02, (x0 + 0.025) * sx, (x0 + 0.045) * sx, z + 0.025, z + 0.045, 'WH', bone)
        if blush:
            span(y - 0.015, y, (x1 + 0.0) * sx, (x1 + 0.06) * sx, z - 0.10, z - 0.04, 'PK', bone)


# ---------------------------------------------------------------- quadruped

def quad(K, body=(-0.36, 0.46, 0.32, 0.30, 0.70), leg=0.34, snout='fox', ears='fox', tail='fox',
         chest=True, eye_look='cute', paws='L', nose='NS', ear_col='S'):
    """Fox-proportioned quadruped. body = (y0, y1, half_width, z0, z1)."""
    span, sym = K.span, K.sym
    y0, y1, w, z0, z1 = body
    span(y0 + 0.06, y1 - 0.06, -w + 0.08, w - 0.08, z0 - 0.06, z0, 'D', 'body')            # belly
    span(y0, y1, -w, w, z0, z1, 'M', 'body')                                                # core
    sym(y0 + 0.08, y1 - 0.08, w, w + 0.04, z0 + 0.06, z1 - 0.06, 'S', 'body')               # side step
    span(y0 + 0.06, y1 - 0.06, -w + 0.06, w - 0.06, z1, z1 + 0.06, 'L', 'body')             # back
    span(y0 + 0.18, y1 - 0.16, -w + 0.16, w - 0.16, z1 + 0.06, z1 + 0.09, 'L', 'body')      # back cap
    if chest:   # bib stepping forward
        span(y0 - 0.10, y0, -w + 0.04, w - 0.04, z0 + 0.04, z1 + 0.04, 'L', 'body')
        span(y0 - 0.16, y0 - 0.10, -w + 0.14, w - 0.14, z0 + 0.10, z1 - 0.06, 'L', 'body')
    # legs: short, paw wider than leg, toe grooves
    for sx, s in K.sides():
        for b, a0, a1 in ((f'leg.{s}', y0 + 0.04, y0 + 0.20), (f'hind.{s}', y1 - 0.24, y1 - 0.08)):
            span(a0, a1, (w - 0.22) * sx, (w - 0.06) * sx, 0.07, leg + 0.02, 'M', b)
            span(a0 - 0.04, a1 + 0.02, (w - 0.23) * sx, (w - 0.05) * sx, 0.0, 0.07, paws, b)
            for d in (0.05, 0.10, 0.15):
                dx = w - 0.23 + d + 0.01
                span(a0 - 0.05, a0 - 0.04, (dx - 0.006) * sx, (dx + 0.006) * sx, 0.0, 0.05, 'D', b)
        span(y1 - 0.32, y1 - 0.02, (w - 0.02) * sx, (w + 0.05) * sx, z0 + 0.04, z0 + 0.30, 'S', f'hind.{s}')  # haunch
    head_block(K, snout, eye_look, nose)
    ear(K, ears, ear_col)
    tail_shape(K, tail)


def head_block(K, snout='fox', eye_look='cute', nose='NS'):
    span, sym = K.span, K.sym
    span(-0.52, -0.36, -0.20, 0.20, 0.74, 0.86, 'M', 'head')       # neck
    span(-0.78, -0.34, -0.30, 0.30, 0.80, 1.20, 'M', 'head')       # skull
    span(-0.72, -0.40, -0.24, 0.24, 1.20, 1.26, 'L', 'head')       # crown
    sym(-0.70, -0.42, 0.30, 0.35, 0.84, 1.14, 'S', 'head')          # cheek step
    if snout == 'fox':
        span(-0.94, -0.78, -0.15, 0.15, 0.84, 0.97, 'M', 'head')
        span(-0.92, -0.78, -0.11, 0.11, 0.97, 1.00, 'L', 'head')
        span(-1.04, -0.94, -0.09, 0.09, 0.85, 0.95, 'M', 'head')
        span(-1.07, -1.04, -0.05, 0.05, 0.89, 0.95, nose, 'head')
    elif snout == 'dog':
        span(-0.92, -0.78, -0.17, 0.17, 0.82, 0.99, 'L', 'head')
        span(-0.95, -0.92, -0.07, 0.07, 0.92, 0.99, nose, 'head')
        span(-0.93, -0.90, -0.02, 0.02, 0.84, 0.92, 'D', 'head')
    elif snout == 'cat':
        span(-0.84, -0.78, -0.13, 0.13, 0.83, 0.96, 'L', 'head')
        span(-0.86, -0.84, -0.04, 0.04, 0.92, 0.96, nose, 'head')
    elif snout == 'bear':
        span(-0.90, -0.78, -0.16, 0.16, 0.82, 0.98, 'L', 'head')
        span(-0.93, -0.90, -0.10, 0.10, 0.86, 0.96, 'L', 'head')
        span(-0.95, -0.93, -0.06, 0.06, 0.91, 0.97, nose, 'head')
    elif snout == 'bunny':
        span(-0.82, -0.78, -0.12, 0.12, 0.84, 0.96, 'L', 'head')
        span(-0.84, -0.82, -0.04, 0.04, 0.93, 0.97, nose, 'head')
    eyes(K, -0.78, 0.98, look=eye_look)


def ear(K, kind, col='S'):
    span = K.span
    for sx, s in K.sides():
        b = f'ear.{s}'
        if kind == 'fox':
            rows = ((0.06, 0.36, 1.22, 1.30), (0.10, 0.36, 1.30, 1.38), (0.15, 0.35, 1.38, 1.45), (0.20, 0.34, 1.45, 1.51), (0.25, 0.33, 1.51, 1.55))
            inner = ((0.12, 0.30, 1.24, 1.32), (0.16, 0.30, 1.32, 1.40), (0.21, 0.30, 1.40, 1.46))
        elif kind == 'cat':
            rows = ((0.08, 0.32, 1.22, 1.29), (0.12, 0.31, 1.29, 1.36), (0.17, 0.30, 1.36, 1.42), (0.22, 0.29, 1.42, 1.46))
            inner = ((0.13, 0.27, 1.24, 1.31), (0.17, 0.26, 1.31, 1.37))
        elif kind == 'round':
            rows = ((0.14, 0.34, 1.20, 1.30), (0.16, 0.32, 1.30, 1.35))
            inner = ((0.18, 0.30, 1.22, 1.31),)
        elif kind == 'long':
            rows = ((0.07, 0.23, 1.22, 1.60), (0.09, 0.21, 1.60, 1.72), (0.11, 0.19, 1.72, 1.76))
            inner = ((0.10, 0.20, 1.26, 1.66),)
        elif kind == 'floppy':
            span(-0.66, -0.46, 0.26 * sx, 0.36 * sx, 1.08, 1.22, col, b)
            span(-0.64, -0.48, 0.34 * sx, 0.40 * sx, 0.88, 1.12, col, b)
            span(-0.62, -0.50, 0.36 * sx, 0.41 * sx, 0.82, 0.88, 'D', b)
            continue
        else:
            continue
        for i, (x0, x1, z0, z1) in enumerate(rows):
            span(-0.60, -0.48, x0 * sx, x1 * sx, z0, z1, 'L' if i == len(rows) - 1 else 'M', b)
        for x0, x1, z0, z1 in inner:
            span(-0.615, -0.60, x0 * sx, x1 * sx, z0, z1, 'PI', b)


def tail_shape(K, kind):
    span, sym = K.span, K.sym
    if kind == 'fox':       # fat curl up with a tip colour
        span(0.44, 0.80, -0.20, 0.20, 0.46, 0.80, 'M', 'tail1')
        sym(0.50, 0.78, 0.20, 0.24, 0.50, 0.76, 'S', 'tail1')
        span(0.78, 1.14, -0.28, 0.28, 0.54, 1.00, 'M', 'tail2')
        sym(0.82, 1.10, 0.28, 0.32, 0.60, 0.94, 'S', 'tail2')
        span(0.82, 1.10, -0.20, 0.20, 0.50, 0.54, 'D', 'tail2')
        span(0.86, 1.14, -0.24, 0.24, 1.00, 1.28, 'L', 'tail3')
        span(0.90, 1.10, -0.16, 0.16, 1.28, 1.36, 'TT', 'tail3')
        span(0.94, 1.06, -0.08, 0.08, 1.36, 1.41, 'TT', 'tail3')
    elif kind == 'cat':     # thin, rising, curled tip
        span(0.44, 0.74, -0.07, 0.07, 0.60, 0.72, 'M', 'tail1')
        span(0.74, 0.86, -0.07, 0.07, 0.66, 1.02, 'M', 'tail2')
        span(0.80, 0.92, -0.07, 0.07, 1.02, 1.22, 'M', 'tail3')
        span(0.72, 0.84, -0.07, 0.07, 1.22, 1.32, 'TT', 'tail3')
    elif kind == 'stub':
        span(0.44, 0.60, -0.12, 0.12, 0.62, 0.82, 'L', 'tail1')
    elif kind == 'pom':
        span(0.44, 0.62, -0.16, 0.16, 0.46, 0.70, 'TT', 'tail1')
        span(0.48, 0.66, -0.12, 0.12, 0.70, 0.76, 'TT', 'tail1')
    elif kind == 'ringed':  # fat, banded (tanuki)
        span(0.44, 0.70, -0.16, 0.16, 0.42, 0.66, 'M', 'tail1')
        span(0.70, 0.78, -0.18, 0.18, 0.40, 0.66, 'TT', 'tail1')
        span(0.78, 1.00, -0.18, 0.18, 0.36, 0.62, 'M', 'tail2')
        span(1.00, 1.08, -0.15, 0.15, 0.38, 0.58, 'TT', 'tail2')


# ---------------------------------------------------------------- bird

def bird(K, beak='short', chest=True, tufts=False, crest=None, legs='OR'):
    """Upright chibi bird (owl/duck proportions)."""
    span, sym = K.span, K.sym
    span(-0.30, 0.30, -0.32, 0.32, 0.18, 0.26, 'D', 'body')
    span(-0.40, 0.36, -0.46, 0.46, 0.26, 0.90, 'M', 'body')
    sym(-0.32, 0.28, 0.46, 0.50, 0.32, 0.84, 'S', 'body')
    span(-0.30, 0.32, -0.38, 0.38, 0.90, 0.96, 'L', 'body')
    span(0.36, 0.42, -0.34, 0.34, 0.32, 0.84, 'M', 'body')
    if chest:
        span(-0.44, -0.40, -0.32, 0.32, 0.30, 0.84, 'CR', 'body')
        span(-0.47, -0.44, -0.22, 0.22, 0.34, 0.74, 'CR', 'body')
    for sx, s in K.sides():   # folded wings
        b = f'wing.{s}'
        span(-0.26, 0.36, 0.50 * sx, 0.58 * sx, 0.36, 0.84, 'S', b)
        span(-0.20, 0.30, 0.50 * sx, 0.58 * sx, 0.84, 0.88, 'L', b)
        span(0.36, 0.48, 0.50 * sx, 0.57 * sx, 0.36, 0.70, 'S', b)
        span(0.48, 0.58, 0.50 * sx, 0.55 * sx, 0.38, 0.56, 'WT', b)
        for z0 in (0.70, 0.58, 0.46):
            span(-0.18, 0.30, 0.58 * sx, 0.59 * sx, z0, z0 + 0.04, 'L', b)
    span(0.42, 0.52, -0.24, 0.24, 0.30, 0.52, 'S', 'tail')
    span(0.52, 0.60, -0.30, 0.30, 0.24, 0.44, 'M', 'tail')
    span(0.60, 0.66, -0.24, 0.24, 0.22, 0.36, 'WT', 'tail')
    # head
    span(-0.30, 0.22, -0.30, 0.30, 0.90, 0.98, 'M', 'head')
    span(-0.40, 0.30, -0.40, 0.40, 0.98, 1.32, 'M', 'head')
    span(-0.40, 0.27, -0.37, 0.37, 1.32, 1.40, 'M', 'head')
    span(-0.36, 0.22, -0.33, 0.33, 1.40, 1.44, 'L', 'head')
    sym(-0.32, 0.22, 0.40, 0.44, 1.04, 1.32, 'S', 'head')
    span(-0.30, 0.16, -0.26, 0.26, 1.44, 1.48, 'L', 'head')
    span(0.30, 0.34, -0.30, 0.30, 1.04, 1.32, 'M', 'head')
    if tufts:
        for sx in (1, -1):
            span(-0.28, 0.02, 0.18 * sx, 0.38 * sx, 1.32, 1.56, 'M', 'head')
            span(-0.24, -0.02, 0.26 * sx, 0.42 * sx, 1.56, 1.66, 'L', 'head')
            span(-0.20, -0.06, 0.33 * sx, 0.44 * sx, 1.66, 1.74, 'M', 'head')
    eyes(K, -0.40, 1.12, dx=(0.08, 0.27), h=0.20)
    if beak == 'short':
        span(-0.49, -0.40, -0.06, 0.06, 1.00, 1.10, 'BK', 'head')
        span(-0.52, -0.49, -0.045, 0.045, 0.98, 1.06, 'BD', 'head')
    elif beak == 'long':
        span(-0.56, -0.40, -0.06, 0.06, 1.02, 1.10, 'BK', 'head')
        span(-0.72, -0.56, -0.045, 0.045, 1.02, 1.08, 'BK', 'head')
        span(-0.80, -0.72, -0.03, 0.03, 1.02, 1.06, 'BD', 'head')
    for sx, s in K.sides():   # legs, 3 toes
        b = f'leg.{s}'
        span(-0.16, -0.02, 0.12 * sx, 0.26 * sx, 0.07, 0.22, 'S', b)
        span(-0.16, 0.0, 0.11 * sx, 0.27 * sx, 0.0, 0.07, legs, b)
        for dx in (0.12, 0.19, 0.26):
            span(-0.28, -0.16, (dx - 0.03) * sx, (dx + 0.03) * sx, 0.0, 0.06, legs, b)


# ---------------------------------------------------------------- shapes

def ring(K, cx, cy, z0, z1, r, t, key, bone, inner=None):
    """Square-ish ring (coil, collar) of 4 sides + chamfered corners, centred (cx, cy)."""
    span = K.span
    span(cy - r, cy - r + t, cx - r + t, cx + r - t, z0, z1, key, bone)   # front
    span(cy + r - t, cy + r, cx - r + t, cx + r - t, z0, z1, key, bone)   # back
    span(cy - r + t, cy + r - t, cx - r, cx - r + t, z0, z1, key, bone)   # sides
    span(cy - r + t, cy + r - t, cx + r - t, cx + r, z0, z1, key, bone)
    if inner:
        span(cy - r + t, cy + r - t, cx - r + t, cx + r - t, z0, z1, inner, bone)


def flame(K, x, y, z, w, h, keys, bone):
    """Stepped flame: wide base, narrow tip; keys from base colour to tip colour."""
    span = K.span
    n = len(keys)
    for i, k in enumerate(keys):
        f = 1 - i / (n + 0.5)
        span(y - w * f / 2, y + w * f / 2, x - w * f / 2, x + w * f / 2, z + h * i / n, z + h * (i + 1) / n, k, bone)


def orb(K, x, y, z, r, key, bone):
    """Small glowing wisp: crossed boxes (reads round)."""
    span = K.span
    span(y - r, y + r, x - r * 0.6, x + r * 0.6, z - r * 0.6, z + r * 0.6, key, bone)
    span(y - r * 0.6, y + r * 0.6, x - r, x + r, z - r * 0.6, z + r * 0.6, key, bone)
    span(y - r * 0.6, y + r * 0.6, x - r * 0.6, x + r * 0.6, z - r, z + r, key, bone)


def flower(K, x, y, z, r, petal, centre, bone, up=True):
    """5-ish petal blossom lying flat (up=True) or facing front."""
    span = K.span
    t = r * 0.35
    if up:
        for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            span(y + dy * r * 0.55 - t, y + dy * r * 0.55 + t, x + dx * r * 0.55 - t, x + dx * r * 0.55 + t, z, z + 0.04, petal, bone)
        span(y - t, y + t, x - t, x + t, z + 0.01, z + 0.06, centre, bone)
    else:
        for dx, dz in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            span(y - 0.04, y, x + dx * r * 0.55 - t, x + dx * r * 0.55 + t, z + dz * r * 0.55 - t, z + dz * r * 0.55 + t, petal, bone)
        span(y - 0.06, y - 0.01, x - t, x + t, z - t, z + t, centre, bone)


# ---------------------------------------------------------------- clips

def quad_idle(f):
    ph = TAU * f / 90
    tw = max(0, S(TAU * f / 45) - 0.8) * 5
    return {'body': (1.5 * S(ph), 0, 0), 'head': (-2 * S(ph + 0.6), 0, 10 * S(TAU * f / 180)),
            'ear.L': (0, -15 * tw, 0), 'ear.R': (0, 4 * S(ph * 2), 0),
            'tail1': (0, 0, 8 * S(ph)), 'tail2': (0, 0, 10 * S(ph - 0.6)), 'tail3': (0, 0, 12 * S(ph - 1.2))}


def quad_walk(f):
    ph = TAU * f / 20; c = math.cos(ph)
    a = 28 * S(ph)
    return {'leg.L': (-a, 0, 0), 'hind.R': (-a, 0, 0), 'leg.R': (a, 0, 0), 'hind.L': (a, 0, 0),
            'body': (0, 3 * c, 2 * S(ph)), 'head': (-3 * abs(S(ph)), -3 * c, -2 * S(ph)),
            'ear.L': (6 * abs(c), 0, 0), 'ear.R': (6 * abs(c), 0, 0),
            'tail1': (5, 0, 10 * S(ph - 0.8)), 'tail2': (0, 0, 12 * S(ph - 1.4)), 'tail3': (0, 0, 14 * S(ph - 2.0)),
            'root_loc': (0, 0, 0.04 * abs(S(ph)))}


def quad_hop(f):   # happy hop: what a following pet does
    u = f / 24
    up = max(0.0, S(TAU * u)) if u < 0.5 else 0.0
    sq = max(0.0, -S(TAU * u))
    return {'body': (-8 * up + 5 * sq, 0, 0), 'head': (6 * up - 4 * sq, 0, 0),
            'leg.L': (-20 * up, 0, 0), 'leg.R': (-20 * up, 0, 0), 'hind.L': (20 * up, 0, 0), 'hind.R': (20 * up, 0, 0),
            'ear.L': (-10 * sq, 0, 0), 'ear.R': (-10 * sq, 0, 0),
            'tail1': (-10 * up, 0, 0), 'tail2': (-8 * up, 0, 0), 'tail3': (-6 * up, 0, 0),
            'root_loc': (0, 0, 0.30 * up - 0.04 * sq)}


QUAD_CLIPS = {'Idle': (90, quad_idle), 'Walk': (20, quad_walk), 'Hop': (24, quad_hop)}


def bird_idle(f):
    ph = TAU * f / 90
    return {'body': (1.5 * S(ph), 0, 0), 'head': (-3 * S(ph), 10 * S(ph / 2), 4 * S(ph)), 'tail': (0, 0, 6 * S(ph * 2)),
            'wing.L': (0, 3 * S(ph), 0), 'wing.R': (0, -3 * S(ph), 0)}


def bird_walk(f):
    ph = TAU * f / 24; c = math.cos(ph)
    return {'root': (0, 8 * S(ph), 5 * c), 'body': (3, 0, 0), 'head': (-4 * abs(S(ph)), -6 * S(ph), -4 * c),
            'leg.L': (-24 * S(ph), 0, 0), 'leg.R': (24 * S(ph), 0, 0), 'tail': (6, 0, -14 * S(ph)),
            'wing.L': (0, 8 + 6 * S(2 * ph), 0), 'wing.R': (0, -8 - 6 * S(2 * ph), 0),
            'root_loc': (0, 0, 0.07 * abs(S(ph)))}


def bird_flap(f):
    w = S(TAU * f / 12)
    return {'wing.L': (0, -70 * (w + 1) / 2, 0), 'wing.R': (0, 70 * (w + 1) / 2, 0), 'body': (-5, 0, 0),
            'head': (4, 0, 0), 'tail': (-10 * w, 0, 0), 'root_loc': (0, 0, 0.08 * (1 + S(TAU * f / 12 - 1)))}


BIRD_CLIPS = {'Idle': (90, bird_idle), 'Walk': (24, bird_walk), 'Flap': (12, bird_flap)}


def chain_clips(n, amp=10, bob=0.06):
    def idle(f):
        ph = TAU * f / 60
        p = {f'seg{i + 1}': (0, 0, amp * S(ph - 0.7 * i)) for i in range(n)}
        p['head'] = (-3 * S(ph), 0, -amp * 0.8 * S(ph))
        p['root_loc'] = (0, 0, bob * S(ph))
        return p

    def swim(f):
        ph = TAU * f / 24
        p = {f'seg{i + 1}': (0, 0, amp * 1.6 * S(ph - 0.8 * i)) for i in range(n)}
        p['head'] = (0, 0, -amp * S(ph))
        p['root_loc'] = (0, 0, bob * S(ph * 2))
        return p
    return {'Idle': (60, idle), 'Walk': (24, swim)}


def preview(target=(0, 0.0, 0.95), ortho=3.4):
    return dict(target=target, ortho=ortho, shots=[], loop=None)


# ---------------------------------------------------------------- variants

def derive(base):
    """Load another pet's def module, to reuse its build / rig / clips in a recoloured variant:
        B = derive('KoiSpirit'); PALETTE = dict(B.PALETTE, M='...'); def build(K): B.build(K); ...extras"""
    import importlib.util, os
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'defs', base + '.py')
    spec = importlib.util.spec_from_file_location('base_' + base, p)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def star(K, x, y, z, r, key, bone, face=True):
    """Chunky 4-point star facing front (face=True) or lying flat."""
    span = K.span
    t = r * 0.34
    if face:
        span(y - 0.03, y, x - t, x + t, z - r, z + r, key, bone)
        span(y - 0.03, y, x - r, x + r, z - t, z + t, key, bone)
    else:
        span(y - t, y + t, x - r, x + r, z, z + 0.04, key, bone)
        span(y - r, y + r, x - t, x + t, z, z + 0.04, key, bone)


def bolt(K, x, y, z, s, key, bone):
    """Zig-zag lightning bolt facing front, top at z, about 3*s tall."""
    span = K.span
    span(y - 0.03, y, x, x + s, z - s, z, key, bone)
    span(y - 0.03, y, x - s * 0.5, x + s * 0.5, z - 2 * s, z - s, key, bone)
    span(y - 0.03, y, x - s, x, z - 3 * s, z - 2 * s, key, bone)


def halo(K, z, r, t, key, bone, cy=0.0, cx=0.0):
    """Flat square halo ring at height z."""
    ring(K, cx, cy, z, z + 0.05, r, t, key, bone)
