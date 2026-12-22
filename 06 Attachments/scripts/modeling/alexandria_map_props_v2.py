# Alexandria map props v2: bright, chunky, glossy (owner 2026-11-20).
# Run inside Blender (execute_python or Text Editor). Units: 1 Blender unit = 1 Roblox stud.
# Each prop is an Empty with mesh children; one material per child so Roblox gets one MeshPart per colour.
import bpy, bmesh, math
from mathutils import Vector

SC = bpy.data.scenes.get("MapPropsV2") or bpy.data.scenes.new("MapPropsV2")
bpy.context.window.scene = SC
for o in list(SC.objects):
    bpy.data.objects.remove(o, do_unlink=True)
COL = SC.collection


def mat(name, rgb, rough=0.3, metal=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


def hexrgb(h):  # sRGB hex -> linear
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


M = {k: mat(k, hexrgb(v[0]), *v[1:]) for k, v in {
    "Cream": ("F4EBDA", 0.35), "Terracotta": ("E0703F", 0.35), "Leaf": ("3FB34F", 0.45),
    "LeafDark": ("2E8A3E", 0.45), "Pink": ("FF6FA8", 0.3), "Yellow": ("FFC93C", 0.25),
    "White": ("FFFFFF", 0.25), "Navy": ("23324A", 0.3, 0.3), "Teal": ("1FB5A8", 0.25),
    "Red": ("EE4B3B", 0.25), "Blue": ("2F8FE8", 0.25), "Wood": ("B07A4A", 0.55),
    "Water": ("5FD3F0", 0.05), "Stone": ("D9CFC0", 0.6), "Grey": ("8C96A3", 0.4),
    "Orange": ("FF8A2B", 0.3), "Black": ("1E2228", 0.35),
}.items()}


def link(name, bm, parent, m, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    COL.objects.link(o)
    o.parent = parent
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = smooth
    return o


def root(name, x):
    e = bpy.data.objects.new(name, None)
    COL.objects.link(e)
    e.location = (x, 0, 0)
    return e


def apply_all(o):
    bpy.context.view_layer.objects.active = o
    for ob in SC.objects:
        ob.select_set(False)
    o.select_set(True)
    for md in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)


def lathe(name, prof, parent, m, seg=20, at=(0, 0, 0), smooth=True):
    """prof: [(radius, z)] bottom to top; caps both ends."""
    bm = bmesh.new()
    rings = [[bm.verts.new((at[0] + r * math.cos(2 * math.pi * i / seg), at[1] + r * math.sin(2 * math.pi * i / seg), at[2] + z))
              for i in range(seg)] for r, z in prof]
    for a, b in zip(rings, rings[1:]):
        for i in range(seg):
            bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return link(name, bm, parent, m, smooth)


def blob(name, r, at, parent, m, sub=2, s=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    for v in bm.verts:
        v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2])) + Vector(at)
    return link(name, bm, parent, m)


def box(name, size, at, parent, m, bevel=0.0, seg=3):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + Vector(at)
    o = link(name, bm, parent, m, smooth=False)
    if bevel:
        md = o.modifiers.new("b", "BEVEL")
        md.width = bevel
        md.segments = seg
        apply_all(o)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def flower_ring(parent, cx, cy, z, rad, n, mats):
    for i in range(n):
        a = 2 * math.pi * i / n
        blob("Flower", 0.55, (cx + rad * math.cos(a), cy + rad * math.sin(a), z), parent, mats[i % len(mats)], sub=1)


# 1 Planter: chunky terracotta pot, round bush, big flowers (about 6 x 6 x 7)
P = root("Planter", 0)
lathe("Pot", [(2.2, 0), (2.5, 0.3), (2.9, 2.4), (3.2, 2.5), (3.2, 3.1), (2.9, 3.2)], P, M["Terracotta"])
lathe("Soil", [(2.85, 2.9), (2.85, 3.0)], P, M["Wood"])
blob("Bush", 2.6, (0, 0, 4.4), P, M["Leaf"], s=(1, 1, 0.85))
blob("Bush", 1.5, (1.3, -0.8, 5.6), P, M["LeafDark"], s=(1, 1, 0.9))
flower_ring(P, 0, 0, 4.9, 2.2, 7, [M["Pink"], M["Yellow"], M["White"]])

