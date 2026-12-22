"""Alexandria city kit, first four models, in the approved car look (smooth shading, clean bevels, flat part colours).
Run inside Blender: exec(open(path).read(), ns); then ns['build_all']() and ns['render_all']().
Units: metres, +z up. Export scale 4.0 studs per metre (same as the vehicles).
Every piece: one mesh per (part, look), named <ID>_<Part>__<look>, all sharing the piece origin (base centre, z = 0 at road level).
Modular pieces are 16 m (64 studs) long along y and tile end to end.
  K01 RoadPiece    4 lanes + median, striped kerbs. x -8.1..8.1
  K02 Promenade    tiled pavement, stone sea wall, railing. x -3 (road side)..3 (sea side)
  K03 Apartment    16 x 10 m, shop + 4 floors, front faces -y
  K04 Lamp         twin-headed street lamp
  K05 Palm         palm tree in a square planter
  K06 Bench        promenade bench, front faces -y
  K07 Sidewalk     the promenade's pavement without the sea wall (for the city side of the road). x -2..2
"""
import bpy, bmesh, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = "C:<vault>/06 Attachments/alexandria/"
SCALE = 4.0
COL = {  # rgb, metallic, roughness (render only; Studio colours are set from the look name)
    'asphalt': ((0.075, 0.078, 0.085), 0.0, 0.8), 'line': ((0.90, 0.90, 0.86), 0.0, 0.6),
    'kerbyellow': ((0.95, 0.60, 0.02), 0.0, 0.4), 'kerbblack': ((0.03, 0.03, 0.035), 0.0, 0.5),
    'paving': ((0.70, 0.62, 0.48), 0.0, 0.7), 'tile': ((0.52, 0.25, 0.16), 0.0, 0.6),
    'stone': ((0.62, 0.55, 0.44), 0.0, 0.8), 'stonecap': ((0.80, 0.74, 0.62), 0.0, 0.7),
    'railteal': ((0.0, 0.38, 0.42), 0.0, 0.35), 'iron': ((0.035, 0.04, 0.045), 0.0, 0.45),
    'wall': ((0.95, 0.84, 0.62), 0.0, 0.7), 'trim': ((0.92, 0.90, 0.85), 0.0, 0.5),
    'plinth': ((0.42, 0.36, 0.30), 0.0, 0.8), 'roofdeck': ((0.45, 0.44, 0.42), 0.0, 0.8),
    'glass': ((0.22, 0.42, 0.52), 0.0, 0.10), 'shutter': ((0.0, 0.42, 0.40), 0.0, 0.45),
    'shutterdark': ((0.0, 0.22, 0.22), 0.0, 0.6), 'wood': ((0.36, 0.20, 0.10), 0.0, 0.6),
    'wooddark': ((0.24, 0.13, 0.07), 0.0, 0.6), 'signnavy': ((0.03, 0.06, 0.18), 0.0, 0.4),
    'awnyellow': ((0.95, 0.60, 0.02), 0.0, 0.5), 'awnwhite': ((0.92, 0.90, 0.85), 0.0, 0.5),
    'lens': ((0.98, 0.93, 0.72), 0.0, 0.15), 'palmtrunk': ((0.40, 0.29, 0.18), 0.0, 0.8),
    'frond': ((0.13, 0.40, 0.12), 0.0, 0.5), 'soil': ((0.22, 0.15, 0.10), 0.0, 0.9),
    'benchwood': ((0.52, 0.32, 0.15), 0.0, 0.55),
    'ref': ((0.55, 0.57, 0.62), 0.0, 0.6), 'refground': ((0.40, 0.42, 0.44), 0.0, 0.8), 'refsea': ((0.05, 0.30, 0.50), 0.0, 0.3),
}
KITS = {}

def mat(k):
    m = bpy.data.materials.get('CITYM_' + k) or bpy.data.materials.new('CITYM_' + k)
    c, me, ro = COL[k]
    m.diffuse_color = (c[0], c[1], c[2], 1); m.metallic = me; m.roughness = ro
    return m

def coll(name):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if c.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(c)
    return c

def sharpen(bm, deg):
    for f in bm.faces: f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2: e.smooth = e.calc_face_angle() < math.radians(deg)

