# Black Hole Bear (Eclipse, Legendary): a pitch-black bear with a glowing accretion ring around it and a black hole on its chest.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'BlackHoleBear'
STUDS = 2.4
PALETTE = dict(M='1e1e30', L='32324e', S='161626', D='0e0e18', PI='6a3ab0', TT='32324e',
               EY='0a0a12', IR='b06aff', WH='ffffff', PK='6a4a8a', NS='0a0a12', AC='ff9a3a', AY='ffe14a')
GLOW = {'AC', 'AY', 'IR'}
BONES, HEAD = quad_rig(tail=1)


def build(K):
    span = K.span
    quad(K, body=(-0.38, 0.44, 0.38, 0.28, 0.72), leg=0.28, snout='bear', ears='round', tail='stub', paws='S')
    y = -0.56                                                              # black hole on the chest
    span(y, y + 0.02, -0.16, 0.16, 0.62, 0.66, 'AC', 'body')
    span(y, y + 0.02, -0.16, 0.16, 0.40, 0.44, 'AC', 'body')
    for sx in (1, -1):
        span(y, y + 0.02, 0.12 * sx, 0.16 * sx, 0.44, 0.62, 'AY', 'body')
    span(y + 0.005, y + 0.02, -0.12, 0.12, 0.44, 0.62, 'D', 'body')
    halo(K, 0.50, 0.64, 0.04, 'AC', 'root')                                # accretion ring
    for x, yy in ((0.20, -0.10), (-0.14, 0.12), (0.06, 0.30)):
        span(yy, yy + 0.04, x, x + 0.04, 0.81, 0.82, 'AY', 'body')


CLIPS = QUAD_CLIPS
PREVIEW = preview(ortho=3.6)
