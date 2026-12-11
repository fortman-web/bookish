# Star Pup (Celestial, Rare): a golden puppy with cream floppy ears, a blue collar and a glowing star on its chest.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('LeafPup')
NAME = 'StarPup'
STUDS = B.STUDS
PALETTE = dict(B.PALETTE, M='ffe680', L='fff6c0', S='f5cf4a', D='d9a82a', PI='ffb0c0', TT='ffd24a',
               IR='3a8aff', LF='fff6c0', LD='f5cf4a', ST='ffd24a', CO='6ab0ff', SG='fffbd0')
GLOW = {'SG'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    B.build(K)
    star(K, 0.0, -0.52, 0.56, 0.09, 'SG', 'body')


CLIPS = B.CLIPS
PREVIEW = B.PREVIEW