class Kit:
    def __init__(self, kid, name):
        self.id, self.name, self.parts, self.deg, self.objs = kid, name, {}, {}, []
        KITS[kid] = self
    def __call__(self, part, look, deg=35):
        k = (part, look)
        if k not in self.parts:
            self.parts[k] = bmesh.new(); self.deg[k] = deg
        return self.parts[k]
    def flush(self):
        c = coll(self.id + '_' + self.name)
        for (part, look), bm in self.parts.items():
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            sharpen(bm, self.deg[(part, look)])
            nm = '%s_%s__%s' % (self.id, part, look)
            me = bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free()
            ob = bpy.data.objects.new(nm, me); c.objects.link(ob); me.materials.append(mat(look))
            ob['look'] = look; ob['kit'] = self.id
            if part in ('Tiles', 'Lines'): ob.display.show_shadows = False  # paper-thin parts streak the review render's shadows
            self.objs.append(ob)
        self.parts = {}
        return self.objs
    def get(self, part):
        for o in self.objs:
            if o.name.startswith('%s_%s__' % (self.id, part)): return o

# ---------------- shape helpers ----------------
def box(bm, x0, x1, y0, y1, z0, z1, bev=0.0, seg=2):
    vs = bmesh.ops.create_cube(bm, size=1.0)['verts']
    for v in vs:
        v.co = Vector(((x0+x1)/2 + v.co.x*(x1-x0), (y0+y1)/2 + v.co.y*(y1-y0), (z0+z1)/2 + v.co.z*(z1-z0)))
    if bev:
        es = list({e for v in vs for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=es, offset=bev, segments=seg, affect='EDGES', profile=0.5)

def obox(bm, c, hx, hy, hz):
    c, hx, hy, hz = Vector(c), Vector(hx), Vector(hy), Vector(hz)
    v = [bm.verts.new(c + hx*sx + hy*sy + hz*sz) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([v[i] for i in f])

def xprism(bm, x0, x1, yz):
    a = [bm.verts.new((x0, y, z)) for y, z in yz]; b = [bm.verts.new((x1, y, z)) for y, z in yz]
    n = len(yz)
    for i in range(n):
        j = (i+1) % n; bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(a); bm.faces.new(b)

def zprism(bm, xy, z0, z1):
    a = [bm.verts.new((x, y, z0)) for x, y in xy]; b = [bm.verts.new((x, y, z1)) for x, y in xy]
    n = len(xy)
    for i in range(n):
        j = (i+1) % n; bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(a); bm.faces.new(b)

def lathe_z(bm, prof, cx, cy, n=12):
    rings = [[bm.verts.new((cx + r*math.cos(2*math.pi*k/n), cy + r*math.sin(2*math.pi*k/n), z)) for k in range(n)] for r, z in prof]
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            j = (k+1) % n; bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])

def sweep(bm, pts, radii, n=8, ref=(0, 1, 0), ph=0.0):
    pts = [Vector(p) for p in pts]; ref = Vector(ref); rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i+1, len(pts)-1)] - pts[max(i-1, 0)]).normalized()
        u = ref.cross(t)
        if u.length < 1e-6: u = Vector((1, 0, 0)).cross(t)
        u.normalize(); v = t.cross(u)
        r = radii[i] if isinstance(radii, (list, tuple)) else radii
        rings.append([bm.verts.new(p + (u*math.cos(ph + 2*math.pi*k/n) + v*math.sin(ph + 2*math.pi*k/n))*r) for k in range(n)])
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            j = (k+1) % n; bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])

def bar(bm, a, b, r, n=6):
    sweep(bm, [a, b], r, n, ph=math.pi/n)

