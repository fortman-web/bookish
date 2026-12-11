# Tanuki Monk (Shrine, Uncommon): round brown tanuki, dark eye mask, ringed tail, red prayer beads, a leaf on its head.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'TanukiMonk'
STUDS = 2.3
PALETTE = dict(M='b8865a', L='d9ab7c', S='9e7048', D='7a5434', PI='5a3a26', TT='4a3324',
               EY='1e1612', IR='6a4a2a', WH='ffffff', PK='ff9e8e', NS='2a1e18', MK='4a3324', CR='f6e6cc',
               BD='e0403a', BG='ffd24a', LF='5ccf6a', LD='3fa652')
GLOW = set()
BONES, HEAD = quad_rig(tail=2)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.32, 0.38, 0.38, 0.28, 0.72), leg=0.28, snout='bear', ears='round', tail='ringed', paws='MK')
    span(-0.50, -0.44, -0.26, 0.26, 0.34, 0.70, 'CR', 'body')                       # round belly
    span(-0.53, -0.50, -0.18, 0.18, 0.40, 0.62, 'CR', 'body')
    # dark eye mask band behind the eyes
    span(-0.785, -0.775, -0.30, 0.30, 0.96, 1.16, 'MK', 'head')
    span(-0.79, -0.785, -0.10, 0.10, 0.82, 0.98, 'CR', 'head')                       # pale muzzle stripe
    # prayer beads: a ring of red beads with a gold bead at the front
    for x in (-0.24, -0.12, 0.0, 0.12, 0.24):
        span(-0.58, -0.52, x - 0.05, x + 0.05, 0.62, 0.72, 'BG' if x == 0 else 'BD', 'body')
    for sx in (1, -1):
        span(-0.50, -0.20, 0.30 * sx, 0.36 * sx, 0.66, 0.74, 'BD', 'body')
    # magic leaf on the head
    span(-0.60, -0.48, -0.03, 0.03, 1.26, 1.32, 'LD', 'head')
    span(-0.66, -0.42, -0.10, 0.10, 1.32, 1.36, 'LF', 'head')
    span(-0.62, -0.46, -0.06, 0.06, 1.36, 1.38, 'LF', 'head')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
