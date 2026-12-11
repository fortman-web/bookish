# Phoenix Chick (Shogun, Legendary): round orange chick with a glowing flame crest, flame wing tips and a flame tail.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'PhoenixChick'
STUDS = 2.4
PALETTE = dict(M='ff9a2a', L='ffc45a', S='ff7a1a', D='e0581a', CR='fff0b8', WT='ff3a2a',
               EY='2a1410', IR='ff3a2a', WH='ffffff', PK='ff8a8a', BK='ffe14a', BD='e09a1a', OR='ffcf3a',
               F1='ff3a2a', F2='ff9a1f', F3='ffe85a')
GLOW = {'F3'}
BONES, HEAD = bird_rig()


def build(K):
    span, sym = K.span, K.sym
    bird(K, beak='short', chest=True)
    # flame crest on the head (stepped, glowing core)
    flame(K, 0, -0.10, 1.46, 0.18, 0.40, ['F1', 'F2', 'F3'], 'head')
    for sx in (1, -1):
        flame(K, 0.15 * sx, -0.02, 1.44, 0.13, 0.24, ['F1', 'F2'], 'head')
        flame(K, 0.26 * sx, 0.10, 1.42, 0.10, 0.16, ['F1', 'F2'], 'head')
    # flame tail rising behind
    flame(K, 0, 0.60, 0.40, 0.30, 0.56, ['F1', 'F2', 'F3'], 'tail')
    # flame wing tips
    for sx, s in K.sides():
        span(0.30, 0.50, 0.50 * sx, 0.58 * sx, 0.70, 0.84, 'F1', f'wing.{s}')
        span(0.34, 0.46, 0.51 * sx, 0.57 * sx, 0.84, 0.92, 'F2', f'wing.{s}')
    # ember freckles on the cheeks
    for sx in (1, -1):
        span(-0.41, -0.40, 0.30 * sx, 0.34 * sx, 1.02, 1.06, 'F1', 'head')


CLIPS = BIRD_CLIPS
PREVIEW = preview(target=(0, -0.05, 1.05), ortho=3.3)