# ---------------- K01 road piece ----------------
# Road width spec (m). v2 (2026-11-13, owner: "the main road is too narrow"): the outer kerb moved from 8.1 to 10.125 (+25%
# overall: 64.8 -> 81 studs). Median (+-0.6) and its kerbs, kerb width (0.3), line width (0.12) and dash length (2.5 per 4) are
# unchanged; the three lane lines spread so both lanes of a side are the same width (4.26 m each).
# v1 values (reverse by setting these back): ROAD_ASPHALT 7.8, ROAD_KERB_OUT 8.1, ROAD_EDGE_LINE 7.5, ROAD_DASH 4.3.
# v3 (2026-11-17, owner: wider again, +6 studs: 81 -> 87): v2 values 9.825, 10.125, 9.525. The sidewalk gave up 3 studs and the promenade 3.
ROAD_ASPHALT, ROAD_KERB_OUT, ROAD_EDGE_LINE, ROAD_INNER_LINE = 10.575, 10.875, 10.275, 1.0
ROAD_DASH = (ROAD_INNER_LINE + ROAD_EDGE_LINE) / 2  # 5.2625: the line between the two lanes of a side
def build_road():
    K = Kit('K01', 'RoadPiece')
    box(K('Asphalt', 'asphalt'), -ROAD_ASPHALT, ROAD_ASPHALT, -8, 8, -.2, 0)
    for i in range(16):
        y0 = -8 + i
        k = K('Kerb', 'kerbblack' if i % 2 == 0 else 'kerbyellow')
        for s in (1, -1):
            box(k, min(s*ROAD_ASPHALT, s*ROAD_KERB_OUT), max(s*ROAD_ASPHALT, s*ROAD_KERB_OUT), y0, y0+1, -.2, .15, .015, 1)
            box(k, min(s*.6, s*.8), max(s*.6, s*.8), y0, y0+1, 0, .15, .015, 1)
    box(K('Median', 'paving'), -.6, .6, -8, 8, 0, .14)
    l = K('Lines', 'line')
    for s in (1, -1):
        for x in (ROAD_INNER_LINE, ROAD_EDGE_LINE): box(l, s*x-.06, s*x+.06, -8, 8, 0, .015)
        for j in range(4):
            y0 = -8 + j*4 + .75
            box(l, s*ROAD_DASH-.06, s*ROAD_DASH+.06, y0, y0+2.5, 0, .015)
    return K.flush()

# ---------------- K02 promenade / K07 sidewalk ----------------
def paving(K, x0, x1, z=.15):
    box(K('Slab', 'paving'), x0, x1, -8, 8, -.2, z)
    t = K('Tiles', 'tile')
    box(t, x0, x0+.3, -8, 8, z, z+.015); box(t, x1-.3, x1, -8, 8, z, z+.015)
    w = (x1 - x0) - .6
    n = max(1, int(w + .5)); step = w / n
    for i in range(n):
        cx = x0 + .3 + step*(i + .5)
        for j in range(16):
            cy = -7.5 + j; h = .3
            zprism(t, [(cx-h, cy), (cx, cy-h), (cx+h, cy), (cx, cy+h)], z, z+.015)

# v2 (2026-11-13, road widened): the outer edges stay put, the road side edge moves out with the kerb.
# K07 was x -2..2 (16 studs), now 7.9 studs wide: placed with its pivot at 44.45 instead of 40.4 (BuildSeaFront).
# K02 was x -3..2.5, now -0.975..2.5 (13.9 studs); wall, cap and railing unchanged.
# v3 (2026-11-17): K07 4.9 studs wide (SIDE_HALF was 0.9875), pivot 45.95; K02 -0.225..2.5, 10.9 studs (PROM_ROAD_EDGE was -0.975).
SIDE_HALF = 0.6125
PROM_ROAD_EDGE = -0.225
def build_sidewalk():
    K = Kit('K07', 'Sidewalk')
    paving(K, -SIDE_HALF, SIDE_HALF)
    return K.flush()

