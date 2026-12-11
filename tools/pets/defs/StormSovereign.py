# Storm Sovereign (Tempest, Mythical): a storm-grey nine-tailed fox with lightning-yellow markings and crackling sparks.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('KitsunePrime')
NAME = 'StormSovereign'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='3a4470', L='5a68a0', S='2c3458', D='232a48', PI='ffe14a', TT='ffe14a',
               EY='0e1020', IR='ffe14a', PK='8a9aff', NS='0e1020', RD='ffe14a', GD='ffffff', GO='c8d4ff',
               F1='ffe14a', F2='fffbc0')
GLOW = {'F1', 'F2', 'IR'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    for sx in (1, -1):
        bolt(K, 0.58 * sx, -0.30, 1.55, 0.05, 'F1', 'root')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
