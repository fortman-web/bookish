# Shadow Cat (Shrine, Epic): violet-black cat with glowing gold eyes, a crescent collar charm and a smoky purple tail tip.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'ShadowCat'
STUDS = 2.3
PALETTE = dict(M='4a3a78', L='6a58a6', S='3a2c62', D='2a1f48', PI='b06aff', TT='c88cff',
               EY='ffd84a', IR='fff3a8', WH='ffffff', PK='9a5ad0', NS='b06aff', CL='c03cff', GD='ffd24a', SM='a866ff', SL='d8b4ff')
GLOW = {'EY', 'IR', 'SM', 'SL'}
BONES, HEAD = quad_rig(tail=3)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.32, 0.42, 0.28, 0.32, 0.66), leg=0.36, snout='cat', ears='cat', tail='cat', paws='S', chest=False)
    span(-0.54, -0.30, -0.24, 0.24, 0.72, 0.80, 'CL', 'head')                     # collar
    span(-0.58, -0.54, -0.06, 0.06, 0.62, 0.74, 'GD', 'body')                     # crescent charm
    span(-0.585, -0.58, -0.02, 0.06, 0.66, 0.70, 'CL', 'body')
    # smoky wisp at the tail tip (glow)
    span(0.70, 0.86, -0.09, 0.09, 1.28, 1.40, 'SM', 'tail3')
    span(0.74, 0.84, -0.06, 0.06, 1.40, 1.48, 'SL', 'tail3')
    # faint violet stripes on the back
    for y in (-0.10, 0.12, 0.30):
        span(y, y + 0.05, -0.18, 0.18, 0.72, 0.73, 'L', 'body')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
