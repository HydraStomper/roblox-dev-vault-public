"""Checkpoint mode art for Sea Road Rush: an officer uniform set and six driver faces, in the approved car look
(same helpers, colours and QA as alexandria_city_kit.py / alexandria_modes_art.py).
Run headless:  Blender -b --python alexandria_checkpoint_art.py -- [render] [export]
Units: metres, +z up, 4.0 studs per metre on export (OBJ: forward -Z, up Y). Names <ID>_<Part>__<look>.
Every piece is a set of separate meshes that share ONE origin, a body part of an R15 avatar (R15: head 0.3 m = 1.2 studs).
Front of the avatar = Blender +y (Roblox -Z), the avatar's right = Blender +x. Everything is left-right symmetric.
  Officer set (navy and yellow)
  O01 Cap          origin = head centre. Navy cap, yellow band, black peak, white star badge.
  O02 Badge        origin = right upper arm centre. Shoulder patch on the outer face (+x): yellow border, navy, white star.
  O03 Belt         origin = lower torso centre. Black belt, yellow buckle, navy pouch on the right hip.
  O04 Vest         origin = upper torso centre. Yellow vest (front + back panels, shoulder straps), white stripes, navy pocket.
  Drivers (origin = head centre; head = a 0.3 m cylinder; hair, glasses, moustache ... are separate meshes)
  D01 Driver1 short brown hair with a quiff + round glasses     (traffic driver 1: light skin, green shirt)
  D02 Driver2 black bob with a fringe and a red bow             (driver 2: mid skin, white shirt)
  D03 Driver3 big black afro + square glasses                   (driver 3: brown skin, blue shirt)
  D04 Driver4 grey side tufts, big white moustache and beard    (driver 4: dark skin, purple shirt)
  D05 Driver5 ginger ponytail with a red tie + sunglasses       (driver 5: light skin, red shirt)
  D06 Driver6 tan flat cap, curly black moustache, sideburns    (driver 6: mid skin, orange shirt)
"""
import bpy, bmesh, math, os, sys
from mathutils import Vector

HERE = "<vault>/06 Attachments/"
exec(open(HERE + "scripts/modeling/alexandria_city_kit.py").read(), globals())  # box, lathe_z, sweep, Kit, qa, ...
OUT = HERE + "alexandria/"
EXP = OUT + "checkpoint_art/"

COL.update({
    'hairbrown': ((0.30, 0.17, 0.08), 0.0, 0.6), 'hairblack': ((0.04, 0.035, 0.045), 0.0, 0.5),
    'hairginger': ((0.80, 0.30, 0.07), 0.0, 0.6), 'hairgrey': ((0.80, 0.80, 0.82), 0.0, 0.6),
    'captan': ((0.62, 0.50, 0.32), 0.0, 0.7), 'barred': ((0.75, 0.06, 0.05), 0.0, 0.45),
    'glasspane': ((0.30, 0.50, 0.58), 0.0, 0.10),
    # review-render stand-ins only (REF_ objects are never exported)
    'skin1': ((0.92, 0.72, 0.57), 0.0, 0.7), 'skin2': ((0.78, 0.59, 0.43), 0.0, 0.7),
    'skin3': ((0.63, 0.43, 0.29), 0.0, 0.7), 'skin4': ((0.43, 0.29, 0.20), 0.0, 0.7),
    'sh_green': ((0.27, 0.67, 0.35), 0.0, 0.7), 'sh_white': ((0.94, 0.94, 0.94), 0.0, 0.7),
    'sh_blue': ((0.24, 0.47, 0.86), 0.0, 0.7), 'sh_purple': ((0.59, 0.31, 0.78), 0.0, 0.7),
    'sh_red': ((0.86, 0.24, 0.24), 0.0, 0.7), 'sh_orange': ((0.94, 0.67, 0.16), 0.0, 0.7),
    'sh_sky': ((0.55, 0.70, 0.90), 0.0, 0.7),
})
_mat0 = mat
def mat(k):  # also set the node colour so the exported .mtl carries it (Studio colours still come from the look name)
    m = _mat0(k)
    try:
        m.use_nodes = True
        b = m.node_tree.nodes.get('Principled BSDF')
        if b:
            c = COL[k][0]; b.inputs['Base Color'].default_value = (c[0], c[1], c[2], 1); b.inputs['Roughness'].default_value = COL[k][2]
    except Exception:
        pass
    return m

