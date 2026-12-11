# Plasma Drake (Tempest, Epic): violet chibi dragon with a glowing plasma bloom on its head and cyan horns.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('LotusDragon')
NAME = 'PlasmaDrake'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='c07aff', L='dcb0ff', S='a85af0', D='8a3ad8', PI='ffffff', TT='6ad8ff',
               IR='6ad8ff', NS='5a1a8a', CR='f0e0ff', GD='6ad8ff', GO='3aa0ff', LP='e0f8ff', LQ='9af0ff',
               LG='6ad8ff', LK='3aa0ff', WM='e8d0ff', PK='ff9ad8')
GLOW = {'LQ', 'LG'}
BONES, HEAD = B.BONES, B.HEAD
build = B.build
CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
