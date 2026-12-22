"""Alexandria visual overhaul (2026-11-19): lighter Saloon trims for the 8-12k triangle budget.
Rebuilds alexandria_taxi_v2.py in its own scene 'MO_Taxi' (no review renders) and exports CheckBand, Flares and Chrome
WITHOUT the 1-segment bevel (it tripled the 40 check squares). Bounding boxes are unchanged, so Studio swaps them with
MeshPart:ApplyMesh and keeps each part's Size. Run in Blender (unrestricted): exec(open(path).read(), ns); ns['RESULT'].
"""
import bpy
BASE = "<vault>/06 Attachments/"
OUT = BASE + "alexandria/saloon_trims_v4.glb"
KEEP = ('CheckBand', 'Flares', 'Chrome')

src = open(BASE + "scripts/modeling/alexandria_taxi_v2.py").read().split("# ---------------- QA ----------------")[0]
sc = bpy.data.scenes.get('MO_Taxi') or bpy.data.scenes.new('MO_Taxi')
win = bpy.context.window; prev = win.scene; win.scene = sc
try:
    exec(src, {})
    for o in [o for o in bpy.data.objects if o.name.startswith('TX2_')]:
        if o.name[4:] in KEEP:
            o.modifiers.remove(o.modifiers['Bevel'])
            o.name = o.data.name = o.name[4:]   # glTF names parts after the mesh data
        else:
            bpy.data.objects.remove(o, do_unlink=True)
    for o in sc.objects: o.select_set(o.name in KEEP)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_yup=True, export_apply=True)
    dg = bpy.context.evaluated_depsgraph_get()
    tris = {}
    for n in KEEP:
        me = bpy.data.objects[n].evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); tris[n] = len(me.loop_triangles)
        bpy.data.objects[n].evaluated_get(dg).to_mesh_clear()
finally:
    win.scene = prev
RESULT = {'tris': tris, 'out': OUT}
