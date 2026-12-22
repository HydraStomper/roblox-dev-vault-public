"""Checkpoint and Racing art for Sea Road Rush, in the approved car look (same helpers, colours and QA as
alexandria_city_kit.py and alexandria_landmarks.py). Replaces the grey-box parts CheckpointService and RaceService make.
Run headless:  blender -b --python alexandria_modes_art.py -- [batch1|batch2] [render] [export]
Units: metres, +z up, export 4.0 studs per metre. Naming <ID>_<Part>__<look>, one shared origin per piece, plus a marker
cube <ID>_Origin__ref. Kit convention: the road runs along y, the sea side is +x.
  Batch 1 (Checkpoint)
  C01 Booth     officer's booth for the pavement: white walls, glass all round, taxi-check band, blue roof lamp, desk.
                Origin: middle of the floor's front edge, pavement level; the open front (door) faces +x, toward the road.
  C02 Cone      traffic cone, orange with two white bands on a black foot. Origin: centre of the foot, ground level.
  C03 Barrier   lift barrier: a yellow and black post with a red and white arm reaching 4.2 m across one lane.
                Origin: centre of the post's foot; the arm points along +x.
  Batch 2 (Racing)
  R01 Gate      a gate arch over one carriageway: two pillars, a navy banner (the words go on in Studio), a checked top
                edge, tyre stacks at the feet. 7 m between the pillars. Origin: centre of the road under it; the banner
                faces +y and -y (the road runs along y).
  R04 GateWide  the same arch 15 m wide, for the U-turns across the median.
  R02 Gantry    start / finish gantry: truss pillars, a deep beam with five start lamps and a checked panel. 7 m wide.
  R03 TyreWall  3 m of red and white tyre stacks for the edges of the turns. Origin: centre of the foot line; runs along x.
"""
import bpy, bmesh, math, os, sys
from mathutils import Vector

KIT = "C:<vault>/06 Attachments/scripts/modeling/alexandria_city_kit.py"
exec(open(KIT).read(), globals())  # box, obox, zprism, lathe_z, sweep, bar, Kit, qa, dummy, taxi, shot, ...

COL.update({
    'coneorange': ((0.95, 0.30, 0.03), 0.0, 0.5),
    'barred': ((0.75, 0.06, 0.05), 0.0, 0.45),
    'policeblue': ((0.05, 0.25, 0.85), 0.0, 0.15),   # the roof lamp (a light in Studio)
    'glasspane': ((0.30, 0.50, 0.58), 0.0, 0.10),    # half see-through in Studio
    'concrete': ((0.50, 0.50, 0.48), 0.0, 0.8),
    'rubber': ((0.06, 0.06, 0.065), 0.0, 0.85),
    'lampoff': ((0.30, 0.04, 0.03), 0.0, 0.2),       # start lamps, lit red in Studio by RaceService
    'refsea': ((0.05, 0.30, 0.50), 0.0, 0.3),
})

def marker(kid):
    bm = bmesh.new(); box(bm, -.05, .05, -.05, .05, 0, .1)
    nm = kid + '_Origin__ref'
    me = bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(nm, me); coll(kid + '_marker').objects.link(ob); me.materials.append(mat('ref'))
    return ob

def checks_x(K, x0, x1, y0, y1, z0, z1, n):
    """A taxi-check strip along x: n squares, yellow and black, each its own part so they only touch."""
    w = (x1 - x0) / n
    for i in range(n):
        box(K('Checks', 'kerbyellow') if i % 2 == 0 else K('ChecksDark', 'kerbblack'), x0 + i*w, x0 + (i+1)*w, y0, y1, z0, z1)

def checks_y(K, x0, x1, y0, y1, z0, z1, n):
    w = (y1 - y0) / n
    for i in range(n):
        box(K('Checks', 'kerbyellow') if i % 2 == 0 else K('ChecksDark', 'kerbblack'), x0, x1, y0 + i*w, y0 + (i+1)*w, z0, z1)

