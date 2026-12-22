"""Alexandria Classic Saloon v4 (2026-11-20 owner brief: bright, chunky, glossy): v2 with toy-like proportions
(rounder shoulders and roof, bigger wheel arches and flares, thick bumpers, bigger rims). Same rig points: axles, track,
wheel centre and length, so it drops into the rigged model. Built from alexandria_taxi_v2.py.
Alexandria taxi, trial 2. Run inside Blender (unrestricted): exec(open(path).read(), ns); ns['RESULT'].
Units: metres, +y forward, +x right, +z up. Export scale 3.6 studs per metre. Objects are prefixed TX2_.
"""
import bpy, bmesh, math
CH = globals().get('CH') or {'shoulder': .28, 'arch': .46, 'flare': .96, 'roofr': .30, 'roofz': 1.64, 'rim': .28, 'overhang': .74, 'tall': 1.06}  # chunk knobs (round 5, 2026-11-21)
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PRE = 'TX4_'
OUT = "<vault>/06 Attachments/alexandria/"
COL = {  # rgb, metallic, roughness
    'yellow': ((0.95, 0.60, 0.02), 0.0, 0.30), 'black': ((0.02, 0.02, 0.025), 0.0, 0.35),
    'glass': ((0.22, 0.42, 0.52), 0.0, 0.10), 'chrome': ((0.82, 0.83, 0.85), 0.45, 0.25),
    'tyre': ((0.03, 0.03, 0.035), 0.0, 0.85), 'lens': ((0.98, 0.95, 0.80), 0.0, 0.15),
    'red': ((0.75, 0.04, 0.03), 0.0, 0.25), 'orange': ((0.95, 0.35, 0.02), 0.0, 0.25),
    'teal': ((0.0, 0.50, 0.55), 0.0, 0.30), 'trim': ((0.10, 0.09, 0.085), 0.0, 0.7),
    'seat': ((0.50, 0.33, 0.18), 0.0, 0.7), 'white': ((0.92, 0.92, 0.90), 0.0, 0.4),
}

for o in list(bpy.data.objects):
    if o.name.startswith(PRE) or o.name.startswith('REF_') or o.name in ('Cube', 'QACam'):
        bpy.data.objects.remove(o, do_unlink=True)
for m in list(bpy.data.meshes):
    if m.users == 0: bpy.data.meshes.remove(m)
C = bpy.data.collections.get('Taxi4') or bpy.data.collections.new('Taxi4')
if C.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(C)

def mat(k):
    m = bpy.data.materials.get('TX4M_' + k) or bpy.data.materials.new('TX4M_' + k)
    c, me, ro = COL[k]
    m.diffuse_color = (c[0], c[1], c[2], 1); m.metallic = me; m.roughness = ro
    return m

def sharpen(bm, deg):
    for f in bm.faces: f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2: e.smooth = e.calc_face_angle() < math.radians(deg)

def finish(bm, name, col, deg=35, recalc=True):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    if recalc: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    sharpen(bm, deg)
    me = bpy.data.meshes.new(PRE + name); bm.to_mesh(me); bm.free()
    if hasattr(me, 'use_auto_smooth'): me.use_auto_smooth = True
    ob = bpy.data.objects.new(PRE + name, me); C.objects.link(ob); me.materials.append(mat(col))
    return ob

def apply_mods(ob, deg=35):
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bm = bmesh.new(); bm.from_mesh(me); sharpen(bm, deg); bm.to_mesh(me); bm.free()
    old = ob.data; nm = old.name; ob.modifiers.clear(); ob.data = me; bpy.data.meshes.remove(old); me.name = nm
    if hasattr(me, 'use_auto_smooth'): me.use_auto_smooth = True