def build_promenade():
    K = Kit('K02', 'Promenade')
    paving(K, PROM_ROAD_EDGE, 2.5)
    piers = (-6, -2, 2, 6)
    segs = [(-8, -6.3), (-5.7, -2.3), (-1.7, 1.7), (2.3, 5.7), (6.3, 8)]
    w, c, r = K('Wall', 'stone'), K('Cap', 'stonecap'), K('Railing', 'railteal')
    for y0, y1 in segs:
        box(w, 2.5, 3.0, y0, y1, -3.0, .73)
        box(c, 2.42, 3.08, y0, y1, .73, .85, .02)
        bar(r, (2.75, y0, 1.15), (2.75, y1, 1.15), .03, 8)
        bar(r, (2.75, y0, 1.0), (2.75, y1, 1.0), .018, 6)
        n = max(1, round((y1 - y0) / .2))
        for i in range(n):
            y = y0 + (y1 - y0)*(i + .5)/n
            bar(r, (2.75, y, .85), (2.75, y, 1.12), .012, 6)
    for y in piers:
        box(w, 2.5, 3.1, y-.3, y+.3, -3.0, .15)
        box(w, 2.44, 3.10, y-.3, y+.3, .165, 1.22, .02)
        box(c, 2.40, 3.14, y-.34, y+.34, 1.22, 1.32, .02)
    return K.flush()

# ---------------- K03 apartment block ----------------
YF, YB = -5.0, -4.75  # facade plane and the back of the window recesses

def opening(K, x0, x1, z0, z1, floor=False, mull=True):
    fr, g = K('Frames', 'trim'), K('Glass', 'glass'); t = .07; yf = YB - .17
    box(fr, x0, x0+t, yf, YB, z0, z1); box(fr, x1-t, x1, yf, YB, z0, z1); box(fr, x0+t, x1-t, yf, YB, z1-t, z1)
    zb = z0
    if not floor:
        box(fr, x0+t, x1-t, yf, YB, z0, z0+t); zb = z0 + t
    box(g, x0+t, x1-t, YB-.03, YB, zb, z1-t)
    if mull:
        xm = (x0 + x1)/2
        box(fr, xm-.025, xm+.025, YB-.09, YB-.03, zb, z1-t)

def shutter(K, x0, x1, z0, z1):
    f, d = K('Shutters', 'shutter'), K('ShutterBack', 'shutterdark'); t = .06; y0 = YF - .05
    box(f, x0, x0+t, y0, YF, z0, z1); box(f, x1-t, x1, y0, YF, z0, z1)
    box(f, x0+t, x1-t, y0, YF, z1-t, z1); box(f, x0+t, x1-t, y0, YF, z0, z0+t)
    box(d, x0+t, x1-t, YF-.012, YF, z0+t, z1-t)
    z = z0 + t + .03
    while z + .07 <= z1 - t - .02:
        box(f, x0+t, x1-t, YF-.042, YF-.012, z, z+.07); z += .12

