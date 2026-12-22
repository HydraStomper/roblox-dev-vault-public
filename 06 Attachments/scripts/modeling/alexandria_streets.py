"""Alexandria street kit: 2-lane city streets and their junctions, in the look of K01 / K07 (asphalt, white lines,
black-and-yellow kerbs, tiled pavement).
Run headless:  blender -b --factory-startup --python alexandria_streets.py -- build export render
Units: metres, +z up, export 4.0 studs per metre. Naming as the kit: <ID>_<Part>__<look>, plus <ID>_Origin__ref.
The road surface is z = 0 everywhere, kerbs and pavements are 0.15 high, slabs go down to z = -0.2.
A 2-lane street is: road 7.0 m (x -3.5..3.5), kerb 0.3 m each side (to 3.8), pavement 3.0 m each side (to 6.8).

ORIGINS (K01 convention: the piece's centre at road level, the street runs along y):
  K08 Street2   16 m straight. x -6.8..6.8, y -8..8. Origin: centre.
  K09 Cross2    4-way junction, x and y -6.8..6.8. Origin: centre. A K08 butts on every side: its centre 14.8 m
                from the origin (0, +-14.8) or, turned 90 degrees, (+-14.8, 0).
  K10 Tee2      T-junction, same square. The through street runs along y, the side street leaves toward -x,
                the +x side is closed (kerb and pavement). K08 centres: (0, +-14.8) and, turned, (-14.8, 0).
  K11 SeaTee    a K01 piece (x -8.1..8.1, y -8..8, same lanes, median, kerbs) that also carries the city-side sidewalk
                (x -12.1..-8.1, the place of a K07) with the mouth of a side street in it. City side = -x, as in the kit.
                Do not put a K07 beside it. The side street is a K08 turned 90 degrees with its centre at (-20.1, 0).
  K12 Corner2   90-degree bend, inner kerb radius 6 m (road centre line radius 9.5 m). Origin: the point where the
                two streets' centre lines would cross (NOT the middle of the piece). The piece covers x -9.5..6.8,
                y -9.5..6.8. K08 centres: (0, -17.5) and, turned 90 degrees, (-17.5, 0).
"""
import bpy, bmesh, math, sys, os
from mathutils import Vector

LC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "alexandria_landmarks_city.py")
_streets_main = __name__; __name__ = 'landmarks_as_library'      # keeps that file's (and the building file's) run block asleep
exec(open(LC, encoding='utf-8').read(), globals())       # kit + building + landmark helpers: box, zprism, paving, aim_part, normals_report, ...
__name__ = _streets_main  # own variable: the landmark file reuses _name for its own swap

# v2 (2026-11-17, owner: side streets +25 percent): road 7 -> 8.75 m, pavement 3.0 -> 2.125 m, so the piece (6.8 m half) and every arm stay put.
# v1: RW 3.5, PW 3.0, CR 3.0, zebra 7 stripes, lamp x 4.3, edge line 3.2.
RW, KW, PW = 4.375, .3, 2.125         # half road, kerb, pavement
E1, E2 = RW + KW, RW + KW + PW      # 3.8 kerb back, 6.8 pavement back
KH = .15

def kerb_seg(K, i, p0, p1, n0, n1=None):
    """One kerb stripe: the upright face on the road edge p0-p1 and the 0.3 m top behind it (n points to the pavement)."""
    n1 = n1 or n0; k = K('Kerb', 'kerbblack' if i % 2 == 0 else 'kerbyellow')
    k.faces.new([k.verts.new(p) for p in ((p0[0], p0[1], 0), (p1[0], p1[1], 0), (p1[0], p1[1], KH), (p0[0], p0[1], KH))])
    k.faces.new([k.verts.new(p) for p in ((p0[0], p0[1], KH), (p1[0], p1[1], KH), (p1[0] + n1[0]*KW, p1[1] + n1[1]*KW, KH), (p0[0] + n0[0]*KW, p0[1] + n0[1]*KW, KH))])

def arc_pts(c, r, a0, a1, n):
    return [(c[0] + r*math.cos(math.radians(a0 + (a1 - a0)*i/n)), c[1] + r*math.sin(math.radians(a0 + (a1 - a0)*i/n))) for i in range(n + 1)]

