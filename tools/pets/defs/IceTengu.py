# Ice Tengu (Thunder, Rare): icy-blue crow spirit with a long gold beak, a little red cap, ice feathers and a frost fan.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'IceTengu'
STUDS = 2.2
PALETTE = dict(M='7fb8ff', L='c8e4ff', S='5f9ae8', D='4a7ccc', CR='eaf6ff', WT='2a3a6a',
               EY='1a2040', IR='6ad8ff', WH='ffffff', PK='ffb0c8', BK='ffd24a', BD='e0a020', OR='2a3a6a',
               IC='d8f8ff', ID='9fe6ff', RD='ff4a5a', RO='c0303a')
GLOW = {'IC'}
BONES, HEAD = bird_rig()


def build(K):
    span = K.span
    bird(K, beak='long', chest=True, legs='OR')
    span(-0.14, 0.04, -0.08, 0.08, 1.48, 1.58, 'RD', 'head')               # tokin cap
    span(-0.12, 0.02, -0.05, 0.05, 1.58, 1.62, 'RO', 'head')
    for sx, s in K.sides():
        K.spike((0.56 * sx, 0.40, 0.80), (0.35 * sx, 0.6, 0.6), 0.26, 0.11, 'ID', 'IC', f'wing.{s}')
    span(-0.40, -0.36, -0.76, -0.56, 0.70, 0.94, 'IC', 'wing.R')           # frost fan + handle
    span(-0.40, -0.36, -0.68, -0.64, 0.56, 0.70, 'RO', 'wing.R')


CLIPS = BIRD_CLIPS
PREVIEW = preview(target=(0, -0.1, 1.0), ortho=3.4)
