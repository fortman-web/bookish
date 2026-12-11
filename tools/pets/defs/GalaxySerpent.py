# Galaxy Serpent (Eclipse, Mythical): a floating violet eastern dragon with a pink mane and glowing star petals.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('SakuraWyrm')
NAME = 'GalaxySerpent'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='7a4aff', L='a88aff', S='5a2ae0', D='ffd8ff', MN='ff9af0', MS='ffd0ff',
               GD='fff3a8', GO='ffd24a', IR='6af5ff', NS='3a1a8a', SP='ffffff', SC='6af5ff', CL='fff3a8', PK='ff9ad8')
GLOW = {'SP', 'SC'}
BONES, HEAD = B.BONES, B.HEAD
build = B.build
CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
