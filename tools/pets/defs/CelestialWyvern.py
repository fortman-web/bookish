# Celestial Wyvern (Celestial, Mythical): a cream-and-gold chibi dragon with a golden bloom and a glowing halo.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('LotusDragon')
NAME = 'CelestialWyvern'
STUDS = 2.6
PALETTE = dict(B.PALETTE, M='fff3d8', L='fffbf0', S='f5e0b0', D='e0c080', PI='ffd24a', TT='ffd24a',
               IR='ffb21e', NS='b08a40', CR='ffffff', GD='ffd24a', GO='e8a520', LP='ffffff', LQ='fff3a8',
               LG='ffd24a', LK='e8a520', WM='fff6e0', HL='fff3a8')
GLOW = {'LQ', 'HL'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    halo(K, 1.86, 0.26, 0.05, 'HL', 'head', cy=-0.52)


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
