# Heaven's Eye (Tempest, Secret): a radiant white-and-gold flower spirit with a golden halo.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('EternalBloom')
NAME = 'HeavensEye'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='fffaf0', L='ffffff', S='f0e6cc', D='d8c89a', P1='fff3c0', P2='ffffff', P3='ffd24a',
               FC='ffffff', IR='ffb21e', PK='ffc8a0', LF='ffe68a', LD='e8c050', GL='fff6c8', GS='ffd24a', HL='ffe680')
GLOW = {'GL', 'GS', 'HL'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    halo(K, 1.80, 0.30, 0.06, 'HL', 'head')


CLIPS = B.CLIPS
PREVIEW = preview(target=(0, 0, 1.1), ortho=3.4)
