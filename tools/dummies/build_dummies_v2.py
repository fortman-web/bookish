"""Free-form training dummies for Anime Aura Walls (v2: no voxel grid).

Stylised low-poly parts (lathed bundles, flared frayed hems, tied arms, a
round head, hat, raised target, rope ties) with flat vertex colours, joined
into one mesh with a soft 1-segment bevel. Same designs as v1 (build_dummies.py).

Run headless:
  blender -b --factory-startup --python tools/dummies/build_dummies_v2.py -- <out_dir> [Name ...]

Writes <out>/<Name>Dummy.glb (1 unit = 1 stud, front at -Y -> imports facing -Z)
and review renders in <out>/<Name>/.
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector


def rgb(r, g, b):
    # sRGB swatch values; finish() writes them into a byte colour attribute via
    # color_srgb, so Blender and the glTF exporter handle the colour space.
    return (r / 255.0, g / 255.0, b / 255.0, 1.0)


def h01(*k):
    v = 0
    for i, x in enumerate(k):
        v ^= (int(x * 1000) + 7919 * (i + 1)) * 2654435761
        v &= 0xFFFFFFFF
    v = (v ^ (v >> 13)) * 1274126177 & 0xFFFFFFFF
    return ((v ^ (v >> 16)) & 0xFFFF) / 65535.0


# ---------------------------------------------------------------- part builder

class Builder:
    """Collects parts into one bmesh with a per-loop colour layer."""

    def __init__(self):
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.color.new("ColSrc")
        self.remap = None  # optional colour -> colour, for recoloured variants

    def _paint(self, faces, colour):
        for i, f in enumerate(faces):
            c = colour(f, i) if callable(colour) else colour
            if self.remap:
                c = self.remap(c)
            for loop in f.loops:
                loop[self.col] = c

    def lathe(self, profile, sides, colour, centre=(0, 0, 0), sx=1.0, sy=1.0, jitter=None, rot=None, phase=0.0, closed=False):
        """Spin [(r, z), ...] (bottom to top) around a local Z axis. r = 0 makes a pole.
        jitter(ring_index, side_index) -> (dr, dz) for frayed, uneven rings.
        rot: optional Matrix (3x3) to tilt the local axis (e.g. arms along X)."""
        bm = self.bm
        rings = []
        for ri, (r, z) in enumerate(profile):
            if r <= 1e-6:
                p = Vector((0, 0, z))
                if rot:
                    p = rot @ p
                rings.append([bm.verts.new(p + Vector(centre))])
                continue
            ring = []
            for j in range(sides):
                a = 2 * math.pi * (j + phase) / sides
                dr, dz = jitter(ri, j) if jitter else (0, 0)
                p = Vector(((r + dr) * math.cos(a) * sx, (r + dr) * math.sin(a) * sy, z + dz))
                if rot:
                    p = rot @ p
                ring.append(bm.verts.new(p + Vector(centre)))
            rings.append(ring)
        faces = []
        pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
        for a, b in pairs:
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1:
                for j in range(sides):
                    faces.append(bm.faces.new((a[0], b[j], b[(j + 1) % sides])))
            elif len(b) == 1:
                for j in range(sides):
                    faces.append(bm.faces.new((a[j], b[0], a[(j + 1) % sides])))
            else:
                for j in range(sides):
                    faces.append(bm.faces.new((a[j], a[(j + 1) % sides], b[(j + 1) % sides], b[j])))
        if len(rings[0]) > 1 and not closed:
            faces.append(bm.faces.new(list(reversed(rings[0]))))
        if len(rings[-1]) > 1 and not closed:
            faces.append(bm.faces.new(rings[-1]))
        self._paint(faces, colour)
        return faces

    def box(self, size, centre, colour, rot=None, taper=1.0):
        """A box; taper < 1 shrinks the top face (a tapered post)."""
        bm = self.bm
        sx, sy, sz = (s / 2 for s in size)
        vs = []
        for z in (-sz, sz):
            t = taper if z > 0 else 1.0
            for x, y in ((-sx, -sy), (sx, -sy), (sx, sy), (-sx, sy)):
                p = Vector((x * t, y * t, z))
                if rot:
                    p = rot @ p
                vs.append(bm.verts.new(p + Vector(centre)))
        idx = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        faces = [bm.faces.new([vs[i] for i in f]) for f in idx]
        self._paint(faces, colour)
        return faces

    def finish(self, name, bevel=0.05):
        bm = self.bm
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        # Apply the bevel first, then give every face one flat palette colour:
        # a tiny palette PNG + per-face UVs (exact colours in Roblox, no
        # vertex-colour colour-space surprises).
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        bv = ob.modifiers.new("Bevel", "BEVEL")
        bv.width = bevel
        bv.segments = 1
        bv.limit_method = "ANGLE"
        bv.angle_limit = math.radians(40)
        bv.harden_normals = True
        bv.use_clamp_overlap = True
        ob.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL").keep_sharp = True
        for p in me.polygons:
            p.use_smooth = True
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        for m in list(ob.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        me = ob.data
        src = me.color_attributes["ColSrc"]
        key = lambda c: (round(c[0] * 255), round(c[1] * 255), round(c[2] * 255))
        palette = {}
        face_col = []
        for poly in me.polygons:
            counts = {}
            for li in poly.loop_indices:
                k = key(src.data[li].color_srgb)
                counts[k] = counts.get(k, 0) + 1
            face_col.append(counts)
            for k in counts:
                palette.setdefault(k, None)
        # bevel faces carry blended corner colours: snap each to the nearest source colour
        sources = [k for k in palette if any(fc.get(k, 0) and max(fc.values()) == fc[k] for fc in face_col)]
        def nearest(k):
            return min(sources, key=lambda q: sum((a - b) ** 2 for a, b in zip(q, k)))
        chosen = [nearest(max(fc, key=fc.get)) for fc in face_col]
        used = sorted(set(chosen))
        cell, cols = 8, 8
        rows = (len(used) + cols - 1) // cols
        W, H = cols * cell, max(rows, 1) * cell
        img = bpy.data.images.new(name + "_Palette", W, H, alpha=False)
        px = [0.0] * (W * H * 4)
        idx = {}
        for n, c in enumerate(used):
            cx, cy = n % cols, n // cols
            idx[c] = (cx, cy)
            for y in range(cy * cell, cy * cell + cell):
                for x in range(cx * cell, cx * cell + cell):
                    o = (y * W + x) * 4
                    px[o:o + 4] = [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
        img.pixels = px
        img.filepath_raw = os.path.join(OUT_ROOT, name + "_Palette.png")
        img.file_format = "PNG"
        img.save()
        uv = me.uv_layers.new(name="UVMap")
        for poly, c in zip(me.polygons, chosen):
            cx, cy = idx[c]
            u, v = (cx + 0.5) * cell / W, (cy + 0.5) * cell / H
            for li in poly.loop_indices:
                uv.data[li].uv = (u, v)
        me.color_attributes.remove(src)
        mat = bpy.data.materials.new(name + "Mat")
        mat.use_nodes = True
        nt = mat.node_tree
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        tex.interpolation = "Closest"
        nt.links.new(tex.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
        nt.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.7
        me.materials.append(mat)
        return ob


OUT_ROOT = "."


def rot_y(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def rot_x(deg):
    return Matrix.Rotation(math.radians(deg), 3, "X")


def rot_z(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Z")


# ---------------------------------------------------------------- shared pieces

RED = rgb(234, 52, 58)
WHITE = rgb(250, 248, 242)
INK = rgb(30, 26, 34)
GOLD = rgb(255, 204, 60)
GOLD_D = rgb(226, 160, 36)
SKIN = rgb(250, 212, 170)

CHEST = 4.85      # target centre height
SHOULDER = 5.55   # arm axis height
HEAD_Z = 7.85     # head centre

STRAW_BODY = [(1.55, 3.05), (1.38, 3.55), (1.32, 4.3), (1.45, 5.1), (1.5, 5.8), (1.35, 6.35), (0.95, 6.75), (0.7, 6.9)]
HEAD = [(0, -1.05), (0.75, -0.92), (1.12, -0.45), (1.2, 0.1), (1.08, 0.6), (0.66, 0.98), (0, 1.08)]


def body_r(profile, z):
    for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
        if z0 <= z <= z1:
            t = (z - z0) / max(z1 - z0, 1e-6)
            return r0 + (r1 - r0) * t
    return profile[-1][0] if z > profile[-1][1] else profile[0][0]


def stripes(light, dark, every=3):
    """Vertical stripes: every Nth side column uses the dark colour."""
    def f(face, i):
        c = face.calc_center_median()
        a = math.atan2(c.y, c.x)
        k = int(round((a + math.pi) / (2 * math.pi) * 24))
        return dark if k % every == 0 else light
    return f


def twist(a, b):
    """Two-tone twisted rope."""
    return lambda f, i: a if (i // 2) % 2 == 0 else b


def frayed(depth, salt=0):
    def j(ri, si):
        if ri == 0:
            return (0.06 * (h01(si, salt) - 0.5), -depth * h01(si, salt, 3))
        return (0, 0)
    return j


def band(b, profile, z, sy, colour, h=0.16, t=0.16, sides=24, centre=(0, 0, 0)):
    """A ring hugging a lathed body at height z (closed, no caps)."""
    r = body_r(profile, z) - 0.02
    b.lathe([(r, z - h), (r + t, z - h * 0.45), (r + t, z + h * 0.45), (r, z + h)], sides, colour, sy=sy, centre=centre, closed=True)


def head_band(b, z, colour, hr=1.0, h=0.16, t=0.14, sy=0.92):
    r = body_r([(rr * hr, zz * hr + HEAD_Z) for rr, zz in HEAD], z) - 0.02
    b.lathe([(r, z - h), (r + t, z - h * 0.45), (r + t, z + h * 0.45), (r, z + h)], 18, colour, sy=sy, closed=True)


def circle(n, r, cx=0.0, cz=0.0):
    return [(cx + r * math.sin(2 * math.pi * i / n), cz + r * math.cos(2 * math.pi * i / n)) for i in range(n)]


def star(n, ro, ri, cx=0.0, cz=0.0, phase=0.0):
    pts = []
    for i in range(2 * n):
        a = math.pi * i / n + phase
        r = ro if i % 2 == 0 else ri
        pts.append((cx + r * math.sin(a), cz + r * math.cos(a)))
    return pts


def prism(b, outline, depth, origin, colour, rot=None):
    """Extrude an (x, z) outline along -Y (towards the viewer) from origin; rot tilts it."""
    bm = b.bm
    o = Vector(origin)
    def v(x, y, z):
        p = Vector((x, y, z))
        if rot:
            p = rot @ p
        return bm.verts.new(p + o)
    back = [v(x, 0, z) for x, z in outline]
    front = [v(x, -depth, z) for x, z in outline]
    n = len(outline)
    faces = [bm.faces.new(front), bm.faces.new(list(reversed(back)))]
    for i in range(n):
        j = (i + 1) % n
        faces.append(bm.faces.new((back[i], back[j], front[j], front[i])))
    b._paint(faces, colour)
    return faces


def cone(b, base, tip, r0, colour, sides=10, r1=0.0):
    d = Vector(tip) - Vector(base)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix()
    prof = [(r0, 0), (r1, d.length)] if r1 > 0 else [(r0, 0), (0, d.length)]
    return b.lathe(prof, sides, colour, centre=base, rot=rot)


def ball(b, c, r, colour, sides=12, sy=1.0, sz=1.0):
    prof = [(0, -r * sz)] + [(r * math.sin(math.pi * k / 6), -r * sz * math.cos(math.pi * k / 6)) for k in range(1, 6)] + [(0, r * sz)]
    return b.lathe(prof, sides, colour, centre=c, sy=sy)


def cross_foot(b, wood, wood_d):
    for ang in (0, 90):
        b.box((4.6, 1.0, 0.5), (0, 0, 0.25), lambda f, i: wood if f.normal.z > 0.5 else wood_d, rot=rot_z(ang))
    b.box((1.4, 1.4, 0.3), (0, 0, 0.65), wood_d)


def post(b, wood, top=3.4):
    b.box((0.9, 0.9, top - 0.8), (0, 0, 0.8 + (top - 0.8) / 2), wood, taper=0.85)


def target(b, z, y, rings):
    """Concentric raised discs facing -Y; rings = [(radius, colour)], outermost first."""
    for n, (r, c) in enumerate(rings):
        d = 0.12 + 0.06 * n
        b.lathe([(0, 0), (r, 0), (r, d), (0, d)], 20, c, centre=(0, y, z), rot=rot_x(90))


def arm(b, side, colour, tie=None, fist_colour=None, reach=3.1, r=0.42, flare=True, frayed_end=True):
    """A horizontal bundle along X with an optional wrist tie and flared fist."""
    rot = rot_y(90 * side)
    x0 = 1.1
    L = reach - x0
    if flare:
        prof = [(r * 0.9, 0), (r, 0.5), (r, L - 0.55), (r * 1.35, L - 0.2), (r * 1.25, L)]
    else:
        prof = [(r * 0.9, 0), (r, 0.5), (r, L - 0.1), (r * 0.9, L)]
    jit = (lambda ri, si: (0.06 * (h01(si, side, 9) - 0.5), 0.12 * h01(si, side, 4)) if ri == len(prof) - 1 else (0, 0)) if frayed_end else None
    b.lathe(prof, 10, colour, centre=(x0 * side, 0, SHOULDER), rot=rot, jitter=jit)
    if fist_colour is not None:
        b.lathe([(r * 1.3, L - 0.62), (r * 1.4, L - 0.4), (r * 1.38, L), (r * 1.1, L + 0.12)], 10, fist_colour, centre=(x0 * side, 0, SHOULDER), rot=rot)
    if tie:
        b.lathe([(r * 1.0, L - 0.78), (r * 1.18, L - 0.7), (r * 1.18, L - 0.52), (r * 1.0, L - 0.44)], 10, tie,
                centre=(x0 * side, 0, SHOULDER), rot=rot, closed=True)


def head(b, colour, hr=1.0, sy=0.92):
    b.lathe([(r * hr, z * hr + HEAD_Z) for r, z in HEAD], 16, colour, sy=sy)
    return -1.2 * hr * sy  # front of the face


def eyes(b, fy, colour, dx=0.41, z=HEAD_Z + 0.14, size=(0.24, 0.14, 0.3)):
    for x in (-dx, dx):
        b.box(size, (x, fy + 0.14, z), colour)


def smile(b, fy, colour, z=HEAD_Z - 0.34):
    for x, dz in ((-0.26, 0), (0, -0.06), (0.26, 0)):
        b.box((0.2, 0.1, 0.07), (x, fy + 0.16, z + dz), colour)


def figure(b, P, profile=STRAW_BODY, sy=0.74, sides=24, hem=0.35, every=3, arms=True, hr=1.0, fist=True, flare=True, frayed_end=True):
    cross_foot(b, P["wood"], P["wood_d"])
    post(b, P["wood"])
    body_c = stripes(P["body"], P["body_d"], every) if every else P["body"]
    b.lathe(profile, sides, body_c, sy=sy, jitter=frayed(hem, 1) if hem else None)
    if arms:
        for s in (-1, 1):
            arm(b, s, stripes(P.get("arm", P["body"]), P.get("arm_d", P["body_d"]), every) if every else P.get("arm", P["body"]),
                tie=P.get("tie"), fist_colour=P.get("fist") if fist else None, flare=flare, frayed_end=frayed_end)
    fy = head(b, P.get("head", P["body"]), hr)
    front = lambda z: -body_r(profile, z) * sy + 0.06
    return fy, front


def flower(b, origin, r, petal, centre_c, rot=None, depth=0.14):
    for k in range(5):
        a = 2 * math.pi * k / 5
        prism(b, circle(10, r * 0.48, r * 0.55 * math.sin(a), r * 0.55 * math.cos(a)), depth, origin, petal, rot)
    o = Vector(origin)
    off = (rot @ Vector((0, -0.05, 0))) if rot else Vector((0, -0.05, 0))
    prism(b, circle(10, r * 0.26), depth, o + off, centre_c, rot)


# ---------------------------------------------------------------- designs

def straw(b):
    """The basic one: straw bundle, sun hat with a red band, red and white target."""
    P = dict(body=rgb(246, 210, 122), body_d=rgb(228, 186, 98), head=rgb(255, 230, 156),
             wood=rgb(170, 108, 62), wood_d=rgb(134, 82, 46), tie=twist(rgb(248, 236, 204), rgb(214, 196, 156)))
    fy, front = figure(b, P)
    band(b, STRAW_BODY, 3.75, 0.74, P["tie"])
    band(b, STRAW_BODY, 6.25, 0.74, P["tie"])
    eyes(b, fy, INK)
    smile(b, fy, rgb(170, 104, 58))
    hz = HEAD_Z + 0.62
    b.lathe([(r, z + hz) for r, z in [(0, 0), (2.15, -0.2), (2.25, -0.11), (2.2, 0.02), (0, 0.12)]], 20,
            lambda f, i: rgb(246, 216, 140) if f.normal.z > 0 else rgb(224, 188, 110))
    b.lathe([(r, z + hz) for r, z in [(1.1, 0.05), (1.06, 0.58), (0.92, 0.82), (0, 0.88)]], 16, rgb(238, 206, 128))
    b.lathe([(1.11, hz + 0.08), (1.15, hz + 0.12), (1.15, hz + 0.36), (1.09, hz + 0.4)], 16, RED, closed=True)
    target(b, CHEST, front(CHEST), [(0.95, WHITE), (0.72, RED), (0.48, WHITE), (0.24, RED)])
    for x, z, ang in ((-0.6, 6.85, -25), (0.15, 6.95, 10), (0.65, 6.8, 30)):
        b.box((0.08, 0.08, 0.55), (x, 0.2, z), P["body_d"], rot=rot_y(ang))


def rope(b):
    """Golden straw bound with thick rope, a hachimaki headband, a blue target."""
    rope_c = twist(rgb(255, 244, 218), rgb(222, 200, 150))
    P = dict(body=rgb(255, 206, 92), body_d=rgb(236, 176, 60), head=rgb(255, 222, 130),
             wood=rgb(176, 108, 58), wood_d=rgb(138, 80, 40), tie=rope_c)
    fy, front = figure(b, P)
    for z in (3.55, 6.3):
        band(b, STRAW_BODY, z, 0.74, rope_c, h=0.2, t=0.2)
    # a diagonal rope across the back
    b.box((0.3, 0.3, 3.4), (0, 1.12, 4.9), rope_c, rot=rot_y(38))
    eyes(b, fy, INK)
    smile(b, fy, rgb(176, 108, 58))
    hb = HEAD_Z + 0.4
    head_band(b, hb, WHITE, h=0.2, t=0.12)
    prism(b, circle(12, 0.22), 0.08, (0, -1.09, hb), RED)
    for s, ang in ((-1, 25), (1, -15)):  # headband tails flying out the back
        b.box((0.22, 0.75, 0.16), (0.25 * s, 1.35, hb - 0.2), WHITE, rot=rot_x(ang))
    for k in range(7):  # straw tuft
        a = 2 * math.pi * k / 7
        b.box((0.1, 0.1, 0.7), (0.25 * math.cos(a), 0.25 * math.sin(a), HEAD_Z + 1.25), P["body_d"] if k % 2 else P["body"],
              rot=Matrix.Rotation(math.radians(22), 3, Vector((-math.sin(a), math.cos(a), 0))))
    target(b, CHEST, front(CHEST), [(0.95, WHITE), (0.72, rgb(52, 140, 246)), (0.48, WHITE), (0.24, rgb(52, 140, 246))])


WOOD_BODY = [(1.3, 3.0), (1.5, 3.3), (1.58, 4.0), (1.6, 5.0), (1.55, 6.0), (1.35, 6.5), (0.9, 6.82), (0.6, 6.9)]


def wooden(b):
    """A polished wooden post: iron bands, peg arms, a painted face and a topknot."""
    P = dict(body=rgb(226, 146, 72), body_d=rgb(206, 124, 56), arm=rgb(196, 118, 56), arm_d=rgb(180, 104, 48),
             head=rgb(238, 166, 92), wood=rgb(124, 76, 46), wood_d=rgb(96, 56, 34))
    iron, iron_d = rgb(150, 160, 182), rgb(112, 122, 146)
    fy, front = figure(b, P, profile=WOOD_BODY, sides=20, hem=0, every=4, fist=False, flare=False, frayed_end=False)
    for z in (3.45, 6.25):
        band(b, WOOD_BODY, z, 0.74, lambda f, i: iron if f.normal.z >= -0.2 else iron_d, h=0.18, t=0.12, sides=20)
    for s in (-1, 1):  # iron caps on the pegs
        b.lathe([(0.44, 0), (0.48, 0.1), (0.42, 0.3), (0, 0.34)], 10, iron, centre=(3.05 * s, 0, SHOULDER), rot=rot_y(90 * s))
    eyes(b, fy, INK)
    for x in (-0.41, 0.41):  # brows
        b.box((0.36, 0.12, 0.1), (x, fy + 0.15, HEAD_Z + 0.46), INK, rot=rot_y(-12 if x < 0 else 12))
    b.box((0.6, 0.1, 0.12), (0, fy + 0.16, HEAD_Z - 0.36), rgb(150, 66, 40))
    ball(b, (0, 0.1, HEAD_Z + 1.25), 0.42, INK, sides=10)
    b.lathe([(0.24, HEAD_Z + 1.02), (0.3, HEAD_Z + 1.06), (0.3, HEAD_Z + 1.18), (0.24, HEAD_Z + 1.22)], 10, RED, centre=(0, 0.1, 0), closed=True)
    target(b, CHEST, front(CHEST), [(0.85, GOLD), (0.58, rgb(150, 66, 40)), (0.3, GOLD)])


BAMBOO_BODY = [(1.42, 3.0), (1.42, 4.25), (1.5, 4.35), (1.42, 4.45), (1.42, 6.4), (1.15, 6.75), (0.6, 6.92)]


def bamboo(b):
    """Green bamboo with pale nodes, a wide leaf kasa and leaf sprigs."""
    green, green_d, node = rgb(122, 214, 72), rgb(100, 190, 58), rgb(214, 242, 130)
    P = dict(body=green, body_d=green_d, head=rgb(150, 228, 96), wood=rgb(96, 168, 62), wood_d=rgb(72, 136, 48), tie=node)
    fy, front = figure(b, P, profile=BAMBOO_BODY, hem=0, every=4, flare=False, frayed_end=False)
    for z in (3.3, 6.2):
        band(b, BAMBOO_BODY, z, 0.74, node, h=0.14, t=0.1)
    eyes(b, fy, INK)
    smile(b, fy, rgb(60, 120, 40))
    leaf, leaf_d = rgb(70, 200, 100), rgb(48, 164, 80)
    hz = HEAD_Z + 0.55
    b.lathe([(2.55, hz - 0.1), (2.6, hz), (1.2, hz + 0.75), (0, hz + 1.2)], 16, stripes(leaf, leaf_d, 2))
    ball(b, (0, 0, hz + 1.25), 0.2, node, sides=8)
    leaf_shape = [(0, 0), (0.28, 0.35), (0.22, 0.85), (0, 1.15), (-0.22, 0.85), (-0.28, 0.35)]
    for s in (-1, 1):  # sprigs at the shoulders
        for k, ang in enumerate((25, 60)):
            prism(b, leaf_shape, 0.08, (1.1 * s, -0.1 * k, 6.45), leaf if k else leaf_d, rot_y(-ang * s))
    target(b, CHEST, front(CHEST), [(0.95, WHITE), (0.72, rgb(36, 150, 70)), (0.48, WHITE), (0.24, rgb(36, 150, 70))])


def sakura(b):
    """Cherry pink with white trim, a blossom on the head and a sakura crest."""
    pink, pink_d = rgb(255, 164, 206), rgb(244, 132, 184)
    petal, yellow = rgb(255, 104, 172), rgb(255, 222, 70)
    P = dict(body=pink, body_d=pink_d, head=rgb(255, 208, 228), wood=rgb(132, 60, 80), wood_d=rgb(100, 42, 62),
             tie=twist(WHITE, rgb(236, 226, 232)))
    fy, front = figure(b, P, hem=0.22, every=4)
    for z in (3.75, 6.25):
        band(b, STRAW_BODY, z, 0.74, P["tie"])
    eyes(b, fy, rgb(110, 34, 72))
    smile(b, fy, rgb(200, 80, 120))
    for x in (-0.66, 0.66):
        prism(b, circle(10, 0.16), 0.04, (x, fy + 0.12, HEAD_Z - 0.12), rgb(255, 132, 170))
    fz = CHEST
    prism(b, circle(20, 1.0), 0.12, (0, front(fz), fz), WHITE)
    flower(b, (0, front(fz) - 0.1, fz), 1.5, petal, yellow)
    flower(b, (0.25, 0.1, HEAD_Z + 1.02), 1.0, petal, yellow, rot=rot_x(-80))
    for x, y, z in ((-0.9, -0.5, HEAD_Z + 0.95),):
        flower(b, (x, y, z), 0.55, WHITE, yellow, rot=rot_x(-60) @ rot_y(20))


def ninja(b):
    """Navy wraps, a red obi and scarf, an eye slit, a silver shuriken."""
    navy, navy_d = rgb(60, 72, 140), rgb(46, 56, 112)
    red = rgb(240, 44, 66)
    silver, silver_d = rgb(216, 224, 238), rgb(150, 160, 184)
    P = dict(body=navy, body_d=navy_d, head=navy, fist=rgb(76, 90, 160), wood=rgb(76, 56, 50), wood_d=rgb(54, 40, 36), tie=red)
    fy, front = figure(b, P, hem=0.2, every=4)
    band(b, STRAW_BODY, 3.75, 0.74, red, h=0.32, t=0.14)
    b.box((0.55, 0.3, 0.45), (0.55, front(3.75) - 0.08, 3.75), red)  # obi knot
    for k, ang in enumerate((-20, 15)):
        b.box((0.22, 0.12, 0.6), (0.55 + 0.2 * k, front(3.6) - 0.06, 3.35), red, rot=rot_y(ang))
    b.box((1.5, 0.2, 0.38), (0, fy + 0.12, HEAD_Z + 0.12), SKIN)  # eye slit
    eyes(b, fy - 0.06, INK, size=(0.2, 0.14, 0.22))
    head_band(b, HEAD_Z + 0.55, red, h=0.13, t=0.12)
    b.box((0.75, 0.12, 0.34), (0, fy + 0.22, HEAD_Z + 0.55), silver)
    b.box((0.2, 0.14, 0.12), (0, fy + 0.18, HEAD_Z + 0.55), silver_d)
    band(b, STRAW_BODY, 6.72, 0.74, red, h=0.2, t=0.18)  # scarf
    for k, ang in enumerate((25, 45)):
        b.box((0.32, 0.16, 1.1), (0.35 - 0.3 * k, 1.05 + 0.15 * k, 6.15), red, rot=rot_x(-ang))
    o = (0, front(CHEST), CHEST)
    prism(b, star(4, 0.95, 0.3), 0.14, o, silver)
    prism(b, circle(12, 0.2), 0.2, o, INK)


SAMURAI_BODY = [(1.78, 2.9), (1.55, 3.5), (1.42, 4.0), (1.5, 5.2), (1.55, 6.0), (1.3, 6.5), (0.8, 6.85), (0.6, 6.92)]


def samurai(b):
    """Red lacquer armour laced in gold, shoulder plates, a kabuto with a gold crest."""
    red, red_d = rgb(228, 44, 48), rgb(188, 30, 38)
    P = dict(body=red, body_d=red_d, arm=INK, arm_d=rgb(50, 44, 56), fist=red, head=SKIN,
             wood=rgb(66, 46, 52), wood_d=rgb(44, 30, 36), tie=GOLD)
    def plates(f, i):
        z = f.calc_center_median().z
        return red if int((z - 2.9) / 0.5) % 2 == 0 else red_d
    cross_foot(b, P["wood"], P["wood_d"])
    post(b, P["wood"])
    b.lathe(SAMURAI_BODY, 8, plates, sy=0.74, phase=0.5)
    for z in (3.5, 6.1):
        band(b, SAMURAI_BODY, z, 0.74, GOLD, h=0.1, t=0.1, sides=8)
    for s in (-1, 1):
        arm(b, s, INK, tie=GOLD, fist_colour=red, flare=True, frayed_end=False)
        # sode shoulder plates
        for k in range(2):
            b.box((1.2, 1.35, 0.32), (1.75 * s, 0, 6.15 - 0.34 * k), red if k == 0 else red_d, rot=rot_y(-22 * s))
        b.box((1.24, 1.39, 0.08), (1.72 * s, 0, 6.33), GOLD, rot=rot_y(-22 * s))
    fy = head(b, SKIN)
    eyes(b, fy, INK, z=HEAD_Z - 0.02)
    b.box((1.2, 0.25, 0.42), (0, fy + 0.16, HEAD_Z - 0.5), red)  # menpo
    b.box((0.56, 0.1, 0.09), (0, fy + 0.04, HEAD_Z - 0.45), WHITE)
    hz = HEAD_Z + 0.5
    b.lathe([(r, z + hz) for r, z in [(1.28, 0), (1.26, 0.35), (1.0, 0.78), (0.5, 0.98), (0, 1.02)]], 16, INK)
    b.lathe([(r, z + hz) for r, z in [(1.62, -0.38), (1.7, -0.3), (1.36, 0.04), (1.27, 0.1)]], 16, lambda f, i: INK if f.normal.z > 0 else rgb(54, 48, 62), sy=0.96)
    b.lathe([(1.29, hz - 0.02), (1.33, hz + 0.02), (1.33, hz + 0.2), (1.29, hz + 0.24)], 16, GOLD, closed=True)
    for s in (-1, 1):  # gold kuwagata crest
        b.box((0.2, 0.14, 1.35), (0.42 * s, -1.2, hz + 0.95), GOLD, rot=rot_y(-30 * s))
    prism(b, circle(12, 0.24), 0.1, (0, -1.24, hz + 0.32), RED)
    target(b, CHEST, -body_r(SAMURAI_BODY, CHEST) * 0.74 + 0.06, [(0.85, GOLD), (0.58, red_d), (0.3, GOLD)])


def oni(b):
    """A blue oni: gold horns, white mane, glowing eyes, fangs, a tiger-stripe belt."""
    blue, blue_d = rgb(76, 144, 250), rgb(56, 118, 228)
    yel = rgb(255, 210, 40)
    P = dict(body=blue, body_d=blue_d, head=blue, fist=rgb(104, 168, 255), wood=rgb(70, 44, 78), wood_d=rgb(50, 30, 56), tie=yel)
    fy, front = figure(b, P, hem=0.25, every=4)
    band(b, STRAW_BODY, 3.7, 0.74, lambda f, i: INK if (i // 2) % 3 == 0 else yel, h=0.32, t=0.14)
    for s in (-1, 1):
        cone(b, (0.55 * s, 0.05, HEAD_Z + 0.85), (1.0 * s, 0.05, HEAD_Z + 1.55), 0.3, GOLD, r1=0.18)
        cone(b, (1.0 * s, 0.05, HEAD_Z + 1.5), (1.15 * s, 0.05, HEAD_Z + 2.1), 0.19, rgb(255, 244, 210))
    for x, y, z, r in ((0, 0.75, HEAD_Z + 0.75, 0.55), (-0.65, 0.65, HEAD_Z + 0.55, 0.45), (0.65, 0.65, HEAD_Z + 0.55, 0.45),
                       (0, 1.0, HEAD_Z + 0.1, 0.5), (-0.8, 0.85, HEAD_Z - 0.05, 0.4), (0.8, 0.85, HEAD_Z - 0.05, 0.4)):
        ball(b, (x, y, z), r, WHITE, sides=10)
    b.box((1.35, 0.2, 0.2), (0, fy + 0.13, HEAD_Z + 0.42), blue_d)  # brow
    eyes(b, fy, rgb(255, 240, 90), size=(0.3, 0.14, 0.22), z=HEAD_Z + 0.15)
    b.box((0.75, 0.12, 0.2), (0, fy + 0.14, HEAD_Z - 0.38), rgb(122, 20, 44))
    for x in (-0.28, 0.28):
        cone(b, (x, fy + 0.05, HEAD_Z - 0.3), (x, fy + 0.0, HEAD_Z - 0.62), 0.1, WHITE, sides=6)
    flame = [(0, 1.05), (0.25, 0.5), (0.55, 0.75), (0.7, 0.1), (0.55, -0.55), (0, -0.8), (-0.55, -0.55), (-0.7, 0.1), (-0.45, 0.45), (-0.3, 0.2)]
    o = (0, front(CHEST), CHEST)
    prism(b, flame, 0.12, o, rgb(244, 50, 62))
    prism(b, [(x * 0.55, z * 0.55 - 0.18) for x, z in flame], 0.2, o, rgb(255, 164, 40))


def celestial(b):
    """The top pad: white and gold, cyan gems, gold wings, a crown and a floating halo."""
    white, cream, cyan = rgb(252, 249, 240), rgb(236, 228, 210), rgb(80, 230, 255)
    P = dict(body=white, body_d=cream, head=white, fist=GOLD, wood=GOLD, wood_d=GOLD_D, tie=cyan)
    fy, front = figure(b, P, hem=0.2, every=4)
    for z in (3.75, 6.25):
        band(b, STRAW_BODY, z, 0.74, GOLD)
    feather = [(0, 0), (0.35, 0.15), (0.35, 1.6), (0, 1.9), (-0.25, 1.5), (-0.25, 0.2)]
    for s in (-1, 1):  # wings on the back
        for k, (ang, ln) in enumerate(((20, 1.3), (45, 1.6), (70, 1.4), (95, 1.05))):
            sc = [(x * 1.4, z * ln) for x, z in feather]
            prism(b, sc, 0.1, (0.6 * s, 1.08 + 0.04 * k, 5.5), GOLD if k % 2 == 0 else rgb(255, 232, 130), rot_y(ang * s))
    eyes(b, fy, cyan)
    smile(b, fy, rgb(214, 170, 90))
    prism(b, [(0, 0.22), (0.16, 0), (0, -0.22), (-0.16, 0)], 0.1, (0, fy + 0.1, HEAD_Z + 0.55), cyan)
    hz = HEAD_Z + 0.75
    b.lathe([(0.85, hz), (0.92, hz + 0.05), (0.92, hz + 0.3), (0.85, hz + 0.33)], 16, GOLD, closed=True, sy=0.92)
    for k in range(6):
        a = 2 * math.pi * k / 6 + math.pi / 2
        bx, by = 0.88 * math.cos(a), 0.88 * 0.92 * math.sin(a)
        cone(b, (bx, by, hz + 0.25), (bx * 1.05, by * 1.05, hz + 0.7), 0.16, GOLD, sides=6)
    ball(b, (0, -0.84, hz + 0.2), 0.14, cyan, sides=8)
    halo_z = HEAD_Z + 1.9
    b.lathe([(1.0, halo_z - 0.08), (1.3, halo_z - 0.08), (1.3, halo_z + 0.08), (1.0, halo_z + 0.08)], 24, rgb(255, 236, 140), closed=True)
    target(b, CHEST, front(CHEST), [(0.95, GOLD), (0.72, rgb(255, 238, 150)), (0.48, cyan), (0.24, WHITE)])


DESIGNS = {"Straw": straw, "Rope": rope, "Wooden": wooden, "Bamboo": bamboo, "Sakura": sakura,
           "Ninja": ninja, "Samurai": samurai, "Oni": oni, "Celestial": celestial}


# ---------------------------------------------------------------- world 2 (Thunder Peaks) and world 3 (Void Citadel)

def cloud(b):
    """A soft white cloud spirit: puffy cloud hat and shoulders, a raindrop-blue target."""
    white, white_d, sky = rgb(250, 252, 255), rgb(222, 232, 248), rgb(120, 186, 255)
    P = dict(body=white, body_d=white_d, head=rgb(255, 255, 255), fist=white_d, wood=rgb(150, 170, 210), wood_d=rgb(118, 138, 182), tie=sky)
    fy, front = figure(b, P, hem=0.25, every=4)
    band(b, STRAW_BODY, 3.75, 0.74, sky, h=0.14, t=0.12)
    eyes(b, fy, rgb(40, 60, 110))
    smile(b, fy, rgb(120, 160, 220))
    for x in (-0.66, 0.66):
        prism(b, circle(10, 0.16), 0.04, (x, fy + 0.12, HEAD_Z - 0.12), rgb(255, 170, 200))
    for x, y, z, r in ((0, 0.1, HEAD_Z + 1.05, 0.75), (-0.75, 0.15, HEAD_Z + 0.8, 0.55), (0.75, 0.15, HEAD_Z + 0.8, 0.55),
                       (-0.35, -0.45, HEAD_Z + 0.95, 0.45), (0.4, -0.4, HEAD_Z + 0.9, 0.45)):
        ball(b, (x, y, z), r, white_d if r < 0.6 else white, sides=10)
    for s in (-1, 1):
        ball(b, (1.35 * s, 0.1, SHOULDER + 0.55), 0.55, white, sides=10)
    target(b, CHEST, front(CHEST), [(0.95, WHITE), (0.72, sky), (0.48, WHITE), (0.24, sky)])


def hail(b):
    """Ice blue with frost stripes, a white kasa fringed with icicles."""
    ice, ice_d, frost = rgb(150, 214, 255), rgb(116, 186, 246), rgb(236, 250, 255)
    P = dict(body=ice, body_d=ice_d, head=rgb(196, 234, 255), wood=rgb(96, 120, 170), wood_d=rgb(72, 94, 140), tie=frost)
    fy, front = figure(b, P, hem=0.3, every=3)
    for z in (3.75, 6.25):
        band(b, STRAW_BODY, z, 0.74, frost)
    eyes(b, fy, rgb(30, 50, 100))
    smile(b, fy, rgb(80, 130, 200))
    hz = HEAD_Z + 0.62
    b.lathe([(r, z + hz) for r, z in [(0, 0), (2.15, -0.2), (2.25, -0.11), (2.2, 0.02), (0, 0.12)]], 20,
            lambda f, i: frost if f.normal.z > 0 else rgb(200, 226, 246))
    b.lathe([(r, z + hz) for r, z in [(1.1, 0.05), (1.06, 0.5), (0.8, 0.75), (0, 0.8)]], 16, frost)
    for k in range(10):  # icicles round the brim
        a = 2 * math.pi * (k + 0.5) / 10
        x, y = 2.05 * math.cos(a), 2.05 * math.sin(a)
        cone(b, (x, y, hz - 0.18), (x, y, hz - 0.75 - 0.25 * (k % 2)), 0.14, rgb(200, 240, 255), sides=6)
    for s in (-1, 1):
        for dx in (2.2, 2.7):
            cone(b, (dx * s, 0, SHOULDER - 0.35), (dx * s, 0, SHOULDER - 0.95), 0.12, rgb(200, 240, 255), sides=6)
    target(b, CHEST, front(CHEST), [(0.95, frost), (0.72, rgb(70, 150, 240)), (0.48, frost), (0.24, rgb(70, 150, 240))])


def spark(b):
    """Electric yellow with a dark zig-zag belt, spiky hair and a lightning bolt crest."""
    yel, yel_d, dark = rgb(255, 224, 70), rgb(246, 196, 40), rgb(44, 42, 70)
    cyan = rgb(110, 236, 255)
    P = dict(body=yel, body_d=yel_d, head=rgb(255, 236, 130), fist=dark, wood=rgb(70, 70, 100), wood_d=rgb(50, 50, 76), tie=dark)
    fy, front = figure(b, P, hem=0.3, every=4)
    band(b, STRAW_BODY, 3.7, 0.74, lambda f, i: dark if (i // 2) % 2 == 0 else cyan, h=0.3, t=0.14)
    eyes(b, fy, dark)
    smile(b, fy, rgb(200, 140, 40))
    for k in range(7):  # spiky hair
        a = 2 * math.pi * k / 7
        base = (0.45 * math.cos(a), 0.45 * math.sin(a) + 0.1, HEAD_Z + 0.8)
        tip = (0.95 * math.cos(a), 0.95 * math.sin(a) + 0.2, HEAD_Z + 1.75)
        cone(b, base, tip, 0.34, yel_d if k % 2 else yel, sides=6)
    bolt = [(0.15, 1.0), (0.6, 1.0), (0.2, 0.15), (0.55, 0.15), (-0.35, -1.0), (-0.05, -0.2), (-0.45, -0.2)]
    o = (0, front(CHEST), CHEST)
    prism(b, circle(18, 0.95), 0.12, o, dark)
    prism(b, bolt, 0.22, o, cyan)


def tengu(b):
    """A mountain tengu: red face with a long nose, black feather wings, white pompoms, a little black cap."""
    red, red_d = rgb(232, 60, 56), rgb(200, 40, 44)
    robe, robe_d = rgb(250, 246, 236), rgb(224, 218, 204)
    black, black_d = rgb(40, 38, 52), rgb(60, 58, 76)
    P = dict(body=robe, body_d=robe_d, head=red, arm=robe, arm_d=robe_d, fist=red, wood=rgb(96, 62, 48), wood_d=rgb(70, 44, 34),
             tie=rgb(250, 200, 70))
    fy, front = figure(b, P, hem=0.25, every=4)
    band(b, STRAW_BODY, 3.75, 0.74, black, h=0.3, t=0.12)
    eyes(b, fy, INK, z=HEAD_Z + 0.2)
    for x in (-0.41, 0.41):
        b.box((0.42, 0.12, 0.12), (x, fy + 0.13, HEAD_Z + 0.5), rgb(255, 255, 255), rot=rot_y(15 if x < 0 else -15))
    cone(b, (0, fy + 0.2, HEAD_Z - 0.12), (0, fy - 1.1, HEAD_Z - 0.02), 0.26, red_d, sides=8)
    b.box((0.7, 0.1, 0.1), (0, fy + 0.16, HEAD_Z - 0.55), rgb(120, 20, 30))
    b.lathe([(0.32, HEAD_Z + 0.95), (0.36, HEAD_Z + 1.0), (0.2, HEAD_Z + 1.4), (0, HEAD_Z + 1.45)], 6, black, centre=(0, -0.3, 0))
    feather = [(0, 0), (0.35, 0.15), (0.35, 1.6), (0, 1.9), (-0.25, 1.5), (-0.25, 0.2)]
    for s in (-1, 1):
        for k, (ang, ln) in enumerate(((25, 1.4), (50, 1.7), (75, 1.5), (100, 1.1))):
            sc = [(x * 1.4, z * ln) for x, z in feather]
            prism(b, sc, 0.1, (0.6 * s, 1.08 + 0.04 * k, 5.4), black if k % 2 == 0 else black_d, rot_y(ang * s))
    for x in (-0.5, 0, 0.5):  # yamabushi pompoms down the front
        ball(b, (x * 0.8, front(5.9) - 0.15, 5.9 - abs(x) * 0.2), 0.22, rgb(255, 255, 255), sides=8)
    target(b, CHEST, front(CHEST), [(0.85, black), (0.58, rgb(250, 200, 70)), (0.3, red)])


def rift(b):
    """Deep violet with glowing cyan cracks, cyan eyes and a shattered target."""
    vio, vio_d, cyan, cyan_l = rgb(110, 60, 200), rgb(86, 42, 170), rgb(90, 240, 230), rgb(200, 255, 250)
    P = dict(body=vio, body_d=vio_d, head=rgb(130, 80, 220), fist=rgb(70, 30, 140), wood=rgb(50, 36, 80), wood_d=rgb(36, 24, 60), tie=cyan)
    fy, front = figure(b, P, hem=0.3, every=3)
    band(b, STRAW_BODY, 3.75, 0.74, cyan, h=0.12, t=0.12)
    eyes(b, fy, cyan, size=(0.3, 0.14, 0.18))
    b.box((0.7, 0.1, 0.1), (0, fy + 0.16, HEAD_Z - 0.4), rgb(40, 20, 80))
    crack = [(0, 0.9), (0.18, 0.4), (-0.1, 0.1), (0.22, -0.3), (0.0, -0.9), (-0.08, -0.3), (-0.3, 0.05), (-0.05, 0.4)]
    for x, z, sc in ((0.7, 6.0, 0.7), (-0.75, 3.6, 0.6), (0.35, HEAD_Z + 0.55, 0.45)):
        fyz = front(z) if z < 7 else fy + 0.15
        prism(b, [(px * sc + x, pz * sc) for px, pz in crack], 0.08, (0, fyz - 0.02, z), cyan_l)
    for s in (-1, 1):  # floating shards
        cone(b, (1.0 * s, 0.4, HEAD_Z + 1.2), (1.2 * s, 0.4, HEAD_Z + 1.9), 0.2, cyan, sides=4)
    o = (0, front(CHEST), CHEST)
    target(b, CHEST, front(CHEST), [(0.95, rgb(40, 20, 80)), (0.72, cyan), (0.48, rgb(40, 20, 80)), (0.24, cyan_l)])


def crystal(b):
    """Teal crystal growth: crystal spikes on the shoulders and a crystal crown."""
    teal, teal_d = rgb(70, 220, 200), rgb(48, 186, 172)
    gem, gem_l = rgb(120, 255, 240), rgb(220, 255, 252)
    P = dict(body=teal, body_d=teal_d, head=rgb(130, 236, 220), wood=rgb(60, 70, 110), wood_d=rgb(44, 52, 86), tie=rgb(40, 60, 100))
    fy, front = figure(b, P, hem=0.2, every=4, flare=False, frayed_end=False)
    for z in (3.6, 6.25):
        band(b, STRAW_BODY, z, 0.74, rgb(40, 60, 100), h=0.14, t=0.12)
    eyes(b, fy, rgb(20, 50, 70))
    smile(b, fy, rgb(30, 120, 110))
    for s in (-1, 1):
        for k, (dx, dz, ln) in enumerate(((1.2, 6.3, 1.3), (1.7, 6.0, 1.0), (0.8, 6.5, 0.9))):
            cone(b, (dx * s, 0.1, dz), (dx * s * 1.25, 0.2, dz + ln), 0.3, gem if k % 2 == 0 else gem_l, sides=5)
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.3
        bx, by = 0.6 * math.cos(a), 0.6 * math.sin(a)
        cone(b, (bx, by, HEAD_Z + 0.75), (bx * 1.3, by * 1.3, HEAD_Z + 1.6 + 0.3 * (k % 2)), 0.24, gem if k % 2 else gem_l, sides=5)
    o = (0, front(CHEST), CHEST)
    prism(b, [(0, 1.0), (0.7, 0.3), (0.45, -0.8), (-0.45, -0.8), (-0.7, 0.3)], 0.16, o, gem)
    prism(b, [(0, 0.55), (0.38, 0.15), (0.25, -0.45), (-0.25, -0.45), (-0.38, 0.15)], 0.24, o, gem_l)


def starry(b):
    """Midnight blue sprinkled with gold stars, a gold star on its head and a star target."""
    navy, navy_d, gold = rgb(50, 60, 140), rgb(40, 48, 118), rgb(255, 214, 80)
    P = dict(body=navy, body_d=navy_d, head=rgb(70, 84, 170), fist=gold, wood=rgb(60, 50, 100), wood_d=rgb(44, 36, 76), tie=gold)
    fy, front = figure(b, P, hem=0.25, every=4)
    for z in (3.75, 6.25):
        band(b, STRAW_BODY, z, 0.74, gold, h=0.12, t=0.1)
    eyes(b, fy, rgb(255, 240, 160))
    smile(b, fy, rgb(150, 160, 230))
    for x, z, r in ((0.95, 6.0, 0.26), (-0.9, 5.4, 0.22), (0.8, 3.5, 0.2), (-0.7, 3.8, 0.24)):
        prism(b, star(5, r, r * 0.45), 0.06, (x, front(z) + 0.05, z), gold)
    hz = HEAD_Z + 0.8
    prism(b, star(5, 0.7, 0.32), 0.22, (0, 0.1, hz + 0.85), gold)
    b.box((0.16, 0.16, 0.3), (0, 0.0, hz + 0.2), gold)
    b.lathe([(1.05, hz - 0.1), (1.1, hz), (1.1, hz + 0.15), (1.0, hz + 0.2)], 16, gold, closed=True)
    o = (0, front(CHEST), CHEST)
    prism(b, circle(18, 0.95), 0.12, o, rgb(255, 250, 230))
    prism(b, star(5, 0.8, 0.36), 0.22, o, gold)


GOLEM_BODY = [(1.75, 3.0), (1.85, 3.6), (1.8, 4.6), (1.85, 5.6), (1.7, 6.3), (1.2, 6.75), (0.7, 6.9)]


def golem(b):
    """A heavy stone golem: chunky grey body, boulder shoulders, glowing violet runes."""
    stone, stone_d, rune = rgb(150, 150, 170), rgb(122, 122, 144), rgb(190, 110, 255)
    P = dict(body=stone, body_d=stone_d, arm=stone_d, arm_d=rgb(104, 104, 126), fist=rgb(110, 110, 132), head=rgb(168, 168, 188),
             wood=rgb(80, 80, 100), wood_d=rgb(60, 60, 78))
    fy, front = figure(b, P, profile=GOLEM_BODY, sides=8, hem=0, every=0, flare=True, frayed_end=False)
    for s in (-1, 1):
        b.box((1.3, 1.3, 1.1), (1.75 * s, 0, SHOULDER + 0.6), stone_d, rot=rot_y(15 * s) @ rot_x(10))
        b.box((0.7, 0.7, 0.6), (1.5 * s, -0.3, SHOULDER + 1.2), stone, rot=rot_z(20 * s))
    eyes(b, fy, rune, size=(0.32, 0.14, 0.16))
    b.box((1.6, 0.3, 0.3), (0, fy + 0.15, HEAD_Z + 0.4), stone_d)
    for x, z in ((0.9, 6.1), (-0.95, 3.7), (0.85, 3.4)):
        b.box((0.4, 0.08, 0.14), (x, front(z) - 0.02, z), rune)
        b.box((0.14, 0.08, 0.4), (x + 0.12, front(z) - 0.02, z - 0.2), rune)
    target(b, CHEST, front(CHEST), [(0.95, stone_d), (0.68, rune), (0.42, rgb(60, 40, 100)), (0.2, rune)])


# Recoloured variants of the world 1 designs. Each rule maps a hue band
# (degrees) to a new hue with saturation / value multipliers; colours with
# little saturation (white, ink, silver) are left alone.
import colorsys


def hue_map(*rules):
    def f(c):
        h, s, v = colorsys.rgb_to_hsv(c[0], c[1], c[2])
        if s < 0.18:
            return c
        deg = h * 360
        for lo, hi, nh, sm, vm in rules:
            inside = lo <= deg <= hi if lo <= hi else (deg >= lo or deg <= hi)
            if inside:
                r, g, bb = colorsys.hsv_to_rgb((nh % 360) / 360, min(1, s * sm), min(1, v * vm))
                return (r, g, bb, c[3])
        return c
    return f


VARIANTS = {
    # world 2
    "Gale": ("Rope", hue_map((15, 33, 220, 0.5, 0.75), (34, 60, 205, 0.55, 1.0), (200, 230, 48, 1.0, 1.0), (340, 10, 50, 1.0, 1.0))),
    "StormNinja": ("Ninja", hue_map((215, 245, 220, 0.35, 1.1), (330, 10, 50, 1.0, 1.05))),
    "StormSamurai": ("Samurai", hue_map((340, 10, 212, 0.6, 1.0))),
    "RaijinOni": ("Oni", hue_map((200, 235, 45, 0.75, 1.0), (40, 56, 205, 0.9, 1.0), (330, 10, 195, 0.8, 1.0), (24, 39, 185, 0.6, 1.0))),
    "SkyCelestial": ("Celestial", hue_map((35, 60, 210, 0.35, 1.0), (180, 200, 50, 1.0, 1.0))),
    # world 3
    "Shade": ("Ninja", hue_map((215, 245, 255, 0.5, 0.42), (330, 10, 285, 0.9, 1.1))),
    "Eclipse": ("Wooden", hue_map((15, 35, 250, 0.45, 0.45), (340, 10, 280, 1.0, 1.0))),
    "VoidSamurai": ("Samurai", hue_map((340, 10, 275, 0.8, 0.9), (35, 60, 180, 0.9, 1.0))),
    "NebulaOni": ("Oni", hue_map((200, 235, 305, 0.6, 1.0), (40, 56, 185, 1.0, 1.0), (330, 10, 270, 1.0, 1.0), (24, 39, 300, 1.0, 1.0))),
    "CosmicCelestial": ("Celestial", hue_map((35, 60, 272, 0.75, 0.95), (180, 200, 320, 0.8, 1.0))),
}

DESIGNS.update({"Cloud": cloud, "Hail": hail, "Spark": spark, "Tengu": tengu,
                "Rift": rift, "Crystal": crystal, "Star": starry, "Golem": golem})


# ---------------------------------------------------------------- review + export

def render(ob, out_dir, name):
    s = bpy.context.scene
    s.render.engine = "BLENDER_WORKBENCH"
    s.render.resolution_x, s.render.resolution_y = 640, 760
    s.view_settings.view_transform = "Standard"
    sh = s.display.shading
    sh.light = "STUDIO"
    sh.color_type = "TEXTURE"
    sh.show_cavity = True
    sh.cavity_type = "WORLD"
    sh.show_specular_highlight = True
    sh.show_shadows = False
    if s.world is None:
        s.world = bpy.data.worlds.new("W")
    s.world.color = (0.72, 0.8, 0.88)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.lens = 70
    s.collection.objects.link(cam)
    s.camera = cam
    dims = ob.dimensions
    ctr = Vector((0, 0, dims.z / 2))
    dist = max(dims.z, dims.x) * 3.0
    for v, d in {"front": Vector((0, -1, 0.2)), "three_quarter": Vector((0.8, -1, 0.42)), "side": Vector((1, -0.05, 0.25)), "back": Vector((-0.4, 1, 0.3))}.items():
        cam.location = ctr + d.normalized() * dist
        cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = os.path.join(out_dir, f"{name}_{v}.png")
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)


def export(ob, out_root, name):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(out_root, f"{name}Dummy.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_yup=True, export_normals=True,
                              export_draco_mesh_compression_enable=False)


def main():
    import json
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    global OUT_ROOT
    out_root = argv[0] if argv else os.path.join(os.path.dirname(__file__), "out_v2")
    OUT_ROOT = out_root
    names = argv[1:] or list(DESIGNS) + list(VARIANTS)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in names:
        out_dir = os.path.join(out_root, name)
        os.makedirs(out_dir, exist_ok=True)
        b = Builder()
        if name in VARIANTS:
            base, b.remap = VARIANTS[name]
            DESIGNS[base](b)
        else:
            DESIGNS[name](b)
        ob = b.finish(f"{name}Dummy")
        dg = bpy.context.evaluated_depsgraph_get()
        tris = sum(len(p.vertices) - 2 for p in ob.evaluated_get(dg).data.polygons)
        render(ob, out_dir, name)
        export(ob, out_root, name)
        stats = {"name": name, "tris": tris, "size_studs": [round(v, 2) for v in ob.dimensions]}
        with open(os.path.join(out_dir, f"{name}_stats.json"), "w") as f:
            json.dump(stats, f, indent=1)
        print("DUMMY", json.dumps(stats))
        bpy.data.objects.remove(ob, do_unlink=True)


main()
