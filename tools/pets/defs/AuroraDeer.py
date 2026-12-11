# Aurora Deer (Tempest, Rare): mint deer-spirit with pale antlers, an aurora mane and tail in violet and pink, floating sparkles.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('GoldenKirin')
NAME = 'AuroraDeer'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='a8f5dc', L='d8fff0', S='7fe6c6', D='5ac8a6', PI='ffd0f0', TT='b07aff',
               IR='b07aff', NS='2a5a4a', HF='3a5a6a', AN='f0f8ff', AD='c8e0ff', T1='b07aff', T2='ffb0f5', SC='d8fff0')
GLOW = {'T1', 'T2'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    for sx in (1, -1):
        star(K, 0.55 * sx, -0.10, 1.35, 0.07, 'T2', 'root')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