def box(bm, x0, x1, y0, y1, z0, z1, bev=0.0):
    vs = bmesh.ops.create_cube(bm, size=1.0)['verts']
    for v in vs:
        v.co = Vector(((x0+x1)/2 + v.co.x*(x1-x0), (y0+y1)/2 + v.co.y*(y1-y0), (z0+z1)/2 + v.co.z*(z1-z0)))
    if bev:
        es = list({e for v in vs for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=es, offset=bev, segments=2, affect='EDGES', profile=0.5)

def mbox(bm, x0, x1, *r, **k):
    box(bm, x0, x1, *r, **k); box(bm, -x1, -x0, *r, **k)

def cyl(bm, axis, p, r, l0, l1, n=12):
    rings = []
    for l in (l0, l1):
        ring = []
        for i in range(n):
            a = 2*math.pi*i/n; u, w = p[0] + r*math.cos(a), p[1] + r*math.sin(a)
            ring.append(bm.verts.new({'x': (l, u, w), 'y': (u, l, w), 'z': (u, w, l)}[axis]))
        rings.append(ring)
    for i in range(n):
        j = (i+1) % n; bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[1])

def lathe(bm, prof, yc, zc, n=20, closed=False, a0=0.0, a1=2*math.pi):
    """Revolve (x, radius) profile about the x axis through (yc, zc)."""
    full = abs(a1 - a0 - 2*math.pi) < 1e-6
    steps = n if full else n + 1
    rings = [[bm.verts.new((x, yc + r*math.cos(a0 + (a1-a0)*s/n), zc + r*math.sin(a0 + (a1-a0)*s/n))) for x, r in prof] for s in range(steps)]
    m = len(prof)
    for s in range(n):
        A, B = rings[s], rings[(s+1) % steps]
        for i in range(m if closed else m - 1):
            j = (i+1) % m
            try: bm.faces.new((A[i], A[j], B[j], B[i]))
            except ValueError: pass
    if closed and not full:
        bm.faces.new(rings[0]); bm.faces.new(rings[-1])

# ---------------- body: loft of rounded cross-sections along y ----------------
KEY = [(-2.15, .80, .38, .86), (-2.05, .85, .33, .90), (-1.75, .86, .30, .93), (-1.35, .86, .30, .96),
       (.95, .86, .30, .96), (1.55, .86, .30, .91), (2.02, .85, .33, .84), (2.15, .80, .38, .80)]
SUB = [2, 3, 3, 1, 4, 4, 2]
def cr(p0, p1, p2, p3, t):
    return 0.5*((2*p1) + (-p0+p2)*t + (2*p0-5*p1+4*p2-p3)*t*t + (-p0+3*p1-3*p2+p3)*t*t*t)
stations = []
for i in range(len(KEY) - 1):
    k0, k1, k2, k3 = KEY[max(i-1, 0)], KEY[i], KEY[i+1], KEY[min(i+2, len(KEY)-1)]
    for s in range(SUB[i]):
        t = s / SUB[i]
        y = k1[0] + (k2[0]-k1[0])*t
        stations.append((y,) + tuple(cr(k0[c], k1[c], k2[c], k3[c], t) for c in (1, 2, 3)))
stations.append(KEY[-1])

def body_ring(bm, y, w, zb, zt, K=4, rt=.07, rb=.05, crown=.012):
    pts = []
    def arc(cx, cz, r, d0):
        for k in range(K + 1):
            a = math.radians(d0 + 90*k/K); pts.append((cx + r*math.cos(a), cz + r*math.sin(a)))
    arc(w-rb, zb+rb, rb, -90); arc(w-rt, zt-rt, rt, 0); pts.append((0, zt + crown))
    arc(-(w-rt), zt-rt, rt, 90); arc(-(w-rb), zb+rb, rb, 180)
    return [bm.verts.new((x, y, z)) for x, z in pts]

bm = bmesh.new()
def crown_at(y):  # flat under the cabin so the glass sits on it, crowned on bonnet and boot
    d = max(y - .95, -1.35 - y, 0.0)
    return .012 * min(1.0, d / .3)
rings = [body_ring(bm, *s, crown=crown_at(s[0]), rt=min(CH['shoulder'], (s[3]-s[2])*.5, s[1]*.5), rb=min(.12, (s[3]-s[2])*.3, s[1]*.3)) for s in stations]   # 2026-11-14 polish: rounder shoulders (were .07 / .05)
for a, b in zip(rings, rings[1:]):
    n = len(a)
    for i in range(n): bm.faces.new((a[i], a[(i+1) % n], b[(i+1) % n], b[i]))
