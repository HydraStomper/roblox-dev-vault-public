"""Export the chunky Classic Saloon v4 (scene 'MO_New', built by alexandria_taxi_v4.py with the round-3 knobs below)
for Studio, plus a placement table so each new mesh drops onto the rigged model without moving the rig.
Run in Blender (unrestricted) after building v2 into scene 'MO_Old' and v4 (its default knobs) into 'MO_New'.
Placement maths (measured on the rig: hull-local = 4 * (x, z, -y) + offset; parts are turned 180 deg about Y, which
does not change box sizes): newSize = 4 * (dx, dz, dy); newHullLocalPos = oldHullLocalPos + 4 * (cx, cz, -cy)_new - same_old.
Wheels are not exported: Studio uses the shared set (alexandria_wheels_v4.py); the rim part grows by RIM_SCALE and the
tyre part by TYRE_SCALE on its two round axes (its centre and the rig stay; it sits about 0.06 studs into the road).
"""
import bpy, json
from mathutils import Vector
OUT = "<vault>/06 Attachments/alexandria/saloon_v4"
RIM, TYRE = .28, .355   # round 5 (2026-11-21): rim radius (v2 .24) and tyre radius (rig .34; wheel centres unchanged)
UNBEVEL = ('CheckBand', 'Flares', 'Chrome', 'SeaStripe', 'DoorLines', 'Plates', 'Grille', 'SteeringWheel', 'Antenna', 'RoofSignBase')   # flat details: the bevel only tripled their triangles

def boxes(scene, pre):
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    out, tris = {}, {}
    for o in scene.objects:
        if not o.name.startswith(pre) or o.type != 'MESH': continue
        n = o.name[len(pre):]
        if n.startswith('Tyre') or n.startswith('Rim'): continue
        me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles()
        vs = [o.matrix_world @ v.co for v in me.vertices]
        lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
        hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
        out[n] = {'c': list((lo + hi) / 2), 'd': list(hi - lo)}; tris[n] = len(me.loop_triangles)
        o.evaluated_get(dg).to_mesh_clear()
    return out, tris

new_sc, old_sc = bpy.data.scenes['MO_New'], bpy.data.scenes['MO_Old']
for o in new_sc.objects:
    if o.name.startswith('TX4_') and o.name[4:] in UNBEVEL and 'Bevel' in o.modifiers: o.modifiers.remove(o.modifiers['Bevel'])
new, tris = boxes(new_sc, 'TX4_')
old, _ = boxes(old_sc, 'TX2_')
table = {}
for n, b in new.items():
    if n not in old: continue
    co, cn, dn = old[n]['c'], b['c'], b['d']
    table[n] = {'size': [4 * dn[0], 4 * dn[2], 4 * dn[1]],
                'shift': [4 * (cn[0] - co[0]), 4 * (cn[2] - co[2]), -4 * (cn[1] - co[1])]}
win = bpy.context.window; prev = win.scene; win.scene = new_sc
try:
    for o in new_sc.objects:
        keep = o.name.startswith('TX4_') and o.name[4:] in table
        o.select_set(keep)
        if keep: o.data.name = o.name[4:]   # glTF names parts after the mesh data
    bpy.ops.export_scene.gltf(filepath=OUT + '.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=True)
finally:
    win.scene = prev
json.dump({'RIM_SCALE': RIM / .24, 'TYRE_SCALE': TYRE / .34, 'parts': table}, open(OUT + '_placement.json', 'w'), indent=1)
RESULT = {'parts': len(table), 'tris_body': sum(tris.values()), 'tris': tris}
