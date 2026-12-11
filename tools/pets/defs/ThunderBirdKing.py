# Thunderbird King (Thunder, Legendary): golden chick-king with an electric-blue crest, bolt wing tips and a lightning chest mark.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('PhoenixChick')
NAME = 'ThunderBirdKing'
STUDS = 2.5
PALETTE = dict(B.PALETTE, M='ffd23a', L='ffe88a', S='f2b81e', D='d99a10', CR='fff6cf', WT='2a6aff',
               IR='2a6aff', PK='ffb08a', F1='2a6aff', F2='5ab0ff', F3='bff4ff', YB='bff4ff')
GLOW = {'F3', 'YB'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    bolt(K, 0.0, -0.47, 0.76, 0.06, 'YB', 'body')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
