"""Alexandria car generator v5 (2026-11-21, owner approved the chunky Saloon v5: "Yes, do all cars"): copy of
alexandria_cars.py with the toy look: round shoulders, domed roofs, big black arch flares on every car, thick rounded
bumpers, big lamps, big checkers and roof sign, bigger rims (tyres +4.4% visual, wheel centres and axles unchanged),
shorter overhangs, bold colours and one signature detail per car. Part names (<ID>_<Group>__<look>) are unchanged.
Set ONLY = ['C02', ...] before exec to build a subset; no renders here (alexandria_cars_v5_review.py does them).
Alexandria car generator. Run inside Blender (unrestricted): exec(open(path).read(), ns); ns['RESULT'].
One spec dict per car -> a finished car, merged to one mesh per colour, named <ID>_<Part>__<look> for the Studio rigger.
Units: metres, +y forward, +x right, +z up. Export scale SCALE studs per metre (4.0: sized up from 3.6 so a Roblox driver sits with head room).
"""
import bpy, bmesh, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = "<vault>/06 Attachments/alexandria/"
COL = {  # rgb, metallic, roughness (render only; Studio colours come from the rigger palette)
    'yellow': ((0.95, 0.60, 0.02), 0.0, 0.30), 'black': ((0.02, 0.02, 0.025), 0.0, 0.35),
    'glass': ((0.22, 0.42, 0.52), 0.0, 0.10), 'chrome': ((0.82, 0.83, 0.85), 0.45, 0.25),
    'tyre': ((0.03, 0.03, 0.035), 0.0, 0.85), 'lens': ((0.98, 0.95, 0.80), 0.0, 0.15),
    'red': ((0.75, 0.04, 0.03), 0.0, 0.25), 'orange': ((0.98, 0.20, 0.0), 0.0, 0.25),
    'teal': ((0.0, 0.50, 0.55), 0.0, 0.30), 'trim': ((0.10, 0.09, 0.085), 0.0, 0.7),
    'seat': ((0.50, 0.33, 0.18), 0.0, 0.7), 'white': ((0.92, 0.92, 0.90), 0.0, 0.4),
    'blue': ((0.02, 0.25, 0.90), 0.0, 0.3), 'green': ((0.05, 0.55, 0.15), 0.0, 0.3),
    'silver': ((0.58, 0.60, 0.64), 0.4, 0.3), 'navy': ((0.02, 0.05, 0.18), 0.0, 0.3),
    'sand': ((0.85, 0.55, 0.18), 0.0, 0.5), 'purple': ((0.38, 0.06, 0.75), 0.0, 0.3), 'lime': ((0.35, 0.80, 0.04), 0.0, 0.3),
    'wood': ((0.45, 0.22, 0.08), 0.0, 0.6), 'coral': ((0.98, 0.30, 0.18), 0.0, 0.3), 'sky': ((0.05, 0.50, 0.98), 0.0, 0.3),
    'pink': ((0.95, 0.10, 0.50), 0.0, 0.3),
}
PRE = ''
SCALE = 4.0
ONLY = globals().get('ONLY')
for o in list(bpy.data.objects):
    if any(c.name == 'Cars5' for c in o.users_collection): bpy.data.objects.remove(o, do_unlink=True)
for m in list(bpy.data.meshes):
    if m.users == 0: bpy.data.meshes.remove(m)
C = bpy.data.collections.get('Cars5') or bpy.data.collections.new('Cars5')
if C.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(C)

def mat(k):
    m = bpy.data.materials.get('CAR5M_' + k) or bpy.data.materials.new('CAR5M_' + k)
    c, me, ro = COL[k]
    m.diffuse_color = (c[0], c[1], c[2], 1); m.metallic = me; m.roughness = ro
    return m

def sharpen(bm, deg):
    for f in bm.faces: f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2: e.smooth = e.calc_face_angle() < math.radians(deg)

def finish(bm, name, look, group=None, deg=35, recalc=True):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    if recalc: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    sharpen(bm, deg)
    me = bpy.data.meshes.new(PRE + name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(PRE + name, me); C.objects.link(ob); me.materials.append(mat(look))
    ob['look'] = look; ob['group'] = group or name
    return ob

def apply_mods(ob, deg=35):
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    bm = bmesh.new(); bm.from_mesh(me); sharpen(bm, deg); bm.to_mesh(me); bm.free()
    old = ob.data; nm = old.name; ob.modifiers.clear(); ob.data = me; bpy.data.meshes.remove(old); me.name = nm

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

def tube(bm, a, b, r, n=8):
    a, b = Vector(a), Vector(b); d = (b - a).normalized()
    t = Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0))
    u = d.cross(t).normalized(); v = d.cross(u)
    rings = [[bm.verts.new(p + (u*math.cos(2*math.pi*i/n) + v*math.sin(2*math.pi*i/n))*r) for i in range(n)] for p in (a, b)]
    for i in range(n):
        j = (i+1) % n; bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[1])

def mtube(bm, a, b, r, n=8):
    tube(bm, a, b, r, n); tube(bm, (-a[0], a[1], a[2]), (-b[0], b[1], b[2]), r, n)

def lathe(bm, prof, yc, zc, n=20, closed=False, a0=0.0, a1=2*math.pi):
    """Revolve an (x, radius) profile about the x axis through (yc, zc)."""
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

def cr(p0, p1, p2, p3, t):
    return 0.5*((2*p1) + (-p0+p2)*t + (2*p0-5*p1+4*p2-p3)*t*t + (-p0+3*p1-3*p2+p3)*t*t*t)

def body_ring(bm, y, w, zb, zt, crown, K=4, rt=.07, rb=.05):
    pts = []
    def arc(cx, cz, r, d0):
        for k in range(K + 1):
            a = math.radians(d0 + 90*k/K); pts.append((cx + r*math.cos(a), cz + r*math.sin(a)))
    arc(w-rb, zb+rb, rb, -90); arc(w-rt, zt-rt, rt, 0); pts.append((0, zt + crown))
    arc(-(w-rt), zt-rt, rt, 90); arc(-(w-rb), zb+rb, rb, 180)
    return [bm.verts.new((x, y, z)) for x, z in pts]

