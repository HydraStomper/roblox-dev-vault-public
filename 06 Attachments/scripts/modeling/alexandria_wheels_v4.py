"""Alexandria visual overhaul (2026-11-19): shared wheel set for cars and bikes.
Run inside Blender (unrestricted): exec(open(path).read(), ns); ns['RESULT'].
Units: metres, wheel axis on x, centred at the origin. Builds in its own scene 'Wheels_v4' so other sessions' scenes stay untouched.
Meshes (named after their use, applied in Studio with MeshPart:ApplyMesh, part Size kept):
  CarTyre   tyre with sidewall bulge, a centre groove and shoulder lugs (all 4 car tyres)
  CarRimP   chunky 5-spoke alloy, face on +x;  CarRimN  the same, face on -x (the other side of the car)
  BikeTyre  round knobbly profile;  BikeRim  5 fat spokes, both faces
  BikeTyreKnobby  the bike tyre with big off-road knobs (2026-11-21: Dirt 125 and Dirt 450)
"""
import bpy, bmesh, math
from mathutils import Vector

OUT = "<vault>/06 Attachments/alexandria/wheels_v4.glb"
SC = bpy.data.scenes.get('Wheels_v4') or bpy.data.scenes.new('Wheels_v4')
for o in list(SC.objects): bpy.data.objects.remove(o, do_unlink=True)

def mat(name, rgb, metal, rough):
    m = bpy.data.materials.get('W4_' + name) or bpy.data.materials.new('W4_' + name)
    m.diffuse_color = (*rgb, 1); m.metallic = metal; m.roughness = rough
    return m
TYRE, ALLOY = mat('tyre', (.03, .03, .035), 0, .9), mat('alloy', (.8, .81, .83), 1, .25)

def lathe(bm, prof, n, closed=True, lug=None):
    """Revolve (x, r) points about the x axis. lug(i, seg) -> radius change, for tread blocks."""
    rings = []
    for s in range(n):
        a = 2*math.pi*s/n
        ring = []
        for i, (x, r) in enumerate(prof):
            rr = max(r + (lug(i, s) if lug else 0), 0)
            ring.append(bm.verts.new((x, rr*math.cos(a), rr*math.sin(a))))
        rings.append(ring)
    m = len(prof)
    for s in range(n):
        A, B = rings[s], rings[(s+1) % n]
        for i in range(m if closed else m - 1):
            j = (i+1) % m
            try: bm.faces.new((A[i], B[i], B[j], A[j]))
            except ValueError: pass

def spoke(bm, ang, r0, r1, x0, x1, w0, w1, d):
    """A tapered bar from radius r0 (at x0, width w0) to r1 (at x1, width w1), d thick along x."""
    c, s = math.cos(ang), math.sin(ang)
    vs = []
    for r, x, w in ((r0, x0, w0), (r1, x1, w1)):
        for dx in (-d/2, d/2):
            for t in (-w/2, w/2):
                vs.append(bm.verts.new((x + dx, r*c - t*s, r*s + t*c)))
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([vs[i] for i in f])

def obj(bm, name, m, smooth_deg=40):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces: f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2: e.smooth = e.calc_face_angle() < math.radians(smooth_deg)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    me.materials.append(m)
    ob = bpy.data.objects.new(name, me); SC.collection.objects.link(ob)
    return ob

N = 24  # 2026-11-19: 32 put the Saloon at 18k triangles; 24 still reads round at driving distance
# ---- car tyre: outer r .34, bead r .24, half width .11 ----
P = [(-.104, .24), (-.112, .29), (-.104, .328), (-.085, .339), (-.045, .34), (-.012, .34), (-.006, .331), (.006, .331),
     (.012, .34), (.045, .34), (.085, .339), (.104, .328), (.112, .29), (.104, .24)]
SHOULDER = {3, 4, 9, 10}
obj_t = bmesh.new()
lathe(obj_t, P, N, lug=lambda i, s: -.012 if (i in SHOULDER and s % 2) else 0)
obj(obj_t, 'CarTyre', TYRE, 30)

# ---- car rim: lip r .24, half width .098, face on +x ----
def car_rim(name, sx):
    bm = bmesh.new()
    lathe(bm, [(-.098, .238), (-.098, .214), (.072, .214), (.084, .203), (.098, .228), (.098, .24), (.088, .246)], N, closed=False)
    lathe(bm, [(.03, 0), (.03, .088), (.07, .095), (.088, .078), (.096, .04), (.098, 0)], 16, closed=False)   # chunky hub and centre cap
    lathe(bm, [(-.04, 0), (-.04, .17), (-.03, .17), (-.03, 0)], 24, closed=False)   # brake disc behind the spokes
    for k in range(5):   # 2026-11-20 owner brief "bright, chunky, glossy": 5 fat spokes read on a phone, 10 thin ones did not
        spoke(bm, 2*math.pi*k/5, .085, .212, .074, .07, .068, .056, .045)
    if sx < 0:
        for v in bm.verts: v.co.x = -v.co.x
    return obj(bm, name, ALLOY)
car_rim('CarRimP', 1); car_rim('CarRimN', -1)

# ---- bike tyre: outer r .30, bead r .198, half width .07, round with knobs ----
BP = [(-.05, .198), (-.066, .22), (-.07, .25), (-.062, .278), (-.042, .294), (-.015, .30), (.015, .30), (.042, .294), (.062, .278), (.07, .25), (.066, .22), (.05, .198)]
bm = bmesh.new()
lathe(bm, BP, N, lug=lambda i, s: -.01 if (i in (4, 5, 6, 7) and (s + (i in (5, 6))) % 2) else 0)
obj(bm, 'BikeTyre', TYRE, 30)
bm = bmesh.new()   # big chunky knobs: the tread tells a kid "dirt bike"
lathe(bm, BP, 36, lug=lambda i, s: .024 if (i in (3, 4, 5, 6, 7, 8) and (s + (i in (5, 6))) % 2 == 0) else 0)
obj(bm, 'BikeTyreKnobby', TYRE, 30)

# ---- bike rim: lip r .198, half width .05, 6 twin spokes in the middle ----
bm = bmesh.new()
lathe(bm, [(-.05, .198), (-.05, .19), (-.04, .178), (.04, .178), (.05, .19), (.05, .198)], N, closed=False)
lathe(bm, [(-.05, 0), (-.05, .045), (-.035, .055), (.035, .055), (.05, .045), (.05, 0)], 16, closed=False)
for k in range(5):   # chunky: 5 fat spokes, like the car rim
    spoke(bm, 2*math.pi*k/5, .05, .18, 0, 0, .075, .05, .04)
obj(bm, 'BikeRim', ALLOY)

# ---- export (each object at the origin; Studio only takes the mesh) ----
tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in SC.objects}
with bpy.context.temp_override(scene=SC, view_layer=SC.view_layers[0]):   # also works headless (no window)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_active_scene=True, export_yup=True, export_apply=True)
RESULT = {'tris': tris, 'out': OUT}
