"""Alexandria city landmarks, first two, in the approved car look (kit helpers and colours, plus the building file's helpers).
Run headless:  blender -b --factory-startup --python alexandria_landmarks_city.py -- build export render
               (add batch2 for L13-L15, batch3 for L16-L19, batch4 for L20-L22: they write landmarks_city_v2.* / _v3.* / _v4.*;
                without a batch word batch 1, L11-L12, is built)
Units: metres, +z up, export 4.0 studs per metre. Naming as the kit: <ID>_<Part>__<look>, one shared origin per piece,
plus a marker cube <ID>_Origin__ref at the origin. No text, no logos.

L11 STANLEY BRIDGE, modular. The road runs along y, like the kit's K01 (same lanes, kerbs, median: x -8.1..8.1),
with a 4 m walkway each side (deck x -12.1..12.1) and a parapet + rail 1.1 m high on both edges.
Every piece is 16 m long. ORIGIN: road centre at the piece's START end (y = 0), deck top level there; the piece runs to +y.
  L11a End    flat, deck top z = 0. Solid abutment under it, the two towers stand outside the parapets (x 12.1..16.6).
  L11b Ramp   rises 1 m over its 16 m (deck top z = 0 at y = 0, z = 1 at y = 16). Two round arches under it.
  L11c Span   flat. Two round arches under it (opening 6.4 m wide, crown 1.3 m under the deck top).
Chain for the 192 m bridge (origins, all at x = 0):
  L11a at y 0, z 0 | L11b at y 16, 32, 48, 64 with z 0, 1, 2, 3 | L11c at y 80, 96 with z 4 |
  L11b turned 180 degrees at y 176, 160, 144, 128 with z 0, 1, 2, 3 | L11a turned 180 degrees at y 192, z 0.
More L11c pieces in the middle make it longer by 16 m each. Piers go down to z = -8 below the piece's origin.

L12 LIBRARY ON THE SEA, one piece. ORIGIN: middle of the plaza's front edge at pavement level; the front faces -y
(toward the road and the sea). 72 m wide, 84.6 m deep: a 14 m plaza with steps, pool and the sphere, then the round
hall (70 m) whose roof is a flat tilted disc, low (1.2 m) at the front, so the panel grid shows from the road, and high (22 m) at the back.
The entrance is on the front-right of the drum (it faces about 34 degrees right of -y), where the wall is tall enough.
"""
import bpy, bmesh, math, sys, os, random
from mathutils import Vector

BLD = "C:<vault>/06 Attachments/scripts/modeling/alexandria_buildings.py"
_name = __name__; __name__ = 'buildings_as_library'      # so the building file's own run block stays asleep
exec(open(BLD, encoding='utf-8').read(), globals())      # kit + building helpers: box, xprism, lathe_z, arch_win, placed, face_M, ...
__name__ = _name

COL.update({
    'granite': ((0.36, 0.37, 0.39), 0.0, 0.6), 'granitedark': ((0.20, 0.21, 0.23), 0.0, 0.6),
    'roofpanel': ((0.72, 0.74, 0.76), 0.0, 0.35), 'roofglass': ((0.10, 0.36, 0.62), 0.0, 0.1),
    'poolwater': ((0.10, 0.42, 0.55), 0.0, 0.1),
    'tile': ((0.70, 0.33, 0.19), 0.0, 0.7),   # terracotta roof tiles (Stanley Bridge towers); Studio importer needs this look added
})

def aim_faces(ob, ok):
    """Loose faces have no inside to tell their direction by: flip every face for which ok(centre, normal) is false."""
    bm = bmesh.new(); bm.from_mesh(ob.data)
    for f in bm.faces:
        f.normal_update()
        if not ok(f.calc_center_median(), f.normal): f.normal_flip()
    bm.to_mesh(ob.data); bm.free()

def aim_part(K, part, ok):
    """aim_faces for every mesh of a part, and remember that the part's loose faces have been aimed."""
    for o in K.objs:
        if o.name.split('_')[1] == part: aim_faces(o, ok)
    K.aimed = getattr(K, 'aimed', set()) | {part}

def _islands(bm):
    seen = set()
    for f in bm.faces:
        if f.index in seen: continue
        st, comp = [f], []
        while st:
            g = st.pop()
            if g.index in seen: continue
            seen.add(g.index); comp.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen: st.append(h)
        yield comp

def aim_tubes(K, part):
    """Open upright bars: every face looks away from its own bar's axis."""
    for o in K.objs:
        if o.name.split('_')[1] != part: continue
        bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.index_update()
        for comp in _islands(bm):
            if all(len(e.link_faces) == 2 for g in comp for e in g.edges): continue
            cen = sum((g.calc_center_median() for g in comp), Vector()) / len(comp)
            for g in comp:
                d = g.calc_center_median() - cen; g.normal_update()
                if g.normal.x*d.x + g.normal.y*d.y < 0: g.normal_flip()
        bm.to_mesh(o.data); bm.free()
    K.aimed = getattr(K, 'aimed', set()) | {part}

def outward_closed(K):
    """Closed shapes whose faces came out looking inward (negative volume) are turned the right way."""
    for o in K.objs:
        bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.index_update(); bm.normal_update(); n = 0
        for comp in _islands(bm):
            if all(len(e.link_faces) == 2 for g in comp for e in g.edges) and sum(g.calc_center_median().dot(g.normal)*g.calc_area() for g in comp) < 0:
                for g in comp: g.normal_flip()
                n += 1
        if n: bm.to_mesh(o.data)
        bm.free()

def normals_report(K):
    """Closed shapes: the volume must come out positive (faces look outward). Loose faces: the part must have been aimed."""
    inside_out, loose = [], []
    for o in K.objs:
        part = o.name.split('_')[1]
        bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.index_update(); bm.normal_update(); nb = no = 0
        for comp in _islands(bm):
            if all(len(e.link_faces) == 2 for g in comp for e in g.edges):
                if sum(g.calc_center_median().dot(g.normal)*g.calc_area() for g in comp) < 0: nb += 1
            else: no += 1
        bm.free()
        if nb: inside_out.append('%s:%d' % (o.name, nb))
        if no and part not in getattr(K, 'aimed', set()): loose.append(o.name)
    return dict(inside_out=inside_out, loose_not_aimed=loose)

# ---------------- L11 Stanley Bridge ----------------
def kerb_fix(K):
    """Kerb stripes are loose faces: tops look up, the outer kerbs' sides look at the road, the median's away from it."""
    ok = lambda c, n: n.z > 0 if abs(n.z) > .5 else (n.x*c.x < 0 if abs(c.x) > 5 else n.x*c.x > 0)
    for o in K.objs:
        if '_Kerb__' in o.name: aim_faces(o, ok)
    K.aimed = getattr(K, 'aimed', set()) | {'Kerb'}
    aim_tubes(K, 'Railing')
    return K.objs

PL = 16.0          # piece length
# v2 (2026-11-13, sea road widened): the road half width follows K01 (ROAD_KERB_OUT 10.125, was 8.1); the deck's outer edge stays
# at 12.1, so each walkway is 1.975 m = 7.9 studs wide with its parapet (usable walk 6.3 studs; v1 16 studs). Lines and kerbs follow K01 too.
DW, RW = 12.1, ROAD_KERB_OUT  # deck half width, road half width (K01)
ZB = -8.0          # pier bottoms

def deck(K, arches=True, lamps=(8.0,)):
    """One 16 m stretch of bridge deck, flat, top of the road at z = 0."""
    box(K('Deck', 'asphalt'), -RW, RW, 0, PL, -.6, 0)            # the one flat-topped slab cars drive on
    for i in range(int(PL)):
        k = K('Kerb', 'kerbblack' if i % 2 == 0 else 'kerbyellow'); y0, y1 = i, i + 1
        for s in (-1, 1):   # only the faces that can be seen: the kerb's road side and its top
            for xa, xb in ((ROAD_ASPHALT, RW), (.8, .6)):
                k.faces.new([k.verts.new(p) for p in ((s*xa, y0, 0), (s*xa, y1, 0),
                                                      (s*xa, y1, .15), (s*xa, y0, .15))])
                k.faces.new([k.verts.new(p) for p in ((s*xa, y0, .15), (s*xa, y1, .15), (s*xb, y1, .15), (s*xb, y0, .15))])
    box(K('Median', 'paving'), -.6, .6, 0, PL, 0, .14)
    l = K('Lines', 'line')
    for s in (1, -1):
        for x in (ROAD_INNER_LINE, ROAD_EDGE_LINE): box(l, s*x-.06, s*x+.06, 0, PL, 0, .015)
        for j in range(4): box(l, s*ROAD_DASH-.06, s*ROAD_DASH+.06, j*4+.75, j*4+3.25, 0, .015)
    for s in (-1, 1):
        def bx(bm, a, b, y0, y1, z0, z1): box(bm, min(s*a, s*b), max(s*a, s*b), y0, y1, z0, z1)
        bx(K('Walk', 'paving'), RW, DW, 0, PL, -.6, .15)
        bx(K('Parapet', 'stone'), 11.7, DW, 0, PL, .15, .65)
        bx(K('ParapetCap', 'stonecap'), 11.62, DW, 0, PL, .65, .75)
        r = K('Railing', 'railteal')
        bx(r, 11.87, 11.93, 0, PL, 1.04, 1.10)
        for j in range(8): sqbar(r, s*11.9, 1 + 2*j, .75, 1.04, .025)
        for ly in lamps:    # lamp on a stone post just inside the parapet
            bx(K('LampPosts', 'stonecap'), 11.1, 11.7, ly-.3, ly+.3, .15, 1.3)
            ir = K('Lamps', 'iron', 40)
            bar(ir, (s*11.4, ly, 1.3), (s*11.4, ly, 4.6), .06, 6)
            lathe_z(K('Lamps', 'lens', 40), [(.1, 4.6), (.28, 4.75), (.28, 5.15), (.1, 5.3)], s*11.4, ly, 6)
            lathe_z(ir, [(.34, 5.3), (.06, 5.6)], s*11.4, ly, 6)
    if arches:   # v3 (real Stanley Bridge): a thick edge beam under the deck on four square piers, each on a wider plinth at the waterline
        box(K('Arches', 'stonecap'), -DW, DW, 0, PL, -1.8, -.6)
        for px in (-9.0, -3.0, 3.0, 9.0):
            box(K('Arches', 'stonecap'), px-.7, px+.7, 7.1, 8.9, ZB, -1.8)
            box(K('Arches', 'stonecap'), px-1.0, px+1.0, 6.8, 9.2, -3.4, -1.9)
    else:
        box(K('Arches', 'stonecap'), -DW, DW, 0, PL, ZB, -.6)

def tower(K, s):
    """Andalusian-style tower beside the deck: stone foot in the water, a tall stage with blind arches and paired
    windows, crestings, an open four-arched top stage, a small dome with a finial, two lanterns toward the road."""
    x0, x1 = (DW, DW + 4.5) if s > 0 else (-DW - 4.5, -DW); y0, y1 = 5.75, 10.25
    cx, cy = (x0 + x1)/2, 8.0; Z1 = 9.0
    box(K('TowerBase', 'stone'), x0, x1, y0, y1, ZB, .15)
    box(K('Towers', 'wall'), x0, x1, y0, y1, .15, Z1)
    tr = K('TowerTrim', 'trim')
    faces = ((270, cx, y0), (90, cx, y1), (0, x1, cy), (180, x0, cy))
    def face():
        arch_win(K, 0, 1.1, 1.6, 4.4, 0, .22, 6, ('TowerDark', 'archdark'))
        for u in (-.85, .85): arch_win(K, u, .38, 6.5, 7.5, 0, .14, 4, ('TowerDark', 'archdark'))
    for ang, px, py in faces: placed(K, face_M(ang, px, py), face)
    hring(tr, x0-.15, x1+.15, y0-.15, y1+.15, 8.3, 8.6, .15)
    hring(K('TowerBase', 'stone'), x0-.12, x1+.12, y0-.12, y1+.12, 5.85, 6.1, .12)   # v3: tan band, as on the real towers
    cr = K('Crenels', 'wall')
    for ux in (0, 2.0, 4.0):
        for uy in (0, 2.0, 4.0):
            if ux == 2.0 and uy == 2.0: continue
            box(cr, x0+ux, x0+ux+.5, y0+uy, y0+uy+.5, Z1, Z1+.7)
    # open top stage: four corner posts, four arches, a slab
    a0, a1, b0, b1 = x0+.5, x1-.5, y0+.5, y1-.5; Z2, ZS = 12.1, 10.7; T2 = K('Towers', 'wall')
    for px in (a0, a1-.6):
        for py in (b0, b1-.6): box(T2, px, px+.6, py, py+.6, Z1, Z2)
    hw = 1.15
    span = [(-hw, ZS)] + [(hw*math.cos(math.pi - math.pi*i/6), ZS + hw*math.sin(math.pi*i/6)) for i in range(1, 6)] + [(hw, ZS), (hw, Z2), (-hw, Z2)]
    for ang, px, py in ((270, cx, b0), (90, cx, b1), (0, a1, cy), (180, a0, cy)):
        placed(K, face_M(ang, px, py), lambda: face_prism(K('Towers', 'wall'), (0, 0, 0), (1, 0, 0), (0, -1, 0), span, -.6, 0))
    box(tr, a0-.2, a1+.2, b0-.2, b1+.2, Z2, Z2+.25)
    frustum(K('TowerDome', 'tile'), cx, cy, 2.45, 2.45, .25, .25, Z2+.25, Z2+2.3)   # v3: low terracotta pyramid roof with an eave, like the real towers
    box(K('Finial', 'stonecap'), cx-.2, cx+.2, cy-.2, cy+.2, Z2+2.3, Z2+2.9)
    # lanterns on brackets on the face that looks at the road
    xf = x0 if s > 0 else x1; d = -s
    for ly in (cy-1.5, cy+1.5):
        box(K('TowerLamps', 'iron'), min(xf, xf+d*.7), max(xf, xf+d*.7), ly-.04, ly+.04, 5.6, 5.68)
        box(K('TowerLamps', 'lens'), xf+d*.7-.16 if d > 0 else xf+d*.7-.16, xf+d*.7+.16, ly-.16, ly+.16, 5.1, 5.6)

