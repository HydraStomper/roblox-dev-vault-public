"""Alexandria tram car, in the car look (smooth shading, clean small bevels, flat colours). No logos, no text.
Run headless:  blender -b --factory-startup --python alexandria_tram.py -- build export render
Units: metres, +z up, export 4.0 studs per metre. Naming: <ID>_<Part>__<look>, plus T01_Origin__ref.
  T01 Tram   two cars joined by a gangway: 24 m long, 2.4 m wide, roof at 3.6 m, pantograph to 5.1 m.
             ORIGIN: the middle of the tram at rail-top level (z = 0 is the top of the rails). Front toward -y.
             Wheels run on two lines at x = +-0.7175 (1.435 m gauge), wheel bottoms at z = 0.
             Doors: two double doors on the RIGHT-hand side when driving forward, which is the -x side.
             Blank boards: Sign (front, faces -y) and SignBack (back, faces +y), 1.4 x 0.3 m.
             Body colours: tramA (upper body, cream) and tramB (lower band, blue); options in TRAM_PAINTS.
             Windows are the look glasspane (see-through in Studio), so the seats inside show.
"""
import bpy, bmesh, math, sys, os
from mathutils import Vector

ST = "C:<vault>/06 Attachments/scripts/modeling/alexandria_streets.py"
LM = "C:<vault>/06 Attachments/scripts/modeling/alexandria_landmarks.py"
_tram_name = __name__; __name__ = 'streets_as_library'       # keeps the other files' run blocks asleep
exec(open(ST, encoding='utf-8').read(), globals())       # kit + buildings + landmarks + streets: box, lathe_ax, K08, aim_part, normals_report, ...
__name__ = _tram_name

COL.update({
    'tramA': ((0.93, 0.87, 0.70), 0.0, 0.4), 'tramB': ((0.03, 0.14, 0.48), 0.0, 0.35),
    'tramcream': ((0.93, 0.87, 0.70), 0.0, 0.4), 'tramwhite': ((0.92, 0.92, 0.90), 0.0, 0.4), 'tramyellow': ((0.95, 0.72, 0.10), 0.0, 0.4),
    'tramblue': ((0.03, 0.14, 0.48), 0.0, 0.35), 'tramgreen': ((0.03, 0.34, 0.16), 0.0, 0.35), 'tramred': ((0.62, 0.06, 0.05), 0.0, 0.35),
    'tramteal': ((0.0, 0.36, 0.40), 0.0, 0.35),
    'tramglass': ((0.03, 0.06, 0.09), 0.0, 0.1), 'glasspane': ((0.30, 0.50, 0.58), 0.0, 0.10), 'tramroof': ((0.55, 0.57, 0.58), 0.0, 0.5),
})
TRAM_PAINTS = {'tramA': ['tramcream', 'tramwhite', 'tramyellow'], 'tramB': ['tramblue', 'tramgreen', 'tramred', 'tramteal']}
GAUGE = 1.435

