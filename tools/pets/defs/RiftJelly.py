# Rift Jelly (Rift, Uncommon): a floating teal jellyfish with a cute face, pink spots and glowing tentacle tips.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'RiftJelly'
STUDS = 2.2
PALETTE = dict(M='6af5e0', L='b8fff2', S='3ad8c4', D='2ab8a8', TN='a0fff0', TP='ff8ae0',
               EY='0e2a30', IR='2a8a90', WH='ffffff', PK='ff9ad8', NS='0e2a30', GL='c8fff8')
GLOW = {'GL', 'TP'}
BONES = [('root', (0, 0, 0), (0, 0, 0.3), None),
         ('body', (0, 0, 0.9), (0, 0, 1.3), 'root'),
         ('head', (0, 0, 1.0), (0, -0.2, 1.3), 'body'),
         ('t1', (0, 0, 0.94), (0, 0, 0.64), 'body'),
         ('t2', (0, 0, 0.64), (0, 0, 0.36), 't1')]
HEAD = dict(scale=1.0, pivot=(0, 0, 1.0), bones=('head',))


def build(K):
    span = K.span
    span(-0.40, 0.40, -0.40, 0.40, 0.94, 1.00, 'S', 'head')                # bell rim
    span(-0.36, 0.36, -0.36, 0.36, 1.00, 1.30, 'M', 'head')
    span(-0.30, 0.30, -0.30, 0.30, 1.30, 1.42, 'L', 'head')
    span(-0.20, 0.20, -0.20, 0.20, 1.42, 1.48, 'L', 'head')
    eyes(K, -0.36, 1.08, dx=(0.07, 0.22), h=0.15)
    span(-0.365, -0.36, -0.04, 0.04, 1.03, 1.05, 'NS', 'head')
    for x, z in ((0.27, 1.22), (-0.29, 1.26)):
        span(-0.37, -0.36, x - 0.04, x + 0.04, z - 0.04, z + 0.04, 'TP', 'head')
    for x, z in ((0.18, 1.36), (-0.10, 1.38)):
        span(-0.31, -0.30, x - 0.04, x + 0.04, z - 0.04, z + 0.02, 'TP', 'head')
    i = 0
    for x in (-0.24, -0.08, 0.08, 0.24):
        for y in (-0.16, 0.16):
            k = 'TN' if i % 2 else 'L'
            span(y - 0.04, y + 0.04, x - 0.04, x + 0.04, 0.64, 0.94, k, 't1')
            span(y - 0.035, y + 0.035, x - 0.035, x + 0.035, 0.42, 0.64, k, 't2')
            span(y - 0.03, y + 0.03, x - 0.03, x + 0.03, 0.36, 0.42, 'GL', 't2')
            i += 1


def idle(f):
    ph = TAU * f / 90
    return {'t1': (6 * S(ph), 0, 0), 't2': (10 * S(ph - 1.0), 0, 0), 'head': (0, 0, 4 * S(ph)),
            'root_loc': (0, 0, 0.06 * S(ph))}


CLIPS = {'Idle': (90, idle), 'Walk': (90, idle)}
PREVIEW = preview(target=(0, 0, 0.95), ortho=3.0)
