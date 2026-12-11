# Oni Pup (Shogun, Epic): red pup with yellow oni horns, tiny fangs, a tiger-stripe collar and a club-shaped tail.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'OniPup'
STUDS = 2.3
PALETTE = dict(M='ff4a4a', L='ff8a7a', S='e33232', D='b52228', PI='ffd24a', TT='ffd24a',
               EY='1e1216', IR='ffd24a', WH='ffffff', PK='ffb0a0', NS='3a1216', HN='ffd24a', HT='fff3c8',
               YL='ffd24a', BK='241c20', FG='ffffff', CR='ffd8c8')
GLOW = set()
BONES, HEAD = quad_rig(tail=2)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.34, 0.42, 0.33, 0.30, 0.68), snout='dog', ears='floppy', tail='none', paws='CR', eye_look='angry', ear_col='D')
    # oni horns
    for sx in (1, -1):
        K.spike((0.15 * sx, -0.58, 1.24), (0.25 * sx, 0, 1), 0.26, 0.12, 'HN', 'HT', 'head')
    # fangs poking down from the muzzle
    for sx in (1, -1):
        span(-0.93, -0.90, 0.07 * sx, 0.11 * sx, 0.76, 0.82, 'FG', 'head')
    # tiger-stripe collar
    span(-0.54, -0.30, -0.25, 0.25, 0.72, 0.80, 'YL', 'head')
    for x in (-0.18, -0.06, 0.06, 0.18):
        span(-0.545, -0.54, x - 0.02, x + 0.02, 0.72, 0.80, 'BK', 'head')
    # dark red stripes over the back
    for y in (-0.12, 0.10, 0.28):
        span(y, y + 0.06, -0.24, 0.24, 0.74, 0.75, 'D', 'body')
    # club tail: thin root, spiky yellow bulb
    span(0.42, 0.62, -0.06, 0.06, 0.58, 0.70, 'M', 'tail1')
    span(0.58, 0.80, -0.12, 0.12, 0.62, 0.86, 'YL', 'tail2')
    for dz, dy in ((0.86, 0.69), (0.74, 0.81)):
        span(dy - 0.03, dy + 0.03, -0.03, 0.03, dz, dz + 0.06, 'BK', 'tail2')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