def build_apartment():
    K = Kit('K03', 'Apartment')
    G, F, N = 3.6, 3.0, 4; ROOF = G + F*N  # a little under real size, so doors do not dwarf a Roblox avatar
    box(K('Walls', 'wall'), -8, 8, -5, 5, 0, ROOF + .8)
    cuts = bmesh.new()
    def cut(x0, x1, z0, z1): box(cuts, x0, x1, YF-.5, YB, z0, z1)
    box(cuts, -7.75, 7.75, -4.75, 4.75, ROOF, ROOF + 2)
    tr, ir = K('Trim', 'trim'), K('BalconyRail', 'iron')
    for k in range(N):
        zf = G + F*k
        for c in (-6, 6):   # window bays with open shutters
            x0, x1, z0, z1 = c-.6, c+.6, zf+.8, zf+2.3
            cut(x0, x1, z0, z1); opening(K, x0, x1, z0, z1)
            box(tr, x0-.1, x1+.1, YF-.12, YF, z0-.1, z0, .015)
            shutter(K, x0-.63, x0-.03, z0, z1); shutter(K, x1+.03, x1+.63, z0, z1)
        for c in (-2, 2):   # balcony bays
            x0, x1, z0, z1 = c-.55, c+.55, zf, zf+2.15
            cut(x0, x1, z0, z1); opening(K, x0, x1, z0, z1, floor=True)
            shutter(K, x0-.58, x0-.03, z0, z1); shutter(K, x1+.03, x1+.58, z0, z1)
            box(K('Balcony', 'trim'), c-1.5, c+1.5, YF-1.1, YF, zf-.15, zf, .02)
            xa, xb, yo, zt = c-1.45, c+1.45, YF-1.05, zf+1.0
            for zz, rr in ((zt, .028), (zf+.08, .018)):
                bar(ir, (xa, yo, zz), (xb, yo, zz), rr, 8)
                for x in (xa, xb): bar(ir, (x, yo, zz), (x, YF, zz), rr, 8)
            for x in (xa, xb): bar(ir, (x, yo, zf), (x, yo, zt), .028, 8)
            n = 16
            for i in range(1, n): bar(ir, (xa + (xb-xa)*i/n, yo, zf+.08), (xa + (xb-xa)*i/n, yo, zt), .012, 4)
            for x in (xa, xb):
                for i in range(1, 6): bar(ir, (x, yo + (YF-yo)*i/6, zf+.08), (x, yo + (YF-yo)*i/6, zt), .012, 4)
        if k > 0: box(tr, -8, 8, YF-.06, YF, zf-.35, zf-.15)
    # ground floor: two shop windows, shop door, flat entrance
    DH = 2.25  # door height: 9 studs
    for c in (-6, -2):
        cut(c-1.6, c+1.6, .45, 2.45); opening(K, c-1.6, c+1.6, .45, 2.45)
    cut(1.35, 2.65, -.1, DH); opening(K, 1.35, 2.65, 0, DH, floor=True)
    cut(5.4, 6.6, -.1, DH)
    fr = K('Frames', 'trim'); t = .07; yf = YB - .17
    box(fr, 5.4, 5.4+t, yf, YB, 0, DH); box(fr, 6.6-t, 6.6, yf, YB, 0, DH); box(fr, 5.4+t, 6.6-t, yf, YB, DH-t, DH)
    box(K('Door', 'wood'), 5.4+t, 6.6-t, YB-.05, YB, 0, DH-t)
    dp = K('DoorPanels', 'wooddark')
    for x0, x1 in ((5.57, 5.95), (6.05, 6.43)):
        box(dp, x0, x1, YB-.075, YB-.05, .2, .9, .01); box(dp, x0, x1, YB-.075, YB-.05, 1.05, 2.0, .01)
    box(tr, 5.2, 6.8, YF-.5, YF, 2.45, 2.57, .02)
    pl = K('Plinth', 'plinth')
    for x0, x1 in ((-8, 1.35), (2.65, 5.4), (6.6, 8)): box(pl, x0, x1, YF-.04, YF, 0, .45)
    # awning over the shop: 19 stripes
    prof = [(YF, 2.95), (YF-1.6, 2.42), (YF-1.6, 2.2), (YF-1.56, 2.2), (YF-1.56, 2.39), (YF, 2.91)]
    for i in range(19):
        xprism(K('Awning', 'awnyellow' if i % 2 == 0 else 'awnwhite'), -7.7 + i*.6, -7.1 + i*.6, prof)
    # sign board (the shop name goes on in Studio as text)
    box(K('Sign', 'signnavy'), -7.6, 3.6, YF-.06, YF, 3.03, 3.37)
    sb = K('SignBorder', 'kerbyellow')
    box(sb, -7.64, 3.64, YF-.08, YF, 3.37, 3.41); box(sb, -7.64, 3.64, YF-.08, YF, 2.99, 3.03)
    box(sb, -7.64, -7.6, YF-.08, YF, 3.03, 3.37); box(sb, 3.6, 3.64, YF-.08, YF, 3.03, 3.37)
    # roof
    box(tr, -8, 8, YF-.12, YF, ROOF-.5, ROOF-.35); box(tr, -8, 8, YF-.25, YF, ROOF-.35, ROOF, .03)
    zc = ROOF + .8
    box(tr, -8, 8, -5.04, -4.71, zc, zc+.08); box(tr, -8, 8, 4.71, 5.0, zc, zc+.08)
    box(tr, -8, -7.71, -4.71, 4.71, zc, zc+.08); box(tr, 7.71, 8, -4.71, 4.71, zc, zc+.08)
    box(K('RoofDeck', 'roofdeck'), -7.75, 7.75, -4.75, 4.75, ROOF, ROOF+.05)
    box(K('StairHead', 'wall'), 3, 6.5, 1, 4.5, ROOF+.05, ROOF+2.45)
    box(tr, 2.9, 6.6, .9, 4.6, ROOF+2.45, ROOF+2.57)
    box(K('Door', 'wood'), 4.2, 5.2, .97, 1.0, ROOF+.05, ROOF+2.05)
    objs = K.flush()
    # cut the recesses and the roof well out of the wall block
    walls = K.get('Walls')
    me = bpy.data.meshes.new('cut'); cuts.to_mesh(me); cuts.free()
    cut_ob = bpy.data.objects.new('K03_cutter', me); bpy.context.scene.collection.objects.link(cut_ob)
    md = walls.modifiers.new('cut', 'BOOLEAN'); md.operation = 'DIFFERENCE'; md.object = cut_ob; md.solver = 'EXACT'
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    new = bpy.data.meshes.new_from_object(walls.evaluated_get(dg))
    bm = bmesh.new(); bm.from_mesh(new); sharpen(bm, 35); bm.to_mesh(new); bm.free()
    old = walls.data; nm = old.name; walls.modifiers.clear(); walls.data = new; bpy.data.meshes.remove(old); new.name = nm
    bpy.data.objects.remove(cut_ob, do_unlink=True)
    return objs

