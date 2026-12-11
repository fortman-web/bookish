# Volt Ram (Cloud, Rare): fluffy pale-yellow ram, purple curled horns, a wool fringe and two sparks hovering over its back.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'VoltRam'
STUDS = 2.3
PALETTE = dict(M='fff3a0', L='fffbd2', S='f5e070', D='d9bf40', PI='ffc0a0', TT='fffbd2',
               EY='2a2418', IR='3a8cff', WH='ffffff', PK='ffb0a0', NS='4a3a28', HN='6a5a9a', HT='9a8ad0', BL='7fe8ff')
GLOW = {'BL'}
BONES, HEAD = quad_rig(tail=1)


def build(K):
    span = K.span
    quad(K, body=(-0.36, 0.44, 0.36, 0.30, 0.72), leg=0.30, snout='bear', ears='none', tail='stub', paws='HN')
    for y in (-0.22, 0.0, 0.22):                                           # wool tufts
        for x in (-0.18, 0.18):
            span(y, y + 0.16, x - 0.09, x + 0.09, 0.78, 0.88, 'L', 'body')
    span(-0.80, -0.60, -0.20, 0.20, 1.20, 1.31, 'L', 'head')               # wool fringe
    for sx in (1, -1):                                                     # curled horns
        span(-0.62, -0.46, 0.22 * sx, 0.36 * sx, 1.20, 1.32, 'HN', 'head')
        span(-0.60, -0.46, 0.35 * sx, 0.46 * sx, 1.02, 1.28, 'HN', 'head')
        span(-0.72, -0.58, 0.35 * sx, 0.46 * sx, 0.92, 1.04, 'HT', 'head')
        orb(K, 0.22 * sx, 0.10, 1.04, 0.05, 'BL', 'body')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