# ---------------- shape helpers ----------------
def ellipsoid(bm, c, r, n=14, m=8):
    top = bm.verts.new((c[0], c[1], c[2] + r[2])); bot = bm.verts.new((c[0], c[1], c[2] - r[2]))
    rings = []
    for j in range(1, m):
        ph = math.pi * j / m
        rings.append([bm.verts.new((c[0] + r[0]*math.sin(ph)*math.cos(2*math.pi*k/n), c[1] + r[1]*math.sin(ph)*math.sin(2*math.pi*k/n),
                                    c[2] + r[2]*math.cos(ph))) for k in range(n)])
    for k in range(n):
        j = (k+1) % n
        bm.faces.new((top, rings[0][j], rings[0][k])); bm.faces.new((bot, rings[-1][k], rings[-1][j]))
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            j = (k+1) % n; bm.faces.new((a[k], a[j], b[j], b[k]))

def torus_y(bm, cx, cy, cz, R, r, n=18, m=6):
    """A ring standing in the x-z plane (axis along y)."""
    ps = []
    for i in range(n):
        a = 2*math.pi*i/n; rad = Vector((math.cos(a), 0, math.sin(a)))
        c = Vector((cx, cy, cz)) + rad * R
        ps.append([bm.verts.new(c + (rad*math.cos(2*math.pi*k/m) + Vector((0, 1, 0))*math.sin(2*math.pi*k/m)) * r) for k in range(m)])
    for i in range(n):
        a, b = ps[i], ps[(i+1) % n]
        for k in range(m):
            j = (k+1) % m; bm.faces.new((a[k], a[j], b[j], b[k]))

def disc_y(bm, cx, cz, r, y0, y1, n=16):
    a = [bm.verts.new((cx + r*math.cos(2*math.pi*k/n), y0, cz + r*math.sin(2*math.pi*k/n))) for k in range(n)]
    b = [bm.verts.new((cx + r*math.cos(2*math.pi*k/n), y1, cz + r*math.sin(2*math.pi*k/n))) for k in range(n)]
    for k in range(n):
        j = (k+1) % n; bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(a); bm.faces.new(b)

def yprism(bm, y0, y1, xz):
    a = [bm.verts.new((x, y0, z)) for x, z in xz]; b = [bm.verts.new((x, y1, z)) for x, z in xz]
    n = len(xz)
    for i in range(n):
        j = (i+1) % n; bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(a); bm.faces.new(b)

def star(cx, cz, ro, ri, pts=5):
    return [((cx + (ro if i % 2 == 0 else ri)*math.cos(math.pi/2 + math.pi*i/pts)), (cz + (ro if i % 2 == 0 else ri)*math.sin(math.pi/2 + math.pi*i/pts)))
            for i in range(pts*2)][::-1]