def tyre(bm, cx, cy, z, r=.34, w=.24, n=14):
    """One tyre lying flat: a squat ring (outer wall, top, inner wall, bottom), the hole left open."""
    ri = r * .52
    prof = [(ri, z), (r*.92, z), (r, z + w*.2), (r, z + w*.8), (r*.92, z + w), (ri, z + w)]
    rings = [[bm.verts.new((cx + rr*math.cos(2*math.pi*k/n), cy + rr*math.sin(2*math.pi*k/n), zz)) for k in range(n)] for rr, zz in prof]
    for a, b in zip(rings, rings[1:] + [rings[0]]):
        for k in range(n):
            j = (k+1) % n; bm.faces.new((a[k], a[j], b[j], b[k]))

# ---------------- C01 Booth ----------------
def build_booth():
    K = Kit('C01', 'Booth')
    # footprint: x -2.6 (back) .. 0 (front, road side), y -1.3 .. 1.3
    X0, X1, Y0, Y1 = -2.6, 0.0, -1.3, 1.3
    box(K('Step', 'concrete'), X0 - .1, X1 + .25, Y0 - .1, Y1 + .1, 0, .15)
    W = K('Walls', 'trim', 40)
    T = .12
    # lower walls up to the window sill (front has a door gap from y -.45 to .45)
    box(W, X0, X0 + T, Y0, Y1, .15, 1.0)
    box(W, X0 + T, X1, Y0, Y0 + T, .15, 1.0); box(W, X0 + T, X1, Y1 - T, Y1, .15, 1.0)
    box(W, X1 - T, X1, Y0 + T, -.45, .15, 1.0); box(W, X1 - T, X1, .45, Y1 - T, .15, 1.0)
    # corner posts and door posts through the window band
    for x, y in ((X0, Y0), (X0, Y1 - T), (X1 - T, Y0), (X1 - T, Y1 - T)):
        box(W, x, x + T, y, y + T, 1.0, 2.1)
    for y in (-.45 - T, .45): box(W, X1 - T, X1, y, y + T, 1.0, 2.1)
    g = K('Glass', 'glasspane')
    box(g, X0 + .04, X0 + .08, Y0 + T, Y1 - T, 1.0, 2.1)
    box(g, X0 + T, X1 - T, Y0 + .04, Y0 + .08, 1.0, 2.1); box(g, X0 + T, X1 - T, Y1 - .08, Y1 - .04, 1.0, 2.1)
    box(g, X1 - .08, X1 - .04, Y0 + T, -.45 - T, 1.0, 2.1); box(g, X1 - .08, X1 - .04, .45 + T, Y1 - T, 1.0, 2.1)
    # navy band all round with the taxi-check strip on top, roof slab with an overhang
    nv = K('Band', 'signnavy')
    box(nv, X0, X1, Y0, Y1, 2.1, 2.45)
    checks_y(K, X1, X1 + .02, Y0, Y1, 2.45, 2.6, 10)          # front (road side)
    checks_x(K, X0, X1, Y0 - .02, Y0, 2.45, 2.6, 10)          # sides
    checks_x(K, X0, X1, Y1, Y1 + .02, 2.45, 2.6, 10)
    box(W, X0, X1, Y0, Y1, 2.45, 2.6)                          # band core behind the checks
    box(K('Roof', 'trim'), X0 - .2, X1 + .3, Y0 - .2, Y1 + .2, 2.6, 2.75, .02)
    # blue lamp on the roof
    lathe_z(K('LampBase', 'iron'), [(.22, 2.75), (.22, 2.85)], -1.3, 0, 16)
    lathe_z(K('Lamp', 'policeblue'), [(.18, 2.85), (.18, 3.05), (.1, 3.15), (.02, 3.17)], -1.3, 0, 16)
    # desk inside, by the front window
    box(K("Desk", "wood"), X1 - .75, X1 - T, Y0 + T, -.6, .17, .85, .01)
    box(K("Desk", "wood"), X1 - .75, X1 - T, .6, Y1 - T, .17, .85, .01)
    box(K('Floor', 'floortile' if 'floortile' in COL else 'trim'), X0 + T, X1 - T, Y0 + T, Y1 - T, .15, .17)
    return K.flush()

COL.setdefault('floortile', ((0.80, 0.81, 0.83), 0.0, 0.3))

