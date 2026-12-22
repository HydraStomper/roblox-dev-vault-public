"""Alexandria models overhaul (2026-11-22): export the v5 cars or bikes for Studio, headless:
  Blender -b --python alexandria_v5_export.py -- OUTDIR C02,C03,...   (ids all cars or all bikes)
Writes OUTDIR/v5_<first>-<last>.glb (one mesh per part group, mesh named "<ID>_<Group>"; wheels are left out because
Studio uses the shared set, except the Buggy's own knobbly tyres) and OUTDIR/v5_<first>-<last>.json with, per vehicle and
group, the Blender box (centre, size in metres) of the current part (v3 builder, what Studio holds now) and of the v5 part.
Studio (v5_import.luau) turns these into each part's new Size and position, using its current part to fix the offset.
"""
import bpy, sys, json
from mathutils import Vector

OUT, IDS = sys.argv[sys.argv.index('--') + 1], sys.argv[sys.argv.index('--') + 2].split(',')
BIKE = IDS[0].startswith('B')
M = "<vault>/06 Attachments/scripts/modeling/"
UNBEVEL = ('LiveryBand', 'LiveryAccent', 'Plates', 'Chrome', 'Dark', 'Indicators')   # flat details: bevel only adds triangles

src = open(M + ('alexandria_bikes.py' if BIKE else 'alexandria_cars.py')).read()
src = src[:src.index("gb = bmesh.new(); box(gb, -6, 18" if BIKE else "# ---------------- review renders ----------------")]
lst = 'BIKES' if BIKE else 'SPECS'
src = src.replace("for i, S in enumerate(%s):\n" % lst, "for i, S in enumerate(%s):\n    if S['id'] not in IDS: continue\n" % lst, 1)
exec(src, {'IDS': IDS})
for o in list(bpy.data.objects):
    if o.name.startswith('REF_'): bpy.data.objects.remove(o, do_unlink=True)
for o in bpy.data.collections['Cars'].objects: o.name = 'OLD_' + o.name
exec(open(M + ('alexandria_bikes_v5.py' if BIKE else 'alexandria_cars_v5.py')).read(), {'ONLY': IDS})

dg = bpy.context.evaluated_depsgraph_get()
def boxes(coll, pre):
    out = {}
    for o in coll.objects:
        if o.type != 'MESH': continue
        cid, rest = o.name[len(pre):].split('_', 1); grp = rest.split('__')[0]
        if not BIKE and grp in UNBEVEL and 'Bevel' in o.modifiers: o.modifiers.remove(o.modifiers['Bevel'])
        dg.update(); me = o.evaluated_get(dg).to_mesh()
        vs = [v.co for v in me.vertices]   # object-local: each car sits at its own x offset
        lo = Vector([min(v[i] for v in vs) for i in range(3)]); hi = Vector([max(v[i] for v in vs) for i in range(3)])
        b = out.setdefault(cid, {}).setdefault(grp, [lo, hi])
        n = len(vs); col = o.data.materials[0].diffuse_color   # the biggest piece of the group sets its colour
        if n > COLS.get((pre, cid, grp), (0,))[0]: COLS[(pre, cid, grp)] = (n, [round(255 * c ** (1 / 1.6)) for c in col[:3]])
        b[0] = Vector([min(b[0][i], lo[i]) for i in range(3)]); b[1] = Vector([max(b[1][i], hi[i]) for i in range(3)])
        o.evaluated_get(dg).to_mesh_clear()
    return {c: {g: {'c': [round(x, 4) for x in (lo + hi) / 2], 'd': [round(x, 4) for x in hi - lo], 'rgb': COLS[(pre, c, g)][1]} for g, (lo, hi) in gs.items()} for c, gs in out.items()}
COLS = {}
old, new = boxes(bpy.data.collections['Cars'], 'OLD_'), boxes(bpy.data.collections['Cars5'], '')

# one mesh per (vehicle, group): join same-group looks, name the mesh data (glTF names parts after it)
sc = bpy.context.scene
keep = []
for cid in IDS:
    groups = {}
    for o in bpy.data.collections['Cars5'].objects:
        if not o.name.startswith(cid + '_'): continue
        grp = o.name.split('_', 1)[1].split('__')[0]
        if grp.startswith('Rim') or (grp.startswith('Tyre') and cid != 'C11'): continue
        groups.setdefault(grp, []).append(o)
    for grp, obs in groups.items():
        for o in obs: o.location = (0, 0, 0)
        if len(obs) > 1:
            with bpy.context.temp_override(active_object=obs[0], selected_editable_objects=obs, selected_objects=obs):
                bpy.ops.object.join()
        obs[0].name = obs[0].data.name = cid + '_' + grp; keep.append(obs[0])
for o in sc.objects: o.select_set(o in keep)
name = f"{OUT}/v5_{IDS[0]}-{IDS[-1]}"
bpy.ops.export_scene.gltf(filepath=name + '.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=True)
json.dump({'old': old, 'new': new}, open(name + '.json', 'w'), indent=1)
print('EXPORT_DONE', name, len(keep))
