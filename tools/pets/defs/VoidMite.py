# Void Mite (Rift, Common): a tiny purple bug-critter with banded shell and glowing pink antennae.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'VoidMite'
STUDS = 2.0
PALETTE = dict(M='6a3aa8', L='9a6ad8', S='5a2c90', D='42206e', PI='ff7ad8', TT='2a1440',
               EY='14081e', IR='ff7ad8', WH='ffffff', PK='ff9ad8', NS='2a1440', AT='2a1440', AG='ff5ae0')
GLOW = {'AG'}
BONES, HEAD = quad_rig(tail=1)


def build(K):
    span = K.span
    quad(K, body=(-0.30, 0.40, 0.32, 0.26, 0.62), leg=0.26, snout='bunny', ears='none', tail='stub', paws='S')
    for sx in (1, -1):
        span(-0.62, -0.56, 0.10 * sx, 0.14 * sx, 1.26, 1.46, 'AT', 'head')
        span(-0.64, -0.54, 0.10 * sx, 0.22 * sx, 1.46, 1.54, 'AG', 'head')
    for y in (-0.12, 0.08):
        span(y, y + 0.05, -0.16, 0.16, 0.71, 0.72, 'TT', 'body')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