# ---------------- C02 Cone ----------------
def build_cone():
    K = Kit('C02', 'Cone')
    box(K('Foot', 'rubber'), -.22, .22, -.22, .22, 0, .05, .02)
    # stacked frustums: orange, white, orange, white, orange tip; each part only touches the next
    def r(z): return .17 - (z - .05) * (.15 / .65)
    bands = [(.05, .32, 'coneorange'), (.32, .42, 'trim'), (.42, .52, 'coneorange'), (.52, .6, 'trim'), (.6, .7, 'coneorange')]
    for i, (z0, z1, look) in enumerate(bands):
        part = 'Body' if look == 'coneorange' else 'Bands'
        lathe_z(K(part, look, 60), [(r(z0), z0), (r(z1), z1)], 0, 0, 16)
    return K.flush()

# ---------------- C03 Barrier ----------------
def build_barrier():
    K = Kit('C03', 'Barrier')
    box(K('Foot', 'concrete'), -.35, .35, -.35, .35, 0, .12)
    # post: yellow and black bands
    for i in range(5):
        z0 = .12 + i*.2; box(K('Post', 'kerbyellow') if i % 2 == 0 else K('PostDark', 'kerbblack'), -.15, .15, -.15, .15, z0, z0 + .2)
    box(K('Head', 'kerbyellow'), -.22, .22, -.22, .22, 1.12, 1.42, .02)
    box(K('Pivot', 'iron'), .22, .3, -.06, .06, 1.2, 1.34)
    # arm: red and white stripes along +x, 4.2 m
    n = 7; L = 4.2; w = L / n
    for i in range(n):
        x0 = .3 + i*w
        box(K('Arm', 'barred') if i % 2 == 0 else K('ArmWhite', 'trim'), x0, x0 + w, -.05, .05, 1.21, 1.33)
    # small rest post at the far end
    x = .3 + L - .1
    box(K('Rest', 'iron'), x - .04, x + .04, .08, .16, 0, 1.21)
    box(K('RestFoot', 'concrete'), x - .15, x + .15, -.03, .27, 0, .06)
    return K.flush()

# ---------------- R01 / R04 Gate ----------------
def build_gate(kid='R01', name='Gate', span=7.0):
    K = Kit(kid, name)
    h = span / 2
    P = K('Pillars', 'trim', 40)
    for s in (-1, 1):
        x = s * (h + .35)
        # yellow and black hazard bands at the bottom (like the barrier post), white up to the banner
        for i in range(4):
            z0 = .3 + i*.25
            box(K('Hazard', 'kerbyellow') if i % 2 == 0 else K('HazardDark', 'kerbblack'), x - .35, x + .35, -.35, .35, z0, z0 + .25)
        box(P, x - .35, x + .35, -.35, .35, 1.3, 4.2)
        box(K('PillarFoot', 'kerbblack'), x - .45, x + .45, -.45, .45, 0, .3)
        # tyre stacks on the outer side
        tx = s * (h + .35 + .9)
        tb = K('Tyres', 'rubber')
        for k in range(3): tyre(tb, tx, 0, k * .245)
    # banner beam: navy face both sides, a yellow border, checked top
    bw = h + .7
    box(K('Banner', 'signnavy'), -bw, bw, -.25, .25, 4.2, 5.2)
    yb = K('BannerBorder', 'kerbyellow')
    box(yb, -bw, bw, -.27, -.25, 4.2, 4.3); box(yb, -bw, bw, .25, .27, 4.2, 4.3)
    n = int(round(span * 2.4)) // 2 * 2
    checks_x(K, -bw, bw, -.25, .25, 5.2, 5.5, n)
    return K.flush()

def build_gate_wide():
    return build_gate('R04', 'GateWide', 15.0)