def build_bridge_end():
    K = Kit('L11a', 'BridgeEnd')
    deck(K, arches=False, lamps=(2.5, 13.5))
    for s in (-1, 1): tower(K, s)
    K.flush()
    return kerb_fix(K)

def build_bridge_span():
    K = Kit('L11c', 'BridgeSpan')
    deck(K)
    K.flush()
    return kerb_fix(K)

RISE = 1.0
def build_bridge_ramp():
    """The span, sheared: every point above the pier feet goes up by RISE * y / 16, so uprights stay upright."""
    K = Kit('L11b', 'BridgeRamp')
    deck(K)
    K.flush(); objs = kerb_fix(K)
    for o in objs:
        for v in o.data.vertices:
            if v.co.z > ZB + .1: v.co.z += RISE * v.co.y / PL
    return objs

# ---------------- L12 Library on the sea ----------------
LR, LYC, ZLO, ZHI = 35.0, 14.0 + 35.0, 1.2, 22.0     # hall radius, its centre y, roof top at the front and at the back
def build_library():
    K = Kit('L12', 'Library')
    N = 32; RO = LR + .8; ZP = .45                                  # facets, roof radius, plaza level
    tanq = (ZHI - ZLO) / (2*RO); q = math.atan(tanq)
    def ztop(y): return ZLO + (y - (LYC - RO)) * tanq
    ang = [2*math.pi*(k + .5)/N for k in range(N)]                  # half a step round, so a flat facet faces the road
    # granite drum: its top follows the roof's underside
    W = K('Wall', 'granite', 20)
    bot = [W.verts.new((LR*math.cos(a), LYC + LR*math.sin(a), -.2)) for a in ang]
    top = [W.verts.new((LR*math.cos(a), LYC + LR*math.sin(a), ztop(LYC + LR*math.sin(a)) - .6)) for a in ang]
    for k in range(N):
        j = (k+1) % N; W.faces.new((bot[k], bot[j], top[j], top[k]))
    W.faces.new(bot); W.faces.new(top)
    # roof: a flat tilted disc, 0.6 m thick, a little wider than the drum
    R = K('Roof', 'roofpanel', 20)
    rt = [R.verts.new((RO*math.cos(a), LYC + RO*math.sin(a), ztop(LYC + RO*math.sin(a)))) for a in ang]
    rb = [R.verts.new((v.co.x, v.co.y, v.co.z - .6)) for v in rt]
    for k in range(N):
        j = (k+1) % N; R.faces.new((rt[k], rt[j], rb[j], rb[k]))
    R.faces.new(rt); R.faces.new(rb)
    # the panel grid: rows of blue glass skylights, each a wedge that looks up the slope, rows half a step apart
    G = K('RoofGlass', 'roofglass', 20)
    S, Nn = Vector((0, math.cos(q), math.sin(q))), Vector((0, -math.sin(q), math.cos(q)))
    cell, cnt = 5.0, 0
    for r in range(-7, 8):
        yc = LYC + r*cell
        for c in range(-8, 8):
            xc = (c + (.5 if r % 2 else 0) + .5)*cell
            if max(math.hypot(xc + sx*2.3, r*cell + sy*1.9) for sx in (-1, 1) for sy in (-1, 1)) > LR - 1.2: continue
            o = Vector((xc, yc, ztop(yc))); X = Vector((1, 0, 0))
            p = [o + X*sx*2.1 + S*sv*1.5 for sx in (-1, 1) for sv in (-1, 1)]       # base: (-x,-s) (-x,+s) (+x,-s) (+x,+s)
            t = [p[1] + Nn*.9, p[3] + Nn*.9]
            v = [G.verts.new(a) for a in p + t]
            G.faces.new((v[0], v[2], v[3], v[1])); G.faces.new((v[0], v[4], v[5], v[2])); G.faces.new((v[1], v[3], v[5], v[4]))
            G.faces.new((v[0], v[1], v[4])); G.faces.new((v[2], v[5], v[3])); cnt += 1
    # carved marks: rows of plain raised blocks on the granite (bars and squares only, nothing like a letter)
    EK = 28   # the facet that carries the entrance
    rnd = random.Random(12); M = K('Marks', 'granitedark'); ap = LR*math.cos(math.pi/N); marks = 0
    for k in range(N):
        phi = 2*math.pi*(k + 1)/N; O = Vector((math.cos(phi), math.sin(phi), 0)); T = Vector((-math.sin(phi), math.cos(phi), 0))
        cen = Vector((0, LYC, 0)) + O*ap
        h = min(top[k].co.z, top[(k+1) % N].co.z); front = k == EK
        z = 1.3
        while z + .9 < h - .6:
            for u in (-1.75, 1.75):
                if rnd.random() < (.5 if front else .52) or (front and z < 4.6): continue
                w, hh = rnd.choice(((.5, .8), (1.3, .35), (.9, .9), (.3, 1.0), (1.1, .6)))
                obox(M, cen + O*.04 + T*(u + rnd.uniform(-.7, .7)) + Vector((0, 0, z + .45)), T*(w/2), O*.04, Vector((0, 0, hh/2))); marks += 1
            z += 1.5
    # entrance on facet EK: a glass box with a dark frame and a flat canopy (stands on the ground beside the plaza)
    ephi = 2*math.pi*(EK + 1)/N
    def entrance():
        box(K('Entrance', 'glass'), -3.0, 3.0, -2.4, 0, -.2, 3.3)
        vring(K('EntranceFrame', 'iron'), -3.0, 3.0, 0, 3.3, -2.48, -2.4, .12)
        box(K('EntranceFrame', 'iron'), -.05, .05, -2.46, -2.4, .12, 3.18)
        box(K('Canopy', 'trim'), -3.2, 3.2, -3.4, 0, 3.3, 3.5)
    placed(K, face_M(math.degrees(ephi), ap*math.cos(ephi), LYC + ap*math.sin(ephi)), entrance)
    # plaza: three steps up from the pavement, a reflecting pool strip, the sphere on its plinth
    pz = K('Plaza', 'paving')
    box(pz, -36, 36, 0, .4, -.2, .15); box(pz, -36, 36, .4, .8, -.2, .30); box(pz, -36, 36, .8, 14.0, -.2, ZP)
    hring(K('PoolRim', 'stonecap'), -14, 30, 4.0, 8.4, ZP, ZP+.18, .3)
    box(K('Pool', 'poolwater'), -13.7, 29.7, 4.3, 8.1, ZP, ZP+.1)
    sx, sy, sr = -25.5, 6.9, 4.6
    box(K('SpherePlinth', 'granite'), sx-5.2, sx+5.2, sy-5.2, sy+5.2, ZP, ZP+.6)
    lathe_z(K('SpherePlinth', 'granite', 40), [(1.6, ZP+.6), (1.2, ZP+1.5)], sx, sy, 12)
    zc = ZP + 1.5 + sr*math.cos(math.asin(1.2/sr))
    a0 = math.asin(1.2/sr); prof = [(sr*math.sin(a0 + (math.pi - a0)*i/8 if i < 8 else math.pi - .12), zc - sr*math.cos(a0 + (math.pi - a0)*i/8 if i < 8 else math.pi - .12)) for i in range(9)]
    lathe_z(K('Sphere', 'trim', 50), prof, sx, sy, 16)
    K.extra = dict(skylights=cnt, marks=marks)
    return K.flush()

# ---------------- build / export ----------------
PIECES = (('L11a', build_bridge_end), ('L11b', build_bridge_ramp), ('L11c', build_bridge_span), ('L12', build_library))
def build_city(batch=1):
    clear(); out = {}
    for kid, fn in {1: PIECES, 2: PIECES2, 3: PIECES3, 4: PIECES4}[batch]:
        fn(); marker(kid); q = qa(KITS[kid])
        q['parts_tris'] = {o.name.split('_', 1)[1]: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in KITS[kid].objs}
        q['extra'] = getattr(KITS[kid], 'extra', None); q['normals'] = normals_report(KITS[kid]); out[kid] = q
    return out

OFFS = {'L11a': (0, 0, 0), 'L11b': (50, 0, 0), 'L11c': (90, 0, 0), 'L12': (190, 0, 0)}
def export_city(path):
    """Studio import: Scale Factor 4, Insert Using Scene Position on, Anchored on. Blender (x, y, z) arrives as Roblox (-x, z, y)."""
    bpy.ops.object.select_all(action='DESELECT')
    for k, K in KITS.items():
        for o in K.objs:
            o.hide_set(False); o.rotation_euler = (0, 0, 0); o.location = OFFS[k]; o.select_set(True)
        m = bpy.data.objects.get(k + '_Origin__ref'); m.location = OFFS[k]; m.select_set(True)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options='FBX_SCALE_ALL', global_scale=SCALE,
                             mesh_smooth_type='FACE', use_mesh_modifiers=True, axis_forward='-Z', axis_up='Y')
    return path

# ---------------- review renders ----------------
CHAIN = ([('L11a', 0, 0, 0)] + [('L11b', 16 + 16*i, i, 0) for i in range(4)] + [('L11c', 80 + 16*i, 4, 0) for i in range(2)] +
         [('L11b', 176 - 16*i, i, math.pi) for i in range(4)] + [('L11a', 192, 0, math.pi)])
def kit_context():
    if 'K01' not in KITS:
        for b in (build_road, build_sidewalk, build_lamp, build_palm, build_promenade): b()
    for k in ('K01', 'K02', 'K04', 'K05', 'K07'):
        for o in KITS[k].objs: o.hide_render = True

def render_city():
    bpy.context.scene.render.image_settings.quality = 88
    clear_refs(); hide_originals(); kit_context()
    for kid, y, z, rz in CHAIN: copy(kid, (0, y, z), rz)
    for y in (-72, -56, -40, -24, -8, 200, 216, 232, 248, 264):       # the sea road on both shores
        copy('K01', (0, y, 0)); copy('K07', (-10.1, y, 0)); copy('K02', (11.1, y, 0))
        if y in (-40, -8, 216, 248): copy('K04', (0, y, .14))
    for y0, y1 in ((-80, 0), (192, 272)):
        bm = bmesh.new(); box(bm, -120, 14.0, y0, y1, -8, -.04); ref_obj('REF_shore', bm, 'refground')
    ground(-500, 500, -400, 600, -2.5, 'refsea', 'REF_sea')
    taxi((4.3, -11, 0)); dummy((10.5, -4, .15), 0)
    show_refs()
    shot('landmarks_city_v1_A_bridge.jpg', (105, -42, 30), (2, 92, 0), lens=24)
    shot('landmarks_city_v1_A2_bridge_side.jpg', (95, 96, 6), (0, 96, 4), lens=22)
    shot('landmarks_city_v1_B_bridge_drive.jpg', (4.6, -22, 3.0), (1.5, 40, 6.0), lens=22)
    # library: on the city side of the sea road, front to the road
    clear_refs(); hide_originals()
    for y in range(-72, 88, 16):
        copy('K01', (0, y, 0)); copy('K07', (-10.1, y, 0)); copy('K02', (11.1, y, 0))
        if y % 32 == 8: copy('K04', (0, y, .14))
    copy('L12', (-12.1, 0, .15), H)
    ground(-300, 14.0, -300, 300, -.02, 'refground', 'REF_ground'); ground(14.1, 500, -400, 600, -1.2, 'refsea', 'REF_sea')
    taxi((4.3, -30, 0)); dummy((-10.5, -6, .15), -H); dummy((-16, 4, .6), H); dummy((-22, -24, .6), H)
    show_refs()
    shot('landmarks_city_v1_C_library.jpg', (55, -85, 40), (-52, 0, 4), lens=26)
    shot('landmarks_city_v1_D_library_road.jpg', (-4.3, -58, 2.2), (-50, 2, 7), lens=22)
    return 'rendered'

# ======================================================================================================
# BATCH 2: L13 BigSquare, L14 RailwayStation, L15 Stadium.  Run with  -- batch2 build export render
# Origin of each: middle of the front edge at pavement level (z = 0 is the pavement top), front faces -y.
#   L13 BigSquare       40 x 30 m paved square, its top at pavement level (the slab goes 0.35 m down, so it stands
#                       0.15 m above the road like a kerb). Statue on a plinth in the middle, facing the road.
#   L14 RailwayStation  60 m wide, 47 m deep in all: 0..8 forecourt with the taxi lay-by (x -14..14, y 0..2.8, at
#                       road level), 8..28 the station building, 28..47 the platform with its arched shed roof.
#   L15 Stadium         110 m wide, 86 m deep: the bowl's middle is at y = 46; the gate stands at the front.
#                       The rim is 10 m high at the front and 20 m at the back, with a roof over the back stand.
# ======================================================================================================
COL.update({
    'bronze': ((0.30, 0.18, 0.07), 0.0, 0.35), 'grass': ((0.16, 0.42, 0.12), 0.0, 0.8),
    'roofslate': ((0.22, 0.27, 0.33), 0.0, 0.5), 'shedmetal': ((0.34, 0.42, 0.46), 0.0, 0.4),
    'seablue': ((0.04, 0.32, 0.62), 0.0, 0.45), 'pitchgreen': ((0.10, 0.44, 0.10), 0.0, 0.8),
})

def circle(cx, cz, r, n=24):
    return [(cx + r*math.cos(2*math.pi*i/n), cz + r*math.sin(2*math.pi*i/n)) for i in range(n)]