def dome(bm, R, th, zb, ztop, n=24, m=5, zd=.03):
    """A hollow dome (hair or a cap) whose bottom edge height is zb(angle); angle 90 deg = the face.
    Straight wall from the edge up to zd, then a round top (fat profile so it clears the head)."""
    smax = 0.985 * math.pi / 2
    def rings(Rr, zt):
        out = [[bm.verts.new((Rr*math.cos(2*math.pi*k/n), Rr*math.sin(2*math.pi*k/n), zb(2*math.pi*k/n))) for k in range(n)]]
        for j in range(m + 1):
            s = smax * j / m; ring = []
            for k in range(n):
                a = 2*math.pi*k/n; b = max(zb(a) + .002, zd)
                rr = Rr * math.cos(s) ** .5
                ring.append(bm.verts.new((rr*math.cos(a), rr*math.sin(a), b + (zt - b)*math.sin(s)/math.sin(smax))))
            out.append(ring)
        return out
    O, I = rings(R, ztop), rings(R - th, ztop - th)
    for rs in (O, I):
        for a, b in zip(rs, rs[1:]):
            for k in range(n):
                j = (k+1) % n; bm.faces.new((a[k], a[j], b[j], b[k]))
        bm.faces.new(rs[-1])
    for k in range(n):
        j = (k+1) % n; bm.faces.new((O[0][k], O[0][j], I[0][j], I[0][k]))

def band(bm, R, th, zb, h, n=24):
    def ring(r, up):
        return [bm.verts.new((r*math.cos(2*math.pi*k/n), r*math.sin(2*math.pi*k/n), zb(2*math.pi*k/n) + (h if up else 0))) for k in range(n)]
    ob, ot, ib, it = ring(R, 0), ring(R, 1), ring(R - th, 0), ring(R - th, 1)
    for a, b in ((ob, ot), (ib, it), (ot, it), (ob, ib)):
        for k in range(n):
            j = (k+1) % n; bm.faces.new((a[k], a[j], b[j], b[k]))

def front(a):   # 1 at the face (90 deg), 0 at the sides and back
    return max(0.0, math.sin(a)) ** 2

def hedge(zf, zs, zb):  # bottom edge: zf at the face, zs at the sides, zb at the back
    return lambda a: zs + (zf - zs) * smooth(math.sin(a), .5, .85) - (zs - zb) * max(0.0, -math.sin(a))

def smooth(x, a, b):
    t = min(1.0, max(0.0, (x - a) / (b - a))); return t*t*(3 - 2*t)

def hsurf(x):   # y of the head's front surface at x
    return math.sqrt(max(0.15**2 - x*x, 0.0))

def rect_frame(bm, cx, cz, hw, hh, bar, y0, y1):
    box(bm, cx - hw, cx + hw, y0, y1, cz + hh - bar, cz + hh); box(bm, cx - hw, cx + hw, y0, y1, cz - hh, cz - hh + bar)
    box(bm, cx - hw, cx - hw + bar, y0, y1, cz - hh + bar, cz + hh - bar); box(bm, cx + hw - bar, cx + hw, y0, y1, cz - hh + bar, cz + hh - bar)

def temples(bm, x0, z, r=.004):
    """Glasses arms: out from the frame, round the side of the head and back to the ear. Symmetric."""
    for s in (-1, 1):
        sweep(bm, [(s*x0, .158, z), (s*(x0 + .03), .15, z), (s*.158, .09, z), (s*.158, .0, z)], r, 6, ref=(0, 0, 1))

# ---------------- officer set ----------------
def cap_edge(a): return .02 + .045 * front(a)

def build_cap():
    K = Kit('O01', 'Cap'); R, th, h = .185, .02, .045
    band(K('Band', 'kerbyellow'), R, th, cap_edge, h)
    dome(K('Crown', 'signnavy'), R, th, lambda a: cap_edge(a) + h, .235)
    pk = [(.186*math.cos(math.radians(d)), .186*math.sin(math.radians(d))) for d in range(145, 34, -10)]
    pk += [(.27*math.cos(math.radians(d)), .30*math.sin(math.radians(d))) for d in range(35, 146, 10)]
    zprism(K('Peak', 'kerbblack'), pk, .062, .076)
    yprism(K('Star', 'trim'), .184, .195, star(0, .096, .018, .008))
    return K.flush()

