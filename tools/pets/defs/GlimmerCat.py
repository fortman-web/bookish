# Glimmer Cat (Celestial, Epic): a lilac cat with a pink collar, a white star charm and a sparkling tail tip.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('ShadowCat')
NAME = 'GlimmerCat'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='c8a8ff', L='e6d8ff', S='b08cf0', D='9070d8', PI='ffb0e0', TT='ffffff',
               EY='3a2a6a', IR='b08cf0', PK='ffb0e0', NS='ff8ad8', CL='ff8ad8', GD='ffffff', SM='fff0ff', SL='ffffff')
GLOW = {'SM', 'SL', 'GD'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    for sx in (1, -1):
        star(K, 0.48 * sx, -0.30, 1.30, 0.05, 'SL', 'root')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