def kerb_arc(K, i0, c, r, a0, a1, n, inward=True):
    """Kerb stripes round an arc; the pavement is on the centre's side (inward) or outside."""
    pts = arc_pts(c, r, a0, a1, n); s = -1 if inward else 1
    for j in range(n):
        na = [(s*(p[0] - c[0])/r, s*(p[1] - c[1])/r) for p in (pts[j], pts[j+1])]
        kerb_seg(K, i0 + j, pts[j], pts[j+1], na[0], na[1])

def diamond(K, cx, cy, h=.3):
    zprism(K('Tiles', 'tile'), [(cx-h, cy), (cx, cy-h), (cx+h, cy), (cx, cy+h)], KH, KH + .015)

def zebra(K, cx, cy, along_y=True, n=9, depth=2.4):
    """Zebra crossing centred on (cx, cy) across a street that runs along y (or along x)."""
    z = K('Zebra', 'line')
    for k in range(n):
        u = -(n - 1)/2 + k
        if along_y: box(z, cx + u - .25, cx + u + .25, cy - depth/2, cy + depth/2, 0, .015)
        else: box(z, cx - depth/2, cx + depth/2, cy + u - .25, cy + u + .25, 0, .015)

def street_finish(K, road):
    """Flush; closed shapes outward; kerb tops look up and kerb faces look at the road (road(x, y) says where that is)."""
    K.flush(); outward_closed(K)
    aim_part(K, 'Kerb', lambda c, n: n.z > 0 if abs(n.z) > .5 else road(c.x + n.x*.15, c.y + n.y*.15))
    return K.objs

# ---------------- K08 Street2 ----------------
def build_street2():
    K = Kit('K08', 'Street2')
    box(K('Asphalt', 'asphalt'), -E1, E1, -8, 8, -.2, 0)
    for i in range(16):
        for s in (-1, 1): kerb_seg(K, i, (s*RW, -8 + i), (s*RW, -7 + i), (s, 0))
    l = K('Lines', 'line')
    for s in (-1, 1): box(l, s*(RW - .3) - .06, s*(RW - .3) + .06, -8, 8, 0, .015)
    for j in range(4): box(l, -.06, .06, -8 + j*4 + .75, -8 + j*4 + 3.25, 0, .015)
    paving(K, E1, E2); paving(K, -E2, -E1)
    # one lamp post on the +x pavement (optional part)
    lp = K('Lamp', 'iron', 40)
    LX = E1 + .5                           # the post, 0.5 m behind the kerb (v1 4.3)
    bar(lp, (LX, 0, KH), (LX, 0, 6.0), .07, 6)
    box(lp, LX - 1.8, LX, -.05, .05, 6.0, 6.1)
    box(K('Lamp', 'lens'), LX - 2.0, LX - 1.2, -.18, .18, 5.86, 6.0)
    return street_finish(K, lambda x, y: abs(x) < RW)

# ---------------- K09 Cross2 / K10 Tee2 ----------------
CR = 2.0; CC = RW + CR   # corner arc: centre (CC, CC) in its quadrant, kerb radius 2.0 (v1 3.0)
def corner(K, sx, sy, i0=0):
    """A pavement corner of a junction with its rounded kerb, in the quadrant (sx, sy)."""
    def m(p): return (sx*p[0], sy*p[1])
    pav = [(E2, E2), (E1, E2)] + arc_pts((CC, CC), CR - KW, 180, 270, 5) + [(E2, E1)]
    zprism(K('Slab', 'paving'), [m(p) for p in pav], 0, KH)
    kerb_seg(K, i0, m((RW, E2)), m((RW, CC)), m((1, 0)))
    pts = arc_pts((CC, CC), CR, 180, 270, 5)
    for j in range(5):
        na = [(-(p[0] - CC)/CR, -(p[1] - CC)/CR) for p in (pts[j], pts[j+1])]
        kerb_seg(K, i0 + 1 + j, m(pts[j]), m(pts[j+1]), m(na[0]), m(na[1]))
    kerb_seg(K, i0 + 6, m((CC, RW)), m((E2, RW)), m((0, 1)))
    for p in ((5.75, 5.75), (5.75, 5.0), (5.0, 5.75)): diamond(K, *m(p))