# ---------------- K04 lamp ----------------
def build_lamp():
    K = Kit('K04', 'Lamp')
    ir, ln = K('Post', 'iron', 40), K('Lens', 'lens', 40)
    lathe_z(ir, [(.24, 0), (.24, .08), (.17, .14), (.15, .62), (.18, .68), (.13, .76), (.095, .92), (.075, 7.2), (.10, 7.26),
                 (.10, 7.34), (.06, 7.40), (.045, 7.78), (.07, 7.83), (.07, 7.87), (.02, 7.98)], 0, 0, 14)
    for s in (1, -1):
        pts = [(s*.095, 0, 7.30), (s*.30, 0, 7.52), (s*.60, 0, 7.72), (s*.95, 0, 7.84), (s*1.30, 0, 7.86), (s*1.52, 0, 7.80), (s*1.62, 0, 7.70)]
        sweep(ir, pts, [.036, .035, .034, .032, .03, .03, .03], 8)
        lathe_z(ir, [(.035, 7.70), (.10, 7.67), (.19, 7.60), (.22, 7.52), (.22, 7.48)], s*1.62, 0, 14)
        lathe_z(ln, [(.19, 7.48), (.17, 7.42), (.10, 7.375), (.015, 7.36)], s*1.62, 0, 14)
    return K.flush()

# ---------------- K05 palm ----------------
def frond(bm, org, az, elev, L, W, droop, segs=28):
    h = Vector((math.cos(az), math.sin(az), 0)); s = Vector((-math.sin(az), math.cos(az), 0)); up = Vector((0, 0, 1))
    rings = []
    for i in range(segs + 1):
        t = i / segs
        p = org + h*(L*t*math.cos(elev)) + up*(L*(math.sin(elev)*t - droop*t*t))
        w = W*max(.08, math.sin(math.pi*min(1.0, .08 + t*.95))**.7)*(1 - .35*t)
        if i % 2 == 1 and i < segs: w *= .62  # notched edge reads as leaflets
        th = .04*(1 - .6*t) + .01
        rings.append([bm.verts.new(p - s*w - up*(w*.45)), bm.verts.new(p + up*(th*.5)), bm.verts.new(p + s*w - up*(w*.45)), bm.verts.new(p - up*(th*.5))])
    for a, b in zip(rings, rings[1:]):
        for k in range(4):
            j = (k+1) % 4; bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])