def clock(K, origin, right, normal, cz, r=1.1, hour=10, minute=2, n=16):
    """The clock from alexandria_landmarks.py (copied: running that file here would replace this file's helpers).
    Iron ring, white face, two hands, stacked so each only touches the one below."""
    face_prism(K('ClockRing', 'iron'), origin, right, normal, circle(0, cz, r + .12, n), 0, .04)
    face_prism(K('ClockFace', 'trim'), origin, right, normal, circle(0, cz, r, n), .04, .07)
    for ang, L, w in ((math.radians(90 - 30*hour - minute*.5), r*.55, .07), (math.radians(90 - 30*minute), r*.82, .05)):
        d = (math.cos(ang), math.sin(ang)); p = (-d[1]*w, d[0]*w)
        face_prism(K('ClockHands', 'iron'), origin, right, normal,
                   [(p[0], cz + p[1]), (-p[0], cz - p[1]), (d[0]*L - p[0], cz + d[1]*L - p[1]), (d[0]*L + p[0], cz + d[1]*L + p[1])], .07, .09)

def frustum(bm, cx, cy, hx0, hy0, hx1, hy1, z0, z1):
    v = [bm.verts.new((cx + sx*hx, cy + sy*hy, z)) for hx, hy, z in ((hx0, hy0, z0), (hx1, hy1, z1)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for f in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): bm.faces.new([v[i] for i in f])

def hexa(bm, pts):
    """Eight corners: the bottom four in order, then the four above them."""
    v = [bm.verts.new(p) for p in pts]
    for f in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): bm.faces.new([v[i] for i in f])

def post_lamp(K, x, y, z0=0.0):
    """Small lantern post: stone foot, iron post, lens, cap."""
    box(K('LampFeet', 'stonecap'), x-.25, x+.25, y-.25, y+.25, z0, z0+.5)
    ir = K('Lamps', 'iron', 40)
    bar(ir, (x, y, z0+.5), (x, y, z0+4.2), .06, 6)
    lathe_z(K('Lamps', 'lens', 40), [(.1, z0+4.2), (.28, z0+4.35), (.28, z0+4.75), (.1, z0+4.9)], x, y, 6)
    lathe_z(ir, [(.34, z0+4.9), (.06, z0+5.2)], x, y, 6)

# ---------------- L13 BigSquare ----------------
def build_square():
    K = Kit('L13', 'BigSquare')
    box(K('Paving', 'paving'), -19.7, 19.7, .3, 29.7, -.35, 0)
    hring(K('Kerb', 'stonecap'), -20, 20, 0, 30, -.35, 0, .3)
    sx, sy = 0.0, 17.0
    lathe_z(K('Tiles', 'tile'), [(6.0, 0), (6.0, .015)], sx, sy, 24)
    lathe_z(K('Tiles', 'paving'), [(4.6, .015), (4.6, .03)], sx, sy, 24)
    # plinth: three steps, a moulded foot, the shaft, a cap
    st = K('PlinthSteps', 'stonecap')
    for i, h in enumerate((2.6, 2.1, 1.6)): box(st, sx-h, sx+h, sy-h, sy+h, .03 + .3*i, .33 + .3*i)
    box(st, sx-1.15, sx+1.15, sy-1.15, sy+1.15, .93, 1.2)
    box(K('Plinth', 'stone'), sx-1.0, sx+1.0, sy-1.0, sy+1.0, 1.2, 4.3)
    box(st, sx-1.2, sx+1.2, sy-1.2, sy+1.2, 4.3, 4.6)
    # statue: a generic standing figure in a long coat and a tarboosh, right arm raised, facing the road. No face.
    def statue():
        S = K('Statue', 'bronze', 40)
        for s in (-1, 1):
            box(S, min(s*.08, s*.36), max(s*.08, s*.36), -.42, .12, 0, .14)
            box(S, min(s*.1, s*.34), max(s*.1, s*.34), -.14, .14, .14, .7)
        frustum(S, 0, 0, .50, .32, .58, .27, .6, 2.4)
        lathe_z(S, [(.12, 2.4), (.2, 2.55), (.23, 2.75), (.2, 2.95), (.1, 3.02)], 0, 0, 8)
        lathe_z(S, [(.19, 2.98), (.16, 3.26)], 0, 0, 8)
        obox(S, (-.68, 0, 1.85), (.1, 0, 0), (0, .11, 0), (0, 0, .55))
        d = Vector((.25, -.55, .8)).normalized(); sh = Vector((.64, -.05, 2.25))
        u = d.cross(Vector((0, 0, 1))).normalized(); v = d.cross(u).normalized()
        obox(S, sh + d*.5, u*.1, v*.1, d*.55); obox(S, sh + d*1.12, u*.12, v*.08, d*.14)
    placed(K, Matrix.Translation((sx, sy, 4.6)) @ Matrix.Scale(1.5, 4), statue)   # 5 m tall, so it reads from a car
    # fountain in front of the statue
    fx, fy = 0.0, 7.0
    lathe_z(K('Fountain', 'stonecap', 40), [(2.2, 0), (2.2, .55), (1.9, .55), (1.9, .3)], fx, fy, 16)
    lathe_z(K('Water', 'poolwater', 40), [(1.9, .3), (1.9, .42)], fx, fy, 16)
    lathe_z(K('Fountain', 'stonecap', 40), [(.35, .42), (.25, 1.3), (.7, 1.4), (.7, 1.5)], fx, fy, 8)
    lathe_z(K('Water', 'poolwater', 40), [(.3, 1.5), (.05, 2.1)], fx, fy, 8)
    # four garden beds with round bushes
    for bx in (-14.75, 14.75):
        for by in (4.5, 25.5):
            hring(K('BedKerb', 'stonecap'), bx-3.75, bx+3.75, by-2.5, by+2.5, 0, .3, .25)
            box(K('Beds', 'grass'), bx-3.5, bx+3.5, by-2.25, by+2.25, 0, .22)
            for ux in (-1.7, 1.7):
                lathe_z(K('Bushes', 'frond', 50), [(.5, .22), (1.0, .55), (1.1, 1.0), (.8, 1.5), (.3, 1.75)], bx+ux, by, 8)
    # benches (facing the statue), lamps, bollards along the road edges
    def bench():
        box(K('Benches', 'benchwood'), -.9, .9, -.25, .25, .4, .47); box(K('Benches', 'benchwood'), -.9, .9, .2, .27, .5, .95)
        for x in (-.8, .74): box(K('BenchLegs', 'iron'), x, x+.06, -.2, .27, 0, .4)
    for ang, px, py in ((0, -8.0, 17.0), (180, 8.0, 17.0), (270, -4.0, 25.0), (270, 4.0, 25.0)): placed(K, face_M(ang, px, py), bench)
    for lx in (-10.0, 10.0):
        for ly in (10.0, 24.0): post_lamp(K, lx, ly)
    bl = K('Bollards', 'iron', 40)
    for i in range(9): lathe_z(bl, [(.16, 0), (.16, .75), (.1, .87)], -18 + 4.5*i, .7, 6)
    for s in (-1, 1):
        for y in (6.0, 12.0, 18.0, 24.0): lathe_z(bl, [(.16, 0), (.16, .75), (.1, .87)], s*19.3, y, 6)
    return K.flush()

# ---------------- L14 RailwayStation ----------------
def build_station2():
    K = Kit('L14', 'RailwayStation')
    W = K('Walls', 'wall'); tr = K('Trim', 'trim'); RF = K('Roof', 'roofslate'); pl = K('Plinth', 'stonecap')
    YW, YP, YC, YB = 8.0, 7.6, 7.0, 28.0      # fronts of the wings, the end pavilions, the middle block; the back
    # ---- forecourt with the taxi lay-by
    fc = K('Forecourt', 'paving')
    for x0, x1, y0, y1 in ((-30, -22, 0, YP), (-22, -14.3, 0, YW), (-14.3, -8, 3.1, YW), (-8, 8, 3.1, YC), (8, 14.3, 3.1, YW),
                           (14.3, 22, 0, YW), (22, 30, 0, YP), (-14.3, -14, 2.8, 3.1), (14, 14.3, 2.8, 3.1)):
        box(fc, x0, x1, y0, y1, -.35, 0)
    box(K('LayBy', 'asphalt'), -14.3, 14.3, 0, 3.1, -.35, -.15)
    for i in range(28):     # kerb stripes along the lay-by: the upright face and the top
        k = K('Kerb', 'kerbblack' if i % 2 == 0 else 'kerbyellow'); x0, x1 = -14 + i, -13 + i
        k.faces.new([k.verts.new(p) for p in ((x0, 2.8, -.15), (x1, 2.8, -.15), (x1, 2.8, 0), (x0, 2.8, 0))])
        k.faces.new([k.verts.new(p) for p in ((x0, 2.8, 0), (x1, 2.8, 0), (x1, 3.1, 0), (x0, 3.1, 0))])
    for s in (-1, 1):
        for i in range(3):
            k = K('Kerb', 'kerbyellow' if i % 2 == 0 else 'kerbblack'); y0, y1 = 2.8*i/3, 2.8*(i+1)/3
            k.faces.new([k.verts.new(p) for p in ((s*14, y0, -.15), (s*14, y1, -.15), (s*14, y1, 0), (s*14, y0, 0))])
            k.faces.new([k.verts.new(p) for p in ((s*14, y0, 0), (s*14, y1, 0), (s*14.3, y1, 0), (s*14.3, y0, 0))])
    # ---- wings (2 floors) and end pavilions (2 floors + attic, slate roof)
    for s in (-1, 1):
        def bx(bm, a, b, y0, y1, z0, z1): box(bm, min(s*a, s*b), max(s*a, s*b), y0, y1, z0, z1)
        bx(W, 8, 22, YW, YB, -.2, 10.2); bx(RF, 8.4, 21.6, YW+.4, YB-.4, 10.2, 10.3)
        bx(pl, 8, 22, YW-.08, YW, -.2, .6)
        bx(tr, 8, 22, YW-.1, YW, 4.9, 5.1); bx(tr, 8, 22, YW-.2, YW, 8.9, 9.2); bx(tr, 8, 22, YW-.35, YW, 9.2, 9.45)
        for i in range(4):
            x = s*(9.75 + 3.5*i)
            arch_win(K, x, .9, 1.3, 3.2, YW, .18)
            window(K, x, 1.3, 6.0, 8.2, YW, shut=0, sill=True, hood=True, mull=True)
            if i: bx(tr, 8 + 3.5*i - .2, 8 + 3.5*i + .2, YW-.12, YW, .6, 8.9)
        bx(W, 22, 30, YP, YB, -.2, 12.4)
        bx(pl, 22, 30, YP-.08, YP, -.2, .6)
        bx(tr, 22, 30, YP-.1, YP, 4.9, 5.1); bx(tr, 22, 30, YP-.2, YP, 11.7, 12.0); bx(tr, 22, 30, YP-.35, YP, 12.0, 12.25)
        for x in (s*24, s*28):
            arch_win(K, x, .9, 1.3, 3.2, YP, .18)
            window(K, x, 1.3, 6.0, 8.2, YP, shut=0, sill=True, hood=True, mull=True)
            window(K, x, 1.0, 9.9, 11.1, YP, shut=0, sill=False)
        frustum(RF, s*26, (YP+YB)/2, 4.0, (YB-YP)/2, 2.4, (YB-YP)/2 - 1.6, 12.4, 15.0)
        bx(tr, 23.5, 28.5, YP+1.5, YB-1.5, 15.0, 15.15)
    # ---- middle block: three arched doors, the big arched window, a gable with the clock
    box(W, -8, 8, YC, YB, -.2, 14.0)
    face_prism(W, (0, YC, 0), (1, 0, 0), (0, 1, 0), [(-8, 14.0), (8, 14.0), (0, 17.6)], 0, YB-YC)
    for s in (-1, 1): strip(RF, s*8.3, 14.065, 0, 17.8, YC-.3, YB, .2)
    for x in (-3.4, 0, 3.4):
        arch_win(K, x, .95, 0, 2.7, YC, .2, 6, ('Door', 'wood'), door=True)
        box(K('DoorPanels', 'wooddark'), x-.03, x+.03, YC-.11, YC-.09, 0, 3.6)
    arch_win(K, 0, 3.2, 7.4, 9.2, YC, .3, 8)
    wb = K('WindowBars', 'trim')
    for x in (-1.07, 1.07): box(wb, x-.06, x+.06, YC-.12, YC-.09, 7.4, 12.1)
    box(wb, -3.2, 3.2, YC-.12, YC-.09, 9.15, 9.27)
    box(tr, -8, 8, YC-.25, YC, 13.4, 13.7); box(tr, -8, 8, YC-.4, YC, 13.7, 14.0)
    for s in (-1, 1): box(tr, min(s*7.5, s*8), max(s*7.5, s*8), YC-.12, YC, 6.8, 13.4)
    clock(K, (0, YC, 0), (-1, 0, 0), (0, -1, 0), 15.3, .95)
    # ---- portico on four columns with the name board, and a light canopy out to the lay-by
    for x in (-5.1, -1.7, 1.7, 5.1):
        lathe_z(K('Columns', 'trim', 40), [(.5, 0), (.5, .3), (.38, .4), (.36, 5.2), (.5, 5.35), (.5, 5.6)], x, 5.5, 8)
    box(K('Portico', 'trim'), -6.6, 6.6, 4.9, YC, 5.6, 6.8)
    sign_board(K, -5.0, 5.0, 5.8, 6.6, 4.9)
    box(K('Canopy', 'railteal'), -6.6, 6.6, 3.2, 5.0, 5.45, 5.6)
    for s in (-1, 1): bar(K('CanopyPosts', 'iron'), (s*6.3, 3.5, 0), (s*6.3, 3.5, 5.45), .07, 6)
    # ---- platform with the arched shed roof behind the building
    SC, SW, SZ, SR = 37.6, 9.4, 9.0, 7.0
    box(K('Platform', 'concrete'), -27, 27, YB, 47.0, -.2, .9)
    def arc(w, r): return [(SC + w*math.cos(math.pi*i/8), SZ + r*math.sin(math.pi*i/8)) for i in range(9)]
    xprism(K('ShedRoof', 'shedmetal', 40), -27, 27, arc(SW, SR) + arc(SW-.5, SR-.4)[::-1])
    for x in (-18, -9, 0, 9, 18): xprism(K('ShedRibs', 'trim', 40), x-.15, x+.15, arc(SW+.15, SR+.15) + arc(SW, SR)[::-1])
    for s in (-1, 1): xprism(K('ShedGlass', 'glass', 40), min(s*26.6, s*26.7), max(s*26.6, s*26.7), arc(SW-.5, SR-.4))
    sp = K('ShedPosts', 'iron')
    for i in range(7):
        x = -24 + 8*i
        box(sp, x-.15, x+.15, 28.25, 28.65, .9, SZ); box(sp, x-.15, x+.15, 46.55, 46.95, .9, SZ)
    K.flush()
    face_front(K.get('Glass'))
    kb = lambda c, n: n.z > 0 if abs(n.z) > .5 else (n.y < 0 if abs(n.y) > .5 else n.x*c.x < 0)
    for o in K.objs:
        if '_Kerb__' in o.name: aim_faces(o, kb)
    K.aimed = {'Kerb', 'Glass'}
    return K.objs