def build_tram():
    K = Kit('T01', 'Tram')
    HW, ZL, ZW, ZG, ZH, ZR = 1.2, .70, 1.55, 1.75, 2.85, 3.3      # half width; body bottom (above the wheels), waist, window sill, window top, roof edge
    A, B = K('BodyUpper', 'tramA'), K('BodyLower', 'tramB')
    for c in (-6.1, 6.1):
        y0, y1 = c - 5.8, c + 5.8; end = y0 if c < 0 else y1; e = -1 if c < 0 else 1     # 'end' is the cab end of this car
        box(B, -HW, HW, y0, y1, ZL, ZW, .03, 1)
        box(K('Stripe', 'trim'), -HW-.012, HW+.012, y0+.05, y1-.05, ZW-.16, ZW-.08)
        hring(A, -HW, HW, y0, y1, ZW, ZG, .07)
        box(A, -HW, HW, y0, y1, ZH, ZR)
        box(K('Roof', 'tramroof', 40), -HW+.1, HW-.1, y0+.1, y1-.1, ZR, 3.6, .12, 2)
        box(K('RoofBox', 'trim', 40), -.7, .7, c-1.6, c+1.6, 3.6, 3.85, .05, 1)
        # window posts: four corners, then every 2 m along both sides; the glass stands behind them
        for sx in (-1, 1):
            for yy in (y0, y1 - .14): box(A, min(sx*1.06, sx*HW), max(sx*1.06, sx*HW), yy, yy + .14, ZG, ZH)
            for i in range(1, 6):
                yp = y0 + 11.6*i/6; box(A, min(sx*1.16, sx*HW), max(sx*1.16, sx*HW), yp-.07, yp+.07, ZG, ZH)
            box(K('Windows', 'glasspane'), min(sx*1.13, sx*1.16), max(sx*1.13, sx*1.16), y0+.14, y1-.14, ZG, ZH)
        for yy in (y0 + .1, y1 - .13): box(K('Windows', 'glasspane'), -1.06, 1.06, yy, yy + .03, ZG, ZH)
        box(A, -.05, .05, min(end, end - e*.1), max(end, end - e*.1), ZG, ZH)   # windscreen centre post
        # inside: floor and five rows of seats each side of the aisle
        box(K('Floor', 'iron'), -1.13, 1.13, y0+.07, y1-.07, ZW, ZW+.02)
        for i in range(5):
            ys = y0 + 1.3 + 2.0*i
            for sx in (-1, 1): box(K('Seats', 'benchwood'), min(sx*.35, sx*1.1), max(sx*.35, sx*1.1), ys, ys+.5, ZW+.02, ZW+.75)
        # double door in the middle of the right-hand (-x) side: a panel with two dark panes and a step
        dx = -HW
        box(K('Doors', 'tramA'), dx-.03, dx, c-.85, c+.85, ZL+.08, ZH)
        for s in (-1, 1): box(K('DoorGlass', 'tramglass'), dx-.045, dx-.03, min(c+s*.08, c+s*.75), max(c+s*.08, c+s*.75), 1.5, 2.7)
        box(K('DoorTrim', 'iron'), dx-.045, dx-.03, c-.02, c+.02, ZL+.12, ZH-.05)
        box(K('DoorTrim', 'iron'), dx-.12, dx, c-.85, c+.85, ZL, ZL+.08)
        # cab end: destination board, lights, bumper
        ye = end; d = e    # d: outward along y
        sgn = K('Sign', 'signA') if e < 0 else K('SignBack', 'signA')
        box(sgn, -.7, .7, min(ye, ye + d*.03), max(ye, ye + d*.03), 2.93, 3.23)
        lk = K('HeadLights', 'lens') if e < 0 else K('TailLights', 'beacon')
        for sx in (-1, 1): box(lk, sx*.8-.14, sx*.8+.14, min(ye, ye + d*.03), max(ye, ye + d*.03), 1.12, 1.36)
        box(K('Bumper', 'iron', 40), -1.1, 1.1, min(ye, ye + d*.14), max(ye, ye + d*.14), .74, 1.0, .03, 1)
        # two bogies per car: frame, axles, four wheels on the rails
        for by in (c - 3.6, c + 3.6):
            box(K('Bogies', 'iron'), -.6, .6, by-1.15, by+1.15, .2, ZL)
            for wy in (by - .75, by + .75):
                bar(K('Bogies', 'iron'), (-.66, wy, .34), (.66, wy, .34), .06, 6)
                for sx in (-1, 1): lathe_ax(K('Wheels', 'iron', 40), [(.34, -.06), (.34, .06)], (sx*GAUGE/2, wy, .34), (1, 0, 0), 10)
    box(K('Gangway', 'kerbblack'), -1.02, 1.02, -.3, .3, .8, 3.2)
    # pantograph on the front car's roof
    p = K('Pantograph', 'iron', 40); py = -6.1
    box(p, -.5, .5, py-.6, py+.6, 3.85, 3.93)
    for sx in (-1, 1):
        bar(p, (sx*.4, py-.5, 3.93), (sx*.4, py+.3, 4.5), .03, 4); bar(p, (sx*.4, py+.3, 4.5), (sx*.4, py-.2, 5.05), .03, 4)
    box(p, -.75, .75, py-.24, py-.16, 5.05, 5.1)
    K.flush(); outward_closed(K)
    return K.objs

def build_tram_all():
    clear(); build_tram(); marker('T01'); q = qa(KITS['T01'])
    q['parts_tris'] = {o.name.split('_', 1)[1]: sum(len(pl.vertices) - 2 for pl in o.data.polygons) for o in KITS['T01'].objs}
    q['normals'] = normals_report(KITS['T01'])
    return q

def export_tram(path):
    """Studio import: Scale Factor 4. Blender (x, y, z) arrives as Roblox (-x, z, y)."""
    bpy.ops.object.select_all(action='DESELECT')
    for o in KITS['T01'].objs:
        o.hide_set(False); o.rotation_euler = (0, 0, 0); o.location = (0, 0, 0); o.select_set(True)
    bpy.data.objects['T01_Origin__ref'].select_set(True)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options='FBX_SCALE_ALL', global_scale=SCALE,
                             mesh_smooth_type='FACE', use_mesh_modifiers=True, axis_forward='-Z', axis_up='Y')
    return path

