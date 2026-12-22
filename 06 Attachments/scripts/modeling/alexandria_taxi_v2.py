"""Alexandria taxi, trial 2. Run inside Blender (unrestricted): exec(open(path).read(), ns); ns['RESULT'].
Units: metres, +y forward, +x right, +z up. Export scale 3.6 studs per metre. Objects are prefixed TX2_.
"""
import bpy, bmesh, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PRE = 'TX2_'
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
C = bpy.data.collections.get('Taxi2') or bpy.data.collections.new('Taxi2')
if C.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(C)

def mat(k):
    m = bpy.data.materials.get('TX2M_' + k) or bpy.data.materials.new('TX2M_' + k)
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
KEY = [(-2.15, .78, .42, .84), (-2.05, .83, .36, .88), (-1.75, .86, .30, .93), (-1.35, .86, .30, .96),
       (.95, .86, .30, .96), (1.55, .86, .30, .91), (2.02, .83, .36, .82), (2.15, .78, .42, .76)]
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
rings = [body_ring(bm, *s, crown=crown_at(s[0]), rt=min(.17, (s[3]-s[2])*.45, s[1]*.45), rb=min(.09, (s[3]-s[2])*.3, s[1]*.3)) for s in stations]   # 2026-11-14 polish: rounder shoulders (were .07 / .05)
for a, b in zip(rings, rings[1:]):
    n = len(a)
    for i in range(n): bm.faces.new((a[i], a[(i+1) % n], b[(i+1) % n], b[i]))
bm.faces.new(rings[0]); bm.faces.new(rings[-1])
body = finish(bm, 'Body', 'yellow', 30)

AX_F, AX_R, WZ, WR, ARCH = 1.32, -1.32, 0.34, 0.34, 0.41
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

G = [gring(.78, -1.28, .88, .18, .96), gring(.69, -.95, .38, .16, 1.44), gring(.63, -.89, .31, .15, 1.53)]
cy = (-.89 + .31) / 2
G.append(([(x*.82, cy + (y-cy)*.86, 1.56) for x, y, z in G[2][0]], G[2][1]))
tags = G[0][1]; n = len(tags)
bg, bp, br = bmesh.new(), bmesh.new(), bmesh.new()
for i in range(n):
    j = (i+1) % n
    tgt = bg if tags[i].startswith('g') else bp
    a, b = G[0][0], G[1][0]
    tgt.faces.new([tgt.verts.new(p) for p in (a[i], a[j], b[j], b[i])])
    for lo, hi in ((1, 2), (2, 3)):
        a, b = G[lo][0], G[hi][0]
        br.faces.new([br.verts.new(p) for p in (a[i], a[j], b[j], b[i])])
br.faces.new([br.verts.new(p) for p in G[3][0]])
for bmx, name, col, th in ((bg, 'Glass', 'glass', .012), (bp, 'Pillars', 'yellow', .045), (br, 'Roof', 'black', .04)):
    ob = finish(bmx, name, col, 35, recalc=False)
    md = ob.modifiers.new('s', 'SOLIDIFY'); md.thickness = th; md.offset = -1
    apply_mods(ob, 35)
    for v in ob.data.vertices:  # solidify pushes slanted shells past their seats; keep them on the seat planes
        v.co.z = max(v.co.z, 1.44) if name == 'Roof' else min(max(v.co.z, .96), 1.44)

# ---------------- wheels ----------------
for nm, sx, yc in (('FL', -1, AX_F), ('FR', 1, AX_F), ('RL', -1, AX_R), ('RR', 1, AX_R)):
    bm = bmesh.new()
    lathe(bm, [(sx*x, r) for x, r in ((.66, .24), (.66, .305), (.69, .34), (.85, .34), (.88, .305), (.88, .24))], yc, WZ, 24, closed=True)
    finish(bm, 'Tyre' + nm, 'tyre', 40)
    bm = bmesh.new()
    lathe(bm, [(sx*x, r) for x, r in ((.70, 0), (.70, .24), (.872, .24), (.872, .205), (.842, .185), (.842, .12), (.878, .10), (.892, .06), (.896, 0))], yc, WZ, 24)
    finish(bm, 'Rim' + nm, 'chrome', 40)

