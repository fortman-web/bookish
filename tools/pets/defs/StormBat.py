# Storm Bat (Cloud, Common): slate bat with big pointed ears, membrane wings, little fangs and a glowing bolt on its chest.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'StormBat'
STUDS = 2.2
PALETTE = dict(M='6a7396', L='8f98bd', S='565e80', D='434a68', CR='b9c1e0', WT='2e3350', PI='ff9ab8',
               EY='1a1c2a', IR='ffe14a', WH='ffffff', PK='ff9ab8', NS='2a2c40', OR='3a3f5a', FG='ffffff',
               WM='4a5175', YB='ffe14a')
GLOW = {'YB'}
BONES, HEAD = bird_rig()


def build(K):
    span = K.span
    bird(K, beak='none', chest=True, legs='OR')
    for sx in (1, -1):   # tall pointed ears
        span(-0.20, 0.00, 0.14 * sx, 0.34 * sx, 1.48, 1.62, 'M', 'head')
        span(-0.18, -0.02, 0.20 * sx, 0.34 * sx, 1.62, 1.74, 'M', 'head')
        span(-0.16, -0.04, 0.27 * sx, 0.34 * sx, 1.74, 1.82, 'L', 'head')
        span(-0.205, -0.20, 0.19 * sx, 0.30 * sx, 1.50, 1.68, 'PI', 'head')
        span(-0.43, -0.40, 0.04 * sx, 0.08 * sx, 0.98, 1.03, 'FG', 'head')   # fangs
    span(-0.42, -0.40, -0.04, 0.04, 1.06, 1.10, 'NS', 'head')
    for sx, s in K.sides():   # membrane wings spread from the folded ones
        b = f'wing.{s}'
        span(-0.20, 0.34, 0.59 * sx, 0.66 * sx, 0.46, 0.86, 'WM', b)
        span(-0.10, 0.30, 0.66 * sx, 0.74 * sx, 0.56, 0.92, 'WM', b)
        span(0.00, 0.26, 0.74 * sx, 0.80 * sx, 0.66, 0.96, 'WT', b)
    bolt(K, 0.0, -0.47, 0.80, 0.08, 'YB', 'body')


CLIPS = BIRD_CLIPS
PREVIEW = preview(target=(0, 0, 1.0), ortho=3.5)
