# Ember Kit (Starter, Uncommon): orange kitten, dark ear tips, cream chest, a flame burning on its tail tip.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'EmberKit'
STUDS = 2.2
PALETTE = dict(M='ff9a3c', L='ffc078', S='f07f26', D='c95f1a', PI='ff7a7a', TT='ffd84a',
               EY='241a20', IR='ff6a1a', WH='ffffff', PK='ff8c8c', NS='ff5e7e', CR='fff1d6',
               F1='ff4a1f', F2='ff9a1f', F3='ffe14a', ET='5a2a18')
GLOW = {'F3'}
BONES, HEAD = quad_rig(tail=3)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.32, 0.40, 0.29, 0.30, 0.66), snout='cat', ears='cat', tail='cat', paws='CR')
    span(-0.50, -0.42, -0.20, 0.20, 0.38, 0.70, 'CR', 'body')                 # cream chest
    span(-0.80, -0.78, -0.13, 0.13, 0.80, 0.86, 'CR', 'head')                  # chin
    for sx, s in K.sides():                                                     # dark ear tips
        span(-0.60, -0.48, 0.22 * sx, 0.29 * sx, 1.42, 1.48, 'ET', f'ear.{s}')
    for x in (-0.08, 0.0, 0.08):                                                # forehead flame mark
        span(-0.785, -0.78, x - 0.025, x + 0.025, 1.12, 1.16 + (0.04 if x == 0 else 0), 'F1', 'head')
    for y in (0.0, 0.14, 0.28):                                                 # back stripes
        span(y, y + 0.06, -0.20, 0.20, 0.74, 0.76, 'S', 'body')
    flame(K, 0, 0.78, 1.28, 0.26, 0.34, ['F1', 'F2', 'F3'], 'tail3')            # the tail flame


CLIPS = QUAD_CLIPS
PREVIEW = preview()
