# Cosmic Moth (Eclipse, Epic): a lilac moth with feathery glowing antennae and huge starry wings.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'CosmicMoth'
STUDS = 2.2
PALETTE = dict(M='c89aff', L='e6d0ff', S='a87ae8', D='8a5ad0', CR='fff0ff', WT='6a3ab0',
               EY='1a1030', IR='ff7ad8', WH='ffffff', PK='ff9ad8', OR='6a3ab0', AT='4a2a80', AG='ffd0ff',
               W1='b07aff', W2='6ad8ff', W3='ffffff')
GLOW = {'AG', 'W2', 'W3'}
BONES, HEAD = bird_rig()


def build(K):
    span = K.span
    bird(K, beak='none', chest=True, legs='OR')
    for sx in (1, -1):
        span(-0.30, -0.24, 0.10 * sx, 0.14 * sx, 1.48, 1.70, 'AT', 'head')
        span(-0.32, -0.22, 0.12 * sx, 0.28 * sx, 1.70, 1.80, 'AG', 'head')
    for sx, s in K.sides():
        b = f'wing.{s}'
        span(0.30, 0.36, 0.56 * sx, 1.02 * sx, 0.80, 1.40, 'W1', b)        # upper wing
        span(0.30, 0.36, 0.56 * sx, 0.86 * sx, 0.34, 0.80, 'W1', b)        # lower wing
        span(0.30, 0.36, 0.56 * sx, 1.02 * sx, 1.40, 1.46, 'WT', b)
        span(0.30, 0.36, 1.02 * sx, 1.08 * sx, 0.80, 1.46, 'WT', b)
        span(0.30, 0.36, 0.86 * sx, 0.92 * sx, 0.34, 0.80, 'WT', b)
        span(0.29, 0.30, 0.70 * sx, 0.86 * sx, 1.00, 1.16, 'W2', b)        # eye spot
        star(K, 0.92 * sx, 0.29, 1.30, 0.04, 'W3', b)
        star(K, 0.72 * sx, 0.29, 0.56, 0.04, 'W3', b)


CLIPS = BIRD_CLIPS
PREVIEW = preview(target=(0, 0, 1.0), ortho=3.8)
