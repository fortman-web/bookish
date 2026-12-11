# Blossom Owl (Shogun, Rare): pink owl with ear tufts, cream heart face, a sakura blossom on its head, petal chevrons.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'BlossomOwl'
STUDS = 2.2
PALETTE = dict(M='ffa8cf', L='ffd0e6', S='f088b8', D='d0679a', CR='fff2f6', WT='c85590',
               EY='2a1424', IR='ff5aa0', WH='ffffff', PK='ff7aa8', BK='ffc23a', BD='e08a1a', OR='ffb03a',
               SP='ffffff', SC='ff5aa0', CH='d0679a')
GLOW = set()
BONES, HEAD = bird_rig()


def build(K):
    span, sym = K.span, K.sym
    bird(K, beak='short', chest=True, tufts=True)
    # heart face disc behind the eyes
    span(-0.405, -0.40, -0.37, 0.37, 1.02, 1.36, 'CR', 'head')
    span(-0.405, -0.40, -0.30, 0.30, 0.96, 1.02, 'CR', 'head')
    # petal chevrons on the chest
    for r, cols in ((0.64, (-0.11, 0.11)), (0.50, (-0.15, 0.0, 0.15))):
        for c in cols:
            span(-0.48, -0.47, c - 0.05, c + 0.05, r, r + 0.04, 'CH', 'body')
    # sakura blossom on the crown + a petal on one wing
    flower(K, 0.24, -0.41, 1.36, 0.30, 'SP', 'SC', 'head', up=False)
    span(-0.10, 0.06, 0.585, 0.60, 0.60, 0.72, 'SP', 'wing.L')


CLIPS = BIRD_CLIPS
PREVIEW = preview(target=(0, -0.1, 1.0), ortho=3.1)
