# Hail Wolf (Cloud, Uncommon): frosty white wolf with ice-blue markings, ice spikes along its back and floating snow sparks.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'HailWolf'
STUDS = 2.3
PALETTE = dict(M='eef6ff', L='ffffff', S='d6e8fb', D='b4cfee', PI='9fd4ff', TT='7cc8ff',
               EY='1a2440', IR='3aa0ff', WH='ffffff', PK='ffb6cf', NS='2a3450', IC='bff0ff', ID='7fd8ff')
GLOW = {'IC'}
BONES, HEAD = quad_rig(tail=3)


def build(K):
    span = K.span
    quad(K, snout='fox', ears='fox', tail='fox', paws='S')
    span(-0.54, -0.30, -0.25, 0.25, 0.72, 0.80, 'ID', 'head')            # frost collar
    for sx in (1, -1):
        span(-0.785, -0.78, 0.22 * sx, 0.30 * sx, 0.88, 0.94, 'TT', 'head')
        orb(K, 0.50 * sx, -0.30, 1.02, 0.06, 'IC', 'body')
    for y in (-0.16, 0.06, 0.26):                                          # ice spikes on the back
        K.spike((0, y, 0.77), (0, 0.35, 1), 0.24, 0.13, 'ID', 'IC', 'body')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