ROUND_T, ROUND_B = .26, .12   # toy look: round shoulders and sills (v3 .17 / .09)
SINK = .08   # glass base sunk under the round shoulder, so no gap shows the cabin

def body(S, look):
    KEY, SUB = S['keys'], S['sub']
    st = []
    for i in range(len(KEY) - 1):
        k0, k1, k2, k3 = KEY[max(i-1, 0)], KEY[i], KEY[i+1], KEY[min(i+2, len(KEY)-1)]
        for s in range(SUB[i]):
            t = s / SUB[i]
            st.append((k1[0] + (k2[0]-k1[0])*t,) + tuple(cr(k0[c], k1[c], k2[c], k3[c], t) for c in (1, 2, 3)))
    st.append(KEY[-1])
    f0, f1 = S['flat']
    bm = bmesh.new()
    rings = [body_ring(bm, *s, crown=S.get('crown', .04)*min(1.0, max(s[0]-f1, f0-s[0], 0.0)/.3),
                       rt=min(ROUND_T, (s[3]-s[2])*.45, s[1]*.45), rb=min(ROUND_B, (s[3]-s[2])*.3, s[1]*.3)) for s in st]   # rounder shoulders (polish)
    for a, b in zip(rings, rings[1:]):
        n = len(a)
        for i in range(n): bm.faces.new((a[i], a[(i+1) % n], b[(i+1) % n], b[i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])
    ob = finish(bm, 'Body', look, 'Paint', 30)
    bm = bmesh.new()
    for hw, y0, y1, z0 in S['tubs']: box(bm, -hw, hw, y0, y1, z0, 2.4)
    for (yc, wr, x0, x1) in S['_wheels']:
        if S.get('arch'):
            cyl(bm, 'x', (yc, wr), S['arch'], x0 - .11, x1 + .2, 28); cyl(bm, 'x', (yc, wr), S['arch'], -x1 - .2, -x0 + .11, 28)
    cut = finish(bm, 'Cutter', 'black')
    md = ob.modifiers.new('cut', 'BOOLEAN'); md.operation = 'DIFFERENCE'; md.object = cut; md.solver = 'EXACT'
    try: md.use_self = True
    except Exception: pass
    apply_mods(ob, 30)
    bpy.data.objects.remove(cut, do_unlink=True)

def gring(hw, y0, y1, r, z, pillars, K=4):
    pts, tags = [], []
    side = lambda f: (y0 + r) + ((y1 - r) - (y0 + r))*f
    fr = [(0.0, 'gS')]
    for a, b in pillars: fr += [(a, 'B'), (b, 'gS')]
    def arc(cx, cy, d0):
        for k in range(K):
            a = math.radians(d0 + 90*k/K); pts.append((cx + r*math.cos(a), cy + r*math.sin(a))); tags.append('P')
    for f, t in fr: pts.append((hw, side(f))); tags.append(t)
    arc(hw-r, y1-r, 0)
    pts.append((hw-r, y1)); tags.append('gF'); pts.append((0, y1 + .03)); tags.append('gF')
    arc(-(hw-r), y1-r, 90)
    rev = [(1.0, 'gS')]
    for a, b in reversed(pillars): rev += [(b, 'B'), (a, 'gS')]
    for f, t in rev: pts.append((-hw, side(f))); tags.append(t)
    arc(-(hw-r), y0+r, 180)
    pts.append((-(hw-r), y0)); tags.append('gR'); pts.append((0, y0 - .02)); tags.append('gR')
    arc(hw-r, y0+r, 270)
    return [(x, y, z) for x, y in pts], tags

def greenhouse(S, look, roof_look):
    P = S.get('pillars', [])
    G = [gring(*g, P) for g in S['gh']]
    G[0] = ([(x, y, z - SINK) for x, y, z in G[0][0]], G[0][1])
    zb, zm, zt = S['gh'][0][4] - SINK, S['gh'][1][4], S['gh'][2][4]
    cy = (S['gh'][2][1] + S['gh'][2][2]) / 2
    G.append(([(x*.93, cy + (y-cy)*.95, zt + .005) for x, y, z in G[2][0]], G[2][1]))   # dome shoulder
    G.append(([(x*.76, cy + (y-cy)*.80, zt + .04) for x, y, z in G[2][0]], G[2][1]))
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
    for bmx, name, lk, grp, th in ((bg, 'Glass', 'glass', 'Glass', .012), (bp, 'Pillars', look, 'Paint', .045), (br, 'Roof', roof_look, 'Roof', .06)):
        ob = finish(bmx, name, lk, grp, 35, recalc=False)
        md = ob.modifiers.new('s', 'SOLIDIFY'); md.thickness = th; md.offset = -1
        apply_mods(ob, 35)
        for v in ob.data.vertices:  # keep the slanted shells on their seat planes
            v.co.z = max(v.co.z, zm) if name == 'Roof' else min(max(v.co.z, zb), zm)

def wheel(nm, sx, yc, wr, x0, x1):
    ri, wo = wr * .78, wr * 1.044   # bigger rims; tyre +4.4% round the same centre (sits ~1.5 cm into the road)
    bm = bmesh.new()
    lathe(bm, [(sx*x, r) for x, r in ((x0, ri), (x0, wo-.035), (x0+.03, wo), (x1-.03, wo), (x1, wo-.035), (x1, ri))], yc, wr, 24, closed=True)
    finish(bm, 'Tyre' + nm, 'tyre', 'Tyre' + nm, 40)
    bm = bmesh.new()
    lathe(bm, [(sx*x, r) for x, r in ((x0+.04, 0), (x0+.04, ri), (x1-.008, ri), (x1-.008, ri-.035), (x1-.038, ri-.055), (x1-.038, ri*.5), (x1-.002, ri*.42), (x1+.012, ri*.25), (x1+.016, 0))], yc, wr, 24)
    finish(bm, 'Rim' + nm, 'chrome', 'Rim' + nm, 40)

def seats(S):
    bm = bmesh.new(); zf = S['tubs'][0][3]; top = S['seat_top']
    for kind, yc, hw in S['rows']:
        if kind == 'pair':
            for x0, x1 in ((.10, hw), (-hw, -.10)):
                box(bm, x0, x1, yc-.21, yc+.21, zf, zf+.10, .02); box(bm, x0, x1, yc-.31, yc-.21, zf, top, .02)
                box(bm, x0+.13, x1-.13, yc-.30, yc-.22, top, top+.14, .02)
        else:
            box(bm, -hw, hw, yc-.18, yc+.20, zf, zf+.10, .02); box(bm, -hw, hw, yc-.27, yc-.18, zf, top-.03, .02)
    finish(bm, 'Seats', S.get('seat_look', 'seat'), 'Seats')
    hw, y0, y1, z0 = S['dash_tub']
    bm = bmesh.new(); box(bm, -(hw-.02), hw-.02, y1-.24, y1-.01, z0, S['dash_top'], .03); finish(bm, 'Dash', 'trim', 'Trim')
    sx, sy, sz = S['wheel_pos']
    bm = bmesh.new()
    lathe(bm, [(.018*math.cos(a), .17 + .018*math.sin(a)) for a in [2*math.pi*i/6 for i in range(6)]], 0, 0, 16, closed=True)
    for v in bm.verts: v.co = Vector((v.co.y + sx, v.co.x + sy, v.co.z + sz))
    cyl(bm, 'y', (sx, sz), .02, sy + .02, y1 - .24, 8)
    finish(bm, 'SteeringWheel', 'black', 'Dark')

def build_car(S):
    global PRE
    PRE = S['id'] + '_'
    L = S['paint']; bumper = S.get('bumper', 'chrome')
    yR, wR, zbR, ztR = S['keys'][0]; yF, wF, zbF, ztF = S['keys'][-1]
    wm = S['wmid']; belt = S['belt']
    wr, tw, wx = S.get('wr', .34), S.get('tw', .22), S.get('wx', wm + .02)
    S['_wheels'] = [(S['axF'], wr, wx - tw, wx), (S['axR'], wr, wx - tw, wx)]
    body(S, L)
    greenhouse(S, L, S.get('roof', L))
    for nm, sx, yc in (('FL', -1, S['axF']), ('FR', 1, S['axF']), ('RL', -1, S['axR']), ('RR', 1, S['axR'])):
        wheel(nm, sx, yc, wr, wx - tw, wx)
    if S.get('flares', True):   # big black flares on every car (toy look)
        bm = bmesh.new()
        for yc in (S['axF'], S['axR']):
            for sx in (1, -1):
                lathe(bm, [(sx*(wm-.02), S['arch']), (sx*(wm+.08), S['arch']), (sx*(wm+.08), S['arch']+.10), (sx*(wm-.02), S['arch']+.10)], yc, wr, 16, closed=True, a0=0, a1=math.pi)
        finish(bm, 'Flares', 'black', 'Dark', 40)
    # ---- front ----
    hF = ztF - zbF; zl = zbF + hF*.56; style = S.get('front', 'rect')
    chrome, lens, dark, orange = bmesh.new(), bmesh.new(), bmesh.new(), bmesh.new()
    if style == 'round2': xs, rr = [wF-.19, wF-.44], .12
    elif style == 'round1': xs, rr = [wF-.26], .17   # big toy lamps
    else: xs, rr = [], 0
    for x in xs:
        for s in (1, -1):
            cyl(chrome, 'y', (s*x, zl), rr, yF, yF+.022, 16); cyl(lens, 'y', (s*x, zl), rr*.82, yF+.022, yF+.036, 16)
    if style == 'rect':
        mbox(lens, wF-.40, wF-.07, yF, yF+.016, zl-.07, zl+.07, .02); inner = wF - .46
    else: inner = min(xs) - rr - .04
    box(dark, -inner, inner, yF, yF+.015, zbF + hF*.30, zbF + hF*.80)
    if S.get('grille_bars', True):
        for f in (.42, .55, .68): box(chrome, -(inner-.02), inner-.02, yF+.015, yF+.028, zbF + hF*f - .010, zbF + hF*f + .010)
    if hF > .2: mbox(orange, wF-.36, wF-.24, yF, yF+.014, zbF+.065, zbF+.10)
    # ---- rear ----
    hR = ztR - zbR
    red = bmesh.new(); mbox(red, wR-.30, wR-.06, yR-.016, yR, zbR + hR*.50, zbR + hR*.84, .006)
    mbox(orange, wR-.30, wR-.06, yR-.014, yR, zbR + hR*.38, zbR + hR*.50)
    plates = bmesh.new()
    if bumper:
        bf, br_ = bmesh.new(), None
        box(bf, -(wF+.10), wF+.10, yF-.12, yF+.13, zbF-.12, zbF+.14, .10); box(bf, -(wR+.10), wR+.10, yR-.13, yR+.12, zbR-.12, zbR+.14, .10)   # thick rounded toy bumpers
        finish(bf, 'Bumpers', bumper if bumper != 'paint' else L, 'Bumper')
        box(plates, -.17, .17, yF+.13, yF+.14, zbF-.045, zbF+.035); box(plates, -.17, .17, yR-.14, yR-.13, zbR-.045, zbR+.035)
    else:
        box(plates, -.17, .17, yF, yF+.012, zbF+.01, zbF+.09); box(plates, -.17, .17, yR-.012, yR, zbR+.04, zbR+.12)
    if S.get('boot_handle', True): box(chrome, -.10, .10, yR-.016, yR, zbR + hR*.62, zbR + hR*.62 + .03, .006)
    cyl(chrome, 'y', (.50, zbR-.15), .028, yR-.15, yR+.09, 10)
    # ---- sides ----
    d0, d1 = S['axR'] + S.get('arch', .4) + .06, S['axF'] - S.get('arch', .4) - .06
    zs0, zs1 = S['keys'][len(S['keys'])//2][2] + .03, belt - .075
    b0 = zs0 + (zs1 - zs0)*.42
    for y in S['doors']:
        mbox(dark, wm, wm+.0025, y-.006, y+.006, zs0, b0-.035); mbox(dark, wm, wm+.0025, y-.006, y+.006, b0+.12, zs1)
    for y0, y1 in S.get('handles', []): mbox(chrome, wm, wm+.026, y0, y1, zs1-.075, zs1-.045, .008)
    my = S['mirror_y']
    mir = bmesh.new(); mbox(mir, wm, wm+.05, my+.04, my+.09, belt-.07, belt-.03); mbox(mir, wm+.05, wm+.18, my, my+.10, belt-.09, belt+.06, .02)
    finish(mir, 'Mirrors', L, 'Paint')
    # ---- look pass v3 (2026-11-15, owner: more real detail): the lines a kid draws on a car. Boxes and thin tubes only. ----
    if S.get('v3', True):
        sill = S['keys'][len(S['keys'])//2][2]
        mbox(dark, wm-.012, wm+.014, d0-.03, d1+.03, sill-.005, sill+.07, .01)          # rocker strip between the wheels
        if len(S['doors']) > 1: mbox(dark, wm, wm+.0025, min(S['doors']), max(S['doors']), zs0, zs0+.012)   # the doors' bottom edge
        ghw, gy0, gy1, gr, gz = S['gh'][0]
        mbox(dark, ghw, ghw+.014, gy0+gr, gy1-gr, gz-.006, gz+.024)                       # window rubber along the belt
        if not S.get('flares') and S.get('arch') and S.get('lips', True):                                         # a lip round every wheel arch
            lip = bmesh.new()
            for yc in (S['axF'], S['axR']):
                for sx in (1, -1):
                    lathe(lip, [(sx*(wm-.01), S['arch']-.012), (sx*(wm+.022), S['arch']-.012), (sx*(wm+.022), S['arch']+.03), (sx*(wm-.01), S['arch']+.03)], yc, wr, 10, closed=True, a0=0, a1=math.pi)
            finish(lip, 'ArchLips', 'black', 'Dark', 40)
        (wb, wy0, wy1, wr_, wz0), (wt, _, wy1t, _, wz1) = S['gh'][0], S['gh'][1]         # two wipers resting on the windscreen
        def wscr(f): return wy1 + (wy1t - wy1)*f + .028, wz0 + (wz1 - wz0)*f + .012
        for xa, xb in ((.34, .04), (-.06, -.36)):
            (ya, za), (yb, zb_) = wscr(.03), wscr(.42)
            tube(dark, (xa, ya, za), (xb, yb, zb_), .011, 5)
        if style == 'rect': mbox(chrome, wF-.40, wF-.05, yF, yF+.009, zl-.062, zl+.062, .006)   # a bright surround behind each headlight
        mbox(lens, wR-.43, wR-.33, yR-.014, yR, zbR + hR*.50, zbR + hR*.68)               # reversing lights
        zt3 = S['gh'][2][4] + .03
        tube(dark, (S['gh'][2][0]*.7, S['gh'][2][1]+.12, zt3), (S['gh'][2][0]*.7, S['gh'][2][1]-.16, zt3+.42), .008, 5)   # aerial
    # ---- taxi livery: separate parts so one model serves taxi and traffic ----
    if S.get('livery', True):
      lv = bmesh.new(); n = int((d1 - d0) / .12)   # big checkers read at phone size (v3 .084 x .06)
      for c in range(n):
          for row in (0, 1):
              if (c + row) % 2 == 0: mbox(lv, wm, wm+.004, d0 + c*.12, d0 + (c+1)*.12, b0 + row*.08, b0 + (row+1)*.08)
      finish(lv, 'LiveryBand', 'black', 'LiveryBand')
      lv = bmesh.new(); mbox(lv, wm, wm+.004, d0, d0 + n*.12, b0-.035, b0)
      zt = S['gh'][2][4] + .03; cy = (S['gh'][2][1] + S['gh'][2][2]) / 2
      box(lv, -.25, .25, cy-.14, cy+.14, zt+.05, zt+.25, .07); finish(lv, 'LiveryAccent', 'teal', 'LiveryAccent')   # big roof sign
      lv = bmesh.new(); box(lv, -.27, .27, cy-.16, cy+.16, zt+.01, zt+.05); finish(lv, 'LiverySignBase', 'black', 'LiveryBand')
    seats(S)
    if 'extras' in S: S['extras'](S, dict(chrome=chrome, lens=lens, dark=dark, orange=orange, red=red))
    for bmx, nm, lk, grp in ((chrome, 'ChromeBits', 'chrome', 'Chrome'), (lens, 'HeadLenses', 'lens', 'Lens'), (dark, 'DarkBits', 'black', 'Dark'),
                             (orange, 'Indicators', 'orange', 'Indicators'), (red, 'TailLights', 'red', 'Tail'), (plates, 'Plates', 'white', 'Plates')):
        if len(bmx.verts): finish(bmx, nm, lk, grp)
        else: bmx.free()

def build_buggy(S):
    global PRE
    PRE = S['id'] + '_'
    L = S['paint']
    S['_wheels'] = []
    body(S, L)
    wheel('FL', -1, 1.30, .30, .78, .98); wheel('FR', 1, 1.30, .30, .78, .98)
    wheel('RL', -1, -1.05, .40, .78, 1.10); wheel('RR', 1, -1.05, .40, .78, 1.10)
    for nm, sx, yc, wr, x0, x1 in (('FL', -1, 1.30, .30, .78, .98), ('FR', 1, 1.30, .30, .78, .98), ('RL', -1, -1.05, .40, .78, 1.10), ('RR', 1, -1.05, .40, .78, 1.10)):
        kb = bmesh.new(); wo = wr * 1.044   # own knobbly off-road tyres (not the shared set)
        for k in range(18):
            a = 2*math.pi*k/18; c = Vector((sx*(x0+x1)/2, yc + wo*math.sin(a), wr + wo*math.cos(a)))
            ny, nz = math.sin(a), math.cos(a); ty_, tz = nz, -ny
            hx, hn, ht = (x1-x0)*.47, .035, .045
            vs = [kb.verts.new(c + Vector((dx*hx, dn*hn*ny + dt*ht*ty_, dn*hn*nz + dt*ht*tz))) for dx in (-1, 1) for dn in (-1, 1) for dt in (-1, 1)]
            for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)): kb.faces.new([vs[i] for i in f])
        finish(kb, 'Knobs' + nm, 'tyre', 'Tyre' + nm, 40)
    st = bmesh.new(); mbox(st, .70, .705, -1.0, .9, .46, .52); finish(st, 'AccentStripe', 'teal', 'Stripe')
    cage = bmesh.new(); R = .045; Z = .74   # chunky toy roll cage (v3 .028)
    mtube(cage, (.52, .80, Z), (.46, .35, 1.46), R); mtube(cage, (.46, .35, 1.46), (.46, -.55, 1.46), R)
    mtube(cage, (.46, -.55, 1.46), (.54, -.75, Z), R); mtube(cage, (.46, -.55, 1.46), (.40, -1.30, .76), R)
    tube(cage, (-.46, .35, 1.46), (.46, .35, 1.46), R); tube(cage, (-.46, -.55, 1.46), (.46, -.55, 1.46), R)
    tube(cage, (-.50, -.66, 1.05), (.50, -.66, 1.05), R)
    mtube(cage, (.58, 1.30, .30), (.80, 1.30, .30), .035); mtube(cage, (.62, -1.05, .40), (.80, -1.05, .40), .04)
    tube(cage, (-.40, 1.90, .42), (.40, 1.90, .42), R); mtube(cage, (.25, 1.855, .42), (.25, 1.90, .42), R)
    tube(cage, (-.40, -1.25, .80), (-.40, -1.30, 2.05), .015, 6)   # signature: a tall whip flag
    finish(cage, 'Cage', 'black', 'Dark')
    fl = bmesh.new(); box(fl, -.41, -.39, -1.70, -1.30, 1.80, 2.05); finish(fl, 'Flag', 'orange', 'Indicators')
    ch = bmesh.new()
    mtube(ch, (.56, 1.30, .63), (.80, 1.30, .36), .022)
    for s in (1, -1):
        cyl(ch, 'y', (s*.26, .69), .08, 1.42, 1.52, 14); cyl(ch, 'z', (s*.12, -1.12), .07, .985, 1.10, 12)
        cyl(ch, 'y', (s*.25, .56), .095, 1.88, 1.95, 16); tube(ch, (s*.25, 1.90, .42), (s*.25, 1.90, .48), .02, 6)
    mtube(ch, (.20, -1.33, .85), (.24, -1.62, .95), .03)
    finish(ch, 'ChromeBits', 'chrome', 'Chrome')
    ln = bmesh.new()
    for s in (1, -1): cyl(ln, 'y', (s*.26, .69), .065, 1.52, 1.535, 14); cyl(ln, 'y', (s*.25, .56), .075, 1.95, 1.965, 14)   # bumper lamps
    finish(ln, 'HeadLenses', 'lens', 'Lens')
    tr = bmesh.new(); box(tr, -.26, .26, -1.32, -.95, .728, .98, .03); finish(tr, 'Engine', 'trim', 'Trim')
    rd = bmesh.new(); mbox(rd, .30, .44, -1.364, -1.35, .50, .58, .006); finish(rd, 'TailLights', 'red', 'Tail')
    seats(S)

def polish(ob):
    """2026-11-14 polish pass (same as the bikes): a small round bevel on every hard corner (over 55 degrees), smooth
    shading, hardened and area-weighted normals, so panels stay crisp and edges catch the light. Applied at export."""
    for pl in ob.data.polygons: pl.use_smooth = True
    bv = ob.modifiers.new('Bevel', 'BEVEL'); bv.width = .012; bv.segments = 1; bv.limit_method = 'ANGLE'
    bv.angle_limit = math.radians(55); bv.harden_normals = True; bv.use_clamp_overlap = True
    wn = ob.modifiers.new('WNormals', 'WEIGHTED_NORMAL'); wn.keep_sharp = True

# ---------------- specs ----------------
def roof_rails(S, b):
    z = S['gh'][2][4] + .03
    mbox(b['chrome'], .36, .40, S['gh'][2][1] + .2, S['gh'][2][2] - .15, z, z + .035, .01)

def spare_wheel(S, b):
    yR = S['keys'][0][0]
    bm = bmesh.new()
    lathe(bm, [(x, r) for x, r in ((0, .28), (0, .385), (.03, .42), (.21, .42), (.24, .385), (.24, .28))], 0, 0, 20, closed=True)
    for v in bm.verts: v.co = Vector((v.co.y, yR - .012 - v.co.x, v.co.z + 1.07))
    finish(bm, 'Spare', 'tyre', 'Spare', 40)
    bm = bmesh.new(); cyl(bm, 'y', (0, 1.07), .28, yR - .20, yR - .012, 16); finish(bm, 'SpareHub', 'chrome', 'Chrome', 40)

def wing(S, b, z=1.03, hw=.72):
    yR = S['keys'][0][0]
    bm = bmesh.new()
    mbox(bm, .40, .50, yR + .08, yR + .24, S['keys'][1][3] + .012, z); box(bm, -hw, hw, yR - .02, yR + .34, z, z + .07, .03)   # big chunky wing
    mbox(bm, hw - .05, hw, yR - .02, yR + .34, z - .05, z + .11, .02)   # end plates
    finish(bm, 'Wing', S['paint'], 'Paint')

def super_bits(S, b):
    wing(S, b, 1.14, 1.0)   # signature: a huge spoiler
    for i in range(4): box(b['dark'], -.42, .42, -1.62 + i*.15, -1.54 + i*.15, .82, .836)
    mbox(b['dark'], .98, .984, -.78, -.28, .40, .62)
    box(b['dark'], -.88, .88, 2.22, 2.30, .30, .335, .01)

def hatch_bits(S, b):   # signature: a chunky roof spoiler
    zt = S['gh'][2][4] + .04; y0 = S['gh'][2][1]
    bm = bmesh.new(); box(bm, -.62, .62, y0 - .26, y0 + .12, zt - .02, zt + .08, .045); mbox(bm, .52, .62, y0 - .26, y0 + .02, zt - .16, zt - .02, .03)
    finish(bm, 'Spoiler', S['paint'], 'Paint')

def surf_bits(S, b):   # signature: a surfboard on the roof rails (Alexandria beach)
    roof_rails(S, b)
    z = S['gh'][2][4] + .065; y0, y1 = S['gh'][2][1] + .05, S['gh'][2][2] + .25
    bm = bmesh.new(); box(bm, -.24, .24, y0, y1, z, z + .06, .05); box(bm, -.24, .24, y1 - .08, y1 + .18, z + .01, z + .05, .04)
    finish(bm, 'Surfboard', 'teal', 'Board')
    box(b['dark'], -.02, .02, y0 + .05, y0 + .25, z - .10, z, .01)   # fin under the tail

def rack_bits(S, b):   # signature: chunky roof rack with four lamps
    spare_wheel(S, b)
    z = S['gh'][2][4] + .04; y0, y1 = S['gh'][2][1] + .10, S['gh'][2][2] - .05
    for x in (.42, -.42): tube(b['dark'], (x, y0, z + .12), (x, y1, z + .12), .035, 8)
    for y in (y0, (y0 + y1) / 2, y1): tube(b['dark'], (-.42, y, z + .12), (.42, y, z + .12), .03, 8)
    for x in (.42, -.42):
        for y in (y0 + .1, y1 - .1): tube(b['dark'], (x, y, z), (x, y, z + .12), .03, 6)
    for x in (-.33, -.11, .11, .33):
        cyl(b['dark'], 'y', (x, z + .22), .075, y1 - .02, y1 + .06, 12); cyl(b['lens'], 'y', (x, z + .22), .06, y1 + .06, y1 + .075, 12)

def pickup_bits(S, b):   # signature: chrome bull bar and a roll bar over the bed
    yF, wF, zbF, ztF = S['keys'][-1]; y = yF + .22
    for x in (.30, -.30): tube(b['chrome'], (x, yF + .10, zbF - .05), (x, y, zbF + .02), .055, 8)
    for x in (.30, -.30): tube(b['chrome'], (x, y, zbF - .10), (x, y, ztF + .06), .06, 10)
    tube(b['chrome'], (-.60, y, ztF + .06), (.60, y, ztF + .06), .06, 10); tube(b['chrome'], (-.60, y, zbF + .10), (.60, y, zbF + .10), .055, 10)
    for x in (.60, -.60): tube(b['chrome'], (x, y, zbF + .10), (x, y - .14, ztF + .06), .05, 8)
    zr = S['gh'][1][4] - .05; yb = S['gh'][0][1] - .20
    for x in (.66, -.66): tube(b['dark'], (x, yb, 1.0), (x, yb, zr - .12), .075, 10)   # chunky hoop (reads at phone size)
    for x in (.66, -.66): tube(b['dark'], (x, yb, zr - .12), (x * .80, yb, zr), .075, 10)
    tube(b['dark'], (-.53, yb, zr), (.53, yb, zr), .075, 10)

def coupe_bits(S, b):   # signature: big wing and white side racing stripes
    wing(S, b, 1.08, .84)
    sill = S['keys'][len(S['keys'])//2][2]
    bm = bmesh.new(); mbox(bm, S['wmid'], S['wmid'] + .005, S['axR'] - .30, S['axF'] + .30, sill + .10, sill + .17); finish(bm, 'Stripes', 'white', 'Plates')

def luggage_bits(S, b):   # signature: roof rack with bright suitcases
    z = S['gh'][2][4] + .05; y0, y1 = S['gh'][2][1] + .25, S['gh'][2][2] - .25
    for x in (.55, -.55): tube(b['dark'], (x, y0, z + .06), (x, y1, z + .06), .035, 8)
    for y in (y0, (y0 + y1) / 2, y1): tube(b['dark'], (-.55, y, z + .06), (.55, y, z + .06), .03, 8)
    bm = bmesh.new(); box(bm, -.45, .05, y0 + .20, y0 + .80, z + .08, z + .38, .05); box(bm, .12, .48, y0 + 1.0, y0 + 1.5, z + .08, z + .32, .05)
    finish(bm, 'Luggage', 'orange', 'Indicators')
    box(b['dark'], -.25, -.15, y0 + .45, y0 + .55, z + .38, z + .45, .01)

def light_bar(S, b):
    z = S['gh'][2][4] + .03; cy = (S['gh'][2][1] + S['gh'][2][2]) / 2
    box(b['dark'], -.58, .58, cy-.10, cy+.10, z, z+.05)   # signature: a big light bar
    box(b['red'], -.56, -.03, cy-.09, cy+.09, z+.05, z+.20, .05)
    bm = bmesh.new(); box(bm, .03, .56, cy-.09, cy+.09, z+.05, z+.20, .05); finish(bm, 'BlueLight', 'blue', 'BlueLight')
    d0, d1 = S['axR'] + S['arch'] + .06, S['axF'] - S['arch'] - .06
    bm = bmesh.new(); mbox(bm, S['wmid'], S['wmid']+.003, d0, d1, .50, .62); finish(bm, 'Stripe', 'navy', 'Stripe')

MODERN = dict(name='Modern Saloon', paint='silver', bumper='paint', front='rect', wmid=.88, belt=.92,
    keys=[(-2.28,.80,.44,.86),(-2.18,.85,.36,.90),(-1.80,.88,.28,.92),(-1.50,.88,.28,.92),(1.00,.88,.28,.92),(1.60,.88,.28,.84),(2.10,.85,.34,.72),(2.25,.78,.40,.66)],
    sub=[2,2,1,1,4,3,2], flat=(-1.80,1.0), gh=[(.80,-1.62,.95,.20,.92),(.69,-1.02,.22,.17,1.36),(.62,-.92,.12,.15,1.44)], pillars=[(.47,.52)],
    axF=1.38, axR=-1.36, arch=.41, wr=.345, tubs=[(.76,-.91,.93,.38)], rows=[('pair',.12,.66),('bench',-.52,.70)], seat_top=.98,
    doors=[.90,0.0], handles=[(.05,.17),(-.85,-.73)], mirror_y=.72)

SPECS = [
    dict(id='C02', name='City Hatch', paint='blue', bumper='black', front='round1', extras=hatch_bits, wmid=.83, belt=.98, drive='front',
        keys=[(-1.85,.76,.42,.93),(-1.76,.81,.34,.97),(-1.60,.83,.30,.98),(.80,.83,.30,.98),(1.30,.83,.30,.93),(1.72,.80,.36,.84),(1.85,.75,.42,.78)],
        sub=[2,2,1,4,3,2], flat=(-1.60,.80), gh=[(.76,-1.70,.74,.16,.98),(.67,-1.52,.26,.14,1.46),(.61,-1.46,.19,.13,1.55)], pillars=[(.52,.58)],
        axF=1.12, axR=-1.18, arch=.40, tubs=[(.71,-.74,.68,.40)], rows=[('pair',.05,.62),('bench',-.47,.66)], seat_top=1.04,
        doors=[.66,-.05], handles=[(.0,.12),(-.70,-.58)], mirror_y=.52),
    dict(id='C03', name='Family Wagon', paint='coral', bumper='chrome', front='round2', wmid=.86, belt=.97, extras=surf_bits,
        keys=[(-2.30,.78,.42,.92),(-2.20,.83,.36,.96),(-2.00,.86,.30,.97),(-1.85,.86,.30,.97),(.95,.86,.30,.97),(1.55,.86,.30,.92),(2.05,.83,.36,.83),(2.18,.78,.42,.77)],
        sub=[2,2,1,1,4,3,2], flat=(-2.0,.95), gh=[(.79,-2.12,.88,.17,.97),(.70,-1.92,.38,.15,1.45),(.64,-1.85,.31,.14,1.54)], pillars=[(.36,.40),(.68,.72)],
        axF=1.32, axR=-1.40, arch=.41, tubs=[(.74,-.95,.80,.40)], rows=[('pair',.12,.66),('bench',-.62,.68)], seat_top=1.03,
        doors=[.82,-.02], handles=[(.03,.15),(-.80,-.68)], mirror_y=.66),
    dict(MODERN, id='C04', paint='lime', roof='black'),   # signature: two-tone black roof
    dict(id='C05', name='Desert 4x4', paint='sand', bumper='black', front='round1', wmid=.90, belt=1.12, drive='all', flares=True, extras=rack_bits,
        keys=[(-2.10,.84,.56,1.08),(-2.02,.88,.50,1.11),(-1.90,.90,.46,1.12),(.85,.90,.46,1.12),(1.30,.90,.46,1.08),(1.95,.88,.50,1.02),(2.08,.84,.56,.98)],
        sub=[2,2,1,3,3,2], flat=(-1.90,.85), gh=[(.84,-2.02,.80,.12,1.12),(.79,-1.96,.56,.11,1.72),(.73,-1.90,.48,.10,1.82)], pillars=[(.33,.37),(.66,.70)],
        axF=1.30, axR=-1.30, arch=.50, wr=.42, tw=.26, wx=.92, tubs=[(.78,-.76,.74,.58)], rows=[('pair',.10,.68),('bench',-.46,.72)], seat_top=1.20,
        doors=[.72,-.05], handles=[(.0,.12),(-.72,-.60)], mirror_y=.56, boot_handle=False),
    dict(id='C06', name='Pickup', paint='red', bumper='chrome', front='round1', extras=pickup_bits, wmid=.89, belt=1.02,
        keys=[(-2.45,.84,.52,1.00),(-2.36,.88,.44,1.02),(-2.25,.89,.42,1.02),(.95,.89,.42,1.02),(1.45,.89,.42,.97),(2.25,.87,.46,.90),(2.40,.83,.52,.86)],
        sub=[2,1,1,3,3,2], flat=(-2.25,.95), gh=[(.82,-.52,.88,.14,1.02),(.74,-.42,.42,.12,1.56),(.68,-.36,.34,.11,1.65)], pillars=[],
        axF=1.50, axR=-1.50, arch=.46, wr=.38, tw=.24, wx=.91, tubs=[(.77,-.44,.80,.54),(.77,-2.30,-.62,.87),(.50,-2.30,-.62,.64)],
        rows=[('pair',.14,.68)], seat_top=1.08, doors=[.82,-.42], handles=[(-.38,-.26)], mirror_y=.64, boot_handle=False),
    dict(id='C07', name='Minibus', paint='sky', roof='white', bumper='black', front='round1', extras=luggage_bits, wmid=.92, belt=1.05,
        keys=[(-2.45,.86,.50,1.03),(-2.38,.90,.42,1.05),(-2.30,.92,.38,1.05),(2.05,.92,.38,1.05),(2.30,.90,.42,1.00),(2.42,.86,.50,.96)],
        sub=[2,1,1,2,2], flat=(-2.30,2.05), gh=[(.86,-2.36,2.12,.14,1.05),(.80,-2.28,1.72,.13,1.82),(.74,-2.20,1.62,.12,1.93)],
        pillars=[(.24,.27),(.49,.52),(.74,.77)], axF=1.45, axR=-1.45, arch=.43, wr=.36, wx=.94,
        tubs=[(.80,-.98,.98,.50),(.55,.90,1.95,.50),(.55,-2.20,-.90,.50)], dash_tub=(.55,.90,1.95,.50),
        rows=[('pair',1.30,.50),('bench',.45,.74),('bench',-.35,.74),('bench',-1.35,.50)], seat_top=1.12,
        doors=[.95,-.95], handles=[(.80,.92)], mirror_y=1.60, wheel_y=1.60),
    dict(id='C08', name='Sport Coupe', paint='purple', bumper='black', front='round1', wmid=.90, belt=.92, grille_bars=False, extras=coupe_bits,
        keys=[(-2.18,.82,.42,.86),(-2.08,.87,.34,.90),(-1.75,.90,.27,.92),(.55,.90,.27,.92),(1.40,.90,.27,.84),(2.05,.86,.32,.70),(2.20,.78,.38,.62)],
        sub=[2,2,1,4,3,2], flat=(-1.75,.55), gh=[(.80,-1.68,.52,.28,.92),(.68,-.98,.06,.30,1.33),(.60,-.86,-.06,.28,1.41)], pillars=[],
        axF=1.30, axR=-1.30, arch=.42, wr=.35, tw=.25, tubs=[(.78,-.84,.50,.37)], rows=[('pair',-.30,.66)], seat_top=.96,
        doors=[.56,-.52], handles=[(-.46,-.34)], mirror_y=.36),
    dict(id='C09', name='Supercar', lips=False, paint='orange', bumper='black', front='round1', wmid=.98, belt=.82, grille_bars=False, extras=super_bits,
        keys=[(-2.22,.90,.40,.78),(-2.12,.95,.32,.81),(-1.80,.98,.24,.82),(.70,.98,.24,.82),(1.40,.97,.24,.70),(2.05,.92,.28,.54),(2.22,.84,.32,.46)],
        sub=[2,2,1,4,3,2], flat=(-1.80,.70), gh=[(.84,-.95,.72,.30,.82),(.70,-.64,.22,.30,1.30),(.62,-.56,.10,.28,1.37)], pillars=[],
        axF=1.36, axR=-1.32, arch=.43, wr=.36, tw=.28, wx=1.0, tubs=[(.84,-.62,.62,.34)], rows=[('pair',-.12,.70)], seat_top=.88,
        doors=[.66,-.60], handles=[], mirror_y=.46, boot_handle=False),
    dict(MODERN, id='C10', name='Patrol Car', paint='white', roof='navy', bumper='black', extras=light_bar, livery=False),
    dict(id='C11', name='Dune Buggy', paint='pink', buggy=True, wmid=.70, belt=.80, crown=.01,   # fatter, rounder tub
        keys=[(-1.35,.56,.40,.70),(-1.25,.64,.34,.76),(-1.00,.70,.28,.80),(.90,.70,.28,.80),(1.35,.62,.30,.68),(1.75,.48,.34,.58),(1.85,.40,.38,.54)],
        sub=[2,2,1,3,3,2], flat=(-1.0,.9), tubs=[(.50,-.55,.85,.40)], rows=[('pair',.0,.46)], seat_top=.95, seat_look='black',
        dash_top=.70, wheel_pos=(-.28,.52,.80)),
]

RESULT = {'cars': {}}
k = 0
for i, S in enumerate(SPECS):
    if ONLY and S['id'] not in ONLY: continue
    S.setdefault('dash_tub', S['tubs'][0])
    S.setdefault('dash_top', S['belt'] - .02)
    hwd, y0d, y1d, z0d = S['dash_tub']
    S.setdefault('wheel_pos', (-(.10 + S['rows'][0][2]) / 2, y1d - .33, S['belt'] - .06))
    before = set(bpy.data.objects)
    (build_buggy if S.get('buggy') else build_car)(S)
    objs = [o for o in bpy.data.objects if o not in before]
    # QA before merging: no vertex of a part more than 4 mm inside another part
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
                loc, nrm, idx, dist = trees[b.name].find_nearest(v.co, 0.3)
                if loc is None or dist <= 0.004 or dist <= worst: continue
                if inside(trees[b.name], v.co): worst = dist
            if worst: pen.append('%s>%s %.3f' % (a.name[4:], b.name[4:], worst))
    # merge to one mesh per (group, look)
    groups = {}
    for o in objs: groups.setdefault((o['group'], o['look']), []).append(o)
    merged = []
    for (grp, look), obs in groups.items():
        bm = bmesh.new()
        for o in obs: bm.from_mesh(o.data)
        me = bpy.data.meshes.new('m'); bm.to_mesh(me); bm.free()
        for o in obs: bpy.data.objects.remove(o, do_unlink=True)
        ob = bpy.data.objects.new('%s_%s__%s' % (S['id'], grp, look), me); C.objects.link(ob); me.materials.append(mat(look))
        if 'axF' in S and not grp.startswith(('Tyre', 'Rim')):   # shorter overhangs, axles stay
            for v in me.vertices:
                if v.co.y > S['axF']: v.co.y = S['axF'] + (v.co.y - S['axF']) * .85
                elif v.co.y < S['axR']: v.co.y = S['axR'] + (v.co.y - S['axR']) * .85
        polish(ob)
        merged.append(ob)
    vs = [v.co for o in merged for v in o.data.vertices]
    ymid = (min(v.y for v in vs) + max(v.y for v in vs)) / 2
    tris = sum(len(p.vertices) - 2 for o in merged for p in o.data.polygons)
    under = (S['gh'][2][4] - .045) if 'gh' in S else 9
    row = S['rows'][0]
    RESULT['cars'][S['id']] = dict(name=S['name'], parts=len(merged), tris=tris, pen=pen, min_z=round(min(v.z for v in vs), 3),
        size=[round(max(getattr(v, a) for v in vs) - min(getattr(v, a) for v in vs), 2) for a in 'xyz'],
        seat=[round(-(.10 + row[2]) / 2 * SCALE, 2), round(min(max(under * SCALE - 4.6, .6), 3.4), 2), round(-(row[1] - ymid) * SCALE, 2)],
        drive=S.get('drive', 'rear'))
    gx, gy = k * 3.4, 0; k += 1
    for o in merged: o.location = (gx, gy, 0)

RESULT['rendered'] = False