def road_cross(x, y, closed_px=False):
    ax, ay = abs(x), abs(y)
    if closed_px and x > RW: return False
    if ax <= RW or ay <= RW: return ax < E2 and ay < E2
    return math.hypot(ax - CC, ay - CC) > CR and ax < CC and ay < CC

def build_cross2():
    K = Kit('K09', 'Cross2')
    box(K('Asphalt', 'asphalt'), -E2, E2, -E2, E2, -.2, 0)
    for sx in (-1, 1):
        for sy in (-1, 1): corner(K, sx, sy)
    for s in (-1, 1): zebra(K, 0, s*5.2, True); zebra(K, s*5.2, 0, False)
    return street_finish(K, road_cross)

def build_tee2():
    K = Kit('K10', 'Tee2')
    box(K('Asphalt', 'asphalt'), -E2, E1, -E2, E2, -.2, 0)
    for sy in (-1, 1): corner(K, -1, sy)
    # the closed +x side: straight kerb, pavement with the kit's tile pattern
    n = 14; L = 2*E2/n
    for i in range(n): kerb_seg(K, i, (RW, -E2 + i*L), (RW, -E2 + (i+1)*L), (1, 0))
    box(K('Slab', 'paving'), E1, E2, -E2, E2, -.2, KH)
    t = K('Tiles', 'tile'); box(t, E1, E1 + .3, -E2, E2, KH, KH + .015); box(t, E2 - .3, E2, -E2, E2, KH, KH + .015)
    for cx in (5.1, 6.1):
        for j in range(13): diamond(K, cx, -6.0 + j)
    for s in (-1, 1): zebra(K, 0, s*5.2, True)
    zebra(K, -5.2, 0, False)
    return street_finish(K, lambda x, y: road_cross(x, y, True))

# ---------------- K11 SeaTee ----------------
# v2 (2026-11-13, sea road widened, see alexandria_city_kit.py ROAD_*): the city-side kerb line moves out to -ROAD_ASPHALT,
# so the apron (x -12.1 to the kerb) is only 7.9 studs of pavement; the side street's mouth corners shrink from 3.0 to 2.0 m
# radius to fit it. v1: SX -7.8, SC (-10.8, 6.5), CR 3.0, sea kerb 7.8, edge line +-7.5, dash 4.3, zebra at -10.5.
SX = -ROAD_ASPHALT
CRS = 1.5                                  # the mouth's corner radius (v3: 1.5 so the arc stays inside the 12.1 m apron; v2 2.0)
SC = (SX - CRS, RW + CRS)                  # the mouth's corner arc centre (for +y)
def road_seatee(x, y):
    if x >= SX: return .8 < abs(x) < ROAD_ASPHALT
    ay = abs(y)
    if ay < RW: return True
    if x < SC[0] or ay > SC[1]: return False
    return math.hypot(x - SC[0], ay - SC[1]) > CRS

