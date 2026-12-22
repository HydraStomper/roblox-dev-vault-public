"""Alexandria models overhaul (2026-11-21): batch review of the chunky cars (or bikes, ids B..) v5 against the current cars (v3), headless:
  Blender -b --python alexandria_cars_v5_review.py -- OUTDIR C02,C03,...
Builds the current cars (alexandria_cars.py) and the v5 cars (alexandria_cars_v5.py) for the listed ids, puts the shared
in-game wheel set (wheels_v4.glb) on v5, renders three-quarter and side views per car with game-like glossy materials,
and writes OUTDIR/cars_v5_<ids>.png: rows = v5 3/4, current 3/4, v5 side, current side. Also OUTDIR/cars_v5_<ids>.json
(in-game triangles: body as exported + 4,976 for the shared wheels) and saves OUTDIR/cars_v5_<ids>.blend.
"""
import bpy, sys, json, math
import numpy as np
from mathutils import Vector

OUT, IDS = sys.argv[sys.argv.index('--') + 1], sys.argv[sys.argv.index('--') + 2].split(',')
D = "<vault>/06 Attachments/"
BIKE = IDS[0].startswith('B')
WHEEL_TRIS = 2008 if BIKE else 4976   # shared set: 2 x (BikeTyre 576 + BikeRim 428) or 4 x (CarTyre 672 + CarRim 572)
GAP = 2.6 if BIKE else 3.4   # spacing the v5 builders use
UNBEVEL = ('LiveryBand', 'LiveryAccent', 'Plates', 'Chrome', 'Dark', 'Indicators')   # flat details lose the bevel at export

# current cars (v3): helpers + specs + build loop only (no renders, no save)
src = open(D + "scripts/modeling/alexandria_%s.py" % ('bikes' if BIKE else 'cars')).read()
src = src[:src.index("gb = bmesh.new(); box(gb, -6, 18" if BIKE else "# ---------------- review renders ----------------")]
lst = 'BIKES' if BIKE else 'SPECS'
src = src.replace("for i, S in enumerate(%s):\n" % lst, "for i, S in enumerate(%s):\n    if S['id'] not in IDS: continue\n" % lst, 1)
exec(src, {'IDS': IDS})
for o in list(bpy.data.objects):
    if o.name.startswith('REF_'): bpy.data.objects.remove(o, do_unlink=True)
for o in bpy.data.collections['Cars'].objects: o.name = 'OLD_' + o.name
exec(open(D + "scripts/modeling/alexandria_%s_v5.py" % ('bikes' if BIKE else 'cars')).read(), {'ONLY': IDS})

sc = bpy.context.scene
def objs(cid, old): return [o for o in bpy.data.collections['Cars' if old else 'Cars5'].objects if o.name.startswith(('OLD_' if old else '') + cid + '_')]

# triangles as exported (bevel kept on the big shapes only)
dg = bpy.context.evaluated_depsgraph_get()
TRIS = {}
for cid in IDS:
    n = 0
    for o in objs(cid, False):
        grp = o.name.split('_')[1]
        if grp.startswith(('Tyre', 'Rim')): continue
        if grp in UNBEVEL and 'Bevel' in o.modifiers: o.modifiers['Bevel'].show_render = o.modifiers['Bevel'].show_viewport = False
        dg.update(); me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); n += len(me.loop_triangles); o.evaluated_get(dg).to_mesh_clear()
    TRIS[cid] = {'body': n, 'in_game': n + WHEEL_TRIS}

# shared wheel set on v5: each Tyre/Rim part keeps its box (that is how Studio's ApplyMesh fits it)
bpy.ops.import_scene.gltf(filepath=D + "alexandria/wheels_v4.glb")
WS = {o.name.split('.')[0]: o for o in bpy.context.selected_objects}
for o in WS.values(): o.hide_render = True
def bbox(o):
    vs = [o.matrix_world @ v.co for v in o.data.vertices]
    lo = Vector([min(v[i] for v in vs) for i in range(3)]); hi = Vector([max(v[i] for v in vs) for i in range(3)])
    return (lo + hi) / 2, hi - lo
for cid in IDS:
    for o in objs(cid, False):
        grp = o.name.split('_')[1]
        if not grp.startswith(('Tyre', 'Rim')) or (cid == 'C11' and grp.startswith('Tyre')): continue   # the buggy keeps its own knobbly tyres
        src_o = WS[('Bike' if BIKE else 'Car') + ('Tyre' if grp.startswith('Tyre') else ('Rim' if BIKE else 'RimP')) + ('Knobby' if cid in ('B06', 'B07') and grp.startswith('Tyre') else '')]; c, d = bbox(o); _, sd = bbox(src_o)
        sx = 1 if BIKE or c.x > o.location.x else -1
        n = bpy.data.objects.new(o.name + '_shared', src_o.data); sc.collection.objects.link(n)
        n.location = c; n.scale = (sx * d.x / sd.x, d.y / sd.y, d.z / sd.z); n['car'] = cid
        o.hide_render = True
