"""Alexandria models overhaul (2026-11-21): one lineup image of all 20 vehicles for sale in the v5 look, in price-ladder
order (TaxiConfig): row 1-2 cars (Classic Saloon v5 first), row 3-4 bikes. Shared in-game wheels (wheels_v4.glb; knobbly
bike tyre on the dirt bikes, the Buggy keeps its own knobbly tyres), game-like glossy materials. Headless:
  Blender -b --python alexandria_v5_lineup.py -- OUT.png
"""
import bpy, sys, math
import numpy as np
from mathutils import Vector

OUT = sys.argv[sys.argv.index('--') + 1]
M = "<vault>/06 Attachments/scripts/modeling/"
CARS = ['C02', 'C04', 'C03', 'C08', 'C06', 'C11', 'C05', 'C07', 'C09']   # ladder after the Classic Saloon
BIKES = ['B01', 'B02', 'B06', 'B03', 'B05', 'B04', 'B08', 'B07', 'B10', 'B09']

def keep(prefix_coll, name):   # move what a builder made out of its collection (the v5 builders clear 'Cars5' on start)
    c = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(c)
    for o in list(prefix_coll.objects): prefix_coll.objects.unlink(o); c.objects.link(o)
exec(open(M + "alexandria_bikes_v5.py").read(), {'ONLY': BIKES}); keep(bpy.data.collections['Cars5'], 'L_Bikes')
exec(open(M + "alexandria_cars_v5.py").read(), {'ONLY': CARS}); keep(bpy.data.collections['Cars5'], 'L_Cars')
exec(open(M + "alexandria_taxi_v4.py").read(), {})
sc = bpy.context.scene

def group(o): return o.name.split('_')[1].split('.')[0]
VEH = {'SALOON': [o for o in bpy.data.collections['Taxi4'].objects]}
for cid in CARS + BIKES:
    VEH[cid] = [o for o in bpy.data.collections['L_Bikes' if cid[0] == 'B' else 'L_Cars'].objects if o.name.startswith(cid + '_')]

# shared wheels: each Tyre/Rim part keeps its box, as MeshPart:ApplyMesh does in Studio
bpy.ops.import_scene.gltf(filepath="<vault>/06 Attachments/alexandria/wheels_v4.glb")
WS = {o.name.split('.')[0]: o for o in bpy.context.selected_objects}
for o in WS.values(): o.hide_render = True
def bbox(obs):
    vs = [o.matrix_world @ v.co for o in obs for v in o.data.vertices]
    lo = Vector([min(v[i] for v in vs) for i in range(3)]); hi = Vector([max(v[i] for v in vs) for i in range(3)])
    return (lo + hi) / 2, hi - lo
for vid, obs in VEH.items():
    bike = vid[0] == 'B'; mid, _ = bbox(obs)
    for o in list(obs):
        g = group(o)
        if not g.startswith(('Tyre', 'Rim')) or (vid == 'C11' and g.startswith('Tyre')): continue
        name = ('Bike' if bike else 'Car') + ('Tyre' if g.startswith('Tyre') else ('Rim' if bike else 'RimP'))
        if vid in ('B06', 'B07') and g.startswith('Tyre'): name = 'BikeTyreKnobby'
        c, d = bbox([o]); _, sd = bbox([WS[name]])
        if vid == 'SALOON' and g.startswith('Tyre'): d = Vector((d.x, d.y * .355 / .34, d.z * .355 / .34))   # v5 tyre scale
        sx = 1 if bike or c.x > mid.x else -1
        n = bpy.data.objects.new(o.name + '_shared', WS[name].data); sc.collection.objects.link(n)
        n.location = c; n.scale = (sx * d.x / sd.x, d.y / sd.y, d.z / sd.z)
        o.hide_render = True; obs.append(n)

