# Cloud Whale (Cloud, Legendary): a sky-blue chibi whale riding its own cloud, white belly, glowing spout.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

B = derive('KoiSpirit')
NAME = 'CloudWhale'
STUDS = 2.4
PALETTE = dict(M='7fb0ff', L='a9ccff', S='5f94ea', D='f4f8ff', CL='ffffff', CS='e3ecff', FN='5f94ea',
               EY='1a2040', IR='3a6ae0', WH='ffffff', PK='ffaccf', NS='1a2040', GL='bff4ff')
GLOW = {'GL'}
BONES, HEAD = B.BONES, B.HEAD


def build(K):
    span = K.span
    span(-0.34, 0.14, -0.30, 0.30, 0.56, 1.06, 'M', 'seg1')
    span(-0.30, 0.10, -0.24, 0.24, 1.06, 1.12, 'L', 'seg1')
    span(-0.30, 0.10, -0.26, 0.26, 0.50, 0.56, 'D', 'seg1')
    span(0.14, 0.48, -0.22, 0.22, 0.60, 1.00, 'M', 'seg2')
    span(0.16, 0.44, -0.16, 0.16, 1.00, 1.05, 'L', 'seg2')
    span(0.16, 0.44, -0.18, 0.18, 0.56, 0.60, 'D', 'seg2')
    span(0.48, 0.74, -0.12, 0.12, 0.66, 0.94, 'M', 'seg3')
    span(0.74, 0.96, -0.34, 0.34, 0.76, 0.82, 'S', 'seg3')                # tail flukes
    for sx, s in K.sides():
        span(0.80, 0.94, 0.34 * sx, 0.42 * sx, 0.76, 0.82, 'L', 'seg3')
        span(-0.20, 0.04, 0.30 * sx, 0.48 * sx, 0.60, 0.64, 'FN', 'seg1')
    span(-0.62, -0.34, -0.28, 0.28, 0.56, 1.04, 'M', 'head')
    span(-0.58, -0.34, -0.22, 0.22, 1.04, 1.08, 'L', 'head')
    span(-0.60, -0.34, -0.24, 0.24, 0.50, 0.56, 'D', 'head')
    for z in (0.58, 0.62):
        span(-0.625, -0.62, -0.16, 0.16, z, z + 0.02, 'S', 'head')
    eyes(K, -0.62, 0.78, dx=(0.08, 0.24), h=0.16)
    span(-0.625, -0.62, -0.08, 0.08, 0.67, 0.70, 'NS', 'head')
    span(-0.50, -0.44, -0.03, 0.03, 1.08, 1.20, 'GL', 'head')              # spout
    orb(K, 0, -0.47, 1.28, 0.06, 'GL', 'head')
    span(-0.40, 0.50, -0.36, 0.36, 0.20, 0.32, 'CL', 'root')              # the cloud it rides
    span(-0.30, 0.40, -0.44, 0.44, 0.22, 0.30, 'CS', 'root')
    span(-0.24, 0.06, -0.20, 0.20, 0.32, 0.40, 'CL', 'root')
    span(0.14, 0.40, -0.16, 0.16, 0.32, 0.38, 'CL', 'root')


CLIPS = B.CLIPS
PREVIEW = preview(target=(0, 0.1, 0.8), ortho=3.2)
