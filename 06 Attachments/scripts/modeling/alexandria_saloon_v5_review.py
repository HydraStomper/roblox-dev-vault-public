"""Alexandria models overhaul (2026-11-21): review renders of the chunky Saloon (Taxi4 collection, alexandria_taxi_v4.py)
next to the current one (Taxi2, alexandria_taxi_v2.py), both on the shared in-game wheel set (wheels_v4.glb) and with
game-like glossy materials. Run in Blender (unrestricted) after building both collections:
ns = {'OUT': folder, 'RIM': {'Taxi2': .24, 'Taxi4': .265}}; exec(open(path).read(), ns); ns['RESULT'].
Writes <OUT>/saloon_<view>_new-left_old-right.png for front, side, front34 and rear34.
"""
import bpy, math
import numpy as np
from mathutils import Vector

OUT = globals().get('OUT', '/tmp')
RIM = globals().get('RIM', {'Taxi2': .24, 'Taxi4': .28})
TYRE = globals().get('TYRE', {'Taxi2': .34, 'Taxi4': .355})   # tyre outer radius; the rig's wheel centres stay
WHEELS = "<vault>/06 Attachments/alexandria/wheels_v4.glb"
AX, WZ, TX = (1.32, -1.32), .34, .77   # axles, wheel centre height, track half-width (rig, unchanged)

sc = bpy.data.scenes.get('MO_Review') or bpy.data.scenes.new('MO_Review')
win = bpy.context.window; win.scene = sc
for o in list(sc.objects): bpy.data.objects.remove(o, do_unlink=True)

# game-like look: bright sRGB-ish colours (c^(1/1.6), as in Studio), clear-coat paint, bright chrome, emissive lamps
LOOK = {'yellow': dict(r=.08, coat=1), 'black': dict(r=.3), 'teal': dict(r=.08, coat=1), 'chrome': dict(m=1, r=.12),
        'glass': dict(r=.05, col=(.06, .10, .13)), 'lens': dict(e=3), 'red': dict(e=2), 'orange': dict(e=1.5),
        'tyre': dict(r=.85), 'white': dict(r=.4), 'trim': dict(r=.7), 'seat': dict(r=.7)}
for m in bpy.data.materials:
    if not m.name[:5] in ('TX2M_', 'TX4M_'): continue
    k = m.name[5:]; L = LOOK.get(k, {})
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    c = L.get('col') or tuple(x ** 1.375 for x in m.diffuse_color[:3])   # linear of the Studio sRGB colour c^(1/1.6)
    p.inputs['Base Color'].default_value = (*c, 1)
    p.inputs['Metallic'].default_value = L.get('m', 0)
    p.inputs['Roughness'].default_value = L.get('r', .3)
    p.inputs['Coat Weight'].default_value = L.get('coat', 0)
    p.inputs['Emission Strength'].default_value = L.get('e', 0)
    p.inputs['Emission Color'].default_value = (*c, 1)

# shared wheel set, imported once into a hidden collection
WC = bpy.data.collections.get('MO_WheelSet')
if not WC:
    WC = bpy.data.collections.new('MO_WheelSet')
    tmp = bpy.data.scenes.new('MO_tmp'); win.scene = tmp
    bpy.ops.import_scene.gltf(filepath=WHEELS)
    for o in list(tmp.objects):
        for c in o.users_collection: c.objects.unlink(o)
        WC.objects.link(o)
    bpy.data.scenes.remove(tmp); win.scene = sc
for o in WC.objects:
    for s in o.material_slots:
        p = s.material.node_tree.nodes.get('Principled BSDF')
        if 'Rim' in o.name:   # bright chrome-white rim so the 5 spokes read at phone size
            p.inputs['Base Color'].default_value = (.92, .93, .95, 1); p.inputs['Metallic'].default_value = .6; p.inputs['Roughness'].default_value = .18
        else:
            p.inputs['Base Color'].default_value = (.035, .035, .04, 1); p.inputs['Roughness'].default_value = .85