def rails(x, y0, y1):
    for s in (-1, 1):
        bm = bmesh.new(); box(bm, x + s*GAUGE/2 - .035, x + s*GAUGE/2 + .035, y0, y1, 0, .012); ref_obj('REF_rail', bm, 'iron')

def render_tram():
    bpy.context.scene.render.image_settings.quality = 88
    need_batch1(); cull()
    for kid, fn in STREETS:
        if kid not in KITS: fn()
    S = SIGNS
    # A: 3/4 front view beside the taxi, on K08 with two rails in the +x lane
    stage()
    for y in (-24, -8, 8, 24): copy('K08', (0, y, 0))
    rails(1.75, -32, 32)
    inst('T01', (1.75, 2, .012), 0, None, {'Sign': 'RAML', 'SignBack': 'RAML'})
    show_refs(); taxi((-1.75, -9, 0), math.pi); dummy((5.0, -8, KH), -H)
    shot('tram_v1_A_side.jpg', (-9.5, -21, 3.2), (1.2, -2, 1.7), lens=28)
    shot('tram_v1_A2_doors.jpg', (-13, 6, 3.0), (1.75, 2, 1.8), lens=30)
    shot('tram_v1_A3_back.jpg', (9, 22, 4.5), (1.75, 6, 1.8), lens=30)
    # B: chase-camera view down a K08 street, the tram ahead at a bus shelter (L07 from alexandria_landmarks.py)
    stage()
    for y in range(-48, 96, 16): copy('K08', (0, y, 0))
    rails(1.75, -56, 88)
    A_ = ('B01a', P('paintsalmon', 'shuttergreen', sign='signgreen'), S[3]); B_ = ('B02b', P('paintblue', 'shutterbrown', 'awnblue', 'signnavy2', 'awnblue'), S[0])
    C_ = ('B01b', P('paintochre', 'shuttergreen', sign='signgreen'), S[1]); D_ = ('B02c', P('paintmint', 'shutterbrown', 'awnorange', 'signblack', 'awnorange'), S[11])
    E_ = ('B03a', P('paintbeige'), TOWER_SIGNS[1]); F_ = ('B02a', P('paintsand', 'shuttergreen', 'awnyellow', 'signred', 'awnyellow'), S[7])
    street_side(-1, -52, [C_, B_, A_, D_, E_, F_, A_, B_, C_]); street_side(1, -50, [D_, A_, F_, B_, E_, C_, A_, D_])
    shelter = 'not loaded'
    try:
        ns = {'__name__': 'landmarks_as_library'}
        exec(open(LM, encoding='utf-8').read(), ns)          # its own namespace, so it cannot replace this file's helpers
        ns['build_busstop']()
        for o in ns['KITS']['L07'].objs:
            c = o.copy(); c.name = 'REF_shelter_' + o.name; coll('REF').objects.link(c); c.location = (5.0, 3, KH); c.rotation_euler = (0, 0, -H)
            o.hide_render = True
        shelter = 'L07 loaded'
    except Exception as ex:
        shelter = 'L07 not loaded: %r' % ex
    inst('T01', (1.75, 4, .012), math.pi, None, {'Sign': 'RAML', 'SignBack': 'RAML'})      # heading +y, doors toward the +x kerb
    show_refs(); taxi((1.75, -24, 0)); dummy((4.6, 1.5, KH), H); dummy((5.6, -12, KH), H)
    shot('tram_v1_B_street.jpg', (1.9, -35, 3.0), (2.2, 4, 2.6), lens=22)
    shot('tram_v1_B2_stop.jpg', (9.5, -16, 3.0), (2.5, 4, 1.8), lens=26)
    return 'rendered (%s)' % shelter

if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['build']
    import json
    q = build_tram_all()
    print('QA T01 tris=%d parts=%d size_m=%s lo=%s hi=%s pen=%s bad=%s normals=%s' % (
        q['tris'], q['parts'], [round(h - l, 2) for l, h in zip(q['lo'], q['hi'])], q['lo'], q['hi'], q['pen'], q['bad_names'], q['normals']))
    print('   ', json.dumps(q['parts_tris']))
    if 'export' in args:
        stem = OUT + 'tram_v1'
        print(export_tram(stem + '.fbx'))
        bpy.ops.wm.save_as_mainfile(filepath=stem + '.blend')
        if os.path.exists(stem + '.blend1'): os.remove(stem + '.blend1')
    if 'render' in args: print(render_tram())