def build_badge():
    K = Kit('O02', 'Badge'); x = .125
    box(K('Border', 'kerbyellow'), x, x + .006, -.075, .075, -.005, .105, .003)
    box(K('Patch', 'signnavy'), x + .006, x + .011, -.063, .063, .007, .093, .002)
    xprism(K('Star', 'trim'), x + .011, x + .016, [(cy, cz) for cy, cz in star(0, .05, .036, .015)])
    return K.flush()

def build_belt():
    K = Kit('O03', 'Belt'); hw, hd, t, hh = .265, .14, .016, .04
    s = K('Strap', 'kerbblack')
    box(s, -hw, hw, hd - t, hd, -hh, hh); box(s, -hw, hw, -hd, -hd + t, -hh, hh)
    box(s, -hw, -hw + t, -hd + t, hd - t, -hh, hh); box(s, hw - t, hw, -hd + t, hd - t, -hh, hh)
    box(K('Buckle', 'kerbyellow'), -.04, .04, hd, hd + .012, -.05, .05, .005)
    box(K('Pouch', 'signnavy'), hw, hw + .035, -.045, .06, -.075, .05, .006)
    box(K('PouchFlap', 'kerbyellow'), hw, hw + .038, -.045, .06, .035, .05, .003)
    return K.flush()

def build_vest():
    K = Kit('O04', 'Vest'); v = K('Vest', 'kerbyellow'); hx, t = .235, .018
    box(v, -hx, hx, .127, .127 + t, -.21, .2, .004); box(v, -hx, hx, -.127 - t, -.127, -.21, .2, .004)
    for s in (-1, 1):
        box(v, min(s*.06, s*.2), max(s*.06, s*.2), -.145, .145, .2, .218, .004)
    st = K('Stripes', 'trim')
    for z0 in (-.14, -.02):
        box(st, -hx, hx, .145, .15, z0, z0 + .045); box(st, -hx, hx, -.15, -.145, z0, z0 + .045)
    box(K('Pocket', 'signnavy'), .05, .17, .145, .152, .06, .15, .004)
    return K.flush()

# ---------------- drivers ----------------
def build_d1():
    K = Kit('D01', 'Driver1')
    hair = K('Hair', 'hairbrown')
    dome(hair, .19, .022, hedge(.085, .04, .0), .22)
    ellipsoid(hair, (-.03, .075, .225), (.075, .085, .045))
    for s in (-1, 1): torus_y(K('Glasses', 'iron'), s*.065, .158, .025, .04, .006)
    box(K('Glasses', 'iron'), -.03, .03, .152, .164, .03, .04)
    temples(K('Glasses', 'iron'), .111, .025)
    for s in (-1, 1): disc_y(K('Lenses', 'glasspane'), s*.065, .025, .0345, .157, .159)
    return K.flush()

def build_d2():
    K = Kit('D02', 'Driver2')
    def e(a):
        d = abs(((math.degrees(a) - 90 + 180) % 360) - 180)
        return .075 - .205 * smooth(d, 28, 75)
    dome(K('Hair', 'hairblack'), .2, .028, e, .235)
    for s in (-1, 1): ellipsoid(K('Bow', 'barred'), (.1 + s*.06, .02, .262), (.04, .022, .03), 12, 7)
    ellipsoid(K('BowKnot', 'kerbyellow'), (.1, .02, .262), (.02, .02, .02), 10, 6)
    return K.flush()

def build_d3():
    K = Kit('D03', 'Driver3')
    def e(a):
        d = abs(((math.degrees(a) - 90 + 180) % 360) - 180)
        return .085 - .13 * smooth(d, 35, 80)
    dome(K('Hair', 'hairblack'), .245, .05, e, .3)
    for s in (-1, 1): rect_frame(K('Glasses', 'iron'), s*.07, .028, .05, .036, .008, .152, .164)
    box(K('Glasses', 'iron'), -.02, .02, .152, .164, .035, .045)
    temples(K('Glasses', 'iron'), .12, .03, .005)
    for s in (-1, 1): box(K('Lenses', 'glasspane'), s*.07 - .042, s*.07 + .042, .156, .158, .028 - .028, .028 + .028)
    return K.flush()