def build_seatee():
    K = Kit('K11', 'SeaTee')
    box(K('Asphalt', 'asphalt'), -12.1, ROAD_KERB_OUT, -8, 8, -.2, 0)
    box(K('Median', 'paving'), -.6, .6, -8, 8, 0, .14)
    for i in range(16):
        y0 = -8 + i
        kerb_seg(K, i, (ROAD_ASPHALT, y0), (ROAD_ASPHALT, y0 + 1), (1, 0))     # sea side
        for s in (-1, 1): kerb_seg(K, i, (s*.8, y0), (s*.8, y0 + 1), (-s, 0))   # median (stays closed)
    l = K('Lines', 'line')
    for s in (1, -1):
        box(l, s*ROAD_INNER_LINE - .06, s*ROAD_INNER_LINE + .06, -8, 8, 0, .015)
        for j in range(4): box(l, s*ROAD_DASH - .06, s*ROAD_DASH + .06, -8 + j*4 + .75, -8 + j*4 + 3.25, 0, .015)
    box(l, ROAD_EDGE_LINE - .06, ROAD_EDGE_LINE + .06, -8, 8, 0, .015)
    for y0, y1 in ((-8, -SC[1]), (SC[1], 8)): box(l, -ROAD_EDGE_LINE - .06, -ROAD_EDGE_LINE + .06, y0, y1, 0, .015)   # the city edge line stops at the mouth
    for sy in (-1, 1):
        def m(p): return (p[0], sy*p[1])
        kerb_seg(K, 15, m((SX, 8)), m((SX, 7)), (-1, 0)); kerb_seg(K, 14, m((SX, 7)), m((SX, 6)), (-1, 0)); kerb_seg(K, 13, m((SX, 6)), m((SX, SC[1])), (-1, 0))
        pts = arc_pts(SC, CRS, 0, -90, 5)
        for j in range(5):
            na = [(-(p[0] - SC[0])/CRS, -(p[1] - SC[1])/CRS) for p in (pts[j], pts[j+1])]
            kerb_seg(K, 12 - j, m(pts[j]), m(pts[j+1]), m(na[0]), m(na[1]))
        kerb_seg(K, 7, m((SC[0], RW)), m((-12.1, RW)), m((0, 1)))
        pav = [(-12.1, 8), (-12.1, E1)] + arc_pts(SC, CRS - KW, 270, 360, 5) + [(SX - KW, 8)]
        zprism(K('Slab', 'paving'), [m(p) for p in pav], 0, KH)
        for p in ((-11.1, 7.4), (-11.7, 6.8), (-11.1, 6.2), (-11.7, 5.8)): diamond(K, *m(p))
    zebra(K, -11.35, 0, False, depth=1.5)
    return street_finish(K, road_seatee)

# ---------------- K12 Corner2 ----------------
BC = (-9.5, -9.5)      # centre of the bend
def build_corner2():
    K = Kit('K12', 'Corner2')
    RI, RO = 9.5 - RW, 9.5 + RW     # bend: centre line radius 9.5 (v1 6.0, 13.0)
    zprism(K('Asphalt', 'asphalt'), arc_pts(BC, RO + KW, 0, 90, 20) + arc_pts(BC, RI - KW, 90, 0, 9), -.2, 0)
    zprism(K('Slab', 'paving'), arc_pts(BC, RI - KW, 0, 90, 9) + [(-9.5, -E2), (-E2, -E2), (-E2, -9.5)], -.2, KH)
    zprism(K('Slab', 'paving'), [(E2, -9.5), (E2, E2), (-9.5, E2)] + arc_pts(BC, RO + KW, 90, 0, 20), -.2, KH)
    kerb_arc(K, 0, BC, RI, 0, 90, 9, True); kerb_arc(K, 0, BC, RO, 0, 90, 20, False)
    l = K('Lines', 'line')
    def band(r, a0, a1, n):
        o, i = arc_pts(BC, r + .06, a0, a1, n), arc_pts(BC, r - .06, a0, a1, n)
        for j in range(n): zprism(l, [i[j], o[j], o[j+1], i[j+1]], 0, .015)
    band(RI + .3, 0, 90, 12); band(RO - .3, 0, 90, 12)
    for k in range(4): band(9.5, 4.5 + 22.6*k, 4.5 + 22.6*k + 15.1, 2)
    for p in ((5.6, 5.6), (5.6, 3.4), (3.4, 5.6), (5.8, 1.0), (1.0, 5.8), (5.9, -1.6), (-1.6, 5.9), (5.9, -4.4), (-4.4, 5.9)): diamond(K, *p)
    return street_finish(K, lambda x, y: RI < math.hypot(x - BC[0], y - BC[1]) < RO)

STREETS = (('K08', build_street2), ('K09', build_cross2), ('K10', build_tee2), ('K11', build_seatee), ('K12', build_corner2))
SOFF = {'K08': (0, 0, 0), 'K09': (30, 0, 0), 'K10': (60, 0, 0), 'K11': (95, 0, 0), 'K12': (135, 0, 0)}

def build_streets():
    clear(); out = {}
    for kid, fn in STREETS:
        fn(); marker(kid); q = qa(KITS[kid])
        q['parts_tris'] = {o.name.split('_', 1)[1]: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in KITS[kid].objs}
        q['normals'] = normals_report(KITS[kid]); out[kid] = q
    return out

