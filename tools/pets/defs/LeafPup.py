# Leaf Pup (Starter, Common): green puppy, floppy leaf ears, a sprout on its head, leaf tail.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
from petkit import *

NAME = 'LeafPup'
STUDS = 2.2
PALETTE = dict(M='86d860', L='bdf18a', S='6cc24a', D='4f9e38', PI='4f9e38', TT='3f8f3a',
               EY='1d2030', IR='3a8a3a', WH='ffffff', PK='ff9eb0', NS='2a2c3a',
               LF='3fb34f', LD='2b8a3c', ST='8a5a32', CO='ff6b6b')
GLOW = set()
BONES, HEAD = quad_rig(tail=2)


def build(K):
    span, sym = K.span, K.sym
    quad(K, body=(-0.34, 0.42, 0.33, 0.30, 0.68), snout='dog', ears='floppy', tail='none', paws='L', ear_col='LD')
    # red bandana collar
    span(-0.52, -0.30, -0.24, 0.24, 0.72, 0.80, 'CO', 'head')
    span(-0.56, -0.52, -0.10, 0.10, 0.62, 0.74, 'CO', 'body')
    # sprout: stem + two leaves on top of the head
    span(-0.60, -0.54, -0.03, 0.03, 1.26, 1.40, 'ST', 'head')
    span(-0.62, -0.52, 0.03, 0.22, 1.38, 1.46, 'LF', 'head')
    span(-0.60, -0.54, 0.16, 0.26, 1.46, 1.50, 'LD', 'head')
    span(-0.62, -0.52, -0.18, -0.03, 1.40, 1.48, 'LF', 'head')
    span(-0.60, -0.54, -0.22, -0.14, 1.48, 1.52, 'LD', 'head')
    # leaf tail: a stem rising into a broad leaf
    span(0.42, 0.56, -0.06, 0.06, 0.60, 0.72, 'M', 'tail1')
    span(0.52, 0.64, -0.05, 0.05, 0.72, 0.84, 'ST', 'tail1')
    span(0.56, 0.76, -0.16, 0.16, 0.84, 1.02, 'LF', 'tail2')
    span(0.60, 0.72, -0.10, 0.10, 1.02, 1.12, 'LF', 'tail2')
    span(0.62, 0.70, -0.01, 0.01, 0.86, 1.10, 'LD', 'tail2')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
