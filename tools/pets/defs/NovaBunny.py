# Nova Bunny (Celestial, Epic): a pink bunny with long ears, a glowing blue nova mark and a star pom tail.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('MoonHare')
NAME = 'NovaBunny'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='ffb0dc', L='ffd8ee', S='f590c8', D='d86aa8', PI='fff3ff', TT='fff6c2',
               IR='ff4aa8', NS='ff6ab0', GD='6ad8ff', GO='3aa0ff', CR='ffffff')
GLOW = {'GD'}
BONES, HEAD = B.BONES, B.HEAD
build = B.build
CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