# 2 Bollard: fat rounded post with yellow band (about 1.6 x 3.4)
B = root("Bollard", 10)
lathe("Post", [(0.8, 0), (0.8, 0.2), (0.7, 0.35), (0.65, 2.6), (0.55, 3.1), (0.3, 3.35), (0.01, 3.4)], B, M["Navy"])
lathe("Band", [(0.67, 2.0), (0.69, 2.05), (0.69, 2.45), (0.67, 2.5)], B, M["Yellow"])

# 3 Bin: round teal bin with dome lid
N = root("Bin", 15)
lathe("Body", [(1.0, 0), (1.15, 0.25), (1.2, 3.0), (1.1, 3.1)], N, M["Teal"])
lathe("Lid", [(1.25, 3.0), (1.3, 3.2), (1.0, 3.7), (0.01, 3.9)], N, M["Navy"])

# 4 Buoy: red float, white band, yellow top light
Y = root("Buoy", 20)
lathe("Float", [(0.4, -0.8), (1.5, -0.3), (1.75, 0.5), (1.4, 1.2), (0.3, 1.45)], Y, M["Red"])
lathe("Band", [(1.76, 0.3), (1.78, 0.3), (1.78, 0.75), (1.76, 0.75)], Y, M["White"])
lathe("Pole", [(0.18, 1.4), (0.18, 3.3)], Y, M["Navy"], seg=8)
blob("Light", 0.55, (0, 0, 3.6), Y, M["Yellow"], sub=1)