# ---------------- L15 Stadium ----------------
def build_stadium():
    K = Kit('L15', 'Stadium')
    A, B, N = 55.0, 40.0, 48; CY = 6.0 + B
    ang = [2*math.pi*(k + .5)/N for k in range(N)]
    def H(a): return 15.0 + 5.0*math.sin(a)
    def ring(d): return [((A-d)*math.cos(a), CY + (B-d)*math.sin(a)) for a in ang]
    O = ring(0); FRONT = (34, 35, 36)                       # the three front facets make way for the gate
    YG = O[34][1]; O[35] = (O[35][0], YG); O[36] = (O[36][0], YG); GX = O[37][0]
    # outer wall: one panel per facet, white and sea blue in turn, the blue ones standing 0.35 m prouder
    rad = [Vector((math.cos(a)/A, math.sin(a)/B, 0)).normalized() for a in ang]
    for k in range(N):
        if k in FRONT: continue
        j = (k+1) % N; proud = .5 if k % 2 else .15; bm = K('WallBlue', 'seablue') if k % 2 else K('WallWhite', 'trim')
        p = [Vector((O[i][0], O[i][1], 0)) for i in (k, j)]; r = [rad[k], rad[j]]; h = [H(ang[k]), H(ang[j])]
        lo = [p[0], p[1], p[1] + r[1]*proud, p[0] + r[0]*proud]
        hexa(bm, [q + Vector((0, 0, -.2)) for q in lo] + [lo[0] + Vector((0, 0, h[0])), lo[1] + Vector((0, 0, h[1])), lo[2] + Vector((0, 0, h[1])), lo[3] + Vector((0, 0, h[0]))])
    # rim, then stepped stands down to the pitch
    S, D0, DS = 6, 2.5, 2.4
    R = [ring(D0 + DS*jj) for jj in range(S + 1)]
    def zs(a, jj): return H(a) - (H(a) - 1.2)*jj/S
    rim, st = K('Rim', 'concrete', 20), K('Stands', 'concrete', 20)
    def q4(bm, a, b, c, d): bm.faces.new([bm.verts.new(p) for p in (a, b, c, d)])
    for k in range(N):
        j = (k+1) % N; ak, aj = ang[k], ang[j]
        q4(rim, (O[k][0], O[k][1], H(ak)), (O[j][0], O[j][1], H(aj)), (R[0][j][0], R[0][j][1], H(aj)), (R[0][k][0], R[0][k][1], H(ak)))
        for jj in range(S):
            seat = K('Seats', 'seablue' if jj % 2 == 0 else 'trim', 20)
            q4(seat, (R[jj][k][0], R[jj][k][1], zs(ak, jj)), (R[jj][j][0], R[jj][j][1], zs(aj, jj)),
               (R[jj][j][0], R[jj][j][1], zs(aj, jj+1)), (R[jj][k][0], R[jj][k][1], zs(ak, jj+1)))
            q4(st, (R[jj][k][0], R[jj][k][1], zs(ak, jj+1)), (R[jj][j][0], R[jj][j][1], zs(aj, jj+1)),
               (R[jj+1][j][0], R[jj+1][j][1], zs(aj, jj+1)), (R[jj+1][k][0], R[jj+1][k][1], zs(ak, jj+1)))
        q4(st, (R[S][k][0], R[S][k][1], 1.2), (R[S][j][0], R[S][j][1], 1.2), (R[S][j][0], R[S][j][1], .05), (R[S][k][0], R[S][k][1], .05))
    pt = K('Pitch', 'pitchgreen'); pt.faces.new([pt.verts.new((x, y, .05)) for x, y in R[S]])
    ln = K('Lines', 'line'); z0, z1, w = .05, .07, .12
    for x0, x1, y0, y1 in ((-26, 26, -15, -15+w), (-26, 26, 15-w, 15), (-26, -26+w, -15, 15), (26-w, 26, -15, 15), (-w/2, w/2, -15, 15),
                           (-26, -20.5, -8, -8+w), (-26, -20.5, 8-w, 8), (-20.5-w, -20.5, -8, 8),
                           (20.5, 26, -8, -8+w), (20.5, 26, 8-w, 8), (20.5, 20.5+w, -8, 8)):
        box(ln, x0, x1, CY+y0, CY+y1, z0, z1)
    for i in range(16):      # centre circle
        a0, a1 = 2*math.pi*i/16, 2*math.pi*(i+1)/16
        zprism(ln, [(4.6*math.cos(a0), CY + 4.6*math.sin(a0)), (4.6*math.cos(a1), CY + 4.6*math.sin(a1)),
                    (4.48*math.cos(a1), CY + 4.48*math.sin(a1)), (4.48*math.cos(a0), CY + 4.48*math.sin(a0))], z0, z1)
    # roof over the back stand, on posts
    rf, rp = K('Roof', 'trim', 20), K('RoofPosts', 'iron'); RI = ring(13.0)
    for k in range(4, 20):
        j = k + 1
        lo = [(O[k][0], O[k][1], H(ang[k]) + 4.7), (O[j][0], O[j][1], H(ang[j]) + 4.7), (RI[j][0], RI[j][1], H(ang[j]) + 6.2), (RI[k][0], RI[k][1], H(ang[k]) + 6.2)]
        hexa(rf, lo + [(x, y, z + .3) for x, y, z in lo])
    for k in range(4, 21):
        c = Vector((O[k][0], O[k][1], H(ang[k]) + .012)) - rad[k]*.9; t = Vector((-rad[k].y, rad[k].x, 0)); up = Vector((0, 0, 4.7 + .06 - .012))
        cs = [c + (-t - rad[k])*.15, c + (t - rad[k])*.15, c + (t + rad[k])*.15, c + (-t + rad[k])*.15]
        hexa(rp, cs + [q + up for q in cs])
    # gate at the front: a white block with three dark doorways, a blue band, a canopy on two posts
    box(K('Gate', 'trim'), -GX, GX, 2.5, YG, -.2, 12.0)
    for x in (-6.0, 0.0, 6.0): box(K('GateDoors', 'archdark'), x-1.8, x+1.8, 2.44, 2.5, 0, 4.2)
    box(K('GateBand', 'seablue'), -GX, GX, 2.42, 2.5, 9.4, 11.0)
    box(K('Canopy', 'seablue'), -9.0, 9.0, .2, 2.5, 5.2, 5.5)
    for s in (-1, 1): bar(K('CanopyPosts', 'iron'), (s*8.5, .6, 0), (s*8.5, .6, 5.2), .09, 6)
    # four floodlight masts outside the bowl
    for sx_ in (-1, 1):
        for sy_ in (-1, 1):
            mx, my = sx_*47.0, CY + sy_*34.0
            ms = K('Masts', 'iron')      # mast and lamp frame are one part, so the joint is hidden inside it
            frustum(ms, mx, my, .6, .6, .28, .28, -.2, 30.5)
            n_ = Vector((-mx, CY - my, 0)).normalized(); t = Vector((-n_.y, n_.x, 0)); up = (Vector((0, 0, 1)) + n_*.35).normalized()
            fwd = up.cross(t).normalized()
            if fwd.dot(n_) < 0: fwd = -fwd
            c = Vector((mx, my, 31.4)) + n_*.2
            obox(ms, c, t*2.6, fwd*.18, up*1.7)
            for u in (-1.7, 0, 1.7):
                for v in (-.8, .8):
                    obox(K('Lights', 'lens'), c + fwd*.22 + t*u + up*v, t*.7, fwd*.04, up*.65)
    K.flush()
    inward = lambda c, n: n.z > 0 if n.z > .3 or n.z < -.3 else n.x*(0 - c.x) + n.y*(CY - c.y) > 0
    for o in K.objs:
        nm = o.name.split('_')[1]
        if nm in ('Rim', 'Stands', 'Seats', 'Pitch'): aim_faces(o, inward)
    K.aimed = {'Rim', 'Stands', 'Seats', 'Pitch'}
    return K.objs

PIECES2 = (('L13', build_square), ('L14', build_station2), ('L15', build_stadium))
OFFS.update({'L13': (0, 0, 0), 'L14': (70, 0, 0), 'L15': (190, 0, 0)})
WIDTH.update({'L13': 40.0, 'L14': 60.0, 'L15': 110.0})

LABELS = {'L14': 'STATION'}   # render stand-ins for the words Studio puts on the blank boards
def cull():
    setup_render(); bpy.context.scene.display.shading.show_backface_culling = True   # show faces as Roblox does: one side only

def view_one(name, kid, cam, tgt, lens=24, y0=-80, y1=96, back=None):
    clear_refs(); hide_originals(); context(y0, y1, both=True)
    inst(kid, (-12.1, 0, .15), H, None, LABELS.get(kid))
    w = WIDTH[kid]
    taxi((-5.6, -w/2 - 6, 0)); dummy((-10.6, 3, .15), -H); dummy((-9.4, -w/2 + 2, .15), H)
    show_refs(); shot(name, cam, tgt, lens=lens)

def render_city2():
    bpy.context.scene.render.image_settings.quality = 88
    need_batch1(); cull()
    if 'B04' not in KITS: build_hotel('B04')
    for b in (build_palm,):
        if 'K05' not in KITS: b()
    view_one('landmarks_city_v2_A_square.jpg', 'L13', (14, -30, 11), (-27, 0, 2.5), 24)
    view_one('landmarks_city_v2_A2_statue.jpg', 'L13', (6, -9, 2.4), (-29, 0, 4.5), 24)
    view_one('landmarks_city_v2_B_station.jpg', 'L14', (34, -52, 16), (-30, 2, 6), 24)
    view_one('landmarks_city_v2_B2_station_front.jpg', 'L14', (7, -14, 2.4), (-20, 0, 6.5), 20)
    view_one('landmarks_city_v2_C_stadium.jpg', 'L15', (70, -105, 55), (-52, 0, 4), 26, -112, 128)
    view_one('landmarks_city_v2_C2_stadium_road.jpg', 'L15', (6, -70, 2.4), (-40, -10, 9), 22, -112, 128)
    # D: chase camera. Left: buildings, then the station. Right: the square, with a row of buildings behind it.
    clear_refs(); hide_originals(); context(-64, 260)
    S, T, no = SIGNS, TOWER_SIGNS, ()
    left = [('B01b', P('paintochre', 'shuttergreen', sign='signgreen'), S[1], no),
            ('B02b', P('paintblue', 'shutterbrown', 'awnblue', 'signnavy2', 'awnblue'), S[0], no),
            ('B01a', P('paintsalmon', 'shuttergreen', sign='signgreen'), S[3], no),
            ('L14', None, 'STATION', no),
            ('B02c', P('paintmint', 'shutterbrown', 'awnorange', 'signblack', 'awnorange'), S[11], no),
            ('B03b', P('paintpearl'), T[3], no), ('B01c', P('paintblue', 'shutterbrown', sign='signred'), S[6], no),
            ('K03', None, None, no), ('B02a', P('paintsand', 'shuttergreen', 'awnyellow', 'signred', 'awnyellow'), S[7], no),
            ('B04', P('paintcream', awn='awnred', sign='signnavy2'), T[4], no), ('B03c', P('paintconcrete'), T[0], no)]
    right = [('B02c', P('paintterracotta', 'shuttergrey', 'awnyellow', 'signblack', 'signteal'), S[8], no),
             ('B01a', P('paintmint', 'shutterbrown', sign='signred'), S[15], no),
             ('L13', None, None, no),
             ('B03a', P('paintbeige'), T[1], no), ('B02a', P('paintmint', 'shutterbrown', 'awnred', 'signred', 'awnred'), S[2], no),
             ('B01b', P('paintsand', 'shuttergreen', sign='signred'), S[5], no), ('K03', None, None, no),
             ('B02b', P('paintcream', 'shutterblue', 'awnblue', 'signnavy2', 'awnblue'), S[13], no),
             ('B01c', P('paintmint', 'shutterbrown', sign='signteal'), S[0], no), ('B03c', P('paintbeige'), T[1], no),
             ('B04', P('paintsalmon', awn='awngreen', sign='signgreen'), T[5], no), ('B02a', P('paintcream', 'shutterteal', 'awnorange', 'signred', 'awnorange'), S[3], no)]
    side_row(-1, -58, left); side_row(1, -54, right)
    y = -34.0     # the row behind the square (the square is at y -34..6 on the right)
    for kid, pp, tx in (('B01b', P('paintcream', 'shutterteal', sign='signnavy2'), S[4]), ('B02c', P('paintsalmon', 'shuttergreen', 'awngreen', 'signgreen', 'awngreen'), S[10]),
                        ('B01c', P('paintochre', 'shutterbrown', sign='signred'), S[9]), ('B02b', P('paintblue', 'shutterblue', 'awnred', 'signred', 'awnred'), S[12])):
        w = WIDTH[kid[:3]]; inst(kid, (42.1, y + w/2, .15), -H, pp, tx); y += w
    for i, kid in enumerate(('B03c', 'B01c', 'K03', 'B03b', 'B01b')):
        x = -34 + i*15
        if kid == 'K03': copy('K03', (x, 255, 0), 0)
        else: inst(kid, (x, 250, .15), 0, P('paintsand'))
    for yy in (-40, 70, 100, 130): copy('K05', (-8.9, yy, .15))
    for yy in (-44, 40, 74, 112): copy('K05', (8.9, yy, .15))
    show_refs(); taxi((4.3, -23, 0)); dummy((-10.5, -24, .15), -H); dummy((14, -20, .15), H); dummy((18, -10, .15), 0)
    sun(270); bpy.context.scene.view_settings.exposure = .45
    shot('landmarks_city_v2_D_street.jpg', (4.6, -34, 3.0), (5.5, 24, 7.0), lens=17)
    sun(None); bpy.context.scene.view_settings.exposure = 0
    return 'rendered'