def export_streets(path):
    """Studio import: Scale Factor 4, Insert Using Scene Position on, Anchored on. Blender (x, y, z) arrives as Roblox (-x, z, y)."""
    bpy.ops.object.select_all(action='DESELECT')
    for k, K in KITS.items():
        for o in K.objs:
            o.hide_set(False); o.rotation_euler = (0, 0, 0); o.location = SOFF[k]; o.select_set(True)
        m = bpy.data.objects.get(k + '_Origin__ref'); m.location = SOFF[k]; m.select_set(True)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options='FBX_SCALE_ALL', global_scale=SCALE,
                             mesh_smooth_type='FACE', use_mesh_modifiers=True, axis_forward='-Z', axis_up='Y')
    return path

# ---------------- review renders ----------------
def stage():
    clear_refs(); hide_originals(); ground(-300, 300, -300, 300, -.02, 'refground', 'REF_ground')

def street_side(side, y, seq, x=E2):
    """Buildings shoulder to shoulder along a street that runs along y; their fronts on the pavement's back edge."""
    for kid, pp, tx in seq:
        w = WIDTH[kid[:3]]; inst(kid, (side*x, y + w/2, KH), -side*H, pp, tx); y += w
    return y

def render_overview():
    """All five pieces on their own, seen from straight above, in a row with labels underneath (for a yes or no)."""
    stage()
    row = [('K08', 0.0), ('K09', 22.0), ('K10', 44.0), ('K11', 70.0), ('K12', 98.0)]
    names = {'K08': 'STREET', 'K09': 'CROSSROADS', 'K10': 'T-JUNCTION', 'K11': 'SEA ROAD T', 'K12': 'BEND'}
    for kid, x in row:
        copy(kid, (x, 0, 0))
        cu = bpy.data.curves.new('REF_txt', 'FONT'); cu.body = names[kid]; cu.size = 2.2; cu.align_x = 'CENTER'
        cu.materials.append(mat('kerbblack'))
        ob = bpy.data.objects.new('REF_txt', cu); coll('REF').objects.link(ob); ob.location = (x, -14, .05)
    show_refs()
    shot('streets_v1_overview.jpg', (49, 0, 160), (49, 0.01, 0), res=(1600, 700), ortho=120)
    return 'rendered overview'

