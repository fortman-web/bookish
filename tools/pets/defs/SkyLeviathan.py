# Sky Leviathan (Tempest, Legendary): a floating sky-blue eastern dragon with a white mane and glowing cloud-pearl.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('SakuraWyrm')
NAME = 'SkyLeviathan'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='4a90ff', L='8ac0ff', S='2f72e0', D='eaf4ff', MN='ffffff', MS='d8ecff',
               GD='cfe8ff', GO='9ac8ff', IR='2a5ad0', PK='ff9ac8', NS='1a3a90', SP='ffffff', SC='9af4ff', CL='bff4ff')
GLOW = {'SC', 'CL'}
BONES, HEAD = B.BONES, B.HEAD
build = B.build
CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
