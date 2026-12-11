# Nebula Fox (Cosmos, Rare): a pink-violet fox with cyan markings and two floating star sparks.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('SpiritFox')
NAME = 'NebulaFox'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='ff8ae8', L='ffc0f4', S='e86ad8', D='c04ab8', PI='8a5aff', TT='6ad8ff',
               IR='6a5aff', NS='4a1a5a', MG='6ad8ff', GL='fff3a8', GB='ffffff', PK='ffb0e0')
GLOW = {'GL', 'GB'}
BONES, HEAD = B.BONES, B.HEAD
build = B.build
CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
