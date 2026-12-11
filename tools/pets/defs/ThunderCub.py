# Thunder Cub (Blossom, Common): chubby yellow cub with black lightning stripes and a bolt on its forehead.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'ThunderCub'
STUDS = 2.3
PALETTE = dict(M='ffd23a', L='ffe98a', S='f5bb1e', D='d99a10', PI='ff9a7a', TT='2a2630',
               EY='241c18', IR='3a8cff', WH='ffffff', PK='ff9a8a', NS='3a2a20', BK='2a2630', CR='fff4cf', BL='7fe8ff')
GLOW = {'BL'}
BONES, HEAD = quad_rig(tail=1)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.34, 0.40, 0.36, 0.28, 0.70), leg=0.30, snout='bear', ears='round', tail='stub', paws='CR')
    span(-0.52, -0.44, -0.22, 0.22, 0.36, 0.68, 'CR', 'body')                       # belly patch
    # lightning stripes over the back (zig-zag pairs)
    for y in (-0.16, 0.06, 0.26):
        for sx in (1, -1):
            span(y, y + 0.06, 0.10 * sx, 0.26 * sx, 0.76, 0.77, 'BK', 'body')
            span(y + 0.06, y + 0.12, 0.22 * sx, 0.34 * sx, 0.76, 0.77, 'BK', 'body')
            span(y + 0.03, y + 0.09, 0.36 * sx, 0.37 * sx, 0.44, 0.66, 'BK', 'body')
    # two black stripes over the crown
    for x in (-0.12, 0.06):
        span(-0.70, -0.44, x, x + 0.06, 1.26, 1.27, 'BK', 'head')
    # glowing spark bolt as the tail
    span(0.58, 0.64, -0.04, 0.04, 0.78, 0.90, 'BL', 'tail1')
    span(0.60, 0.66, -0.04, 0.10, 0.90, 0.95, 'BL', 'tail1')
    span(0.62, 0.68, 0.04, 0.10, 0.95, 1.06, 'BL', 'tail1')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
