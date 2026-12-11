# Astral Dragon (Cosmos, Legendary): a white-and-gold chibi dragon with a glowing blue star-bloom on its head.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('LotusDragon')
NAME = 'AstralDragon'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='f6f8ff', L='ffffff', S='dfe6f8', D='c4cfe8', PI='ffd24a', TT='6ab0ff',
               IR='3a8aff', NS='8a9ac8', CR='fff3c8', GD='ffd24a', GO='e8a520', LP='ffffff', LQ='9ad0ff',
               LG='6ab0ff', LK='3a8aff', WM='d8e8ff', ST='fff3a8')
GLOW = {'LQ', 'ST'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    for sx in (1, -1):
        star(K, 0.62 * sx, -0.20, 1.40, 0.07, 'ST', 'root')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