def build_d4():
    K = Kit('D04', 'Driver4')
    t = K('Tufts', 'hairgrey')
    for s in (-1, 1): ellipsoid(t, (s*.158, -.01, .0), (.032, .06, .07), 12, 8)
    ellipsoid(t, (0, -.152, .0), (.1, .035, .06), 12, 8)
    m = K('Moustache', 'hairgrey')
    ellipsoid(m, (0, .164, -.04), (.04, .012, .016), 12, 7)
    for s in (-1, 1): ellipsoid(m, (s*.05, hsurf(.05) + .012, -.05), (.03, .012, .022), 12, 7)
    ellipsoid(K('Beard', 'hairgrey'), (0, .115, -.125), (.095, .06, .05), 14, 8)
    return K.flush()

def build_d5():
    K = Kit('D05', 'Driver5')
    hair = K('Hair', 'hairginger')
    dome(hair, .19, .022, hedge(.085, .04, -.03), .22)
    sweep(K('Ponytail', 'hairginger'), [(0, -.225, .085), (0, -.26, .085), (0, -.3, .03), (0, -.3, -.05), (0, -.29, -.13)], [.04, .045, .045, .032, .012], 10, ref=(1, 0, 0))
    sweep(K('Tie', 'barred'), [(0, -.2, .085), (0, -.225, .085)], .05, 12, ref=(1, 0, 0))
    for s in (-1, 1): box(K('Lenses', 'kerbblack'), s*.065 - .05, s*.065 + .05, .156, .164, -.012, .048, .003)
    box(K('Glasses', 'iron'), -.016, .016, .156, .164, .025, .037)
    temples(K('Glasses', 'iron'), .115, .03, .005)
    return K.flush()

def build_d6():
    K = Kit('D06', 'Driver6')
    cb = K('Cap', 'captan')
    dome(cb, .195, .022, lambda a: .03 + .035 * front(a), .18)
    ellipsoid(K('Button', 'iron'), (0, 0, .187), (.012, .012, .008), 10, 6)
    pk = [(.2*math.cos(math.radians(d)), .2*math.sin(math.radians(d))) for d in range(140, 39, -10)]
    pk += [(.24*math.cos(math.radians(d)), .26*math.sin(math.radians(d))) for d in range(40, 141, 10)]
    zprism(K('Peak', 'wooddark'), pk, .045, .058)
    m = K('Moustache', 'hairblack')
    ellipsoid(m, (0, .164, -.04), (.04, .012, .016), 12, 7)
    for s in (-1, 1):
        sweep(m, [(s*.04, hsurf(.04) + .011, -.04), (s*.075, hsurf(.075) + .011, -.05), (s*.1, hsurf(.1) + .011, -.04), (s*.105, hsurf(.105) + .011, -.02)],
              [.011, .011, .008, .005], 8, ref=(0, 0, 1))
    for s in (-1, 1): box(K('Sideburns', 'hairblack'), s*.15, s*.15 + s*.012, .02, .08, -.06, .03, .004) if False else ellipsoid(K('Sideburns', 'hairblack'), (s*.158, .04, -.02), (.014, .03, .05), 10, 7)
    return K.flush()

BUILD = [build_cap, build_badge, build_belt, build_vest, build_d1, build_d2, build_d3, build_d4, build_d5, build_d6]

# ---------------- review figure (REF_, never exported) ----------------
def head_ref():
    bm = bmesh.new(); lathe_z(bm, [(.12, -.15), (.15, -.12), (.15, .11), (.125, .15)], 0, 0, 24)
    return bm

