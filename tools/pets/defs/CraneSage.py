# Crane Sage (Blossom, Rare): white crane with a red crown, black wing tips and neck band, long beak, a wise white beard.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'CraneSage'
STUDS = 2.2
PALETTE = dict(M='f7f8fb', L='ffffff', S='e3e7ef', D='c9d0dc', CR='ffffff', WT='2a2a36',
               EY='1c1a22', IR='3a3a55', WH='ffffff', PK='ffa3b5', BK='e3d98e', BD='8f8650',
               OR='3a3a44', RD='ff3a4a', BW='f2f2f2')
GLOW = set()
BONES, HEAD = bird_rig()
HEAD['offset'] = (0, -0.08, 0.42)
HEAD['scale'] = 1.12   # long neck: lift the head


def build(K):
    span, sym = K.span, K.sym
    bird(K, beak='long', chest=False, legs='OR')
    # red crown cap
    span(-0.30, 0.10, -0.22, 0.22, 1.44, 1.50, 'RD', 'head')
    span(-0.22, 0.02, -0.14, 0.14, 1.50, 1.54, 'RD', 'head')
    # long neck (body bone) with a black band, then wing tips + tail
    span(-0.30, 0.04, -0.17, 0.17, 0.90, 1.34, 'WT', 'body')
    span(-0.26, 0.00, -0.13, 0.13, 1.34, 1.42, 'WT', 'body')
    span(-0.31, 0.05, -0.18, 0.18, 0.90, 0.98, 'M', 'body')
    for sx, s in K.sides():
        span(0.36, 0.56, 0.50 * sx, 0.58 * sx, 0.36, 0.60, 'WT', f'wing.{s}')
    span(0.52, 0.66, -0.26, 0.26, 0.22, 0.40, 'WT', 'tail')
    # sage beard under the beak
    span(-0.46, -0.40, -0.10, 0.10, 0.86, 1.00, 'BW', 'head')
    span(-0.47, -0.42, -0.06, 0.06, 0.78, 0.86, 'BW', 'head')
    # tall legs: extra shin under the body
    for sx, s in K.sides():
        span(-0.12, -0.06, 0.16 * sx, 0.22 * sx, 0.06, 0.26, 'OR', f'leg.{s}')


CLIPS = BIRD_CLIPS
PREVIEW = preview(target=(0, -0.1, 1.0), ortho=3.2)