LOOK = {'chrome': dict(m=1, r=.12), 'bkmetal': dict(m=1, r=.15), 'bktyre': dict(r=.85), 'bkseat': dict(r=.7), 'bkengine': dict(r=.5),
        'bkframe': dict(r=.4), 'bkrim': dict(m=.6, r=.2), 'glass': dict(r=.05, col=(.06, .10, .13)), 'lens': dict(e=3), 'red': dict(e=2),
        'orange': dict(e=1.5), 'tyre': dict(r=.85), 'trim': dict(r=.7), 'seat': dict(r=.7), 'black': dict(r=.3), 'white': dict(r=.3)}
for m in bpy.data.materials:
    if not m.name.startswith(('CAR5M_', 'TX4M_')): continue
    k = m.name.split('_', 1)[1]; L = LOOK.get(k, dict(r=.08, coat=1))
    p = m.node_tree.nodes['Principled BSDF']; c = L.get('col') or tuple(x ** 1.375 for x in m.diffuse_color[:3])
    p.inputs['Base Color'].default_value = (*c, 1); p.inputs['Metallic'].default_value = L.get('m', 0)
    p.inputs['Roughness'].default_value = L.get('r', .3); p.inputs['Coat Weight'].default_value = L.get('coat', 0)
    p.inputs['Emission Color'].default_value = (*c, 1); p.inputs['Emission Strength'].default_value = L.get('e', 0)
for o in bpy.data.objects:   # roof signs are Neon in Studio
    if '_LiveryAccent__' in o.name or o.name == 'TX4_RoofSign':
        m = o.data.materials[0].copy(); o.data.materials[0] = m; p = m.node_tree.nodes['Principled BSDF']
        p.inputs['Emission Color'].default_value = p.inputs['Base Color'].default_value; p.inputs['Emission Strength'].default_value = 1.5
for o in WS.values():
    for s in o.material_slots:
        p = s.material.node_tree.nodes['Principled BSDF']
        if 'Rim' in o.name: p.inputs['Base Color'].default_value = (.92, .93, .95, 1); p.inputs['Metallic'].default_value = .6; p.inputs['Roughness'].default_value = .18
        else: p.inputs['Base Color'].default_value = (.035, .035, .04, 1); p.inputs['Roughness'].default_value = .85

bpy.ops.mesh.primitive_plane_add(size=200); g = bpy.context.object
gm = bpy.data.materials.new('MO_Ground'); gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.55, .55, .58, 1); g.data.materials.append(gm)
sun = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sun.data.energy = 3.0; sun.data.angle = .15; sun.data.color = (1, .96, .9)
sun.rotation_euler = (math.radians(50), 0, math.radians(35)); sc.collection.objects.link(sun)
w = sc.world or bpy.data.worlds.new('W'); sc.world = w
w.node_tree.nodes['Background'].inputs['Color'].default_value = (.55, .7, .95, 1); w.node_tree.nodes['Background'].inputs['Strength'].default_value = .7
sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y = 480, 330; sc.view_settings.view_transform = 'Standard'
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 50

ORDER = ['SALOON'] + CARS + BIKES
tiles = []
for vid in ORDER:
    for v2, obs in VEH.items():
        for o in obs:
            if not (o.name.endswith('_shared') or not group(o).startswith(('Tyre', 'Rim')) or (v2 == 'C11' and group(o).startswith('Tyre'))): continue
            o.hide_render = v2 != vid
    c, _ = bbox([o for o in VEH[vid] if not o.hide_render]); c.z = 0
    off = Vector((3.4, 3.8, 1.7)) if vid[0] == 'B' else Vector((6.2, 7.0, 3.0))
    cam.location = c + off; cam.rotation_euler = (c + Vector((0, 0, .55 if vid[0] == 'B' else .8)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    p = OUT + '_t.png'; sc.render.filepath = p; bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(p); tiles.append(np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4)); bpy.data.images.remove(im)
rows = [np.concatenate(tiles[i:i + 5], axis=1) for i in range(0, 20, 5)]
a = np.concatenate(rows[::-1], axis=0)
im = bpy.data.images.new('grid', a.shape[1], a.shape[0], alpha=True); im.pixels = a.ravel().tolist()
im.filepath_raw = OUT; im.file_format = 'PNG'; im.save()
print('LINEUP_DONE', OUT)