bm.faces.new(rings[0]); bm.faces.new(rings[-1])
body = finish(bm, 'Body', 'yellow', 30)

AX_F, AX_R, WZ, WR, ARCH = 1.32, -1.32, 0.34, 0.34, CH['arch']
bm = bmesh.new()
box(bm, -.74, .74, -.86, .80, .40, 1.30)                      # cabin tub
for yc in (AX_F, AX_R):
    cyl(bm, 'x', (yc, WZ), ARCH, .55, 1.0, 28); cyl(bm, 'x', (yc, WZ), ARCH, -1.0, -.55, 28)
cut = finish(bm, 'Cutter', 'black')
md = body.modifiers.new('cut', 'BOOLEAN'); md.operation = 'DIFFERENCE'; md.object = cut; md.solver = 'EXACT'
apply_mods(body, 30)
bpy.data.objects.remove(cut, do_unlink=True)

# ---------------- greenhouse: loft of rounded rectangles upward ----------------
def gring(hw, y0, y1, r, z, K=4):
    pts, tags = [], []
    fB0, fB1 = .44, .50
    side = lambda f: (y0 + r) + ((y1 - r) - (y0 + r))*f
    def arc(cx, cy, d0):
        for k in range(K):
            a = math.radians(d0 + 90*k/K); pts.append((cx + r*math.cos(a), cy + r*math.sin(a))); tags.append('P')
    for f, t in ((0, 'gS'), (fB0, 'B'), (fB1, 'gS')): pts.append((hw, side(f))); tags.append(t)
    arc(hw-r, y1-r, 0)
    pts.append((hw-r, y1)); tags.append('gF'); pts.append((0, y1 + .03)); tags.append('gF')
    arc(-(hw-r), y1-r, 90)
    for f, t in ((1, 'gS'), (fB1, 'B'), (fB0, 'gS')): pts.append((-hw, side(f))); tags.append(t)
    arc(-(hw-r), y0+r, 180)
    pts.append((-(hw-r), y0)); tags.append('gR'); pts.append((0, y0 - .02)); tags.append('gR')
    arc(hw-r, y0+r, 270)
    return [(x, y, z) for x, y in pts], tags

G = [gring(.78, -1.28, .88, .22, .86),   # base sunk under the round shoulder (no gap at the belt line)
      gring(.69, -.95, .38, CH['roofr'], 1.44), gring(.62, -.88, .30, CH['roofr']-.02, 1.56)]
cy = (-.89 + .31) / 2
G.append(([(x*.93, cy + (y-cy)*.95, CH['roofz'] - .035) for x, y, z in G[2][0]], G[2][1]))   # dome shoulder: a rounder roof
G.append(([(x*.74, cy + (y-cy)*.80, CH['roofz']) for x, y, z in G[2][0]], G[2][1]))
tags = G[0][1]; n = len(tags)
bg, bp, br = bmesh.new(), bmesh.new(), bmesh.new()
for i in range(n):
    j = (i+1) % n
    tgt = bg if tags[i].startswith('g') else bp
    a, b = G[0][0], G[1][0]
    tgt.faces.new([tgt.verts.new(p) for p in (a[i], a[j], b[j], b[i])])
    for lo, hi in ((1, 2), (2, 3), (3, 4)):
        a, b = G[lo][0], G[hi][0]
        br.faces.new([br.verts.new(p) for p in (a[i], a[j], b[j], b[i])])
br.faces.new([br.verts.new(p) for p in G[4][0]])
for bmx, name, col, th in ((bg, 'Glass', 'glass', .012), (bp, 'Pillars', 'yellow', .045), (br, 'Roof', 'black', .06)):
    ob = finish(bmx, name, col, 35, recalc=False)
    md = ob.modifiers.new('s', 'SOLIDIFY'); md.thickness = th; md.offset = -1
    apply_mods(ob, 35)
    for v in ob.data.vertices:  # solidify pushes slanted shells past their seats; keep them on the seat planes
        v.co.z = max(v.co.z, 1.44) if name == 'Roof' else min(max(v.co.z, .86), 1.44)

