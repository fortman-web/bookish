# Astral Koi (Celestial, Legendary): a white koi with sky-blue and violet patches and a glowing star on its head.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('KoiSpirit')
NAME = 'AstralKoi'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='eaf4ff', L='ffffff', S='cfe2fa', D='b0c8ee', OR='6ab0ff', RD='b07aff',
               FN='9ad0ff', FT='e0f0ff', IR='3a6ae0', GL='fff3a8')
GLOW = {'GL'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    star(K, 0.0, -0.42, 1.04, 0.08, 'GL', 'head', face=False)


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
