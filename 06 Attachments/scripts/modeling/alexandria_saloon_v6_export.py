"""Classic Saloon v6 (hand fix, 2026-12-02): export only the changed / new parts from saloon_v6.blend.
  Blender -b alexandria/saloon_v6.blend --python scripts/modeling/alexandria_saloon_v6_export.py -- OUTDIR
Writes OUTDIR/saloon_v6.glb (meshes "SAL6_<Part>") and saloon_v6.json: ref = Blender centre of Body (unchanged from v5),
g[Part] = { c = centre, d = size } in metres. Studio: hull-local (4x, 4z, -4y) studs, parts turned 180 deg about Y.
"""
import bpy, bmesh, sys, json
from mathutils import Vector

OUT = sys.argv[sys.argv.index('--') + 1]
CHANGED = ['Flares', 'BumperF', 'BumperR', 'Antenna', 'Mirrors', 'DoorLines', 'RoofSign', 'RoofSignBase', 'HeadLenses',
           'Skirts', 'LampRings', 'LampSparks', 'Glints', 'SignText', 'HubCaps']
sc = bpy.data.scenes['Fix']; bpy.context.window.scene = sc
dg = bpy.context.evaluated_depsgraph_get()

def baked(o):   # evaluated mesh in world space
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
    me.transform(o.matrix_world); return me
def box(me):
    lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)])
    return {'c': [round(x, 4) for x in (lo + hi) / 2], 'd': [round(x, 4) for x in hi - lo]}

meshes = {n: baked(bpy.data.objects['TX4_' + n]) for n in CHANGED}
# one hub cap per wheel, so each can be welded to its own rim (a single part would not follow steering)
hubs = meshes.pop('HubCaps')
for tag, sx, sy in (('FL', -1, 1), ('FR', 1, 1), ('RL', -1, -1), ('RR', 1, -1)):
    bm = bmesh.new(); bm.from_mesh(hubs)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x * sx < 0 or v.co.y * sy < 0], context='VERTS')
    me = bpy.data.meshes.new('h'); bm.to_mesh(me); bm.free(); meshes['Hub' + tag] = me

data = {'ref': box(baked(bpy.data.objects['TX4_Body']))['c'],
        'glass': box(baked(bpy.data.objects['TX4_Glass'])), 'g': {n: box(m) for n, m in meshes.items()}}
assert len(data['g']) == 18 and all(max(g['d']) > 0 for g in data['g'].values())

out = []
for n, me in meshes.items():
    me.name = 'SAL6_' + n
    o = bpy.data.objects.new('SAL6_' + n, me); sc.collection.objects.link(o); out.append(o)
for o in sc.objects: o.select_set(o in out)
bpy.ops.export_scene.gltf(filepath=OUT + '/saloon_v6.glb', export_format='GLB', use_selection=True, export_yup=True)
json.dump(data, open(OUT + '/saloon_v6.json', 'w'), indent=1)
print('EXPORT_DONE', len(out))