# ======================================================================================================
# BATCH 3: L16 SidiGaberStation, L17 Flyover (a/b/c), L18 TowerHotel, L19 PalaceGate.  -- batch3 build export render
# Origin of L16, L18, L19: middle of the front at pavement level, front faces -y.
#   L16 SidiGaberStation  40 x 16 m, 1960s look: flat-roofed hall, long concrete canopy over the pavement (-y),
#                         clock tower block (18 m) at the +x end, blank Sign above the canopy.
#   L17 Flyover           2-lane road bridge, 10 m wide, 16 m pieces. ORIGIN of each piece: road centre at its START
#                         (low) end, deck top there; the piece runs to +y (like L11).
#       L17c Ease   rises 1.0 m over 16 m (3.6 degrees): first and last piece of a ramp, so no joint bends more than 3.6.
#       L17a Ramp   rises 1.5 m over 16 m (5.4 degrees).
#       L17b Span   level, on a pier that stands under its first 1.2 m (y 0..1.2).
#     Chain to 6.5 m and back (origins at x = 0):
#       L17c y 0 z 0 | L17a y 16, 32, 48 with z 1.0, 2.5, 4.0 | L17c y 64 z 5.5 | L17b y 80, 96 z 6.5 |
#       turned 180 degrees: L17c y 128 z 5.5 | L17a y 144, 160, 176 with z 4.0, 2.5, 1.0 | L17c y 192 z 0.
#     Put the second span's pier (y 96..97.2) on the median of the street below: each span then clears one
#     carriageway. Under the deck slab there are 5.8 m. Ramps are solid underneath; everything goes 7.5 m below
#     the piece's origin, so a raised piece still reaches the ground (the rest sinks into it).
#   L18 TowerHotel        20 x 20 m podium (8 m), 30 hotel floors with a bowed glass front, crown with a blank Sign.
#                         The drop-off canopy sticks 5.5 m out in front (-y). Top of the crown 114 m.
#   L19 PalaceGate        68 m wide: gate (8 m opening between two towers) and 30 m of garden wall each side at y 0..5;
#                         gardens behind to y 85 with palms, flower beds, and the palace with its tall tower (low detail).
# ======================================================================================================
COL.update({'flowerred': ((0.80, 0.08, 0.10), 0.0, 0.6), 'floweryellow': ((0.95, 0.70, 0.05), 0.0, 0.6)})

def ring_poly(bm, outer, inner, z0, z1):
    """A band between two matching outlines, closed."""
    O0 = [bm.verts.new((x, y, z0)) for x, y in outer]; O1 = [bm.verts.new((x, y, z1)) for x, y in outer]
    I0 = [bm.verts.new((x, y, z0)) for x, y in inner]; I1 = [bm.verts.new((x, y, z1)) for x, y in inner]
    n = len(outer)
    for k in range(n):
        j = (k+1) % n
        bm.faces.new((O0[k], O0[j], I0[j], I0[k])); bm.faces.new((O1[k], O1[j], I1[j], I1[k]))
        bm.faces.new((O0[k], O0[j], O1[j], O1[k])); bm.faces.new((I0[k], I0[j], I1[j], I1[k]))

def glazing(K, x0, x1, z0, z1, y=0.0, bars=1, door=False):
    """A modern window band on a -y face: frame, sunk pane, upright bars."""
    vring(K('Frames', 'trim'), x0, x1, z0, z1, y-.1, y, .1)
    quad(K('Glass', 'glass'), x0+.1, x1-.1, z0+.1, z1-.1, y-.04)
    for i in range(bars):
        x = x0 + (x1 - x0)*(i + 1)/(bars + 1); box(K('Frames', 'trim'), x-.04, x+.04, y-.08, y-.04, z0+.1, z1-.1)

# ---------------- L16 SidiGaberStation ----------------
def build_sidigaber():
    K = Kit('L16', 'SidiGaberStation')
    W = K('Walls', 'trim'); tr = K('RoofSlab', 'concrete')
    box(W, -20, 12, 0, 16, -.2, 7.0); box(W, 12, 20, 8, 16, -.2, 7.0)
    box(tr, -20, 12, -.6, 16, 7.0, 7.35); box(tr, 12, 20, 8, 16, 7.0, 7.35)
    box(K('Plinth', 'plinth'), -20, -6.7, -.05, 0, -.2, .5); box(K('Plinth', 'plinth'), -1.3, 12, -.05, 0, -.2, .5)
    for i in range(5):
        x0 = -19 + 6*i
        if i == 2: glazing(K, x0+.3, x0+5.7, 0, 3.4, 0, 3)                  # the doors
        else: glazing(K, x0+.3, x0+5.7, .6, 3.4, 0, 2)
        if i in (0, 4): glazing(K, x0+.3, x0+5.7, 5.0, 6.2, 0, 3)
    for x in (-4.9, -2.9): box(K('Handles', 'iron'), x, x+.08, -.12, -.04, .9, 1.5)
    sign_board(K, -12.6, 4.6, 5.05, 6.15, 0)
    box(K('Canopy', 'concrete'), -20, 12, -4.0, 0, 4.0, 4.3)
    box(K('CanopyEdge', 'seablue'), -20, 12, -4.08, -4.0, 4.0, 4.3)
    for i in range(6): bar(K('CanopyPosts', 'iron'), (-18.5 + 5.8*i, -3.5, 0), (-18.5 + 5.8*i, -3.5, 4.0), .09, 6)
    # clock tower block
    box(K('Tower', 'trim'), 12, 19.8, 0, 8, -.2, 18.0)
    box(tr, 11.8, 20, -.2, 8.2, 18.0, 18.3)
    for x in (13.2, 15.9, 18.6): box(K('TowerFins', 'seablue'), x-.2, x+.2, -.15, 0, 4.6, 13.4)
    glazing(K, 13.6, 18.2, 0, 3.2, 0, 1)
    clock(K, (15.9, 0, 0), (-1, 0, 0), (0, -1, 0), 15.6, 1.3)
    clock(K, (12, 4, 0), (0, -1, 0), (-1, 0, 0), 15.6, 1.3)
    K.flush()
    aim_part(K, 'Glass', lambda c, n: n.y < 0)
    return K.objs

# ---------------- L17 Flyover ----------------
FD = -7.5      # how far the supports go below a piece's origin
def fly_deck(K, lamp=1):
    box(K('Deck', 'asphalt'), -4.2, 4.2, 0, PL, -.7, 0)          # the one flat-topped slab cars drive on
    for i in range(int(PL)):
        k = K('Kerb', 'kerbblack' if i % 2 == 0 else 'kerbyellow')
        for s in (-1, 1):
            k.faces.new([k.verts.new(p) for p in ((s*3.9, i, 0), (s*3.9, i+1, 0), (s*3.9, i+1, .15), (s*3.9, i, .15))])
            k.faces.new([k.verts.new(p) for p in ((s*3.9, i, .15), (s*3.9, i+1, .15), (s*4.2, i+1, .15), (s*4.2, i, .15))])
    l = K('Lines', 'line')
    for s in (-1, 1): box(l, s*3.6-.06, s*3.6+.06, 0, PL, 0, .015)
    for j in range(4): box(l, -.06, .06, j*4+.75, j*4+3.25, 0, .015)
    for s in (-1, 1):
        box(K('Edge', 'concrete'), min(s*4.2, s*5.0), max(s*4.2, s*5.0), 0, PL, -.7, .8)
        r = K('Railing', 'iron')
        box(r, min(s*4.57, s*4.63), max(s*4.57, s*4.63), 0, PL, 1.04, 1.10)
        for j in range(8): sqbar(r, s*4.6, 1 + 2*j, .8, 1.04, .025)
    s = lamp; ir = K('Lamps', 'iron', 40)
    bar(ir, (s*4.85, 8, .8), (s*4.85, 8, 5.6), .06, 6)
    box(ir, min(s*3.4, s*4.85), max(s*3.4, s*4.85), 7.95, 8.05, 5.6, 5.7)
    box(K('Lamps', 'lens'), min(s*3.2, s*4.0), max(s*3.2, s*4.0), 7.8, 8.2, 5.45, 5.6)

def fly_finish(K, rise=0.0):
    K.flush()
    aim_part(K, 'Kerb', lambda c, n: n.z > 0 if abs(n.z) > .5 else n.x*c.x < 0)
    aim_tubes(K, 'Railing')
    if rise:
        for o in K.objs:
            for v in o.data.vertices:
                if v.co.z > FD + .1: v.co.z += rise * v.co.y / PL
    return K.objs

def build_fly_ramp(kid='L17a', name='FlyoverRamp', rise=1.5, lamp=1):
    K = Kit(kid, name)
    fly_deck(K, lamp)
    box(K('Fill', 'concrete'), -4.6, 4.6, 0, PL, FD, -.7)          # solid under a ramp
    for y in (4.0, 12.0):
        for s in (-1, 1): box(K('Fill', 'concrete'), min(s*4.6, s*4.75), max(s*4.6, s*4.75), y-.4, y+.4, FD, -.7)
    return fly_finish(K, rise)

def build_fly_ease(): return build_fly_ramp('L17c', 'FlyoverEase', 1.0, -1)

def build_fly_span():
    K = Kit('L17b', 'FlyoverSpan')
    fly_deck(K, -1)
    box(K('Pier', 'concrete'), -1.5, 1.5, 0, 1.2, FD, -1.7)
    box(K('PierCap', 'concrete'), -4.6, 4.6, 0, 1.2, -1.7, -.7)
    return fly_finish(K)

# ---------------- L18 TowerHotel ----------------
def build_towerhotel():
    K = Kit('L18', 'TowerHotel')
    PZ, FH, U = 8.0, 3.3, 30; ZR = PZ + FH*U
    def outline(p):
        R = 10.0 + p; a0, a1 = math.atan2(-6, -8), math.atan2(-6, 8)
        return [(R*math.cos(a0 + (a1 - a0)*i/6), 12 + R*math.sin(a0 + (a1 - a0)*i/6)) for i in range(7)] + [(8 + p, 19 + p), (-8 - p, 19 + p)]
    g0, g1 = outline(0), outline(.3)
    zprism(K('TowerGlass', 'towerglass', 25), g0, PZ, ZR)
    B = K('Bands', 'trim', 25)
    for k in range(U): ring_poly(B, g1, g0, PZ + FH*k + 2.4, PZ + FH*(k+1))
    ring_poly(B, g1, g0, ZR, ZR + 1.5)
    # podium: stone base, glazing, the entrance, a deep canopy on two posts for the drop-off
    box(K('Podium', 'stonecap'), -10, 10, 0, 20, -.2, PZ)
    box(K('Trim', 'trim'), -10, 10, -.2, 0, PZ-.4, PZ)
    for x0 in (-9.4, -5.6, 3.2, 7.0): glazing(K, x0, x0+2.4, .5, 3.6, 0, 1)
    for i in range(6): glazing(K, -9.2 + 3.2*i, -9.2 + 3.2*i + 2.4, 5.0, 6.9, 0, 1)
    vring(K('DoorFrame', 'iron'), -2.4, 2.4, 0, 3.4, -.12, 0, .12)
    quad(K('Glass2', 'glass'), -2.28, 2.28, .12, 3.28, -.05)
    box(K('DoorFrame', 'iron'), -.05, .05, -.1, -.05, .12, 3.28)
    box(K('Canopy', 'trim'), -7, 7, -5.5, 0, 4.2, 4.5)
    box(K('CanopyEdge', 'railteal'), -7, 7, -5.58, -5.5, 4.2, 4.5)
    for s in (-1, 1): bar(K('CanopyPosts', 'iron'), (s*6.4, -5.0, 0), (s*6.4, -5.0, 4.2), .12, 6)
    # crown: roof deck, a block with the blank name board, a wide cap, a mast with a red beacon
    box(K('RoofDeck', 'roofdeck'), -7.5, 7.5, 6.5, 18.5, ZR, ZR + .05)
    box(K('Crown', 'trim'), -6, 6, 8, 17, ZR + .05, ZR + 6.0)
    sign_board(K, -5.0, 5.0, ZR + 1.6, ZR + 4.8, 8)
    box(K('CrownCap', 'railteal'), -6.6, 6.6, 7.4, 17.6, ZR + 6.0, ZR + 6.5)
    lathe_z(K('Mast', 'iron', 40), [(.25, ZR + 6.5), (.15, ZR + 13.0)], 0, 12.5, 6)
    lathe_z(K('Beacon', 'beacon', 40), [(.15, ZR + 13.0), (.4, ZR + 13.3), (.4, ZR + 13.6), (.1, ZR + 14.0)], 0, 12.5, 6)
    K.flush()
    aim_part(K, 'Glass', lambda c, n: n.y < 0); aim_part(K, 'Glass2', lambda c, n: n.y < 0)
    return K.objs

