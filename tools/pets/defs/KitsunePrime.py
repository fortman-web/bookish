# Kitsune Prime (Shrine, Mythical): white nine-tailed fox (three big tails fanned), red shrine markings,
# a gold bell on a red cord, and blue fox-fire floating around it.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'KitsunePrime'
STUDS = 2.7
PALETTE = dict(M='fdfbff', L='ffffff', S='eee8f6', D='d4cbe2', PI='ff5a6a', TT='ff3a4a',
               EY='2a1020', IR='ff3a4a', WH='ffffff', PK='ffa0b0', NS='3a2030', RD='ff3a4a', GD='ffd24a', GO='e8a520',
               F1='4aa8ff', F2='bfe6ff')
GLOW = {'F1', 'F2'}
BONES, HEAD = quad_rig(tail=3)


def tail_fan(K, sx, bone):
    span = K.span
    # a fat tail swept up and out to one side, red tip
    span(0.46, 0.76, 0.06 * sx, 0.30 * sx, 0.58, 0.82, 'M', bone)
    span(0.62, 0.94, 0.24 * sx, 0.56 * sx, 0.74, 1.10, 'M', bone)
    span(0.66, 0.90, 0.56 * sx, 0.62 * sx, 0.80, 1.04, 'S', bone)
    span(0.70, 0.94, 0.34 * sx, 0.60 * sx, 1.10, 1.30, 'L', bone)
    span(0.74, 0.90, 0.40 * sx, 0.56 * sx, 1.30, 1.40, 'TT', bone)


def build(K):
    span, sym = K.span, K.sym
    quad(K, snout='fox', ears='fox', tail='fox', paws='L', eye_look='angry')
    tail_fan(K, 1, 'tail2')
    tail_fan(K, -1, 'tail2')
    # red markings: eyeliner flicks, forehead flame, leg bands
    for sx in (1, -1):
        span(-0.785, -0.78, 0.24 * sx, 0.31 * sx, 1.10, 1.14, 'RD', 'head')
        span(-0.785, -0.78, 0.20 * sx, 0.26 * sx, 0.90, 0.93, 'RD', 'head')
    span(-0.785, -0.78, -0.04, 0.04, 1.16, 1.24, 'RD', 'head')
    span(-0.785, -0.78, -0.02, 0.02, 1.24, 1.28, 'RD', 'head')
    for sx, s in K.sides():
        for b, a0, a1 in ((f'leg.{s}', -0.32, -0.16), (f'hind.{s}', 0.22, 0.38)):
            span(a0 - 0.01, a1 + 0.01, 0.09 * sx, 0.27 * sx, 0.22, 0.26, 'RD', b)
    # red cord + gold bell
    span(-0.54, -0.30, -0.25, 0.25, 0.72, 0.78, 'RD', 'head')
    span(-0.62, -0.54, -0.07, 0.07, 0.58, 0.72, 'GD', 'body')
    span(-0.63, -0.62, -0.05, 0.05, 0.60, 0.62, 'GO', 'body')
    # fox-fire (glow) floating round the body
    for x, y, z in ((0.56, -0.40, 1.10), (-0.58, -0.20, 1.20), (0.0, 0.10, 1.40)):
        orb(K, x, y, z, 0.07, 'F1', 'root')
        span(y - 0.03, y + 0.03, x - 0.03, x + 0.03, z + 0.07, z + 0.14, 'F2', 'root')


CLIPS = QUAD_CLIPS
PREVIEW = preview(ortho=3.8, target=(0, 0.1, 1.0))