for o in WS.values():
    for s in o.material_slots:
        p = s.material.node_tree.nodes['Principled BSDF']
        if 'Rim' in o.name: p.inputs['Base Color'].default_value = (.92, .93, .95, 1); p.inputs['Metallic'].default_value = .6; p.inputs['Roughness'].default_value = .18
        else: p.inputs['Base Color'].default_value = (.035, .035, .04, 1); p.inputs['Roughness'].default_value = .85

# game-like look: Studio colour c^(1/1.6) shown as sRGB, clear-coat paint, bright chrome, glowing lamps and sign
LOOK = {'chrome': dict(m=1, r=.12), 'bkmetal': dict(m=1, r=.15), 'bktyre': dict(r=.85), 'bkseat': dict(r=.7), 'bkengine': dict(r=.5), 'bkframe': dict(r=.4), 'bkrim': dict(m=.6, r=.2), 'glass': dict(r=.05, col=(.06, .10, .13)), 'lens': dict(e=3), 'red': dict(e=2), 'orange': dict(e=1.5),
        'tyre': dict(r=.85), 'trim': dict(r=.7), 'seat': dict(r=.7), 'black': dict(r=.3), 'white': dict(r=.3)}
for m in bpy.data.materials:
    if not m.name.startswith(('CARM_', 'CAR5M_')): continue
    k = m.name.split('_', 1)[1]; L = LOOK.get(k, dict(r=.08, coat=1))
    m.use_nodes = True; p = m.node_tree.nodes['Principled BSDF']
    c = L.get('col') or tuple(x ** 1.375 for x in m.diffuse_color[:3])
    p.inputs['Base Color'].default_value = (*c, 1); p.inputs['Metallic'].default_value = L.get('m', 0)
    p.inputs['Roughness'].default_value = L.get('r', .3); p.inputs['Coat Weight'].default_value = L.get('coat', 0)
    p.inputs['Emission Color'].default_value = (*c, 1); p.inputs['Emission Strength'].default_value = L.get('e', 0)
for o in bpy.data.objects:
    if '_LiveryAccent__' in o.name:
        m = o.data.materials[0].copy(); o.data.materials[0] = m; p = m.node_tree.nodes['Principled BSDF']
        p.inputs['Emission Color'].default_value = p.inputs['Base Color'].default_value; p.inputs['Emission Strength'].default_value = 1.5

# stage
bpy.ops.mesh.primitive_plane_add(size=80); g = bpy.context.object
gm = bpy.data.materials.new('MO_Ground'); gm.use_nodes = True
gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.55, .55, .58, 1); g.data.materials.append(gm)
sun = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sun.data.energy = 3.0; sun.data.angle = .15; sun.data.color = (1, .96, .9)
sun.rotation_euler = (math.radians(50), 0, math.radians(35)); sc.collection.objects.link(sun)
w = sc.world or bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs['Color'].default_value = (.55, .7, .95, 1); w.node_tree.nodes['Background'].inputs['Strength'].default_value = .7
sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y = 520, 360; sc.view_settings.view_transform = 'Standard'
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 50

cars = {(cid, old): objs(cid, old) + ([] if old else [o for o in sc.objects if o.get('car') == cid]) for cid in IDS for old in (False, True)}
for key, obs in cars.items():
    for o in obs: o.location = (0, 0, 0) if not o.get('car') else o.location - Vector((IDS.index(key[0]) * GAP, 0, 0))
VIEWS = {'34': (3.4, 3.8, 1.7), 'side': (5.2, 0, .8)} if BIKE else {'34': (6.2, 7.0, 3.0), 'side': (10, 0, 1.3)}
rows = []
for view, oldrow in (('34', False), ('34', True), ('side', False), ('side', True)):
    tiles = []
    for cid in IDS:
        for key, obs in cars.items():
            for o in obs: o.hide_render = key != (cid, oldrow) or (not key[1] and not o.get('car') and o.name.split('_')[1].startswith(('Tyre', 'Rim')) and not o.name.startswith('C11_Tyre'))   # v5 shows the shared wheels
        cam.location = Vector(VIEWS[view]); cam.rotation_euler = (Vector((0, 0, .55 if BIKE else .8)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
        p = f"{OUT}/_t.png"; sc.render.filepath = p; bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(p); tiles.append(np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4)); bpy.data.images.remove(im)
    rows.append(np.concatenate(tiles, axis=1))
a = np.concatenate(rows[::-1], axis=0)   # image rows are stored bottom-up
name = f"{OUT}/cars_v5_{'-'.join(IDS)}"
im = bpy.data.images.new('grid', a.shape[1], a.shape[0], alpha=True); im.pixels = a.ravel().tolist()
im.filepath_raw = name + '.png'; im.file_format = 'PNG'; im.save()
json.dump(TRIS, open(name + '.json', 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=name + '.blend')
print('REVIEW_DONE', name, TRIS)
