# Genesis (Cosmos, Secret): a pure-white flower spirit with rainbow petals, a halo and orbiting light.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('EternalBloom')
NAME = 'Genesis'
STUDS = 3.0
PALETTE = dict(B.PALETTE, M='ffffff', L='ffffff', S='eef0ff', D='d8dcf8', P1='ff9ad8', P2='9ad8ff', P3='fff39a',
               FC='ffffff', IR='8a6aff', LF='a0ffd8', LD='6ad8b0', GL='ffffff', GS='fff39a', PK='ffb0d8', HL='fff39a')
GLOW = {'GL', 'GS', 'HL'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    halo(K, 1.80, 0.30, 0.06, 'HL', 'head')


CLIPS = B.CLIPS
PREVIEW = preview(target=(0, 0, 1.1), ortho=3.4)