bm = bmesh.new()                                               # black arch flares, on the body side
for yc in (AX_F, AX_R):
    for sx in (1, -1):
        lathe(bm, [(sx*.86, ARCH), (sx*.90, ARCH), (sx*.90, ARCH + .05), (sx*.86, ARCH + .05)], yc, WZ, 16, closed=True, a0=0, a1=math.pi)
finish(bm, 'Flares', 'black', 40)

# ---------------- exterior details ----------------
bm = bmesh.new(); box(bm, -.90, .90, 2.15, 2.25, .36, .47, .025); finish(bm, 'BumperF', 'chrome')
bm = bmesh.new(); box(bm, -.90, .90, -2.25, -2.15, .36, .47, .025); finish(bm, 'BumperR', 'chrome')
bm = bmesh.new(); box(bm, -.26, .26, 2.15, 2.165, .50, .72); finish(bm, 'Grille', 'black')
bm = bmesh.new()
for z in (.545, .61, .675): box(bm, -.25, .25, 2.165, 2.178, z - .012, z + .012)          # grille bars
for x in (.60, .38, -.38, -.60): cyl(bm, 'y', (x, .62), .10, 2.15, 2.172, 16)              # headlight rings
mbox(bm, .86, .886, .03, .15, .80, .83, .008); mbox(bm, .86, .886, -.80, -.68, .80, .83, .008)  # door handles
box(bm, -.10, .10, -2.166, -2.15, .70, .73, .006)                                          # boot handle
cyl(bm, 'y', (.50, .29), .028, -2.26, -2.06, 10)                                           # exhaust
finish(bm, 'Chrome', 'chrome')
bm = bmesh.new()
for x in (.60, .38, -.38, -.60): cyl(bm, 'y', (x, .62), .082, 2.172, 2.186, 16)
finish(bm, 'HeadLenses', 'lens')
bm = bmesh.new(); mbox(bm, .62, .74, 2.15, 2.164, .475, .515); mbox(bm, .50, .74, -2.164, -2.15, .575, .62); finish(bm, 'Indicators', 'orange')
bm = bmesh.new(); mbox(bm, .50, .74, -2.166, -2.15, .62, .78, .006); finish(bm, 'TailLights', 'red')
bm = bmesh.new(); box(bm, -.17, .17, 2.25, 2.26, .375, .455); box(bm, -.17, .17, -2.26, -2.25, .375, .455); finish(bm, 'Plates', 'white')
bm = bmesh.new()                                               # check band, two rows
SQ = .084
for c in range(20):
    for row in (0, 1):
        if (c + row) % 2 == 0:
            y0 = -.84 + c*SQ; mbox(bm, .86, .864, y0, y0 + SQ, .60 + row*.06, .66 + row*.06)
finish(bm, 'CheckBand', 'black')
bm = bmesh.new(); mbox(bm, .86, .864, -.84, .84, .565, .60); finish(bm, 'SeaStripe', 'teal')
bm = bmesh.new()
for y in (.82, -.02):
    mbox(bm, .86, .8625, y - .006, y + .006, .32, .565); mbox(bm, .86, .8625, y - .006, y + .006, .72, .885)
finish(bm, 'DoorLines', 'black')
bm = bmesh.new(); mbox(bm, .86, .91, .70, .75, .89, .93); mbox(bm, .91, 1.04, .66, .76, .87, 1.02, .02); finish(bm, 'Mirrors', 'yellow')
bm = bmesh.new(); box(bm, -.20, .20, -.40, -.16, 1.56, 1.585); finish(bm, 'RoofSignBase', 'black')
bm = bmesh.new(); box(bm, -.18, .18, -.37, -.19, 1.585, 1.70, .03); finish(bm, 'RoofSign', 'teal')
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