def build_palm():
    K = Kit('K05', 'Palm')
    c = K('Planter', 'stonecap')
    box(c, -.8, .8, -.8, -.65, 0, .12, .015); box(c, -.8, .8, .65, .8, 0, .12, .015)
    box(c, -.8, -.65, -.65, .65, 0, .12, .015); box(c, .65, .8, -.65, .65, 0, .12, .015)
    box(K('Soil', 'soil'), -.65, .65, -.65, .65, 0, .06)
    H = 6.4; tr = K('Trunk', 'palmtrunk', 50)
    pts, rad = [], []
    n = 64
    for i in range(n + 1):
        z = .06 + (H - .06)*i/n; t = i/n
        base = .17 + .13*math.exp(-t*9)
        pts.append((.35*t*t, 0, z)); rad.append(base*(1.10 if i % 2 == 0 else .98))
    sweep(tr, pts, rad, 10)
    top = Vector((.35, 0, H))
    lathe_z(tr, [(.12, H), (.26, H+.1), (.28, H+.22), (.2, H+.36), (.06, H+.44)], .35, 0, 10)
    fr = K('Fronds', 'frond', 60)
    cen = top + Vector((0, 0, .22))
    for count, elev, L, droop, off in ((5, 62, 2.3, .45, .3), (7, 32, 2.9, .55, 0), (7, 4, 2.8, .62, .45)):
        for i in range(count):
            az = 2*math.pi*(i + off)/count; e = math.radians(elev)
            org = cen + Vector((math.cos(az)*math.cos(e), math.sin(az)*math.cos(e), math.sin(e)))*.30
            frond(fr, org, az, e, L, .46, droop)
    return K.flush()

# ---------------- K06 bench ----------------
def build_bench():
    K = Kit('K06', 'Bench')
    ir = K('Frame', 'iron')
    prof = [(-.30, 0), (-.24, 0), (-.24, .36), (.16, .36), (.18, 0), (.24, 0), (.24, .40), (.36, .86), (.31, .875), (.20, .44), (-.30, .44)]
    for x in (-.8, .8): xprism(ir, x-.025, x+.025, prof)
    w = K('Slats', 'benchwood')
    for y0 in (-.29, -.165, -.04, .085): box(w, -.9, .9, y0, y0+.1, .44, .475, .008)
    d = Vector((0, .11, .435)).normalized(); nrm = Vector((0, -d.z, d.y)); p0 = Vector((0, .20, .44))
    for s in (.13, .255, .38):
        obox(w, p0 + d*s + nrm*.016, Vector((.9, 0, 0)), nrm*.016, d*.05)
    return K.flush()

# ---------------- QA ----------------
def qa(K):
    objs = K.objs
    trees = {o.name: BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons]) for o in objs}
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
            worst = 0.0
            for v in a.data.vertices:
                loc, nrm, idx, dist = trees[b.name].find_nearest(v.co, 0.5)
                if loc is None or dist <= 0.004 or dist <= worst: continue
                if inside(trees[b.name], v.co): worst = dist
            if worst: pen.append('%s>%s %.3f' % (a.name[4:], b.name[4:], worst))
    vs = [v.co for o in objs for v in o.data.vertices]
    lo = [round(min(getattr(v, a) for v in vs), 3) for a in 'xyz']; hi = [round(max(getattr(v, a) for v in vs), 3) for a in 'xyz']
    return dict(name=K.name, parts=len(objs), tris=sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons),
                max_part_tris=max(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs),
                pen=pen, lo=lo, hi=hi, size_studs=[round((h - l)*SCALE, 1) for l, h in zip(lo, hi)],
                bad_names=[o.name for o in objs if not o.name.startswith(K.id + '_') or '.0' in o.name])

# ---------------- build ----------------
def clear():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    for c in list(bpy.data.collections):
        if c.name[:1] == 'K' or c.name == 'REF': bpy.data.collections.remove(c)
    KITS.clear()

def build_all():
    clear()
    for f in (build_road, build_promenade, build_apartment, build_lamp, build_palm, build_bench, build_sidewalk): f()
    return {k: qa(K) for k, K in KITS.items()}

# ---------------- review renders (REF_ objects are never exported) ----------------
def ref_obj(name, bm, look):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); coll('REF').objects.link(ob); me.materials.append(mat(look))
    return ob

def dummy(loc, rz=0.0):
    """A blocky Roblox-sized figure: 5.5 studs = 1.375 m tall."""
    bm = bmesh.new()
    box(bm, -.25, -.01, -.125, .125, 0, .5); box(bm, .01, .25, -.125, .125, 0, .5)
    box(bm, -.25, .25, -.125, .125, .5, 1.0); box(bm, -.5, -.26, -.125, .125, .5, 1.0); box(bm, .26, .5, -.125, .125, .5, 1.0)
    box(bm, -.15, .15, -.15, .15, 1.0, 1.3, .04)
    ob = ref_obj('REF_dummy', bm, 'ref'); ob.location = loc; ob.rotation_euler = (0, 0, rz)
    return ob