# ---------------- L19 PalaceGate ----------------
def palm_simple(K, x, y, z0, h=7.0, lean=(.5, 0.0)):
    pts = [(x + lean[0]*t*t, y + lean[1]*t*t, z0 + h*t) for t in (0, .33, .66, 1)]
    sweep(K('PalmTrunks', 'palmtrunk', 50), pts, [.3, .24, .2, .17], 6)
    top = Vector(pts[-1]); fr = K('PalmFronds', 'frond', 60); up = Vector((0, 0, 1))
    for i in range(7):
        az = 2*math.pi*i/7 + x; hd = Vector((math.cos(az), math.sin(az), 0)); sd = Vector((-math.sin(az), math.cos(az), 0))
        rings = []
        for t, w in ((0, .12), (.35, .45), (.7, .38), (1, .06)):
            p = top + hd*(.24 + 3.0*t) + up*(.12 + 1.1*t - 1.9*t*t)
            rings.append([fr.verts.new(p - sd*w - up*.05), fr.verts.new(p + sd*w - up*.05), fr.verts.new(p + up*.1)])
        for a, b in zip(rings, rings[1:]):
            for q in range(3): fr.faces.new((a[q], a[(q+1) % 3], b[(q+1) % 3], b[q]))
        fr.faces.new(rings[0]); fr.faces.new(rings[-1])

def build_palacegate():
    K = Kit('L19', 'PalaceGate')
    S = K('Stone', 'wall'); tr = K('Trim', 'trim'); ir = K('Iron', 'iron')
    # gate: two towers with tile roofs, an arch between them wide enough for two lanes
    for s in (-1, 1):
        x0, x1 = min(s*4, s*9), max(s*4, s*9); cx = s*6.5
        box(S, x0, x1, 0, 5, -.2, 11.0)
        hring(tr, x0-.2, x1+.2, -.2, 5.2, 10.2, 10.6, .2)
        arch_win(K, cx, .6, 5.6, 7.6, 0, .2, 5, ('Dark', 'archdark'))
        arch_win(K, cx, .5, 1.6, 3.0, 0, .18, 4, ('Dark', 'archdark'))
        pyramid(K('Roofs', 'rooftile'), x0-.2, x1+.2, -.2, 5.2, 11.0, 14.5)
        bar(K('Finials', 'kerbyellow'), (cx, 2.5, 14.5), (cx, 2.5, 15.9), .06, 6)
    hw, zs, zt = 4.0, 4.5, 10.0
    span = [(-hw, zs)] + [(hw*math.cos(math.pi - math.pi*i/10), zs + hw*math.sin(math.pi*i/10)) for i in range(1, 10)] + [(hw, zs), (hw, zt), (-hw, zt)]
    face_prism(S, (0, 1, 0), (1, 0, 0), (0, -1, 0), span, -3, 0)
    box(tr, -4, 4, .8, 4.2, zt, zt + .4)
    face_prism(tr, (0, 1, 0), (1, 0, 0), (0, -1, 0), [(-2.6, zt+.4), (2.6, zt+.4), (0, zt+1.8)], -3, 0)
    # iron gate leaves, swung open into the gardens
    def leaf():
        g = K('Gates', 'iron')
        box(g, 0, 3.9, -.05, .05, .3, .42); box(g, 0, 3.9, -.05, .05, 4.3, 4.42); box(g, 0, .1, -.05, .05, .42, 4.3); box(g, 3.8, 3.9, -.05, .05, .42, 4.3)
        for i in range(1, 8): sqbar(g, 3.9*i/8, 0, .42, 4.3, .035)
    placed(K, Matrix.Translation((-3.9, 4.15, 0)) @ Matrix.Rotation(math.radians(80), 4, 'Z'), leaf)
    placed(K, Matrix.Translation((3.9, 4.15, 0)) @ Matrix.Rotation(math.radians(100), 4, 'Z'), leaf)
    # garden wall: low wall, piers with pointed caps, iron railing between them
    for s in (-1, 1):
        box(S, min(s*9, s*34), max(s*9, s*34), 0, .5, -.2, 1.0)
        box(tr, min(s*9, s*34), max(s*9, s*34), -.05, .55, 1.0, 1.12)
        for i in range(1, 6):
            px = s*(9 + 5*i - .4)
            box(K('Piers', 'wall'), px-.4, px+.4, -.15, .65, 1.12, 3.3); pyramid(tr, px-.5, px+.5, -.25, .75, 3.3, 3.8)
        for i in range(5):
            a, b = 9 + 5*i, 9 + 5*i + 4.2
            xa, xb = min(s*a, s*b), max(s*a, s*b)
            box(K('Railing', 'iron'), xa, xb, .22, .28, 1.5, 1.58); box(K('Railing', 'iron'), xa, xb, .22, .28, 2.8, 2.88)
            for j in range(8): sqbar(K('Railing', 'iron'), xa + (xb - xa)*(j + .5)/8, .25, 1.12, 3.1, .03)
    # gardens: lawn either side of the drive, flower beds, palms
    for s in (-1, 1): box(K('Lawn', 'grass'), min(s*4, s*34), max(s*4, s*34), 5, 85, -.2, .03)
    box(K('Lawn', 'grass'), -34, -9, .5, 5, -.2, .03); box(K('Lawn', 'grass'), 9, 34, .5, 5, -.2, .03)
    box(K('Drive', 'paving'), -4, 4, 0, 85, -.2, .03)
    for s in (-1, 1):
        for by in (12.0, 26.0):
            bx = s*10.0
            hring(K('BedKerb', 'stonecap'), bx-3, bx+3, by-2, by+2, .03, .3, .25)
            box(K('Beds', 'soil'), bx-2.75, bx+2.75, by-1.75, by+1.75, .03, .22)
            for j, look in enumerate(('flowerred', 'floweryellow', 'trim')):
                lathe_z(K('Flowers', look, 50), [(.55, .22), (.65, .5), (.3, .75)], bx - 1.6 + 1.6*j, by, 6)
        for py, ln in ((8.0, .5), (19.0, -.4), (33.0, .4)): palm_simple(K, s*16.0 + ln, py, .045, 7.0 + (py % 3)*.4, (s*.5, 0))
    # the palace, far behind: a long block with two rows of dark windows, a tile roof, a tall tower with a lookout
    P = K('Palace', 'wall')
    box(P, -30, 30, 62, 76, .03, 11.0)
    box(tr, -30, 30, 61.8, 62, 10.4, 10.8)
    frustum(K('PalaceRoof', 'rooftile'), 0, 69, 30.4, 7.4, 26, 3, 11.0, 14.0)
    pw = K('PalaceWindows', 'archdark')
    for i in range(12):
        x = -27.5 + 5*i
        if 14 < x < 24: continue
        box(pw, x-.7, x+.7, 61.94, 62, 1.5, 4.2); box(pw, x-.7, x+.7, 61.94, 62, 6.2, 8.8)
    box(P, 16, 22, 56, 62, .03, 34.0)
    hring(tr, 15.6, 22.4, 55.6, 62.4, 33.2, 34.0, .4)
    box(P, 15.2, 22.8, 55.2, 62.8, 34.0, 37.5)
    for ux in (0, 2.2, 4.4, 6.6):
        for uy in (0, 2.2, 4.4, 6.6):
            if ux in (0, 6.6) or uy in (0, 6.6): box(P, 15.2+ux, 15.2+ux+1.0, 55.2+uy, 55.2+uy+1.0, 37.5, 38.4)
    box(P, 17, 21, 57, 61, 37.5, 43.5)
    pyramid(K('PalaceRoof', 'rooftile'), 16.7, 21.3, 56.7, 61.3, 43.5, 48.0)
    for z in (8.0, 16.0, 24.0): box(pw, 18.4, 19.6, 55.94, 56, z, z + 2.6)
    box(pw, 18.2, 19.8, 56.94, 57, 39.0, 42.0)
    K.flush()
    outward_closed(K); aim_tubes(K, 'Railing'); aim_tubes(K, 'Gates')
    return K.objs

PIECES3 = (('L16', build_sidigaber), ('L17a', build_fly_ramp), ('L17b', build_fly_span), ('L17c', build_fly_ease), ('L18', build_towerhotel), ('L19', build_palacegate))
OFFS.update({'L16': (0, 0, 0), 'L17a': (40, 0, 0), 'L17b': (60, 0, 0), 'L17c': (80, 0, 0), 'L18': (110, 0, 0), 'L19': (180, 0, 0)})
WIDTH.update({'L16': 40.0, 'L18': 20.0, 'L19': 68.0})
FLY = ([('L17c', 0, 0, 0), ('L17a', 16, 1.0, 0), ('L17a', 32, 2.5, 0), ('L17a', 48, 4.0, 0), ('L17c', 64, 5.5, 0), ('L17b', 80, 6.5, 0), ('L17b', 96, 6.5, 0),
        ('L17c', 128, 5.5, 1), ('L17a', 144, 4.0, 1), ('L17a', 160, 2.5, 1), ('L17a', 176, 1.0, 1), ('L17c', 192, 0, 1)])

def render_city3():
    bpy.context.scene.render.image_settings.quality = 88
    need_batch1(); cull()
    if 'K02' not in KITS:
        context(0, 16); build_promenade()
    S, T, no = SIGNS, TOWER_SIGNS, ()
    # A: Sidi Gaber station on the left of a kit street; the flyover crosses the street at y = 44 (its pier on the median)
    clear_refs(); hide_originals(); context(-64, 112)
    YF, X0 = 16.0, -96.6
    for kid, s0, z, back in FLY: copy(kid, (X0 + s0, YF, z), H if back else -H)
    side_row(-1, -54, [('B02b', P('paintblue', 'shutterbrown', 'awnblue', 'signnavy2', 'awnblue'), S[0], no), ('B01a', P('paintsalmon', 'shuttergreen', sign='signgreen'), S[3], no),
                       ('L16', None, 'SIDI GABER', no)])
    side_row(-1, 24, [('B01b', P('paintochre', 'shuttergreen', sign='signgreen'), S[1], no), ('B02c', P('paintmint', 'shutterbrown', 'awnorange', 'signblack', 'awnorange'), S[11], no)])
    side_row(1, 24, [('B02b', P('paintcream', 'shutterblue', 'awnblue', 'signnavy2', 'awnblue'), S[13], no), ('B01a', P('paintmint', 'shutterbrown', sign='signred'), S[15], no)])
    show_refs(); taxi((4.3, 13, 0)); taxi((-14, YF - 2.0, 6.5), -H); dummy((-10.5, -10, .15), -H)
    shot('landmarks_city_v3_A_sidigaber.jpg', (38, -52, 22), (-24, 2, 3), lens=24)
    shot('landmarks_city_v3_A2_station_front.jpg', (9, -22, 2.6), (-20, -6, 6), lens=22)
    shot('landmarks_city_v3_A3_under_flyover.jpg', (4.6, -16, 2.6), (2, 16, 4.5), lens=22)
    # B: chase camera going up the flyover (the taxi is on the second ramp piece)
    for o in list(bpy.data.collections['REF'].objects):
        if o.name.startswith('REF_taxi'): bpy.data.objects.remove(o, do_unlink=True)
    for o in taxi((X0 + 34, YF - 2.0, 2.7), -H): o.rotation_euler = (math.atan(1.5/16), 0, -H)
    shot('landmarks_city_v3_B_flyover_drive.jpg', (X0 + 22, YF - 2.0, 4.6), (X0 + 70, YF - 1.0, 7.0), lens=22)
    # C: the tower hotel 300 m down the sea road, behind a street of batch 1 flats
    clear_refs(); hide_originals()
    y = -64
    while y < 380:
        copy('K01', (0, y, 0)); copy('K07', (-10.1, y, 0)); copy('K02', (11.1, y, 0))
        if int((y + 64)/16) % 2 == 0: copy('K04', (0, y, .14))
        y += 16
    ground(-300, 14.0, -300, 500, -.02, 'refground', 'REF_ground'); ground(14.1, 600, -400, 700, -1.2, 'refsea', 'REF_sea')
    row = [('B01b', P('paintochre', 'shuttergreen', sign='signgreen'), S[1]), ('B02b', P('paintblue', 'shutterbrown', 'awnblue', 'signnavy2', 'awnblue'), S[0]),
           ('B01c', P('paintsalmon', 'shutterteal', sign='signteal'), S[6]), ('B02a', P('paintsand', 'shuttergreen', 'awnyellow', 'signred', 'awnyellow'), S[7]),
           ('B01a', P('paintmint', 'shutterbrown', sign='signred'), S[3]), ('B02c', P('paintcream', 'shutterblue', 'awnorange', 'signblack', 'awnorange'), S[11]),
           ('B01c', P('paintblue', 'shutterbrown', sign='signred'), S[9]), ('B01b', P('paintwhite', 'shutterblue', sign='signblack'), S[14])]
    yy = -58.0; i = 0
    while yy < 290:
        kid, pp, tx = row[i % len(row)]; w = WIDTH[kid[:3]]
        inst(kid, (-12.1, yy + w/2, .15), H, pp, tx); yy += w; i += 1
    inst('L18', (-12.1, yy + 10, .15), H, None, 'SEA TOWER HOTEL'); yh = yy + 10; yy += 20
    for kid, pp, tx in row[:5]:
        w = WIDTH[kid[:3]]; inst(kid, (-12.1, yy + w/2, .15), H, pp, tx); yy += w
    show_refs(); taxi((4.3, yh - 300 + 12, 0))
    shot('landmarks_city_v3_C_towerhotel.jpg', (4.6, yh - 300, 3.0), (-8, yh, 42), lens=30)
    shot('landmarks_city_v3_C2_towerhotel_near.jpg', (16, yh - 55, 2.6), (-18, yh, 34), lens=18)
    # D: the palace gate at the east end of the sea road, from car height
    clear_refs(); hide_originals()
    for y in range(-72, 56, 16):
        copy('K01', (0, y, 0)); copy('K07', (-10.1, y, 0)); copy('K07', (10.1, y, 0))
    ground(-300, 300, -300, 500, -.02, 'refground', 'REF_ground')
    inst('L19', (0, 56, .15), 0)
    show_refs(); taxi((4.3, 2, 0)); dummy((-9.5, 40, .15), 0)
    shot('landmarks_city_v3_D_palacegate.jpg', (4.6, -10, 2.4), (0, 56, 9), lens=22)
    shot('landmarks_city_v3_D2_palacegate_air.jpg', (45, 5, 26), (0, 85, 6), lens=24)
    return 'rendered'

