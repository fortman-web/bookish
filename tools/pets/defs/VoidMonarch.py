# Void Monarch (Cosmos, Mythical): a dark royal moth with a gold crown and black-violet wings marked in glowing pink and gold.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('CosmicMoth')
NAME = 'VoidMonarch'
STUDS = 2.4
PALETTE = dict(B.PALETTE, M='2a1a48', L='4a2a7a', S='1e1038', D='140a28', CR='6a3ab0', WT='b06aff',
               IR='ff7ad8', PK='ff7ad8', OR='140a28', AT='140a28', AG='ff7ad8',
               W1='1a0a30', W2='ff7ad8', W3='ffd24a', GD='ffd24a')
GLOW = {'AG', 'W2', 'W3', 'WT'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    span = K.span
    span(-0.12, 0.04, -0.22, 0.22, 1.48, 1.52, 'GD', 'head')                # crown
    for x in (-0.16, 0.0, 0.16):
        span(-0.10, 0.02, x - 0.04, x + 0.04, 1.52, 1.64, 'GD', 'head')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
