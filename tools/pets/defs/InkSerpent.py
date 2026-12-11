# Ink Serpent (Blossom, Uncommon): a coiled navy snake painted with white ink bands, gold eyes, forked tongue.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'InkSerpent'
STUDS = 2.3
PALETTE = dict(M='4a52a8', L='6a74d0', S='3a4290', D='f2ead2', IK='f6f2e6', TT='4a52a8',
               EY='15142a', IR='ffc83a', WH='ffffff', PK='ff8fb6', NS='15142a', TG='ff3d5a')
GLOW = set()
BONES, HEAD = chain_rig([(0, 0.05, 0.05), (0, 0.05, 0.30), (0, -0.05, 0.52), (0, -0.28, 0.86)], (0, -0.30, 0.86), 1.3)


def build(K):
    span = K.span
    # base coil (filled, with a lighter rounded top step) + tail tip curling out at the back
    ring(K, 0, 0.05, 0.0, 0.24, 0.56, 0.24, 'M', 'seg1', inner='S')
    ring(K, 0, 0.05, 0.24, 0.28, 0.50, 0.14, 'L', 'seg1')
    span(0.40, 0.58, 0.40, 0.70, 0.0, 0.16, 'M', 'seg1')
    span(0.44, 0.54, 0.70, 0.84, 0.0, 0.10, 'L', 'seg1')
    # second coil, smaller, on top
    ring(K, 0, 0.08, 0.28, 0.48, 0.42, 0.20, 'M', 'seg2', inner='S')
    ring(K, 0, 0.08, 0.48, 0.52, 0.36, 0.12, 'L', 'seg2')
    # white ink bands wrapped round the outside of the coils
    for cx, cy, r, z0, z1, bone in ((0, 0.05, 0.56, 0.0, 0.28, 'seg1'), (0, 0.08, 0.42, 0.28, 0.52, 'seg2')):
        for t in (-0.25, 0.20):
            span(cy - r - 0.01, cy - r, cx + t * r * 2 - 0.05, cx + t * r * 2 + 0.05, z0 + 0.02, z1 - 0.02, 'IK', bone)
            span(cy + r, cy + r + 0.01, cx - t * r * 2 - 0.05, cx - t * r * 2 + 0.05, z0 + 0.02, z1 - 0.02, 'IK', bone)
            span(cy + t * r * 2 - 0.05, cy + t * r * 2 + 0.05, cx - r - 0.01, cx - r, z0 + 0.02, z1 - 0.02, 'IK', bone)
            span(cy - t * r * 2 - 0.05, cy - t * r * 2 + 0.05, cx + r, cx + r + 0.01, z0 + 0.02, z1 - 0.02, 'IK', bone)
    # rising neck with cream belly scales on the front
    span(-0.40, -0.14, -0.16, 0.16, 0.50, 0.88, 'M', 'seg3')
    span(-0.42, -0.40, -0.11, 0.11, 0.48, 0.86, 'D', 'seg3')
    for z in (0.56, 0.68, 0.80):
        span(-0.425, -0.42, -0.11, 0.11, z, z + 0.02, 'S', 'seg3')
    span(-0.14, -0.13, -0.12, 0.12, 0.62, 0.70, 'IK', 'seg3')
    # head: wide wedge, big eyes, tongue
    span(-0.62, -0.18, -0.26, 0.26, 0.86, 1.10, 'M', 'head')
    span(-0.58, -0.22, -0.22, 0.22, 1.10, 1.16, 'L', 'head')
    span(-0.68, -0.62, -0.18, 0.18, 0.88, 1.02, 'M', 'head')
    span(-0.40, -0.30, -0.20, 0.20, 1.16, 1.18, 'IK', 'head')
    eyes(K, -0.62, 0.98, dx=(0.06, 0.22), h=0.14)
    span(-0.69, -0.68, -0.05, -0.02, 0.97, 1.00, 'NS', 'head')
    span(-0.69, -0.68, 0.02, 0.05, 0.97, 1.00, 'NS', 'head')
    span(-0.80, -0.68, -0.02, 0.02, 0.89, 0.91, 'TG', 'head')
    span(-0.86, -0.80, -0.05, -0.02, 0.89, 0.91, 'TG', 'head')
    span(-0.86, -0.80, 0.02, 0.05, 0.89, 0.91, 'TG', 'head')


CLIPS = chain_clips(3, amp=6, bob=0.0)
PREVIEW = preview(target=(0, 0, 0.6), ortho=3.0)
