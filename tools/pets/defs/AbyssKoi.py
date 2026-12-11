# Abyss Koi (Eclipse, Rare): a deep-violet koi with glowing cyan patches and an angler lure.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('KoiSpirit')
NAME = 'AbyssKoi'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='3a1a5e', L='5a2a8a', S='2a1048', D='1e0a36', OR='6af5ff', RD='ff4ad8',
               FN='8a5ae0', FT='c8a0ff', IR='6af5ff', EY='0a0614', NS='0a0614', GL='6af5ff')
GLOW = {'GL', 'OR'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    K.span(-0.48, -0.44, -0.02, 0.02, 1.04, 1.30, 'FN', 'head')            # lure
    orb(K, 0, -0.56, 1.32, 0.05, 'GL', 'head')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
