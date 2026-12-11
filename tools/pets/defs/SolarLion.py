# Solar Lion (Celestial, Legendary): an orange lion cub with a big blazing mane, round ears and a sun-flame tail tip.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'SolarLion'
STUDS = 2.5
PALETTE = dict(M='ffb84a', L='ffd88a', S='f09a2a', D='d07a1a', PI='ff9a6a', TT='ff5a1a',
               EY='2a1a10', IR='ff6a1a', WH='ffffff', PK='ff9a7a', NS='5a2a10', MN='ff6a1a', MH='ffd24a', SN='fff3a8')
GLOW = {'SN'}
BONES, HEAD = quad_rig(tail=3)


def build(K):
    span = K.span
    quad(K, body=(-0.36, 0.44, 0.34, 0.30, 0.70), leg=0.34, snout='bear', ears='none', tail='cat', paws='L')
    span(-0.62, -0.40, -0.46, 0.46, 0.70, 1.36, 'MN', 'head')              # mane
    span(-0.60, -0.44, -0.34, 0.34, 1.36, 1.42, 'MH', 'head')
    span(-0.60, -0.44, -0.34, 0.34, 0.64, 0.70, 'MH', 'head')
    for sx in (1, -1):
        span(-0.60, -0.44, 0.46 * sx, 0.52 * sx, 0.84, 1.22, 'MH', 'head')
        span(-0.58, -0.46, 0.20 * sx, 0.34 * sx, 1.42, 1.52, 'M', 'head')  # round ears
        span(-0.585, -0.58, 0.24 * sx, 0.30 * sx, 1.43, 1.49, 'PI', 'head')
    flame(K, 0, 0.78, 1.32, 0.16, 0.20, ['TT', 'SN'], 'tail3')


CLIPS = QUAD_CLIPS
PREVIEW = preview(ortho=3.6, target=(0, 0, 1.0))