# 5 Fishing boat: chubby rounded hull, big cabin (about 26 x 10)
def hull_mesh(name, parent, m, z0, z1, scale=1.0, flare=1.0):
    L, W = 24.0 * scale, 5.0 * scale
    bm = bmesh.new()
    rows = []
    for i in range(15):
        t = i / 14
        x = -L / 2 + t * L
        hw = W * (math.sin(min(1.0, t / 0.18) * math.pi / 2) ** 0.6 if t < 0.18 else 1.0)
        if t > 0.7:
            hw = W * max(0.0, math.cos((t - 0.7) / 0.3 * math.pi / 2)) ** 0.8
        hw = max(hw, 0.08)
        sheer = z1 + 1.2 * max(0, t - 0.65) ** 2 * 10
        pts = [(x, 0, z0), (x, hw * 0.75, z0 + 0.4), (x, hw * flare, (z0 + sheer) * 0.45), (x, hw * flare, sheer)]
        row = [bm.verts.new((px, -py, pz)) for px, py, pz in reversed(pts[1:])] + [bm.verts.new(pts[0])] + [bm.verts.new(p) for p in pts[1:]]
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for j in range(len(a) - 1):
            bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    bm.faces.new(rows[0])
    bm.faces.new(list(reversed(rows[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = link(name, bm, parent, m)
    md = o.modifiers.new("s", "SUBSURF")
    md.levels = 1
    apply_all(o)
    return o


S = root("Boat", 40)
hull_mesh("Hull", S, M["Blue"], -1.6, 2.8)
hull_mesh("Bottom", S, M["Red"], -1.7, 0.2, scale=1.01, flare=0.97)
box("Deck", (15.0, 8.4, 0.4), (-1.5, 0, 2.5), S, M["Wood"], bevel=0.15)
box("Cabin", (7.0, 7.0, 4.6), (-4.5, 0, 5.0), S, M["White"], bevel=0.7)
box("Roof", (8.2, 8.0, 0.9), (-4.5, 0, 7.6), S, M["Yellow"], bevel=0.4)
box("Window", (0.3, 5.0, 1.6), (-0.95, 0, 5.6), S, M["Navy"], bevel=0.25)
lathe("Mast", [(0.3, 2.5), (0.22, 13), (0.01, 13.4)], S, M["Wood"], seg=10, at=(5, 0, 0))
blob("Flag", 0.9, (5.6, 0, 12.4), S, M["Red"], sub=1, s=(1.3, 0.25, 0.8))
lathe("Ring", [(1.2, 3.6), (1.25, 3.6), (1.25, 3.9), (1.2, 3.9)], S, M["Orange"], seg=16, at=(-4.5, -3.6, 0))

# 6 Ice-cream cart: chunky cart, striped umbrella, big cone on top (about 8 x 4 x 11)
I = root("IceCreamCart", 60)
box("Cart", (6.0, 3.2, 3.2), (0, 0, 2.4), I, M["White"], bevel=0.5)
box("Stripe", (6.1, 3.3, 0.7), (0, 0, 2.8), I, M["Pink"], bevel=0.3)
for sx in (-2.2, 2.2):
    lathe("Wheel", [(1.0, -0.35), (1.0, 0.35)], I, M["Navy"], seg=16, at=(sx, 0, 0))
I_wheels = [o for o in I.children if o.name.startswith("Wheel")]
for w in I_wheels:  # stand the wheels up
    w.rotation_euler = (math.radians(90), 0, 0)
    w.location = (w.location.x, -1.8, 1.0)
lathe("Pole", [(0.15, 4.0), (0.15, 9.0)], I, M["White"], seg=8)
lathe("Umbrella", [(0.01, 8.0), (4.0, 8.3), (3.4, 9.2), (0.01, 10.2)], I, M["Yellow"], seg=8, smooth=False)
lathe("Cone", [(0.01, 4.0), (0.8, 6.0)], I, M["Wood"], seg=12, at=(1.6, 0, 0))
blob("Scoop", 1.0, (1.6, 0, 6.6), I, M["Pink"], sub=2)

# 7 Fountain: two-tier round fountain with water (about 16 x 16 x 8)
F = root("Fountain", 80)
lathe("Basin", [(7.0, 0), (8.0, 0.3), (8.0, 1.8), (7.4, 1.9), (7.0, 1.4)], F, M["Cream"], seg=32)
lathe("Pool", [(7.15, 1.45), (7.15, 1.6)], F, M["Water"], seg=32)
lathe("Column", [(1.3, 1.3), (1.0, 4.5), (2.8, 4.8), (3.0, 5.4), (0.9, 5.5), (0.6, 7.0)], F, M["Terracotta"], seg=24)
lathe("UpperWater", [(2.85, 5.45), (2.85, 5.55)], F, M["Water"], seg=24)
lathe("Spout", [(0.5, 6.9), (0.3, 9.5), (1.1, 10.2), (0.01, 10.6)], F, M["Water"], seg=16)

# 8 Beach umbrella + sunbed (umbrella: 16 alternating teal/white panels; bed: legs, angled back, stripe)
U = root("BeachSet", 100)
lathe("Pole", [(0.3, 0), (0.3, 8)], U, M["Navy"], seg=10)


def umbrella(parent, at, r=4.6, z0=7.0, z1=9.2, seg=16, mats=(M["Teal"], M["White"])):
    for k in range(2):
        bm = bmesh.new()
        tip = bm.verts.new((at[0], at[1], z1))
        for i in range(k, seg, 2):
            a0 = 2 * math.pi * i / seg
            a1 = 2 * math.pi * (i + 1) / seg
            am = (a0 + a1) / 2
            v0 = bm.verts.new((at[0] + r * math.cos(a0), at[1] + r * math.sin(a0), z0))
            vm = bm.verts.new((at[0] + r * 0.98 * math.cos(am), at[1] + r * 0.98 * math.sin(am), z0 - 0.35))
            v1 = bm.verts.new((at[0] + r * math.cos(a1), at[1] + r * math.sin(a1), z0))
            bm.faces.new((tip, v0, vm))
            bm.faces.new((tip, vm, v1))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        o = link("ShadeA" if k == 0 else "ShadeB", bm, parent, mats[k], smooth=False)
        md = o.modifiers.new("t", "SOLIDIFY")
        md.thickness = 0.15
        apply_all(o)


umbrella(U, (0, 0))
box("Bed", (3.2, 5.2, 0.7), (3.6, 0.9, 1.5), U, M["White"], bevel=0.3)
back = box("BedBack", (3.2, 2.6, 0.7), (3.6, -2.4, 2.2), U, M["White"], bevel=0.3)
back.rotation_euler = (math.radians(-35), 0, 0)
box("BedStripe", (3.3, 5.0, 0.2), (3.6, 0.9, 1.92), U, M["Orange"], bevel=0.05)
for lx in (2.3, 4.9):
    for ly in (-1.4, 3.2):
        box("BedLeg", (0.35, 0.35, 1.2), (lx, ly, 0.6), U, M["Navy"], bevel=0.08)

# 9 Lighthouse on rocks (about 14 wide, 40 tall)
H = root("Lighthouse", 125)
for i, (r, z, s) in enumerate([(5, 0, (1.4, 1.1, 0.5)), (3.6, 0, (1.2, 1.5, 0.45)), (3, 1.5, (1.5, 1, 0.6))]):
    blob("Rock", r, (math.cos(i * 2.1) * 2.5, math.sin(i * 2.1) * 2.5, z), H, M["Grey"], sub=1, s=s)
prof = [(3.2, 1.0), (2.4, 30.0)]
bands = 6
for i in range(bands):
    z0 = 1.0 + i * 29.0 / bands
    z1 = z0 + 29.0 / bands
    r0 = 3.2 - 0.8 * (z0 - 1.0) / 29.0
    r1 = 3.2 - 0.8 * (z1 - 1.0) / 29.0
    lathe("Tower", [(r0, z0), (r1, z1)], H, M["Red"] if i % 2 == 0 else M["White"], seg=20)
lathe("Gallery", [(3.4, 30.0), (3.4, 30.8)], H, M["Navy"], seg=20)
lathe("Lamp", [(1.8, 30.8), (1.8, 33.5)], H, M["Yellow"], seg=16)
lathe("Cap", [(2.6, 33.5), (2.4, 34.2), (0.01, 37.0)], H, M["Red"], seg=16)

# 10 Dolphin (about 12 long: 1.5x, lighter belly so it reads from the road)
D = root("Dolphin", 145)
k = 1.5
blob("Body", 1.0 * k, (0, 0, 0), D, M["Blue"], sub=2, s=(4.0, 1.1, 1.25))
blob("Belly", 0.95 * k, (0.4 * k, 0, -0.55 * k), D, M["White"], sub=2, s=(3.2, 1.05, 0.8))
blob("Fin", 0.8 * k, (0.2 * k, 0, 1.3 * k), D, M["Blue"], sub=1, s=(0.9, 0.25, 1.2))
blob("Tail", 0.8 * k, (-4.2 * k, 0, 0.2 * k), D, M["Blue"], sub=1, s=(0.5, 2.0, 0.3))
blob("Eye", 0.2 * k, (2.6 * k, -0.85 * k, 0.4 * k), D, M["Black"], sub=1)
blob("Eye", 0.2 * k, (2.6 * k, 0.85 * k, 0.4 * k), D, M["Black"], sub=1)

# 11 Seagull (about 4 wide)
G = root("Seagull", 160)
blob("Body", 0.5, (0, 0, 0), G, M["White"], sub=2, s=(1.8, 0.9, 0.9))
blob("Wing", 0.5, (0, -1.4, 0.3), G, M["White"], sub=1, s=(0.9, 2.0, 0.15))
blob("Wing", 0.5, (0, 1.4, 0.3), G, M["White"], sub=1, s=(0.9, 2.0, 0.15))
blob("Beak", 0.2, (1.0, 0, 0), G, M["Orange"], sub=1, s=(1.5, 0.8, 0.6))
blob("WingTip", 0.32, (-0.15, -2.15, 0.32), G, M["Grey"], sub=1, s=(1.1, 1.3, 0.2))
blob("WingTip", 0.32, (-0.15, 2.15, 0.32), G, M["Grey"], sub=1, s=(1.1, 1.3, 0.2))

# 12 Striped awning (one bay, 12 wide x 4 deep), stripes as two meshes
A = root("Awning", 175)
for i in range(6):
    box("AwnRed" if i % 2 == 0 else "AwnWhite", (2.0, 4.0, 0.25), (-5 + i * 2, 0, 0), A,
        M["Red"] if i % 2 == 0 else M["White"])
for o in [c for c in A.children]:
    o.rotation_euler = (math.radians(-18), 0, 0)
box("Valance", (12.0, 0.25, 0.8), (0, -1.95, 0.25), A, M["Red"], bevel=0.08)

# 13 Tabletop kicker (16 wide, 5 high): up at 15 degrees, 8 flat, then a long 9-degree landing (two car lengths)
R = root("Ramp", 200)
W2, H2 = 8.0, 5.0
up = H2 / math.tan(math.radians(15))     # ~18.7
down = H2 / math.tan(math.radians(9))    # ~31.6
x0 = -(up + 8 + down) / 2
prof = [(x0, 0.0), (x0 + up * 0.5, H2 * 0.42), (x0 + up, H2), (x0 + up + 8, H2), (x0 + up + 8 + down * 0.5, H2 * 0.55), (x0 + up + 8 + down, 0.0)]
bm = bmesh.new()
ls = [bm.verts.new((x, -W2, z)) for x, z in prof]
rs = [bm.verts.new((x, W2, z)) for x, z in prof]
for i in range(len(prof) - 1):
    bm.faces.new((ls[i], ls[i + 1], rs[i + 1], rs[i]))
bm.faces.new(list(reversed(ls)))
bm.faces.new(rs)
bm.faces.new((ls[0], ls[-1], rs[-1], rs[0]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
link("RampTop", bm, R, M["Yellow"], smooth=False)
for side in (-1, 1):  # navy side skirts
    bm = bmesh.new()
    y = side * (W2 + 0.05)
    vs = [bm.verts.new((x, y, z)) for x, z in prof]
    bm.faces.new(vs if side < 0 else list(reversed(vs)))
    sd = link("RampSide", bm, R, M["Navy"], smooth=False)
    md = sd.modifiers.new("t", "SOLIDIFY")
    md.thickness = 0.3
    apply_all(sd)

# 14 Half-pipe (40 wide, 36 long, 10 high): yellow U with navy ends and white coping
MAX_WALL = math.radians(60)  # advisor: no vertical lips, walls top out at about 60 degrees


def pipe_profile(width, radius, flat, n=10):
    """(y, z) points across a U: flat bottom, circular walls of `radius` that stop at MAX_WALL."""
    pts = []
    r = radius
    for i in range(n, -1, -1):  # left wall from the lip down
        a = MAX_WALL * i / n
        pts.append((-(flat / 2 + r * math.sin(a)), r - r * math.cos(a)))
    for i in range(1, n + 1):  # right wall from the bottom up
        a = MAX_WALL * i / n
        pts.append((flat / 2 + r * math.sin(a), r - r * math.cos(a)))
    return pts


def extrude_profile(name, pts, length, parent, m, x0=0.0):
    bm = bmesh.new()
    a = [bm.verts.new((x0 - length / 2, y, z)) for y, z in pts]
    b = [bm.verts.new((x0 + length / 2, y, z)) for y, z in pts]
    for i in range(len(pts) - 1):
        bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = link(name, bm, parent, m, smooth=True)
    md = o.modifiers.new("t", "SOLIDIFY")
    md.thickness = 0.6
    md.offset = -1
    apply_all(o)
    return o


HP = root("HalfPipe", 230)
hp = pipe_profile(40, 14, 16)
LIP = hp[-1][0]
HH = hp[-1][1]
extrude_profile("PipeTop", hp, 36, HP, M["Yellow"])
for sx in (-18.3, 18.3):  # navy end walls
    bm = bmesh.new()
    vs = [bm.verts.new((sx, y, z)) for y, z in hp] + [bm.verts.new((sx, hp[-1][0], 0.0)), bm.verts.new((sx, hp[0][0], 0.0))]
    bm.faces.new(vs)
    w = link("PipeEnd", bm, HP, M["Navy"], smooth=False)
    md = w.modifiers.new("t", "SOLIDIFY")
    md.thickness = 0.6
    apply_all(w)
for sy in (-1, 1):  # closed outer walls and flat decks behind each lip
    box("PipeBack", (36.0, 0.6, HH), (0, sy * (LIP + 4.3), HH / 2), HP, M["Navy"])
    box("PipeDeck", (36.0, 4.6, 0.5), (0, sy * (LIP + 2.0), HH - 0.25), HP, M["White"], bevel=0.2)
for sy in (-LIP, LIP):  # rounded coping on both lips
    lathe("Coping", [(0.45, -18), (0.45, 18)], HP, M["White"], seg=10, at=(0, sy, 0))
for c in [o for o in HP.children if o.name.startswith("Coping")]:
    c.rotation_euler = (0, math.radians(90), 0)
    c.location = (0, c.location.y, HH)

# 15 Quarter-pipe (24 wide, 14 deep, 9 high)
QP = root("QuarterPipe", 280)
qp = [(y, z) for y, z in pipe_profile(28, 14, 0)[11:]]  # right wall only (from the bottom up)
qp = [(qp[0][0] - 5, 0.0)] + qp
extrude_profile("PipeTop", qp, 24, QP, M["Teal"])
for sx in (-12.3, 12.3):
    bm = bmesh.new()
    vs = [bm.verts.new((sx, y, z)) for y, z in qp] + [bm.verts.new((sx, qp[-1][0], 0.0))]
    bm.faces.new(vs)
    w = link("PipeEnd", bm, QP, M["Navy"], smooth=False)
    md = w.modifiers.new("t", "SOLIDIFY")
    md.thickness = 0.6
    apply_all(w)

box("PipeBack", (24.0, 0.6, qp[-1][1]), (0, qp[-1][0] + 4.3, qp[-1][1] / 2), QP, M["Navy"])
box("PipeDeck", (24.0, 4.6, 0.5), (0, qp[-1][0] + 2.0, qp[-1][1] - 0.25), QP, M["White"], bevel=0.2)
lathe("Coping", [(0.45, -12), (0.45, 12)], QP, M["White"], seg=10, at=(0, qp[-1][0], 0))
for c in [o for o in QP.children if o.name.startswith("Coping")]:
    c.rotation_euler = (0, math.radians(90), 0)
    c.location = (0, c.location.y, qp[-1][1])

# 16 Stunt sign: arrow board on two posts
SG = root("StuntSign", 320)
box("Board", (10.0, 0.6, 4.0), (0, 0, 9.0), SG, M["Yellow"], bevel=0.4)
bm = bmesh.new()
pts = [(-3.5, -0.8), (0.5, -0.8), (0.5, -1.6), (3.5, 0), (0.5, 1.6), (0.5, 0.8), (-3.5, 0.8)]
vs = [bm.verts.new((x, -0.35, 9.0 + z)) for x, z in pts]
bm.faces.new(list(reversed(vs)))
ar = link("Arrow", bm, SG, M["Navy"], smooth=False)
md = ar.modifiers.new("t", "SOLIDIFY")
md.thickness = 0.15
apply_all(ar)
for sx in (-3.5, 3.5):
    lathe("Post", [(0.3, 0), (0.3, 7.2)], SG, M["Navy"], seg=10, at=(sx, 0, 0))