def place(kid, loc, rz=0.0):
    for o in KITS[kid].objs:
        o.location = loc; o.rotation_euler = (0, 0, rz)

def copy(kid, loc, rz=0.0):
    out = []
    for o in KITS[kid].objs:
        c = o.copy(); c.name = 'REF_copy_' + o.name; coll('REF').objects.link(c); c.location = loc; c.rotation_euler = (0, 0, rz)
        c.display.show_shadows = o.display.show_shadows
        out.append(c)
    return out

def taxi(loc, rz=0.0):
    out = []
    try:
        with bpy.data.libraries.load(OUT + 'taxi_v2.blend') as (src, dst): dst.objects = list(src.objects)
        for o in dst.objects:
            if o is None or o.type != 'MESH' or o.name.startswith('REF') or 'round' in o.name.lower():
                continue
            coll('REF').objects.link(o); o.name = 'REF_taxi_' + o.name
            o.location = Vector(loc) + o.location; o.rotation_euler = (0, 0, rz); out.append(o)
    except Exception as e:
        print('taxi not loaded', e)
    return out

def setup_render():
    sc = bpy.context.scene
    cam = bpy.data.objects.get('QACam')
    if not cam:
        cam = bpy.data.objects.new('QACam', bpy.data.cameras.new('QACam')); sc.collection.objects.link(cam)
    sc.camera = cam; cam.data.clip_end = 2000
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading; sh.light = 'STUDIO'; sh.color_type = 'MATERIAL'; sh.show_shadows = True; sh.shadow_intensity = .35
    sh.show_cavity = True; sh.show_specular_highlight = True
    sc.render.image_settings.file_format = 'JPEG'; sc.render.image_settings.quality = 86
    if not sc.world: sc.world = bpy.data.worlds.new('World')
    sc.world.color = (.62, .78, .92)
    return cam

def shot(name, pos, tgt, lens=35, res=(1400, 900), ortho=None):
    sc = bpy.context.scene; cam = setup_render()
    cam.data.type = 'ORTHO' if ortho else 'PERSP'
    if ortho: cam.data.ortho_scale = ortho
    cam.data.lens = lens; sc.render.resolution_x, sc.render.resolution_y = res
    cam.location = Vector(pos)
    cam.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = OUT + name; bpy.ops.render.render(write_still=True)

def clear_refs():
    c = bpy.data.collections.get('REF')
    if c:
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)

def only(*kids):
    """Show only these kits (plus REF objects) in the render, each back at the origin."""
    for k, K in KITS.items():
        for o in K.objs:
            o.hide_render = k not in kids; o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0)

def ground(x0, x1, y0, y1, z=0.0, look='refground', name='REF_ground'):
    bm = bmesh.new(); box(bm, x0, x1, y0, y1, z-.05, z)
    return ref_obj(name, bm, look)

def street():
    """The pieces put together as a street: sea (+x), promenade, road, sidewalk, apartment blocks (-x)."""
    clear_refs(); only('K01', 'K02', 'K03', 'K04', 'K05', 'K06', 'K07')
    H = math.pi/2
    place('K02', (11.1, 0, 0)); place('K07', (-10.1, 0, 0)); place('K03', (-17.1, 0, 0), H)
    place('K04', (0, 0, .14)); place('K05', (9.3, 5, .15)); place('K06', (11.6, 0, .165), H)
    for y in (-32, -16, 16, 32):
        copy('K01', (0, y, 0)); copy('K02', (11.1, y, 0)); copy('K07', (-10.1, y, 0)); copy('K03', (-17.1, y, 0), H)
    for y in (-32, 32): copy('K04', (0, y, .14))
    for y in (-27, -11, -5, 21, 27): copy('K05', (9.3, y, .15))
    for y in (-16, 16): copy('K06', (11.6, y, .158), H)
    ground(14.1, 400, -300, 300, -1.2, 'refsea', 'REF_sea')
    dummy((11.0, 2.2, .158), H); dummy((-10.0, 3, .158), -H)
    taxi((2.55, -4, 0))

