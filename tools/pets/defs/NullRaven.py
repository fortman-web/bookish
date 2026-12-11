# Null Raven (Rift, Rare): a near-black raven with violet glowing eyes, a feather crest and a void orb at its chest.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'NullRaven'
STUDS = 2.2
PALETTE = dict(M='2a2a38', L='44445a', S='1e1e2a', D='16161e', CR='3a3a4e', WT='6a3aa8',
               EY='0a0a10', IR='b06aff', WH='ffffff', PK='6a4a8a', BK='5a5a6e', BD='3a3a48', OR='5a5a6e',
               VG='b06aff', VL='e0c0ff')
GLOW = {'VG', 'VL', 'IR'}
BONES, HEAD = bird_rig()


def build(K):
    span = K.span
    bird(K, beak='none', chest=False, legs='OR')
    span(-0.56, -0.40, -0.07, 0.07, 1.00, 1.10, 'BK', 'head')              # sharp beak
    span(-0.64, -0.56, -0.05, 0.05, 1.00, 1.07, 'BD', 'head')
    span(0.00, 0.16, -0.05, 0.05, 1.48, 1.60, 'S', 'head')                 # crest
    span(0.06, 0.16, -0.04, 0.04, 1.60, 1.68, 'S', 'head')
    orb(K, 0, -0.48, 0.62, 0.07, 'VG', 'body')
    span(0.60, 0.80, -0.16, 0.16, 0.20, 0.26, 'S', 'tail')


CLIPS = BIRD_CLIPS
PREVIEW = preview()
