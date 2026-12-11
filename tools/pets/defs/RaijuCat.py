# Raiju Cat (Thunder, Uncommon): yellow thunder cat with dark zig-zag stripes, a glowing bolt on its forehead and a spark-tipped tail.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'RaijuCat'
STUDS = 2.3
PALETTE = dict(M='ffe14a', L='fff09a', S='f5c71e', D='d9a010', PI='ff9ab0', TT='7fe8ff',
               EY='1e1a2a', IR='3aa0ff', WH='ffffff', PK='ffa0a0', NS='3a2a20', BK='2a2440', BL='7fe8ff')
GLOW = {'BL', 'TT'}
BONES, HEAD = quad_rig(tail=3)


def build(K):
    span = K.span
    quad(K, body=(-0.32, 0.42, 0.28, 0.32, 0.66), leg=0.36, snout='cat', ears='cat', tail='cat', paws='L', chest=False)
    for y in (-0.10, 0.12):
        for sx in (1, -1):
            span(y, y + 0.05, 0.04 * sx, 0.16 * sx, 0.72, 0.73, 'BK', 'body')
            span(y + 0.05, y + 0.10, 0.12 * sx, 0.20 * sx, 0.72, 0.73, 'BK', 'body')
    bolt(K, 0.0, -0.78, 1.25, 0.04, 'BL', 'head')
    for sx in (1, -1):
        span(-0.84, -0.80, 0.30 * sx, 0.40 * sx, 0.90, 0.92, 'BL', 'head')   # spark whiskers


CLIPS = QUAD_CLIPS
PREVIEW = preview()