# ---------------- R02 Gantry ----------------
def build_gantry():
    K = Kit('R02', 'Gantry')
    h = 3.5
    tr = K('Truss', 'iron', 40)
    for s in (-1, 1):
        x = s * (h + .5)
        for dx in (-.3, .3):
            for dy in (-.3, .3):
                bar(tr, (x + dx, dy, .2), (x + dx, dy, 4.6), .05, 6)  # from the foot up to the beam
        for z in (.6, 1.8, 3.0):   # cross bracing on the road-facing sides
            for dy in (-.3, .3): bar(tr, (x - .3, dy, z), (x + .3, dy, z + 1.2), .03, 6)
        box(K('TrussFoot', 'concrete'), x - .5, x + .5, -.5, .5, 0, .2)
    bw = h + .9
    box(K('Beam', 'signnavy'), -bw, bw, -.35, .35, 4.6, 6.0)
    yb = K('BeamBorder', 'kerbyellow')
    for y0, y1 in ((-.37, -.35), (.35, .37)):
        box(yb, -bw, bw, y0, y1, 5.88, 6.0); box(yb, -bw, bw, y0, y1, 4.6, 4.72)
    # five start lamps on the -y face (toward the cars on the grid), in black pods
    for i in range(5):
        x = -1.6 + i * .8
        box(K('LampPods', 'kerbblack'), x - .3, x + .3, -.55, -.35, 4.85, 5.65, .03)
        sweep(K('Lamps', 'lampoff'), [(x, -.55, 5.25), (x, -.6, 5.25)], .2, 16, ref=(0, 0, 1))
    # checked panel on the +y face
    checks_x(K, -bw, bw, .37, .39, 4.72, 5.88, 18)
    return K.flush()

# ---------------- R03 Tyre wall ----------------
def build_tyrewall():
    K = Kit('R03', 'TyreWall')
    for i in range(4):
        x = -1.1 + i * .74
        bm = K('TyresRed', 'barred') if i % 2 == 0 else K('TyresWhite', 'trim')
        for k in range(3): tyre(bm, x, 0, k * .245)
    return K.flush()

BATCHES = {1: (build_booth, build_cone, build_barrier), 2: (build_gate, build_gate_wide, build_gantry, build_tyrewall)}

def build_all(batch):
    clear()
    for f in BATCHES[batch]: f()
    for kid in KITS: marker(kid)
    return {k: qa(K) for k, K in KITS.items()}

def hide_markers():
    for o in bpy.data.objects:
        if o.name.endswith('_Origin__ref'): o.hide_render = True

def render_batch1():
    """The checkpoint on a stretch of the sea road: booth on the city pavement, cones along the lane, the barrier
    down across it, a taxi stopped at the line, the officer beside it."""
    clear_refs(); hide_markers()
    road, side = build_road(), build_sidewalk()
    for o in road + side: o.hide_render = True
    for y in (-24, -8, 8, 24):
        copy('K01', (0, y, 0)); copy('K07', (-10.1, y, 0))
    for o in bpy.data.collections['REF'].objects: o.hide_render = False
    H = math.pi / 2
    for o in KITS['C01'].objs: o.location = (-9.2, 4, .15); o.rotation_euler = (0, 0, 0)
    for o in KITS['C03'].objs: o.location = (-5.0, -1.0, 0); o.rotation_euler = (0, 0, 0)
    for o in KITS['C02'].objs: o.location = (-1.2, 6, 0)
    for y in range(-14, 16, 4):
        for x in (-1.2, -3.9):
            if (x, y) != (-1.2, 6): copy('C02', (x, y, 0))
    ground(-60, 60, -60, 60, -.2, 'refground', 'REF_ground')
    dummy((-5.6, .4, 0), H)
    taxi((-2.55, 8, 0), math.pi)
    shot('modes_checkpoint_view_2026-11-13.jpg', (9, -14, 5), (-5, 4, 1.2), lens=26)
    shot('modes_checkpoint_booth_2026-11-13.jpg', (-1.5, 9, 2.4), (-10.5, 4, 1.6), lens=26)
    # close-ups on their own
    clear_refs()
    for k in KITS:
        for o in KITS[k].objs: o.hide_render = k != 'C02' and k != 'C03'
    for o in KITS['C02'].objs: o.location = (-1.5, 0, 0)
    for o in KITS['C03'].objs: o.location = (0, 1, 0); o.rotation_euler = (0, 0, 0)
    ground(-10, 10, -10, 10, 0, 'asphalt', 'REF_road')
    dummy((-2.6, .2, 0), 0)
    shot('modes_cone_barrier_2026-11-13.jpg', (2.2, -5.5, 1.8), (1.2, .8, .8), lens=30)
    return 'rendered'