# ======================================================================================================
# BATCH 4: L20 Mall, L21 SportsClub, L22 MemorialPark.  -- batch4 build export render
# Origin of each: middle of the front edge at pavement level (z = 0 is the pavement top), front faces -y.
#   L20 Mall          70 m wide, 48 m deep: 0..8 forecourt with the drop-off lay-by (x -14..14, y 0..2.8, at road
#                     level), 8..48 the building (3 floors, 15 m, car park on the roof). The glass atrium stands
#                     forward (y 4..8) and carries the blank Sign; the car park ramp runs up the +x side.
#   L21 SportsClub    80 x 60 m: railing wall and gate (blank Sign on the gate beam) along the front, plain wall on the
#                     other three sides; clubhouse with terrace, pool with diving board, two fenced tennis courts, palms.
#   L22 MemorialPark  60 x 50 m: low edge wall with a 6 m gap in the middle of each side, cross paths, the white
#                     memorial in the middle (no text), flower beds, trees, palms, benches, lamps, a playground corner.
# ======================================================================================================
COL.update({'mallorange': ((0.90, 0.40, 0.05), 0.0, 0.5), 'courtgreen': ((0.08, 0.36, 0.20), 0.0, 0.7),
            'courtred': ((0.60, 0.22, 0.14), 0.0, 0.7), 'flame': ((0.98, 0.42, 0.04), 0.0, 0.3)})

def bench_simple(K):
    """Bench facing -y, its middle at the origin."""
    box(K('Benches', 'benchwood'), -.9, .9, -.25, .25, .4, .47); box(K('Benches', 'benchwood'), -.9, .9, .2, .27, .5, .95)
    for x in (-.8, .74): box(K('BenchLegs', 'iron'), x, x+.06, -.2, .27, 0, .4)

def kerb_run(K, pts):
    """Kerb stripes (upright face + top) for a lay-by: pts = (x0, y0, x1, y1, nx, ny, colour index) per block, the
    upright face on the line x0,y0 - x1,y1 and the top 0.3 m behind it (toward nx, ny)."""
    for x0, y0, x1, y1, nx, ny, i in pts:
        k = K('Kerb', 'kerbblack' if i % 2 == 0 else 'kerbyellow')
        k.faces.new([k.verts.new(p) for p in ((x0, y0, -.15), (x1, y1, -.15), (x1, y1, 0), (x0, y0, 0))])
        k.faces.new([k.verts.new(p) for p in ((x0, y0, 0), (x1, y1, 0), (x1 + nx*.3, y1 + ny*.3, 0), (x0 + nx*.3, y0 + ny*.3, 0))])

def layby(K, back_boxes):
    """The station's drop-off lay-by: asphalt at road level, x -14.3..14.3, y 0..3.1, kerb stripes on three sides."""
    fc = K('Forecourt', 'paving')
    for x0, x1, y0, y1 in back_boxes + [(-14.3, -14, 2.8, 3.1), (14, 14.3, 2.8, 3.1)]: box(fc, x0, x1, y0, y1, -.35, 0)
    box(K('LayBy', 'asphalt'), -14.3, 14.3, 0, 3.1, -.35, -.15)
    run = [(-14 + i, 2.8, -13 + i, 2.8, 0, 1, i) for i in range(28)]
    for s in (-1, 1): run += [(s*14, 2.8*i/3, s*14, 2.8*(i+1)/3, s, 0, i + 1) for i in range(3)]
    kerb_run(K, run)

def finish(K, tubes=()):
    """Flush, turn closed shapes outward, aim the loose faces: glass panes look -y, kerbs up / toward the lay-by, bars outward."""
    K.flush(); outward_closed(K)
    aim_part(K, 'Glass', lambda c, n: n.y < 0)
    aim_part(K, 'Kerb', lambda c, n: n.z > 0 if abs(n.z) > .5 else (n.y < 0 if abs(n.y) > .5 else n.x*c.x < 0))
    for t in tubes: aim_tubes(K, t)
    return K.objs

def tree_round(K, x, y, z0=.03, h=2.2, r=1.9):
    bar(K('TreeTrunks', 'palmtrunk', 50), (x, y, z0), (x, y, z0 + h), .22, 6)
    lathe_z(K('TreeCrowns', 'frond', 50), [(.22, z0 + h), (r*.85, z0 + h + .8), (r, z0 + h + 1.8), (r*.8, z0 + h + 2.8), (.3*r, z0 + h + 3.4)], x, y, 8)