# ---------------- wheels ----------------
for nm, sx, yc in (('FL', -1, AX_F), ('FR', 1, AX_F), ('RL', -1, AX_R), ('RR', 1, AX_R)):
    bm = bmesh.new()
    lathe(bm, [(sx*x, r) for x, r in ((.66, CH['rim']), (.66, .31), (.69, .34), (.85, .34), (.88, .31), (.88, CH['rim']))], yc, WZ, 24, closed=True)
    finish(bm, 'Tyre' + nm, 'tyre', 40)
    bm = bmesh.new()
    lathe(bm, [(sx*x, r) for x, r in ((.70, 0), (.70, CH['rim']), (.872, CH['rim']), (.872, CH['rim']-.035), (.842, CH['rim']-.055), (.842, .12), (.878, .10), (.892, .06), (.896, 0))], yc, WZ, 24)
    finish(bm, 'Rim' + nm, 'chrome', 40)

bm = bmesh.new()                                               # black arch flares, on the body side
for yc in (AX_F, AX_R):
    for sx in (1, -1):
        lathe(bm, [(sx*.86, ARCH), (sx*CH['flare'], ARCH), (sx*CH['flare'], ARCH + .10), (sx*.86, ARCH + .10)], yc, WZ, 16, closed=True, a0=0, a1=math.pi)
finish(bm, 'Flares', 'black', 40)

# ---------------- exterior details ----------------
bm = bmesh.new(); box(bm, -.96, .96, 2.06, 2.30, .24, .52, .10); finish(bm, 'BumperF', 'chrome')     # thick, rounded toy bumpers
bm = bmesh.new(); box(bm, -.96, .96, -2.30, -2.06, .24, .52, .10); finish(bm, 'BumperR', 'chrome')
bm = bmesh.new(); box(bm, -.26, .26, 2.15, 2.165, .50, .72); finish(bm, 'Grille', 'black')
bm = bmesh.new()
for z in (.545, .61, .675): box(bm, -.25, .25, 2.165, 2.178, z - .012, z + .012)          # grille bars
for x in (.52, -.52): cyl(bm, 'y', (x, .63), .165, 2.12, 2.172, 20)                         # two big toy headlight rings (were 4 small)
mbox(bm, .86, .886, .03, .15, .80, .83, .008); mbox(bm, .86, .886, -.80, -.68, .80, .83, .008)  # door handles
box(bm, -.10, .10, -2.166, -2.15, .70, .73, .006)                                          # boot handle
cyl(bm, 'y', (.50, .29), .028, -2.26, -2.06, 10)                                           # exhaust
finish(bm, 'Chrome', 'chrome')
bm = bmesh.new()
for x in (.52, -.52): cyl(bm, 'y', (x, .63), .135, 2.172, 2.19, 20)
finish(bm, 'HeadLenses', 'lens')
bm = bmesh.new(); mbox(bm, .64, .82, 2.30, 2.315, .41, .47); mbox(bm, .50, .74, -2.164, -2.15, .575, .62)   # front ones on the bumper face; finish(bm, 'Indicators', 'orange')
bm = bmesh.new(); mbox(bm, .50, .74, -2.166, -2.15, .62, .78, .006); finish(bm, 'TailLights', 'red')
bm = bmesh.new(); box(bm, -.17, .17, 2.30, 2.31, .37, .45); box(bm, -.17, .17, -2.31, -2.30, .37, .45); finish(bm, 'Plates', 'white')
bm = bmesh.new()                                               # check band, two rows
SQ = .12   # big squares read at phone size (were .084 x .06)
for c in range(14):
    for row in (0, 1):
        if (c + row) % 2 == 0:
            y0 = -.84 + c*SQ; mbox(bm, .86, .864, y0, y0 + SQ, .60 + row*.08, .68 + row*.08)
