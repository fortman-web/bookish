# Sakura Wyrm (Shogun, Mythical): a floating pink eastern dragon in an S-curve, white mane, gold horns,
# tiny claws, cherry blossoms along its back and a petal-fan tail.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'SakuraWyrm'
STUDS = 2.6
PALETTE = dict(M='ff8cc6', L='ffbede', S='f070b0', D='fff0c8', MN='ffffff', MS='ffe3f1', GD='ffd24a', GO='e8a520',
               EY='2a1028', IR='ff2a8a', WH='ffffff', PK='ff6aa8', NS='b03a78', SP='ffffff', SC='ff4a9a', CL='ffd24a')
GLOW = set()
PTS = [(0, -0.30, 1.00), (0, 0.05, 0.82), (0, 0.40, 1.02), (0, 0.72, 1.22), (0, 1.00, 1.10)]
BONES, HEAD = chain_rig(PTS, (0, -0.30, 1.00), 1.1)


def build(K):
    span, sym = K.span, K.sym
    # body segments in an S-curve (each a stepped block on its own bone)
    segs = [('seg1', -0.30, 0.08, 0.70, 1.06, 0.24), ('seg2', 0.02, 0.42, 0.56, 0.90, 0.22),
            ('seg3', 0.36, 0.74, 0.84, 1.18, 0.19), ('seg4', 0.70, 1.02, 1.04, 1.32, 0.15)]
    for b, y0, y1, z0, z1, w in segs:
        span(y0, y1, -w, w, z0, z1, 'M', b)
        span(y0 + 0.03, y1 - 0.03, -w + 0.04, w - 0.04, z1, z1 + 0.04, 'L', b)
        span(y0 + 0.03, y1 - 0.03, -w + 0.04, w - 0.04, z0 - 0.04, z0, 'D', b)
        span((y0 + y1) / 2 - 0.05, (y0 + y1) / 2 + 0.05, -0.04, 0.04, z1 + 0.04, z1 + 0.12, 'MN', b)   # mane tuft
    # blossoms along the back
    flower(K, 0.0, 0.22, 0.94, 0.24, 'SP', 'SC', 'seg2')
    flower(K, 0.0, 0.86, 1.36, 0.20, 'SP', 'SC', 'seg4')
    # petal-fan tail
    span(1.02, 1.22, -0.26, 0.26, 1.14, 1.20, 'MS', 'seg4')
    span(1.06, 1.26, -0.04, 0.04, 1.02, 1.42, 'MS', 'seg4')
    span(1.22, 1.30, -0.16, 0.16, 1.12, 1.26, 'SC', 'seg4')
    # little claws under the front segments
    for sx in (1, -1):
        span(-0.20, -0.08, 0.14 * sx, 0.24 * sx, 0.62, 0.74, 'M', 'seg1')
        span(-0.24, -0.12, 0.16 * sx, 0.24 * sx, 0.58, 0.62, 'CL', 'seg1')
        span(0.12, 0.24, 0.16 * sx, 0.26 * sx, 0.44, 0.56, 'M', 'seg2')
        span(0.08, 0.20, 0.18 * sx, 0.26 * sx, 0.40, 0.44, 'CL', 'seg2')
    # head: long snout, white mane cheeks, gold horns, whiskers
    span(-0.60, -0.24, -0.26, 0.26, 0.92, 1.26, 'M', 'head')
    span(-0.56, -0.28, -0.20, 0.20, 1.26, 1.30, 'L', 'head')
    span(-0.80, -0.60, -0.16, 0.16, 0.92, 1.10, 'M', 'head')
    span(-0.78, -0.60, -0.12, 0.12, 1.10, 1.13, 'L', 'head')
    span(-0.82, -0.80, -0.06, 0.06, 1.02, 1.08, 'NS', 'head')
    sym(-0.44, -0.24, 0.26, 0.31, 0.96, 1.22, 'MN', 'head')
    eyes(K, -0.60, 1.10, dx=(0.07, 0.22), h=0.14)
    for sx in (1, -1):
        K.spike((0.12 * sx, -0.36, 1.30), (0.2 * sx, 0.6, 1), 0.30, 0.09, 'GD', 'GO', 'head')
        span(-0.84, -0.80, 0.08 * sx, 0.20 * sx, 0.96, 0.98, 'GD', 'head')
        span(-0.84, -0.80, 0.20 * sx, 0.24 * sx, 0.90, 0.96, 'GD', 'head')


CLIPS = chain_clips(4, amp=8, bob=0.06)
PREVIEW = preview(target=(0, 0.3, 1.0), ortho=3.4)
