# Eclipse Lynx (Eclipse, Uncommon): a dusk-blue lynx with ear tufts, cheek ruffs, glowing gold eyes and an eclipse mark.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'EclipseLynx'
STUDS = 2.3
PALETTE = dict(M='3c3c5e', L='5a5a86', S='30304c', D='24243a', PI='ffb84a', TT='5a5a86',
               EY='ffd24a', IR='fff3a8', WH='ffffff', PK='8a6ab0', NS='ffd24a', TF='16162a', MN='ffd24a')
GLOW = {'EY', 'IR', 'MN'}
BONES, HEAD = quad_rig(tail=1)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.32, 0.42, 0.30, 0.32, 0.68), leg=0.36, snout='cat', ears='cat', tail='stub', paws='S')
    for sx, s in K.sides():
        span(-0.58, -0.50, 0.23 * sx, 0.28 * sx, 1.46, 1.58, 'TF', f'ear.{s}')
    sym(-0.66, -0.46, 0.35, 0.40, 0.84, 1.00, 'L', 'head')                 # cheek ruffs
    span(-0.785, -0.78, -0.07, 0.07, 1.14, 1.25, 'MN', 'head')             # eclipse crescent
    span(-0.79, -0.785, -0.03, 0.07, 1.16, 1.23, 'M', 'head')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