def figure(c, rz, skin, shirt, full=False):
    """A blocky R15-like avatar from the feet up (bust only when not full); parts built about (0,0,0) then moved to c."""
    objs = []
    def add(name, bm, look): o = ref_obj(name, bm, look); objs.append(o); return o
    bm = bmesh.new(); box(bm, -.25, .25, -.125, .125, .6, 1.0, .02); add('REF_torso', bm, shirt)
    bm = bmesh.new(); box(bm, -.5, -.25, -.125, .125, .6, 1.0, .02); box(bm, .25, .5, -.125, .125, .6, 1.0, .02); add('REF_arms', bm, shirt)
    bm = head_ref()
    h = add('REF_head', bm, skin); h.location = (0, 0, 1.15)
    bm = bmesh.new()
    for s in (-1, 1):
        box(bm, s*.06 - .018, s*.06 + .018, .15, .155, 1.15 + .02, 1.15 + .06); box(bm, -.035, .035, .15, .155, 1.15 - .07, 1.15 - .055)
    add('REF_face', bm, 'kerbblack')
    if full:
        bm = bmesh.new(); box(bm, -.25, .25, -.125, .125, .5, .6, .02); box(bm, -.25, -.005, -.125, .125, 0, .5, .02); box(bm, .005, .25, -.125, .125, 0, .5, .02)
        add('REF_legs', bm, 'signnavy')
        bm = bmesh.new(); box(bm, -.5, -.25, -.125, .125, .475, .6, .02); box(bm, .25, .5, -.125, .125, .475, .6, .02); add('REF_hands', bm, skin)
    for o in objs:
        if o is not h: o.location = (0, 0, 0)
    for o in objs:
        base = Vector(o.location); o.rotation_euler = (0, 0, rz)
        o.location = Vector(c) + Vector((0, 0, rz*0)) + (Vector(((math.cos(rz)*base.x - math.sin(rz)*base.y), (math.sin(rz)*base.x + math.cos(rz)*base.y), base.z)))
    return objs

def wear(kid, c, rz, offset):
    """Put piece kid on a figure standing at c, turned rz, at the body part offset."""
    off = Vector(offset)
    for o in KITS[kid].objs:
        o.hide_render = False; o.rotation_euler = (0, 0, rz)
        o.location = Vector(c) + Vector((math.cos(rz)*off.x - math.sin(rz)*off.y, math.sin(rz)*off.x + math.cos(rz)*off.y, off.z))

HEAD, UPPER, LOWER, ARM = (0, 0, 1.15), (0, 0, .8), (0, 0, .55), (.375, 0, .85)
DRV = [('skin1', 'sh_green'), ('skin2', 'sh_white'), ('skin3', 'sh_blue'), ('skin4', 'sh_purple'), ('skin1', 'sh_red'), ('skin2', 'sh_orange')]

def setup_render():   # smaller JPEGs
    cam = bpy.data.objects.get('QACam')
    if not cam:
        cam = bpy.data.objects.new('QACam', bpy.data.cameras.new('QACam')); bpy.context.scene.collection.objects.link(cam)
    sc = bpy.context.scene; sc.camera = cam; cam.data.clip_end = 2000
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading; sh.light = 'STUDIO'; sh.color_type = 'MATERIAL'; sh.show_shadows = True; sh.shadow_intensity = .3
    sh.show_cavity = True; sh.show_specular_highlight = True
    sc.render.image_settings.file_format = 'JPEG'; sc.render.image_settings.quality = 72
    if not sc.world: sc.world = bpy.data.worlds.new('World')
    sc.world.color = (.70, .82, .93)
    return cam

