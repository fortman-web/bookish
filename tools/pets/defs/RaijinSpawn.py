# Raijin Spawn (Thunder, Mythical): a blue oni pup with gold horns and a floating ring of red thunder drums behind it.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('OniPup')
NAME = 'RaijinSpawn'
STUDS = 2.5
PALETTE = dict(B.PALETTE, M='5ab0ff', L='9ad0ff', S='3a8ef0', D='2a6ad0', PI='ffd24a', TT='ffd24a',
               IR='ffd24a', PK='ffb0d0', NS='1a2a50', BK='1a2a50', CR='d8ecff',
               DR='e03a3a', DF='fff3c8', GL='bff4ff')
GLOW = {'GL'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    span = K.span
    for i in range(6):                                                     # drum ring behind the back
        a = math.pi * (0.1 + 0.8 * i / 5)
        x, z = 0.62 * math.cos(a), 0.95 + 0.62 * math.sin(a)
        span(0.50, 0.62, x - 0.09, x + 0.09, z - 0.09, z + 0.09, 'DR', 'body')
        span(0.48, 0.50, x - 0.06, x + 0.06, z - 0.06, z + 0.06, 'DF', 'body')
    for i in range(5):
        a = math.pi * (0.1 + 0.8 * (i + 0.5) / 5)
        orb(K, 0.62 * math.cos(a), 0.56, 0.95 + 0.62 * math.sin(a), 0.035, 'GL', 'body')


CLIPS = B.CLIPS
PREVIEW = preview(ortho=3.8, target=(0, 0.1, 1.0))
