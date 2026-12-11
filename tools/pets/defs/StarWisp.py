# Star Wisp (Rift, Legendary): a round little will-o-wisp with a glowing star flame and two orbiting stars.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'StarWisp'
STUDS = 2.3
PALETTE = dict(M='fff6c0', L='ffffff', S='ffe680', D='f5c84a', EY='2a2030', IR='ffb21e', WH='ffffff',
               PK='ffb0c0', F1='ffe680', F2='fff6c0', F3='ffffff', ST='ffd24a')
GLOW = {'F1', 'F2', 'F3', 'ST'}
BONES = [('root', (0, 0, 0), (0, 0, 0.3), None),
         ('body', (0, 0, 0.6), (0, 0, 1.0), 'root'),
         ('head', (0, 0, 0.8), (0, -0.2, 1.2), 'body'),
         ('flame', (0, 0, 1.2), (0, 0, 1.6), 'head'),
         ('ring', (0, 0, 0.9), (0, 0, 1.2), 'root')]
HEAD = dict(scale=1.0, pivot=(0, 0, 0.8), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.30, 0.30, -0.30, 0.30, 0.60, 1.10, 'M', 'head')
    span(-0.24, 0.24, -0.24, 0.24, 1.10, 1.20, 'L', 'head')
    span(-0.24, 0.24, -0.24, 0.24, 0.52, 0.60, 'S', 'head')
    sym(-0.24, 0.24, 0.30, 0.34, 0.66, 1.04, 'S', 'head')
    eyes(K, -0.30, 0.82, dx=(0.07, 0.21), h=0.15)
    span(-0.305, -0.30, -0.03, 0.03, 0.74, 0.77, 'EY', 'head')
    flame(K, 0, 0.02, 1.20, 0.36, 0.44, ['F1', 'F2', 'F3'], 'flame')
    span(0.00, 0.20, -0.14, 0.14, 0.40, 0.52, 'S', 'body')                # wispy tail
    span(0.10, 0.26, -0.08, 0.08, 0.28, 0.40, 'D', 'body')
    for sx in (1, -1):
        star(K, 0.55 * sx, -0.05, 1.00, 0.08, 'ST', 'ring')


def idle(f):
    ph = TAU * f / 90
    return {'root_loc': (0, 0, 0.06 * S(ph)), 'flame': (0, 6 * S(ph * 2), 0), 'ring': (0, 0, 360 * f / 90)}


CLIPS = {'Idle': (90, idle), 'Walk': (90, idle)}
PREVIEW = preview(target=(0, 0, 0.95), ortho=3.0)
