# Spirit Fox (Starter, Epic): white fox with magenta kitsune markings, a magenta tail tip and two floating spirit flames.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'SpiritFox'
STUDS = 2.3
PALETTE = dict(M='fbf6ff', L='ffffff', S='ece2f7', D='cdbfe0', PI='ff7ac8', TT='ff4fb2',
               EY='2a1a30', IR='c03cff', WH='ffffff', PK='ff9fd0', NS='3a2a40', MG='ff4fb2', GL='7af2ff', GB='c7fbff')
GLOW = {'GL', 'GB'}
BONES, HEAD = quad_rig(tail=3)


def build(K):
    span, sym = K.span, K.sym
    quad(K, snout='fox', ears='fox', tail='fox', paws='L')
    # kitsune markings: cheek swooshes + forehead drop
    for sx in (1, -1):
        span(-0.785, -0.78, 0.25 * sx, 0.30 * sx, 0.90, 0.94, 'MG', 'head')
        span(-0.785, -0.78, 0.22 * sx, 0.27 * sx, 0.86, 0.90, 'MG', 'head')
    span(-0.785, -0.78, -0.03, 0.03, 1.14, 1.22, 'MG', 'head')
    span(-0.785, -0.78, -0.05, 0.05, 1.12, 1.15, 'MG', 'head')
    # paw tips + magenta leg bands
    for sx, s in K.sides():
        span(-0.32, -0.16, 0.10 * sx, 0.26 * sx, 0.20, 0.24, 'MG', f'leg.{s}')
    # spirit flames floating beside the shoulders (glow)
    for sx in (1, -1):
        orb(K, 0.50 * sx, -0.30, 1.02, 0.07, 'GL', 'body')
        span(-0.33, -0.27, 0.47 * sx, 0.53 * sx, 1.08, 1.16, 'GB', 'body')


CLIPS = QUAD_CLIPS
PREVIEW = preview()
