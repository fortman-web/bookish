# Moon Hare (Starter, Rare): pale lavender bunny, long ears, gold crescent moon on its forehead, star pom tail.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'MoonHare'
STUDS = 2.2
PALETTE = dict(M='e4dcff', L='f6f2ff', S='cbbff5', D='a796e0', PI='ffb6d0', TT='fff6c2',
               EY='2a2250', IR='6a5cff', WH='ffffff', PK='ffa8c8', NS='ff8fb0', GD='ffd24a', GO='ffb21e', CR='ffffff')
GLOW = set()
BONES, HEAD = quad_rig(tail=1)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.30, 0.36, 0.30, 0.28, 0.64), leg=0.30, snout='bunny', ears='long', tail='pom', paws='CR', chest=True)
    # gold crescent moon on the forehead (front face, proud)
    span(-0.79, -0.78, -0.12, -0.04, 1.10, 1.20, 'GD', 'head')
    span(-0.79, -0.78, -0.04, 0.06, 1.18, 1.22, 'GD', 'head')
    span(-0.79, -0.78, -0.04, 0.06, 1.08, 1.12, 'GD', 'head')
    span(-0.795, -0.785, -0.11, -0.08, 1.12, 1.18, 'GO', 'head')
    # big hind feet
    for sx, s in K.sides():
        span(0.10, 0.40, 0.14 * sx, 0.32 * sx, 0.0, 0.06, 'CR', f'hind.{s}')
    # tiny gold stars on the back
    for x, y in ((-0.14, -0.04), (0.16, 0.18)):
        span(y - 0.04, y + 0.04, x - 0.012, x + 0.012, 0.70, 0.73, 'GD', 'body')
        span(y - 0.012, y + 0.012, x - 0.04, x + 0.04, 0.70, 0.73, 'GD', 'body')


CLIPS = QUAD_CLIPS
PREVIEW = preview(ortho=3.6, target=(0, 0, 1.05))