# ---------------- L20 Mall ----------------
def build_mall():
    K = Kit('L20', 'Mall')
    YB, YE, ZR = 8.0, 48.0, 15.0
    shell(K('Walls', 'trim'), -35, 29, YB, YE, -.2, ZR, ZR + 1.0, .4)
    box(K('RoofPark', 'asphalt'), -34.6, 28.6, YB + .4, YE - .4, ZR, ZR + .05)
    for i in range(8):
        x = -30 + 7.6*i
        for y0 in (12.0, 37.0): box(K('ParkLines', 'line'), x-.07, x+.07, y0, y0 + 5, ZR + .05, ZR + .065)
    # the car park ramp up the +x side
    xprism(K('Ramp', 'concrete'), 29, 34.6, [(YB, 0), (YB, -.2), (YE, -.2), (YE, ZR), (44, ZR)])
    xprism(K('RampRoad', 'asphalt'), 29, 34.6, [(YB, 0), (44, ZR), (44, ZR + .05), (YB, .05)])
    box(K('RampRoad', 'asphalt'), 29, 34.6, 44, YE, ZR, ZR + .05)
    xprism(K('RampWall', 'trim'), 34.6, 35, [(YB, -.2), (YE, -.2), (YE, ZR + 1.0), (44, ZR + 1.0), (YB, 1.0)])
    # front: shop windows below, a blue fascia, then two rows of cladding panels and windows in turn
    bays = [(-35 + 5*i, -30 + 5*i) for i in range(5)] + [(10 + 4.75*i, 14.75 + 4.75*i) for i in range(4)]
    for i, (x0, x1) in enumerate(bays):
        glazing(K, x0 + .4, x1 - .4, .5, 4.0, YB, 2)
        for r, (z0, z1) in enumerate(((5.2, 9.4), (10.0, 14.2))):
            if (i + r) % 2 == 0: box(K('Panels', 'mallorange' if (i // 2 + r) % 2 == 0 else 'seablue'), x0 + .3, x1 - .3, YB - .12, YB, z0, z1)
            else: glazing(K, x0 + .8, x1 - .8, z0 + .8, z1 - .8, YB, 1)
    box(K('Fascia', 'seablue'), -35, -10, YB - .15, YB, 4.3, 4.9); box(K('Fascia', 'seablue'), 10, 29, YB - .15, YB, 4.3, 4.9)
    # atrium: a glass block with a white frame, dark glazing bars, doors, the big blank name board
    box(K('Atrium', 'glass'), -10, 10, 4, YB, -.2, 17.0)
    af = K('AtriumFrame', 'trim')
    box(af, -10, -9.5, 3.85, 4, 0, 17); box(af, 9.5, 10, 3.85, 4, 0, 17); box(af, -9.5, 9.5, 3.85, 4, 16.5, 17)
    box(K('AtriumFrame', 'trim'), -10.2, 10.2, 3.8, YB, 17.0, 17.3)
    ab = K('AtriumBars', 'iron')
    for x in (-6, -2, 2, 6): box(ab, x-.06, x+.06, 3.92, 4, 3.6 if abs(x) < 3 else .5, 12.0)
    for z in (4.5, 8.5): box(ab, -9.5, 9.5, 3.92, 4, z-.06, z+.06)
    vring(K('DoorFrame', 'iron'), -3.2, 3.2, 0, 3.6, 3.86, 4, .14)
    for x in (-1.6, 0, 1.6): box(K('DoorFrame', 'iron'), x-.04, x+.04, 3.9, 4, .14, 3.46)
    sign_board(K, -8.0, 8.0, 12.6, 15.8, 4)
    # curved canopy over the entrance, on two posts
    R, zc = 3.4, 2.3
    def arc(r): return [(4 - r*math.sin(math.radians(65*i/6)), zc + r*math.cos(math.radians(65*i/6))) for i in range(7)]
    xprism(K('Canopy', 'seablue', 40), -8, 8, arc(R) + arc(R - .15)[::-1])
    for s in (-1, 1): bar(K('CanopyPosts', 'iron'), (s*7.4, 1.3, 0), (s*7.4, 1.3, 3.9), .08, 6)
    layby(K, [(-35, -14.3, 0, YB), (14.3, 35, 0, YB), (-14.3, -10, 3.1, YB), (10, 14.3, 3.1, YB), (-10, 10, 3.1, 4)])
    return finish(K)

# ---------------- L21 SportsClub ----------------
def build_club():
    K = Kit('L21', 'SportsClub')
    Z = .03; tr = K('Trim', 'trim')
    box(K('Lawn', 'grass'), -39.5, 39.5, .5, 59.5, -.2, Z)
    # front: railing wall and the gate with its beam and blank board; plain wall round the other sides
    W = K('Wall', 'trim')
    for s in (-1, 1):
        box(W, min(s*4, s*40), max(s*4, s*40), 0, .5, -.2, .9)
        box(K('GatePillars', 'trim'), min(s*3, s*4), max(s*3, s*4), -.1, .9, -.2, 4.6)
        for i in range(6):
            a = 4 + 6*i; xa, xb = min(s*a, s*(a + 5.2)), max(s*a, s*(a + 5.2))
            box(K('Piers', 'trim'), min(s*(a + 5.2), s*(a + 6)), max(s*(a + 5.2), s*(a + 6)), -.1, .6, .9, 2.6)
            r = K('Railing', 'iron')
            box(r, xa, xb, .22, .28, 1.2, 1.28); box(r, xa, xb, .22, .28, 2.2, 2.28)
            for j in range(5): sqbar(r, xa + (xb - xa)*(j + .5)/5, .25, .9, 2.45, .03)
        box(W, min(s*39.5, s*40), max(s*39.5, s*40), .6, 60, -.2, 2.2)
    box(W, -39.5, 39.5, 59.5, 60, -.2, 2.2)
    box(K('GateBeam', 'trim'), -3, 3, .1, .7, 3.4, 4.6)
    sign_board(K, -2.6, 2.6, 3.6, 4.4, .1)
    pa = K('Paths', 'paving')
    box(pa, -3, 3, .5, 12, Z, Z + .02)
    box(pa, -36, -3, 9.5, 12, Z, Z + .02); box(pa, -8.5, -5.5, 29, 40, Z, Z + .02); box(pa, -38, 0, 40, 44, Z, Z + .02)
    # clubhouse: two floors, white, a terrace on posts with three umbrellas
    box(K('Clubhouse', 'trim'), -38, -12, 44, 56, Z, 7.6)
    box(K('ClubRoof', 'seablue'), -38.6, -11.4, 43.2, 56.4, 7.6, 7.9)
    for i in range(4):
        x0 = -37 + 6.2*i
        glazing(K, x0, x0 + 5.4, (Z + .1) if i == 2 else .6, 3.2, 44, 2); glazing(K, x0, x0 + 5.4, 4.6, 6.8, 44, 2)
    box(K('Terrace', 'concrete'), -38, -12, 40, 44, 3.7, 3.9)
    for x in (-37.5, -29, -21, -12.5): bar(K('TerracePosts', 'iron'), (x, 40.4, Z + .02), (x, 40.4, 3.7), .08, 6)
    tr_ = K('TerraceRail', 'iron'); box(tr_, -38, -12, 40.02, 40.08, 4.85, 4.92)
    for i in range(9): sqbar(tr_, -37.5 + 3.125*i, 40.05, 3.9, 4.85, .03)
    for x, look in ((-33, 'mallorange'), (-25, 'seablue'), (-17, 'trim')):
        bar(K('UmbrellaPoles', 'iron'), (x, 42, 3.9), (x, 42, 6.0), .04, 4)
        lathe_z(K('Umbrellas', look, 50), [(1.5, 6.0), (.06, 6.6)], x, 42, 8)
    # pool: paved deck, white edge, blue water with lane lines, a diving board
    box(K('PoolDeck', 'paving'), -37, -9, 13, 29, Z, .12)
    hring(K('PoolEdge', 'trim'), -35, -11, 15, 27, .12, .22, .5)
    box(K('Pool', 'poolwater'), -34.5, -11.5, 15.5, 26.5, .12, .17)
    for y in (18.25, 21.0, 23.75): box(K('PoolLanes', 'seablue'), -34, -12, y-.06, y+.06, .17, .18)
    box(K('DivingStand', 'trim'), -10.7, -9.9, 20.6, 21.4, .12, 1.3)
    box(K('DivingBoard', 'seablue'), -13.8, -9.9, 20.75, 21.25, 1.3, 1.4)
    # two tennis courts in one fenced yard
    ln = K('CourtLines', 'line')
    for cx in (10.5, 29.5):
        box(K('CourtGreen', 'courtgreen'), cx-8.5, cx+8.5, 12, 46, Z, Z + .03)
        box(K('CourtRed', 'courtred'), cx-5.5, cx+5.5, 17.1, 40.9, Z + .03, Z + .05)
        z0, z1 = Z + .05, Z + .06
        for x in (-5.5, -4.1, 4.04, 5.44): box(ln, cx + x, cx + x + .06, 17.1, 40.9, z0, z1)
        for y in (17.1, 22.57, 35.37, 40.84): box(ln, cx-5.5, cx+5.5, y, y + .06, z0, z1)
        box(ln, cx-.03, cx+.03, 22.6, 35.4, z0, z1)
        box(K('Nets', 'trim'), cx-5.94, cx+5.94, 28.98, 29.02, z0, 1.0)
        for s in (-1, 1): box(K('NetPosts', 'iron'), cx + s*6 - .06, cx + s*6 + .06, 28.94, 29.06, Z + .03, 1.1)
    fe = K('Fence', 'courtgreen')
    for i in range(7):
        x = 1 + 38*i/6
        for y in (11.0, 47.0): box(fe, x-.06, x+.06, y-.06, y+.06, Z, 3.2)
    for i in range(1, 6):
        y = 11 + 36*i/6
        for x in (1.0, 39.0): box(fe, x-.06, x+.06, y-.06, y+.06, Z, 3.2)
    for z in (1.6, 3.14):
        box(fe, 1, 39, 10.97, 11.03, z, z + .06); box(fe, 1, 39, 46.97, 47.03, z, z + .06)
        box(fe, .97, 1.03, 11, 47, z, z + .06); box(fe, 38.97, 39.03, 11, 47, z, z + .06)
    for px, py, ln_ in ((-30, 5.5, .5), (-14, 5.5, -.5), (-4.5, 34, .4), (-5, 52, -.4)): palm_simple(K, px, py, Z + .015, 7.2, (ln_, 0))
    return finish(K, ('Railing', 'TerraceRail'))

# ---------------- L22 MemorialPark ----------------
def build_park():
    K = Kit('L22', 'MemorialPark')
    Z, CY = .03, 25.0
    for s in (-1, 1):
        for y0, y1 in ((.5, 20.0), (30.0, 49.5)): box(K('Lawn', 'grass'), min(s*2.5, s*29.5), max(s*2.5, s*29.5), y0, y1, -.2, Z)
        for y0, y1 in ((20.0, 22.5), (27.5, 30.0)): box(K('Lawn', 'grass'), min(s*5, s*29.5), max(s*5, s*29.5), y0, y1, -.2, Z)
        box(K('Paths', 'paving'), min(s*5, s*29.5), max(s*5, s*29.5), 22.5, 27.5, -.2, Z)
        # low edge wall, open in the middle of every side
        ew = K('EdgeWall', 'stonecap')
        box(ew, min(s*3, s*30), max(s*3, s*30), 0, .5, -.2, .6); box(ew, min(s*3, s*30), max(s*3, s*30), 49.5, 50, -.2, .6)
        box(ew, min(s*29.5, s*30), max(s*29.5, s*30), .5, 22, -.2, .6); box(ew, min(s*29.5, s*30), max(s*29.5, s*30), 28, 49.5, -.2, .6)
    box(K('Paths', 'paving'), -2.5, 2.5, .5, 20.0, -.2, Z); box(K('Paths', 'paving'), -2.5, 2.5, 30.0, 49.5, -.2, Z)
    # the memorial: three steps, two pylons joined by an arch, a cap, a bowl with a flame. No text.
    M = K('Memorial', 'trim', 40)
    for i, h in enumerate((5.0, 3.8, 2.6)): box(M, -h, h, CY-h, CY+h, Z + .4*i if i else -.2, Z + .4*(i+1))   # the lowest step is also the ground under the memorial
    zb = Z + 1.2
    for s in (-1, 1): box(M, min(s*1.0, s*2.2), max(s*1.0, s*2.2), CY-1.0, CY+1.0, zb, 9.5)
    span = [(-1, 6.5)] + [(math.cos(math.pi - math.pi*i/6), 6.5 + math.sin(math.pi*i/6)) for i in range(1, 6)] + [(1, 6.5), (1, 9.5), (-1, 9.5)]
    face_prism(M, (0, CY-1.0, 0), (1, 0, 0), (0, -1, 0), span, -2.0, 0)
    box(M, -2.5, 2.5, CY-1.3, CY+1.3, 9.5, 9.9); box(M, -1.2, 1.2, CY-.9, CY+.9, 9.9, 11.0)
    lathe_z(K('Bowl', 'bronze', 40), [(.3, 11.0), (.9, 11.5), (.9, 11.62), (.75, 11.62), (.75, 11.5)], 0, CY, 8)
    lathe_z(K('Flame', 'flame', 50), [(.6, 11.5), (.45, 12.0), (.12, 12.7)], 0, CY, 6)
    # flower beds round the memorial, trees, palms, benches, lamps
    for sx in (-1, 1):
        for sy in (-1, 1):
            bx, by = sx*9.0, CY + sy*8.5
            hring(K('BedKerb', 'stonecap'), bx-2.5, bx+2.5, by-1.75, by+1.75, Z, .3, .25)
            box(K('Beds', 'soil'), bx-2.25, bx+2.25, by-1.5, by+1.5, Z, .22)
            for j, look in enumerate(('flowerred', 'floweryellow', 'trim')):
                lathe_z(K('Flowers', look, 50), [(.5, .22), (.6, .48), (.28, .7)], bx - 1.3 + 1.3*j, by, 6)
            tree_round(K, sx*23.0, CY + sy*7.5, Z); palm_simple(K, sx*6.5, CY + sy*17.0, Z + .015, 7.2, (sx*.4, 0))
    for x, y in ((-22, 42), (-12, 44), (12, 44), (22, 42), (-24, 8), (-13, 6)): tree_round(K, x, y, Z, 2.0 + (x % 3)*.2, 1.7 + (y % 4)*.1)
    for ang, px, py in ((270, -10, 28.3), (270, 10, 28.3), (90, -10, 21.7), (90, 10, 21.7), (0, -3.3, 38), (180, 3.3, 38)):
        placed(K, face_M(ang, px, py) @ Matrix.Translation((0, 0, Z)), lambda: bench_simple(K))
    for x, y in ((-3.2, 8), (3.2, 8), (-3.2, 42), (3.2, 42), (-18, 28.2), (18, 28.2)): post_lamp(K, x, y, Z)
    # playground corner (front right): soft floor, slide, swings, seesaw
    box(K('PlayFloor', 'tile'), 14, 28, 3, 17, Z, Z + .04); z0 = Z + .04
    box(K('PlayRed', 'flowerred'), 16.2, 17.0, 5.2, 6.0, z0, 1.5); box(K('PlayBlue', 'seablue'), 16.0, 17.2, 5.0, 6.2, 1.5, 1.6)
    strip(K('PlayYellow', 'floweryellow'), 17.2, 1.6, 20.6, z0 + .25, 5.2, 6.0, .1)
    strip(K('PlayBlue', 'seablue'), 15.0, z0 + .1, 16.0, 1.6, 5.3, 5.9, .1)
    for s in (-1, 1): box(K('PlayRed', 'flowerred'), 16.0, 17.2, 5.6 + s*.6 - .03, 5.6 + s*.6 + .03, 1.6, 2.3)
    sw = K('PlayBlue', 'seablue')
    for x in (17.0, 21.0):
        for s in (-1, 1): bar(sw, (x, 11.0 + s*1.0, z0 + .03), (x, 11.0, 2.5), .06, 4)
    bar(sw, (17.0, 11.0, 2.5), (21.0, 11.0, 2.5), .06, 4)
    ch = K('SwingChains', 'iron')
    for x in (18.2, 19.8):
        box(K('PlayRed', 'flowerred'), x-.25, x+.25, 10.85, 11.15, .55, .6)
        for s in (-1, 1): sqbar(ch, x + s*.22, 11.0, .6, 2.44, .015)
    pyramid(K('PlayBlue', 'seablue'), 23.6, 24.4, 13.6, 14.4, z0, .6)
    d = Vector((1, 0, .16)).normalized()
    obox(K('PlayYellow', 'floweryellow'), (24.0, 14.0, .64), d*1.9, (0, .15, 0), Vector((-d.z, 0, d.x))*.04)
    return finish(K, ('SwingChains',))

PIECES4 = (('L20', build_mall), ('L21', build_club), ('L22', build_park))
OFFS.update({'L20': (0, 0, 0), 'L21': (100, 0, 0), 'L22': (200, 0, 0)})
WIDTH.update({'L20': 70.0, 'L21': 80.0, 'L22': 60.0})
LABELS.update({'L20': 'SEA BREEZE MALL', 'L21': 'SUNNY SPORTS CLUB'})

def render_city4():
    bpy.context.scene.render.image_settings.quality = 88
    need_batch1(); cull()
    view_one('landmarks_city_v4_A_mall.jpg', 'L20', (44, -62, 22), (-34, 2, 6), 24, -112, 128)
    view_one('landmarks_city_v4_A2_mall_front.jpg', 'L20', (7, -18, 2.6), (-22, 0, 7), 20, -112, 128)
    view_one('landmarks_city_v4_B_club.jpg', 'L21', (40, -66, 40), (-42, 0, 0), 24, -112, 128)
    view_one('landmarks_city_v4_B2_club_gate.jpg', 'L21', (7, -14, 2.6), (-20, 0, 3), 20, -112, 128)
    view_one('landmarks_city_v4_C_park.jpg', 'L22', (34, -50, 26), (-36, 0, 1), 24, -112, 128)
    view_one('landmarks_city_v4_C2_park_road.jpg', 'L22', (6, -22, 2.6), (-36, 2, 4), 20, -112, 128)
    # D: chase camera; the mall and the club side by side on the left, building-kit pieces round them
    clear_refs(); hide_originals(); context(-64, 260)
    S, T, no = SIGNS, TOWER_SIGNS, ()
    left = [('B01b', P('paintochre', 'shuttergreen', sign='signgreen'), S[1], no), ('B02b', P('paintblue', 'shutterbrown', 'awnblue', 'signnavy2', 'awnblue'), S[0], no),
            ('L20', None, LABELS['L20'], no), ('L21', None, LABELS['L21'], no),
            ('B03b', P('paintpearl'), T[3], no), ('B01c', P('paintblue', 'shutterbrown', sign='signred'), S[6], no), ('K03', None, None, no)]
    right = [('B02c', P('paintterracotta', 'shuttergrey', 'awnyellow', 'signblack', 'signteal'), S[8], no), ('B01a', P('paintmint', 'shutterbrown', sign='signred'), S[15], no),
             ('B03a', P('paintbeige'), T[1], no), ('B02a', P('paintmint', 'shutterbrown', 'awnred', 'signred', 'awnred'), S[2], no),
             ('B01b', P('paintsand', 'shuttergreen', sign='signred'), S[5], no), ('K03', None, None, no),
             ('B02b', P('paintcream', 'shutterblue', 'awnblue', 'signnavy2', 'awnblue'), S[13], no), ('B01c', P('paintmint', 'shutterbrown', sign='signteal'), S[0], no),
             ('B03c', P('paintbeige'), T[1], no), ('B02a', P('paintcream', 'shutterteal', 'awnorange', 'signred', 'awnorange'), S[3], no),
             ('B01a', P('paintsalmon', 'shuttergreen', sign='signgreen'), S[4], no), ('B03b', P('paintconcrete'), T[2], no), ('K03', None, None, no),
             ('B01b', P('paintterracotta', 'shuttergrey', sign='signblack'), S[6], no), ('B02c', P('paintochre', 'shutterteal', 'awnred', 'signred', 'awnred'), S[12], no)]
    side_row(-1, -58, left); side_row(1, -54, right)
    for yy in (-44, 12, 40, 74, 112, 150): copy('K05', (8.9, yy, .15))
    show_refs(); taxi((4.3, -40, 0)); dummy((-10.5, -24, .15), -H); dummy((10.2, -20, .15), H)
    sun(270); bpy.context.scene.view_settings.exposure = .45
    shot('landmarks_city_v4_D_street.jpg', (4.6, -51, 3.0), (-6, 16, 6.5), lens=18)
    shot('landmarks_city_v4_D2_street_club.jpg', (4.6, 22, 3.0), (-14, 80, 4.0), lens=18)
    sun(None); bpy.context.scene.view_settings.exposure = 0
    return 'rendered'

if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['build']
    import json
    batch = 4 if 'batch4' in args else 3 if 'batch3' in args else 2 if 'batch2' in args else 1
    res = build_city(batch)
    for k, q in res.items():
        print('QA %s tris=%d parts=%d size_m=%s lo=%s hi=%s pen=%s bad=%s extra=%s normals=%s' % (
            k, q['tris'], q['parts'], [round(h - l, 2) for l, h in zip(q['lo'], q['hi'])], q['lo'], q['hi'], q['pen'], q['bad_names'], q['extra'], q['normals']))
        if 'parts' in args: print('   ', json.dumps(q['parts_tris']))
    if 'export' in args:   # before the render, which adds kit context pieces
        stem = OUT + 'landmarks_city_v%d' % batch
        print(export_city(stem + '.fbx'))
        bpy.ops.wm.save_as_mainfile(filepath=stem + '.blend')
        if os.path.exists(stem + '.blend1'): os.remove(stem + '.blend1')
    if 'render' in args: print({1: render_city, 2: render_city2, 3: render_city3, 4: render_city4}[batch]())
