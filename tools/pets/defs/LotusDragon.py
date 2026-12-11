# Lotus Dragon (Blossom, Legendary): pink chibi dragon, gold horns, a lotus blooming on its head, petal wings, leaf tail.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'LotusDragon'
STUDS = 2.5
PALETTE = dict(M='ff9ad0', L='ffc6e6', S='f27cbc', D='d95ea2', PI='ffffff', TT='5ccf6a',
               EY='2a1430', IR='ff3d9a', WH='ffffff', PK='ff7fb0', NS='b0407a', CR='fff0c8',
               GD='ffd24a', GO='e8a520', LP='fff0f7', LQ='ffb3dc', LG='5ccf6a', LK='3fa652', WM='ffd6ee')
GLOW = set()
BONES, HEAD = quad_rig(tail=3)
for s, sx in (('L', 1), ('R', -1)):
    BONES.append((f'wing.{s}', (0.26 * sx, -0.10, 0.74), (0.60 * sx, 0.10, 1.10), 'body'))


def build(K):
    span, sym = K.span, K.sym
    quad(K, snout='fox', ears='none', tail='none', paws='L', nose='NS')
    # belly plates
    for z in (0.36, 0.48, 0.60):
        span(-0.54, -0.46, -0.16, 0.16, z, z + 0.09, 'CR', 'body')
    # back spines
    for y in (-0.20, 0.0, 0.20, 0.38):
        span(y, y + 0.10, -0.04, 0.04, 0.79, 0.86, 'GD', 'body')
    # gold horns sweeping back
    for sx, s in K.sides():
        b = f'ear.{s}'
        span(-0.56, -0.44, 0.12 * sx, 0.22 * sx, 1.24, 1.34, 'GD', b)
        span(-0.50, -0.38, 0.14 * sx, 0.22 * sx, 1.34, 1.42, 'GD', b)
        span(-0.44, -0.32, 0.15 * sx, 0.21 * sx, 1.42, 1.48, 'GO', b)
    # lotus on the head: outer petals, inner petals, gold heart
    for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        span(-0.56 + dy * 0.10 - 0.06, -0.56 + dy * 0.10 + 0.06, dx * 0.10 - 0.06, dx * 0.10 + 0.06, 1.26, 1.36, 'LQ', 'head')
    span(-0.62, -0.50, -0.06, 0.06, 1.26, 1.42, 'LP', 'head')
    span(-0.58, -0.54, -0.02, 0.02, 1.42, 1.45, 'GD', 'head')
    # wings: bone edge + layered membrane, raised behind the shoulders
    for sx, s in K.sides():
        b = f'wing.{s}'
        span(-0.04, 0.06, 0.30 * sx, 0.66 * sx, 1.00, 1.06, 'S', b)
        span(-0.02, 0.04, 0.34 * sx, 0.64 * sx, 0.78, 1.00, 'WM', b)
        span(-0.02, 0.04, 0.44 * sx, 0.62 * sx, 0.66, 0.78, 'WM', b)
        span(-0.03, 0.05, 0.62 * sx, 0.70 * sx, 0.92, 1.10, 'S', b)
    # tail: tapering, curling up into a lotus leaf
    span(0.44, 0.74, -0.14, 0.14, 0.48, 0.70, 'M', 'tail1')
    span(0.74, 0.96, -0.10, 0.10, 0.56, 0.74, 'M', 'tail2')
    span(0.90, 1.02, -0.08, 0.08, 0.74, 0.92, 'S', 'tail3')
    span(0.84, 1.10, -0.18, 0.18, 0.92, 0.98, 'LG', 'tail3')
    span(0.88, 1.06, -0.12, 0.12, 0.98, 1.02, 'LK', 'tail3')


CLIPS = QUAD_CLIPS
PREVIEW = preview(ortho=3.6)
