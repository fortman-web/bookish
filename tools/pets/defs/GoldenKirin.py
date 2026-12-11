# Golden Kirin (Shrine, Legendary): golden deer-dragon, branched antlers, teal flame mane and tail, dark hooves, scale pattern.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'GoldenKirin'
STUDS = 2.6
PALETTE = dict(M='ffcc3a', L='ffe680', S='f2ae1e', D='cf8a12', PI='ffe680', TT='3fe0d0',
               EY='1e1a2a', IR='20b8a8', WH='ffffff', PK='ff9e7a', NS='7a4a12', HF='5a3a22', AN='fff3c8', AD='e8cf8a',
               T1='3fe0d0', T2='9ff6ee', SC='ffe680')
GLOW = {'T2'}
BONES, HEAD = quad_rig(tail=3)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.36, 0.46, 0.30, 0.42, 0.78), leg=0.44, snout='fox', ears='cat', tail='none', paws='HF')
    # longer legs: a hoof cuff above each foot
    for sx, s in K.sides():
        for b, a0, a1 in ((f'leg.{s}', -0.32, -0.16), (f'hind.{s}', 0.22, 0.38)):
            span(a0, a1, 0.07 * sx, 0.25 * sx, 0.07, 0.12, 'T1', b)
    # scale pattern on the flanks
    for y in (-0.20, 0.0, 0.20):
        for z in (0.52, 0.64):
            sym(y + (0.08 if z > 0.6 else 0), y + 0.12 + (0.08 if z > 0.6 else 0), 0.34, 0.35, z, z + 0.08, 'SC', 'body')
    # flame mane along the neck and back
    for i, (y, z) in enumerate(((-0.40, 0.94), (-0.26, 0.92), (-0.10, 0.88), (0.08, 0.88))):
        span(y, y + 0.14, -0.06, 0.06, z, z + 0.14, 'T1', 'body' if i > 1 else 'head')
        span(y + 0.03, y + 0.11, -0.04, 0.04, z + 0.14, z + 0.22, 'T2', 'body' if i > 1 else 'head')
    # branched antlers
    for sx, s in K.sides():
        b = f'ear.{s}'
        span(-0.56, -0.48, 0.10 * sx, 0.16 * sx, 1.24, 1.52, 'AN', b)
        span(-0.56, -0.48, 0.16 * sx, 0.28 * sx, 1.40, 1.46, 'AN', b)
        span(-0.56, -0.48, 0.24 * sx, 0.30 * sx, 1.46, 1.58, 'AD', b)
        span(-0.56, -0.48, 0.06 * sx, 0.12 * sx, 1.52, 1.62, 'AD', b)
    # flame tail
    span(0.44, 0.66, -0.10, 0.10, 0.62, 0.78, 'M', 'tail1')
    flame(K, 0, 0.76, 0.62, 0.30, 0.42, ['T1', 'T1', 'T2'], 'tail2')


CLIPS = QUAD_CLIPS
PREVIEW = preview(ortho=3.6, target=(0, 0, 1.05))