# ---------------- QA ----------------
objs = [o for o in bpy.data.objects if o.name.startswith(PRE)]
tris = {o.name[4:]: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
trees = {o.name[4:]: BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons]) for o in objs}
def inside(tree, p):
    for d in (Vector((0.31, 0.2, 0.93)), Vector((-0.87, 0.4, 0.29)), Vector((0.2, -0.91, 0.36))):
        d.normalize(); o = p.copy(); hits = 0
        for _ in range(64):
            loc, nrm, idx, dist = tree.ray_cast(o, d)
            if loc is None: break
            hits += 1; o = loc + d * 1e-5
        if hits % 2 == 0: return False
    return True
pen = []
for a in objs:
    for b in objs:
        if a is b: continue
        tb = trees[b.name[4:]]; worst = 0.0
        for v in a.data.vertices:
            loc, nrm, idx, dist = tb.find_nearest(v.co, 0.3)
            if loc is None or dist <= 0.004 or dist <= worst: continue
            if inside(tb, v.co): worst = dist
        if worst: pen.append((a.name[4:], 'into', b.name[4:], round(worst, 3)))
zs = [v.co.z for o in objs for v in o.data.vertices]; xs = [v.co.x for o in objs for v in o.data.vertices]; ys = [v.co.y for o in objs for v in o.data.vertices]
offc = {o.name[4:]: round(sum(v.co.x for v in o.data.vertices)/len(o.data.vertices), 3) for o in objs}
RESULT = {'objects': len(objs), 'tris_total': sum(tris.values()), 'tris': tris, 'penetrations_gt_4mm': pen,
          'size_m': (round(max(xs)-min(xs), 3), round(max(ys)-min(ys), 3), round(max(zs), 3)), 'min_z': round(min(zs), 4),
          'off_centre_x': {k: v for k, v in offc.items() if abs(v) > .002 and k[:4] not in ('Tyre', 'RimF', 'RimR') and k not in ('Antenna', 'SteeringWheel', 'Chrome')}}

# ---------------- review scene ----------------
def ref(name, x0, x1, y0, y1, z0, z1, col):
    b = bmesh.new(); box(b, x0, x1, y0, y1, z0, z1)
    me = bpy.data.meshes.new(name); b.to_mesh(me); b.free()
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    m = bpy.data.materials.get(name + 'M') or bpy.data.materials.new(name + 'M'); m.diffuse_color = col; me.materials.append(m)
cx, cyy = -1.75, .5; skin = (.96, .8, .6, 1); shirt = (.2, .45, .85, 1); pants = (.2, .25, .3, 1)
ref('REF_legL', cx-.2, cx-.02, cyy-.1, cyy+.1, 0, .52, pants); ref('REF_legR', cx+.02, cx+.2, cyy-.1, cyy+.1, 0, .52, pants)
ref('REF_torso', cx-.22, cx+.22, cyy-.11, cyy+.11, .52, 1.08, shirt)
ref('REF_armL', cx-.36, cx-.23, cyy-.08, cyy+.08, .55, 1.08, skin); ref('REF_armR', cx+.23, cx+.36, cyy-.08, cyy+.08, .55, 1.08, skin)
ref('REF_head', cx-.16, cx+.16, cyy-.16, cyy+.16, 1.1, 1.42, skin)
ref('REF_ground', -14, 14, -16, 16, -.02, 0, (.42, .44, .46, 1))
sc = bpy.context.scene
cam = bpy.data.objects.new('QACam', bpy.data.cameras.new('QACam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 38
sc.render.engine = 'BLENDER_WORKBENCH'
sh = sc.display.shading; sh.light = 'STUDIO'; sh.color_type = 'MATERIAL'; sh.show_shadows = True; sh.shadow_intensity = .35
sh.show_cavity = True; sh.show_specular_highlight = True
sc.render.resolution_x = 1000; sc.render.resolution_y = 560; sc.render.image_settings.file_format = 'PNG'
if sc.world: sc.world.color = (.75, .82, .9)
def shot(name, pos, tgt):
    cam.location = Vector(pos)
    cam.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = OUT + name; bpy.ops.render.render(write_still=True)
shot('taxi2_front34.png', (4.6, 6.0, 2.3), (-.3, .1, .7))
shot('taxi2_rear34.png', (4.8, -6.0, 2.3), (-.3, -.1, .7))
shot('taxi2_side.png', (8.5, 0, 1.2), (0, 0, .75))
RESULT['rendered'] = True
