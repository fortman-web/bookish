# Gale Griffin (Thunder, Epic): tan lion body, gold beak and talons, white wings with wind-glow tips.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'GaleGriffin'
STUDS = 2.4
PALETTE = dict(M='d9c08a', L='f0dcaa', S='c4a66a', D='a8884e', PI='ffd0a0', TT='fafaf2',
               EY='201a14', IR='3ab0ff', WH='ffffff', PK='ffb0a0', NS='3a2a1a', BK='ffcc3a', BD='e09a1a',
               WG='fafaf2', WS='cfeeff')
GLOW = {'WS'}
BONES, HEAD = quad_rig(tail=3)
for s, sx in (('L', 1), ('R', -1)):
    BONES.append((f'wing.{s}', (0.26 * sx, -0.10, 0.74), (0.60 * sx, 0.10, 1.10), 'body'))


def build(K):
    span = K.span
    quad(K, body=(-0.36, 0.46, 0.30, 0.32, 0.70), snout='none', ears='cat', tail='cat', paws='BK')
    span(-0.92, -0.78, -0.08, 0.08, 0.88, 1.00, 'BK', 'head')              # beak
    span(-0.98, -0.92, -0.05, 0.05, 0.84, 0.96, 'BD', 'head')
    for sx, s in K.sides():
        b = f'wing.{s}'
        span(-0.16, 0.20, 0.26 * sx, 0.36 * sx, 0.72, 0.90, 'WG', b)
        span(-0.12, 0.26, 0.36 * sx, 0.50 * sx, 0.86, 1.10, 'WG', b)
        span(-0.06, 0.30, 0.50 * sx, 0.62 * sx, 1.02, 1.26, 'WG', b)
        span(0.00, 0.30, 0.62 * sx, 0.70 * sx, 1.16, 1.36, 'L', b)
        orb(K, 0.66 * sx, 0.15, 1.46, 0.05, 'WS', b)


CLIPS = QUAD_CLIPS
PREVIEW = preview(ortho=3.6, target=(0, 0, 1.0))
