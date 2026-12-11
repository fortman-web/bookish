# Koi Spirit (Shrine, Rare): a floating koi, white with orange-red patches, flowing fins and tail, whiskers, glowing bubbles.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'KoiSpirit'
STUDS = 2.3
PALETTE = dict(M='fbf7f2', L='ffffff', S='ece4da', D='d8cbbb', OR='ff6a2a', RD='e8302a', FN='ffb08a', FT='ffd9c4',
               EY='1a1a24', IR='3a3a55', WH='ffffff', PK='ff9aa0', NS='1a1a24', GL='9ff6ff')
GLOW = {'GL'}
BONES, HEAD = chain_rig([(0, -0.30, 0.80), (0, 0.10, 0.80), (0, 0.45, 0.82), (0, 0.75, 0.86)], (0, -0.30, 0.80), 1.25)


def build(K):
    span, sym = K.span, K.sym
    # body: a stepped spindle floating at z 0.5 - 1.1
    span(-0.30, 0.10, -0.26, 0.26, 0.56, 1.04, 'M', 'seg1')
    span(-0.26, 0.06, -0.20, 0.20, 1.04, 1.10, 'L', 'seg1')
    span(-0.26, 0.06, -0.20, 0.20, 0.50, 0.56, 'D', 'seg1')
    span(0.10, 0.45, -0.20, 0.20, 0.60, 1.00, 'M', 'seg2')
    span(0.12, 0.42, -0.14, 0.14, 1.00, 1.05, 'L', 'seg2')
    span(0.45, 0.72, -0.12, 0.12, 0.66, 0.96, 'M', 'seg3')
    # koi patches (proud of the surface)
    span(-0.20, 0.04, -0.27, 0.12, 0.90, 1.11, 'OR', 'seg1')
    span(0.16, 0.34, -0.05, 0.21, 0.86, 1.06, 'RD', 'seg2')
    span(0.50, 0.66, -0.13, 0.06, 0.80, 0.97, 'OR', 'seg3')
    sym(-0.10, 0.06, 0.26, 0.27, 0.62, 0.80, 'OR', 'seg1')
    # dorsal fin + side fins + flowing tail fan
    span(-0.10, 0.36, -0.03, 0.03, 1.05, 1.18, 'FN', 'seg2')
    for sx, s in K.sides():
        span(-0.20, 0.04, 0.26 * sx, 0.44 * sx, 0.60, 0.64, 'FN', 'seg1')
        span(-0.16, 0.0, 0.44 * sx, 0.52 * sx, 0.56, 0.60, 'FT', 'seg1')
    span(0.72, 0.96, -0.04, 0.04, 0.70, 1.12, 'FN', 'seg3')
    span(0.86, 1.06, -0.04, 0.04, 1.00, 1.22, 'FT', 'seg3')
    span(0.86, 1.06, -0.04, 0.04, 0.58, 0.76, 'FT', 'seg3')
    # head: blunt front with big eyes and whiskers
    span(-0.56, -0.30, -0.24, 0.24, 0.60, 1.00, 'M', 'head')
    span(-0.52, -0.30, -0.18, 0.18, 1.00, 1.04, 'OR', 'head')
    eyes(K, -0.56, 0.78, dx=(0.07, 0.22), h=0.16)
    span(-0.58, -0.56, -0.06, 0.06, 0.64, 0.68, 'RD', 'head')
    for sx in (1, -1):
        span(-0.60, -0.56, 0.06 * sx, 0.10 * sx, 0.62, 0.66, 'FN', 'head')
        span(-0.66, -0.60, 0.09 * sx, 0.12 * sx, 0.56, 0.62, 'FN', 'head')
    # spirit bubbles
    orb(K, 0.30, -0.70, 1.20, 0.05, 'GL', 'root')
    orb(K, -0.36, -0.50, 1.34, 0.035, 'GL', 'root')


CLIPS = chain_clips(3, amp=12, bob=0.06)
PREVIEW = preview(target=(0, 0.1, 0.85), ortho=3.0)