finish(bm, 'CheckBand', 'black')
bm = bmesh.new(); mbox(bm, .86, .864, -.84, .84, .565, .60); finish(bm, 'SeaStripe', 'teal')
bm = bmesh.new()
for y in (.82, -.02):
    mbox(bm, .86, .8625, y - .006, y + .006, .32, .565); mbox(bm, .86, .8625, y - .006, y + .006, .76, .885)
finish(bm, 'DoorLines', 'black')
bm = bmesh.new(); mbox(bm, .86, .91, .70, .75, .89, .93); mbox(bm, .91, 1.04, .66, .76, .87, 1.02, .02); finish(bm, 'Mirrors', 'yellow')
bm = bmesh.new(); box(bm, -.27, .27, -.44, -.12, CH['roofz'] - .01, CH['roofz'] + .03); finish(bm, 'RoofSignBase', 'black')
bm = bmesh.new(); box(bm, -.25, .25, -.42, -.14, CH['roofz'] + .03, CH['roofz'] + .23, .07); finish(bm, 'RoofSign', 'teal')   # big glowing sign: reads from far
bm = bmesh.new(); cyl(bm, 'z', (.55, 1.45), .008, .955, 1.55, 6); finish(bm, 'Antenna', 'black')

# ---------------- interior ----------------
bm = bmesh.new()
for x0, x1 in ((.12, .66), (-.66, -.12)):
    box(bm, x0, x1, -.10, .32, .40, .50, .02); box(bm, x0, x1, -.20, -.10, .40, 1.02, .02)
    box(bm, x0 + .14, x1 - .14, -.19, -.11, 1.02, 1.17, .02)
box(bm, -.68, .68, -.76, -.36, .40, .50, .02); box(bm, -.68, .68, -.85, -.76, .40, 1.00, .02)
finish(bm, 'Seats', 'seat')
bm = bmesh.new(); box(bm, -.72, .72, .56, .79, .40, .95, .03); finish(bm, 'Dash', 'trim')
bm = bmesh.new()
ring = [(.018*math.cos(a), .17 + .018*math.sin(a)) for a in [2*math.pi*i/6 for i in range(6)]]
lathe(bm, ring, 0, 0, 16, closed=True)
for v in bm.verts: v.co = Vector((v.co.y - .38, v.co.x + .47, v.co.z + .90))   # wheel axis turned onto y
cyl(bm, 'y', (-.38, .90), .02, .49, .56, 8)
finish(bm, 'SteeringWheel', 'black')

# ---------------- polish (2026-11-14, same as the cars and bikes) ----------------
# one-segment bevel on corners over 55 degrees, smooth shading, hardened and weighted normals; applied at export
for o in [o for o in bpy.data.objects if o.name.startswith(PRE)]:
    for pl in o.data.polygons: pl.use_smooth = True
    bv = o.modifiers.new('Bevel', 'BEVEL'); bv.width = .012; bv.segments = 1; bv.limit_method = 'ANGLE'
    bv.angle_limit = math.radians(55); bv.harden_normals = True; bv.use_clamp_overlap = True
    wn = o.modifiers.new('WNormals', 'WEIGHTED_NORMAL'); wn.keep_sharp = True


# ---------------- toy proportions (round 2): shorter overhangs, taller body; axles, track and wheels stay put ----------------
for o in [o for o in bpy.data.objects if o.name.startswith(PRE) and o.name[4:6] not in ('Ty', 'Ri')]:
    for v in o.data.vertices:
        y, z = v.co.y, v.co.z
        if abs(y) > 1.32: v.co.y = math.copysign(1.32 + (abs(y) - 1.32) * CH.get('overhang', .80), y)
        if z > .50: v.co.z = .50 + (z - .50) * CH.get('tall', 1.10)

# ---------------- triangle count (modifiers applied, as exported) ----------------
dg = bpy.context.evaluated_depsgraph_get(); dg.update()
TRIS = {}
for o in [o for o in bpy.data.objects if o.name.startswith(PRE)]:
    me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); TRIS[o.name[4:]] = len(me.loop_triangles); o.evaluated_get(dg).to_mesh_clear()
RESULT = {'tris_total': sum(TRIS.values()), 'tris': TRIS}
