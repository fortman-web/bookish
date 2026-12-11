# Eternal Bloom (Shogun, Secret): a floating flower spirit. Glowing teal lotus head with a cute face in the middle,
# two rings of petals, leaf arms, and petals orbiting it.
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from petkit import *

NAME = 'EternalBloom'
STUDS = 2.8
PALETTE = dict(M='2ee8d0', L='8ff8ea', S='1fc4b2', D='149a8e', P1='ffffff', P2='c9fff6', P3='ff8fd0',
               FC='fff6e8', EY='1a2a30', IR='18b8a8', WH='ffffff', PK='ff9ac8', LF='5ccf6a', LD='3fa652',
               GL='7ffff0', GS='fff3a8')
GLOW = {'GL', 'GS'}
BONES = [('root', (0, 0, 0), (0, 0, 0.3), None),
         ('body', (0, 0, 0.55), (0, 0, 0.85), 'root'),
         ('head', (0, 0, 0.85), (0, -0.2, 1.2), 'body'),
         ('ring', (0, 0, 1.0), (0, 0, 1.3), 'root')]
for s, sx in (('L', 1), ('R', -1)):
    BONES.append((f'wing.{s}', (0.20 * sx, 0, 0.70), (0.55 * sx, 0, 0.75), 'body'))
HEAD = dict(scale=1.0, pivot=(0, 0, 0.85), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    # stem bulb body (teal) with a glowing seed at the bottom
    span(-0.16, 0.16, -0.16, 0.16, 0.48, 0.80, 'S', 'body')
    span(-0.12, 0.12, -0.12, 0.12, 0.40, 0.48, 'D', 'body')
    orb(K, 0, 0, 0.32, 0.07, 'GL', 'body')
    # leaf arms
    for sx, s in K.sides():
        span(-0.08, 0.08, 0.16 * sx, 0.40 * sx, 0.62, 0.68, 'LF', f'wing.{s}')
        span(-0.12, 0.12, 0.40 * sx, 0.56 * sx, 0.60, 0.72, 'LF', f'wing.{s}')
        span(-0.08, 0.08, 0.56 * sx, 0.62 * sx, 0.64, 0.70, 'LD', f'wing.{s}')
    # flower head: outer petals (white), inner petals (pale teal), pink tips, round face in the middle
    for a in range(8):
        ang = a * math.pi / 4
        cx, cz = 0.42 * math.cos(ang), 1.08 + 0.42 * math.sin(ang)
        span(-0.08, 0.06, cx - 0.16, cx + 0.16, cz - 0.16, cz + 0.16, 'P1', 'head')
        span(-0.09, -0.08, cx - 0.07, cx + 0.07, cz - 0.07, cz + 0.07, 'P3', 'head')
    for a in range(8):
        ang = a * math.pi / 4 + math.pi / 8
        cx, cz = 0.28 * math.cos(ang), 1.08 + 0.28 * math.sin(ang)
        span(-0.12, 0.04, cx - 0.12, cx + 0.12, cz - 0.12, cz + 0.12, 'P2', 'head')
    span(-0.16, 0.10, -0.22, 0.22, 0.86, 1.30, 'FC', 'head')
    span(-0.16, 0.10, -0.18, 0.18, 1.30, 1.34, 'FC', 'head')
    span(-0.16, 0.10, -0.18, 0.18, 0.82, 0.86, 'FC', 'head')
    span(0.10, 0.20, -0.20, 0.20, 0.90, 1.28, 'M', 'head')
    eyes(K, -0.16, 1.06, dx=(0.05, 0.17), h=0.14, look='happy')
    span(-0.17, -0.16, -0.04, 0.04, 0.96, 0.99, 'PK', 'head')
    # glowing crown sparkle + orbiting petals on their own ring bone
    span(-0.04, 0.04, -0.04, 0.04, 1.52, 1.64, 'GS', 'head')
    span(-0.02, 0.02, -0.10, 0.10, 1.56, 1.60, 'GS', 'head')
    for a in range(5):
        ang = a * math.tau / 5
        x, y = 0.80 * math.cos(ang), 0.80 * math.sin(ang)
        span(y - 0.05, y + 0.05, x - 0.07, x + 0.07, 1.00 + 0.10 * math.sin(ang * 2), 1.04 + 0.10 * math.sin(ang * 2), 'P3' if a % 2 else 'P1', 'ring')


def idle(f):
    ph = TAU * f / 90
    return {'body': (2 * S(ph), 0, 0), 'head': (0, 6 * S(ph), 0), 'ring': (0, 0, 360 * f / 90),
            'wing.L': (0, -10 * S(ph), 0), 'wing.R': (0, 10 * S(ph), 0), 'root_loc': (0, 0, 0.06 * S(ph))}


def spin(f):
    u = f / 30
    return {'head': (0, 0, 360 * EASE(u)), 'ring': (0, 0, -720 * u), 'root_loc': (0, 0, 0.15 * S(math.pi * u))}


CLIPS = {'Idle': (90, idle), 'Walk': (90, idle), 'Spin': (30, spin)}
PREVIEW = preview(target=(0, 0, 1.0), ortho=3.2)
