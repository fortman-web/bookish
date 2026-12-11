# Singularity Owl (Cosmos, Epic): a teal owl with a dark cosmic face disc, glowing eyes and a star blossom.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('BlossomOwl')
NAME = 'SingularityOwl'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='3af0d0', L='a0fff0', S='20c8b0', D='14988a', CR='1a2a4a', WT='1a2a4a',
               IR='3af0d0', PK='7affe0', BK='fff3a8', BD='ffd24a', OR='14988a', SP='ffffff', SC='8a6aff', CH='1a2a4a',
               HL='8a6aff')
GLOW = {'IR', 'SC', 'HL'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    halo(K, 1.84, 0.30, 0.05, 'HL', 'head')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