def render_streets():
    bpy.context.scene.render.image_settings.quality = 88
    need_batch1(); cull()
    for b in (build_road, build_sidewalk, build_promenade, build_lamp):
        b()
    S = SIGNS
    A_ = ('B01a', P('paintsalmon', 'shuttergreen', sign='signgreen'), S[3]); B_ = ('B02b', P('paintblue', 'shutterbrown', 'awnblue', 'signnavy2', 'awnblue'), S[0])
    C_ = ('B01b', P('paintochre', 'shuttergreen', sign='signgreen'), S[1]); D_ = ('B02c', P('paintmint', 'shutterbrown', 'awnorange', 'signblack', 'awnorange'), S[11])
    E_ = ('B03a', P('paintbeige'), TOWER_SIGNS[1]); F_ = ('B02a', P('paintsand', 'shuttergreen', 'awnyellow', 'signred', 'awnyellow'), S[7])
    G_ = ('B01c', P('paintcream', 'shutterteal', sign='signnavy2'), S[4])
    # A: a chain of K08 with a taxi, buildings both sides
    stage()
    for y in range(-48, 96, 16): copy('K08', (0, y, 0))
    street_side(-1, -52, [C_, B_, A_, D_, E_, F_, G_, B_, C_]); street_side(1, -50, [D_, A_, E_, B_, G_, F_, A_, C_])
    show_refs(); taxi((1.75, -34, 0)); dummy((-5.2, -26, KH), -H); dummy((5.4, -20, KH), H)
    shot('streets_v1_A_street.jpg', (1.9, -46, 3.0), (0.3, 10, 5.5), lens=22)
    shot('streets_v1_A2_street_air.jpg', (22, -40, 20), (0, -8, 0), lens=24)
    # B: K09 with four K08 arms and buildings on the corners
    stage(); copy('K09', (0, 0, 0))
    for s in (-1, 1): copy('K08', (0, s*14.8, 0)); copy('K08', (s*14.8, 0, 0), H); copy('K08', (0, s*30.8, 0))
    street_side(-1, 6.8, [A_, B_, C_]); street_side(1, 6.8, [E_, F_]); street_side(-1, -6.8 - 12 - 8, [B_, C_]); street_side(1, -6.8 - 14 - 8, [D_, E_])
    show_refs(); taxi((1.75, -16, 0)); taxi((-13, 1.75, 0), H); dummy((-5.2, 5.4, KH), 0); dummy((5.3, -5.6, KH), H)
    shot('streets_v1_B_cross.jpg', (30, -36, 34), (0, 1, 0), lens=24)
    shot('streets_v1_B2_cross_low.jpg', (1.9, -30, 3.0), (0, 4, 4.0), lens=22)
    # C: K11 in the sea road, promenade on the sea side (+x), the side street going into the city (-x)
    stage()
    for y in range(-64, 80, 16):
        copy('K02', (11.1, y, 0))
        if y == 0: copy('K11', (0, 0, 0))
        else: copy('K01', (0, y, 0)); copy('K07', (-10.1, y, 0))
        if y % 32 == 16: copy('K04', (0, y, .14))
    for x in (-20.1, -36.1, -52.1): copy('K08', (x, 0, 0), H)
    ground(14.1, 500, -400, 400, -1.2, 'refsea', 'REF_sea')
    yy = 8.0
    for kid, pp, tx in (C_, B_, G_, F_):
        w = WIDTH[kid[:3]]; inst(kid, (-12.1, yy + w/2, KH), H, pp, tx); yy += w
    yy = -8.0
    for kid, pp, tx in (E_, D_, A_, B_):
        w = WIDTH[kid[:3]]; inst(kid, (-12.1, yy - w/2, KH), H, pp, tx); yy -= w
    show_refs(); taxi((4.3, -22, 0)); taxi((-16, -1.75, 0), -H); dummy((-10.6, 7.2, KH), -H)
    shot('streets_v1_C_seatee.jpg', (34, -34, 28), (-7, 0, 0), lens=24)
    shot('streets_v1_C2_seatee_drive.jpg', (-4.3, -26, 3.0), (-9, 2, 2.5), lens=20)
    # D: a K12 bend, then a K10 tee
    stage(); copy('K12', (0, 0, 0)); copy('K08', (0, -17.5, 0)); copy('K08', (0, -33.5, 0)); copy('K08', (-17.5, 0, 0), H)
    copy('K10', (-32.3, 0, 0), math.pi)
    for s in (-1, 1): copy('K08', (-32.3, s*14.8, 0)); copy('K08', (-32.3, s*30.8, 0))
    street_side(1, -41.5, [C_, B_, A_, D_, B_]); street_side(-1, -41.5, [E_, F_, A_])
    for kid, pp, tx, x in ((G_[0], G_[1], G_[2], -19.5), (B_[0], B_[1], B_[2], -11.5)): inst(kid, (x + WIDTH[kid[:3]]/2 - 6, 6.8, KH), math.pi, pp, tx)
    show_refs(); taxi((1.75, -20, 0)); dummy((5.2, 4, KH), H)
    shot('streets_v1_D_corner_tee.jpg', (26, -40, 36), (-14, -4, 0), lens=24)
    shot('streets_v1_D2_corner_drive.jpg', (1.9, -30, 3.0), (-2, 0, 3.0), lens=20)
    return 'rendered'

if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['build']
    import json
    res = build_streets()
    for k, q in res.items():
        print('QA %s tris=%d parts=%d size_m=%s lo=%s hi=%s pen=%s bad=%s normals=%s' % (
            k, q['tris'], q['parts'], [round(h - l, 2) for l, h in zip(q['lo'], q['hi'])], q['lo'], q['hi'], q['pen'], q['bad_names'], q['normals']))
        if 'parts' in args: print('   ', json.dumps(q['parts_tris']))
    if 'export' in args:   # before the render, which adds context pieces
        stem = OUT + 'streets_v1'
        print(export_streets(stem + '.fbx'))
        bpy.ops.wm.save_as_mainfile(filepath=stem + '.blend')
        if os.path.exists(stem + '.blend1'): os.remove(stem + '.blend1')
    if 'render' in args: print(render_streets())
    if 'overview' in args: print(render_overview())