def label(parent, text, loc, size, look='trim', rx=math.pi/2, rz=0.0):
    """Review-render stand-in for the words Studio puts on with a SurfaceGui (REF_: never exported)."""
    cu = bpy.data.curves.new('REF_txt', 'FONT'); cu.body = text; cu.size = size; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'
    cu.extrude = .005; cu.materials.append(mat(look))
    ob = bpy.data.objects.new('REF_txt', cu); coll('REF').objects.link(ob)
    ob.parent = parent; ob.location = loc; ob.rotation_euler = (rx, 0, rz)
    return ob

def render_batch2():
    """The race on the sea road: the start gantry over the city-side carriageway with the taxi on the grid, a gate
    further on, and the wide U-turn gate with tyre walls."""
    clear_refs(); hide_markers()
    road = build_road()
    for o in road: o.hide_render = True
    for y in range(-40, 72, 16): copy('K01', (0, y, 0))
    for o in bpy.data.collections['REF'].objects: o.hide_render = False
    for o in KITS['R02'].objs: o.location = (-4.25, 0, 0)
    for o in KITS['R01'].objs: o.location = (-4.25, 40, 0)
    for o in KITS['R04'].objs: o.location = (0, 62, 0)
    for o in KITS['R03'].objs: o.location = (-9.0, 62, 0)
    copy('R03', (9.0, 62, 0)); copy('R03', (-9.0, 58.6, 0)); copy('R03', (9.0, 58.6, 0))
    ground(-80, 80, -80, 120, -.2, 'refground', 'REF_ground')
    taxi((-4.25, -6, 0))
    label(KITS['R01'].get('Banner'), 'GATE 1', (0, -.27, 4.7), .7, 'kerbyellow')
    label(KITS['R04'].get('Banner'), 'TURN', (0, -.27, 4.7), .7, 'kerbyellow')
    label(KITS['R02'].get('Beam'), 'START', (-3.0, -.37, 5.25), .55, 'kerbyellow')
    label(KITS['R02'].get('Beam'), 'START', (3.0, -.37, 5.25), .55, 'kerbyellow')
    dummy((-9.6, -1.5, .15), math.pi/2)
    shot('modes_race_start_2026-11-13.jpg', (6, -22, 4), (-4, 4, 4), lens=26)
    shot('modes_race_gates_2026-11-13.jpg', (14, 16, 9), (-2, 52, 3), lens=26)
    shot('modes_race_gantry_close_2026-11-13.jpg', (-1.5, -9, 3.5), (-4.25, 0, 5), lens=24)
    return 'rendered'

def export_fbx(path, kids):
    """Studio import: Scale Factor 4, Insert Using Scene Position on, Anchored on. Blender (x, y, z) -> Roblox (-x, z, y)."""
    bpy.ops.object.select_all(action='DESELECT')
    offs = {'C01': (0, 0, 0), 'C02': (20, 0, 0), 'C03': (30, 0, 0), 'R01': (0, 0, 0), 'R04': (30, 0, 0), 'R02': (60, 0, 0), 'R03': (90, 0, 0)}
    for k, K in KITS.items():
        for o in K.objs:
            o.hide_set(False); o.rotation_euler = (0, 0, 0); o.location = offs[k]; o.select_set(k in kids)
        m = bpy.data.objects.get(k + '_Origin__ref')
        if m: m.location = offs[k]; m.select_set(k in kids)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options='FBX_SCALE_ALL', global_scale=SCALE,
                             mesh_smooth_type='FACE', use_mesh_modifiers=True, axis_forward='-Z', axis_up='Y')
    return path

if __name__ == '__main__':
    import json
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['batch1']
    batch = 2 if 'batch2' in args else 1
    res = build_all(batch)
    print('QA_JSON ' + json.dumps(res))
    if 'export' in args:
        kids = ['C01', 'C02', 'C03'] if batch == 1 else ['R01', 'R04', 'R02', 'R03']
        print(export_fbx(OUT + 'modes_art_b%d.fbx' % batch, kids))
        bpy.ops.wm.save_as_mainfile(filepath=OUT + 'modes_art_b%d.blend' % batch)
    if 'render' in args:
        print(render_batch1() if batch == 1 else render_batch2())