WS = {o.name.split('.')[0]: o for o in WC.objects}
def car(name, coll):
    for o in coll.objects:   # the built-in lathe wheels are replaced by the shared set
        if o.name[4:6] in ('Ty', 'Ri'): o.hide_render = True
    e = bpy.data.objects.new(name, None); e.instance_type = 'COLLECTION'; e.instance_collection = coll; sc.collection.objects.link(e)
    for yc in AX:
        for sx in (1, -1):
            t = bpy.data.objects.new(name + '_T', WS['CarTyre'].data); t.location = (sx * TX, yc, WZ)
            q = TYRE[coll.name] / .34; t.scale = (sx, q, q)   # the tyre mesh is closed on its inner side: mirror it too
            r = bpy.data.objects.new(name + '_R', WS['CarRimP'].data)   # spoke face outward: mirror the one rim on the left
            s = RIM[coll.name] / .246; r.scale = (sx, s, s); r.location = (sx * (TX + .028), yc, WZ)
            for o in (t, r): o.parent = e; sc.collection.objects.link(o)
    return e

new, old = car('NEW', bpy.data.collections['Taxi4']), car('OLD', bpy.data.collections['Taxi2'])
for o in bpy.data.objects:   # the roof sign is Neon in Studio
    if o.name in ('TX2_RoofSign', 'TX4_RoofSign'):
        m = o.data.materials[0].copy(); m.name = 'MO_SignNeon'; o.data.materials[0] = m
        p = m.node_tree.nodes['Principled BSDF']; p.inputs['Emission Color'].default_value = p.inputs['Base Color'].default_value
        p.inputs['Emission Strength'].default_value = 1.5

# stage: warm afternoon sun, sky, light ground
bpy.ops.mesh.primitive_plane_add(size=60); g = bpy.context.object
gm = bpy.data.materials.get('MO_Ground') or bpy.data.materials.new('MO_Ground'); gm.use_nodes = True
gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.55, .55, .58, 1)
gm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .6
g.data.materials.append(gm)
sun = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sun.data.energy = 3.0; sun.data.angle = .15
sun.rotation_euler = (math.radians(50), 0, math.radians(35)); sun.data.color = (1, .96, .9); sc.collection.objects.link(sun)
w = sc.world or bpy.data.worlds.new('MO_World'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs['Color'].default_value = (.55, .7, .95, 1)
w.node_tree.nodes['Background'].inputs['Strength'].default_value = .7
sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x, sc.render.resolution_y = 800, 600
sc.view_settings.view_transform = 'Standard'
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 55

VIEWS = {'front': (0, 9, 1.2), 'side': (9, 0, 1.1), 'front34': (6, 6.6, 2.6), 'rear34': (-6, -6.6, 2.6)}
def shot(path, d):
    cam.location = Vector(d); cam.rotation_euler = (Vector((0, 0, .75)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)

RESULT = {}
for v, d in VIEWS.items():
    parts = []
    for show, hide, tag in ((new, old, 'n'), (old, new, 'o')):
        hide.hide_render = True; show.hide_render = False
        for c in hide.children: c.hide_render = True
        for c in show.children: c.hide_render = False
        p = f"{OUT}/_tmp_{v}_{tag}.png"; shot(p, d)
        im = bpy.data.images.load(p); a = np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4); parts.append(a); bpy.data.images.remove(im)
    a = np.concatenate(parts, axis=1)
    im = bpy.data.images.new('cmp', a.shape[1], a.shape[0], alpha=True); im.pixels = a.ravel().tolist()
    im.filepath_raw = f"{OUT}/saloon_{v}_new-left_old-right.png"; im.file_format = 'PNG'; im.save(); bpy.data.images.remove(im)
    RESULT[v] = f"{OUT}/saloon_{v}_new-left_old-right.png"