def render_all():
    clear_refs()
    for K in KITS.values():
        for o in K.objs: o.hide_render = True
    # six drivers, front and three-quarter
    for name, rz in (('checkpoint_drivers_front_2026-11-13.jpg', 0.0), ('checkpoint_drivers_side_2026-11-13.jpg', math.radians(-38))):
        clear_refs()
        for K in KITS.values():
            for o in K.objs: o.hide_render = True
        for i in range(6):
            c = (i*.75, 0, 0); figure(c, rz, DRV[i][0], DRV[i][1]); wear('D0%d' % (i+1), c, rz, HEAD)
        shot(name, (1.875, 5, 1.12), (1.875, 0, 1.12), lens=50, res=(1100, 360), ortho=4.7)
    # the officer, front and back
    clear_refs()
    for K in KITS.values():
        for o in K.objs: o.hide_render = True
    ground(-2, 2, -2, 2, 0, 'refground', 'REF_ground')
    for name, rz in (('checkpoint_officer_front_2026-11-13.jpg', math.radians(-32)), ('checkpoint_officer_back_2026-11-13.jpg', math.radians(150))):
        clear_refs(); ground(-2, 2, -2, 2, 0, 'refground', 'REF_ground')
        figure((0, 0, 0), rz, 'skin2', 'sh_sky', full=True)
        for kid, off in (('O01', HEAD), ('O02', ARM), ('O03', LOWER), ('O04', UPPER)): wear(kid, (0, 0, 0), rz, off)
        shot(name, (0, 4.2, 1.0), (0, 0, .66), lens=60, res=(560, 700))
    return 'rendered'

# ---------------- QA ----------------
def closed_report():
    bad = []
    for K in KITS.values():
        for o in K.objs:
            bm = bmesh.new(); bm.from_mesh(o.data)
            open_e = sum(1 for e in bm.edges if len(e.link_faces) != 2)
            vol = bm.calc_volume(signed=True); bm.free()
            if open_e or vol <= 0: bad.append('%s open_edges=%d vol=%.6f' % (o.name, open_e, vol))
    return bad

def head_report():
    """Parts that should sit on the head (hair, cap, glasses) must not dig into the REF head cylinder by more than 4 mm."""
    hb = head_ref(); me = bpy.data.meshes.new('h'); hb.to_mesh(me); hb.free()
    tree = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    out = []
    for kid in ('O01', 'D01', 'D02', 'D03', 'D04', 'D05', 'D06'):
        for o in KITS[kid].objs:
            worst = 0.0
            for v in o.data.vertices:
                loc, n, i, d = tree.find_nearest(v.co, .5)
                if loc is None or d <= worst: continue
                r = math.hypot(v.co.x, v.co.y)
                if abs(v.co.z) < .15 and r < .15 and d > worst: worst = d   # strictly inside the cylinder side
            if worst > .004 and o.name.split('__')[0].split('_', 1)[1] not in ('Beard', 'Tufts', 'Sideburns', 'Moustache'): out.append('%s %.3f' % (o.name, worst))
    bpy.data.meshes.remove(me)
    return out

def build_all_pieces():
    clear()
    for f in BUILD: f()
    return {k: qa(K) for k, K in KITS.items()}

def export_obj(kid):
    K = KITS[kid]; os.makedirs(EXP, exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT')
    for o in K.objs:
        o.hide_set(False); o.hide_viewport = False; o.rotation_euler = (0, 0, 0); o.location = (0, 0, 0); o.select_set(True)
    path = EXP + '%s_%s.obj' % (kid, K.name)
    bpy.ops.wm.obj_export(filepath=path, export_selected_objects=True, global_scale=SCALE, forward_axis='NEGATIVE_Z', up_axis='Y',
                          export_materials=True, export_triangulated_mesh=True, apply_modifiers=True)
    return path

if __name__ == '__main__':
    import json
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    res = build_all_pieces()
    summary = {'qa': res, 'open_or_inverted': closed_report(), 'head_dig': head_report()}
    open('/tmp/checkpoint_art_qa.json', 'w').write(json.dumps(summary, indent=1))
    print('QA_DONE')
    bpy.ops.wm.save_as_mainfile(filepath=OUT + 'checkpoint_art_b1.blend')
    if 'export' in args:
        for kid in KITS: print(export_obj(kid))
        bpy.ops.wm.save_as_mainfile(filepath=OUT + 'checkpoint_art_b1.blend')
    if 'render' in args:
        print(render_all())
