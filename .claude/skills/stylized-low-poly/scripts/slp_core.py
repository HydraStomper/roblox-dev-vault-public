"""
slp_core.py - Stylized Low Poly toolkit for Blender 5.x (run inside Blender through the Blender MCP).

Load it with:
    ns = {}
    exec(open(r"<skill>/scripts/slp_core.py", encoding="utf-8").read(), ns)

What is here:
  Palette and looks   PALETTE, LOOKS, KINDS
  Shape helpers       loft, lathe, sweep, prism, plate, box, blob, rock, crystal, torus, spline, ...
  Asset class         Asset: add parts, declare contacts, finish (wonk, shading, objects, pivot)
  Material system     painted shader (Cycles): height gradient, cavity, edge wear, blotches, wood grain
  QA                  qa_report: overlap, watertight, names, triangles, budget, size
  Bake                bake_asset: one small texture per asset, so the look survives in Roblox
  Render              sheet (labelled review grid), three_views (QA views), later (long jobs)
  Export              export_asset: FBX, texture PNG, mesh JSON and a placement manifest

Units: 1 Blender unit = 2.6 studs (vault convention). Z up. A Roblox R6 character is about
5.4 studs tall, so 2.08 Blender units. Every asset stands on z = 0, centred on x = y = 0.
"""
import bpy, bmesh, math, random, json, os, colorsys
from mathutils import Vector, Matrix, Euler, noise
from mathutils.bvhtree import BVHTree

STUDS = 2.6
CHAR_H = 2.08   # character height in Blender units

# ------------------------------------------------------------------------------- palette
# sRGB hex. Light and shadow tones are derived with a hue shift (warm light, cool shadow),
# which is what makes painted art read as painted instead of just darker.
PALETTE = {
    # woods
    'wood':       '#B9743A', 'wood_light': '#D79A58', 'wood_dark':  '#7A4526', 'wood_red':   '#C47A52',
    'wood_pale':  '#D9B07A', 'bark':       '#6E4A32', 'bark_dark':  '#4A3026',
    # metals
    'iron':       '#66788F', 'iron_dark':  '#404C60', 'steel':      '#C9D6E6', 'silver':     '#E4ECF6',
    'gold':       '#FFB81F', 'gold_dark':  '#C47A12', 'bronze':     '#B8813F', 'copper':     '#C76F3D',
    # stone and earth
    'stone':      '#9A9AA6', 'stone_dark': '#6A6C7C', 'stone_warm': '#B5A68E', 'sand':       '#E0C48A',
    'dirt':       '#8E6240', 'bone':       '#E9DEC2', 'clay':       '#C96F45', 'plaster':    '#EBDCB9',
    # leaves and plants
    'grass':      '#7CC24A', 'grass_dark': '#3F8F3C', 'leaf':       '#58B848', 'leaf_lime':  '#D3EC5E',
    'moss':       '#6F9E3A', 'autumn':     '#EE8A2B', 'blossom':    '#F08AA0',
    # cloth and paint
    'red':        '#D5392F', 'red_dark':   '#8E2029', 'orange':     '#F07C24', 'yellow':     '#F8D24A',
    'green':      '#2F9E5B', 'teal':       '#25B2A8', 'blue':       '#2F7DE1', 'blue_dark':  '#24418F',
    'purple':     '#7B35C4', 'purple_dark':'#46207F', 'pink':       '#E85C9E', 'white':      '#F4F1E8',
    'cream':      '#F2E6C8', 'black':      '#23222C', 'leather':    '#7E4A2C', 'parchment':  '#EEDCAE',
    # glow
    'glow_blue':  '#5CE1FF', 'glow_purple':'#C77DFF', 'glow_gold':  '#FFD65C', 'glow_green': '#7CFFB0',
    'glow_pink':  '#FF7BD5', 'flame':      '#FFB23E', 'water':      '#3DA9E8',
}

def hex_to_srgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))

def to_linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)

def rgb(color):
    """Palette name, hex string, or 0-1 sRGB tuple -> sRGB tuple."""
    if isinstance(color, str):
        return hex_to_srgb(PALETTE.get(color, color))
    return tuple(color[:3])

def shade(color, value=1.0, sat=1.0, hue=0.0):
    r, g, b = rgb(color)
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    return colorsys.hsv_to_rgb((h + hue) % 1.0, min(1, s * sat), min(1, v * value))

def tones(color):
    """(shadow, base, light, edge) in linear space. Shadows slide to blue-purple, lights to warm."""
    base = rgb(color)
    r, g, b = base
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    to_blue = ((0.70 - h + 0.5) % 1.0 - 0.5) * 0.14       # slide a little toward blue-violet
    to_warm = ((0.12 - h + 0.5) % 1.0 - 0.5) * 0.08       # slide a little toward warm yellow
    shadow = colorsys.hsv_to_rgb((h + to_blue) % 1, min(1, s * 1.12), v * 0.56)
    light = colorsys.hsv_to_rgb((h + to_warm) % 1, s * 0.90, min(1, v * 1.18 + 0.03))
    edge = colorsys.hsv_to_rgb((h + to_warm) % 1, s * 0.45, min(1, v * 1.45 + 0.16))
    return tuple(to_linear(c) for c in (shadow, base, light, edge))

# ------------------------------------------------------------------------------- looks and kinds
# A LOOK is the finish of the whole asset. The four looks match the owner's reference images:
#   painted  hand-painted: soft gradient, dark cavities, light worn edges (sword, camp set, chest refs)
#   ink      cartoon carved wood: dark inked edges and bold grain (furniture ref)
#   facet    flat-shaded hard facets, flat colour, no texture needed (vegetable and dark diorama refs)
#   clean    clean toy-like colour, soft gradient, thin light edge (tools, foliage, big prop set refs)
LOOKS = {
    'painted': dict(flat=True,  grad=0.75, cavity=0.85, edge=0.80, edge_w=0.012, blotch=0.42, grain=0.55, ink=0.0,  bake=True,  wonk=1.0, sm_angle=44),
    'ink':     dict(flat=True,  grad=0.30, cavity=0.55, edge=0.00, edge_w=0.012, blotch=0.14, grain=1.00, ink=0.95, bake=True,  wonk=1.2, sm_angle=44),
    'facet':   dict(flat=True,  grad=0.16, cavity=0.00, edge=0.00, edge_w=0.000, blotch=0.00, grain=0.00, ink=0.0,  bake=False, wonk=0.8, sm_angle=0),
    'clean':   dict(flat=False, grad=0.45, cavity=0.20, edge=0.45, edge_w=0.008, blotch=0.00, grain=0.00, ink=0.0,  bake=True,  wonk=0.5, sm_angle=44),
}

# A KIND says what a surface is made of: how the look treats it.
KINDS = {
    'wood':    dict(grain=1.0, edge=0.8, blotch=0.8, rough=0.75),
    'bark':    dict(grain=1.3, edge=0.3, blotch=1.0, rough=0.9),
    'metal':   dict(grain=0.0, edge=1.3, blotch=0.5, rough=0.4, grad=0.55),
    'stone':   dict(grain=0.0, edge=0.9, blotch=1.4, rough=0.85),
    'cloth':   dict(grain=0.0, edge=0.2, blotch=0.7, rough=0.9),
    'leaf':    dict(grain=0.0, edge=0.25, blotch=1.0, rough=0.75, ao=3.0),
    'paint':   dict(grain=0.0, edge=0.7, blotch=0.5, rough=0.55),
    'gem':     dict(grain=0.0, edge=1.2, blotch=0.2, rough=0.25),
    'glass':   dict(grain=0.0, edge=1.0, blotch=0.2, rough=0.2),
    'glow':    dict(grain=0.0, edge=0.0, blotch=0.0, rough=0.5, glow=0.8),
    'liquid':  dict(grain=0.0, edge=0.3, blotch=0.15, rough=0.3, soft_glow=0.3),
    'bone':    dict(grain=0.0, edge=0.7, blotch=1.0, rough=0.7),
    'ink':     dict(grain=0.0, edge=0.0, blotch=0.0, rough=0.9),   # one plain colour: inlays, keyholes, sockets
}

# Triangle budgets per category, from the vault's Budgets and Scale note.
BUDGETS = {
    'small':    1500,     # pickups, scatter, things with many copies
    'hero':     5000,     # tools, items the player holds or looks at
    'furniture':4000,     # furniture, machines
    'building': 20000,    # shells; split a mesh above this
    'nature':   2500,     # trees, rocks: many copies on screen
    'terrain':  20000,    # per chunk
}

# ------------------------------------------------------------------------------- small maths
def V(*a):
    return Vector(a[0]) if len(a) == 1 else Vector(a)

def lerp(a, b, t):
    return a + (b - a) * t

def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)

def spline(pts, n=6, closed=False):
    """Catmull-Rom through pts. Returns a coarse polyline; keep n low, this is low poly."""
    flat = len(pts[0]) == 2
    P = [Vector((p[0], p[1], 0)) if flat else Vector(p) for p in pts]
    out = []
    cnt = len(P)
    rng = range(cnt) if closed else range(cnt - 1)
    for i in rng:
        p0 = P[(i - 1) % cnt] if closed or i > 0 else P[0]
        p1 = P[i]
        p2 = P[(i + 1) % cnt]
        p3 = P[(i + 2) % cnt] if closed or i + 2 < cnt else P[-1]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    if not closed:
        out.append(P[-1])
    return [(p.x, p.y) for p in out] if flat else out

def arc(r, a0, a1, n, c=(0, 0)):
    """Points on a circle, degrees."""
    return [(c[0] + r * math.cos(math.radians(lerp(a0, a1, i / n))), c[1] + r * math.sin(math.radians(lerp(a0, a1, i / n)))) for i in range(n + 1)]

def offset_poly(pts, d):
    """Offset a closed CCW polygon outward by d (negative = inward). Miter joins, capped."""
    out = []
    n = len(pts)
    for i in range(n):
        p0, p1, p2 = Vector(pts[i - 1][:2]), Vector(pts[i][:2]), Vector(pts[(i + 1) % n][:2])
        e0 = (p1 - p0).normalized()
        e1 = (p2 - p1).normalized()
        n0 = Vector((e0.y, -e0.x))
        n1 = Vector((e1.y, -e1.x))
        m = (n0 + n1)
        if m.length < 1e-5:
            m = n0
        m.normalize()
        k = 1.0 / max(0.45, m.dot(n1))
        q = p1 + m * d * k
        out.append((q.x, q.y))
    return out

def poly_area(pts):
    return 0.5 * sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))

def ccw(pts):
    return list(pts) if poly_area(pts) > 0 else list(reversed(pts))

# ------------------------------------------------------------------------------- bmesh shape helpers
def new_bm():
    return bmesh.new()

def xf(bm, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    """Move, rotate (degrees XYZ), scale a whole bmesh. Returns it so calls can nest."""
    if not hasattr(scale, '__len__'):
        scale = (scale, scale, scale)
    m = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1))
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return bm

def fix(bm):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def loft(rings, cap0=True, cap1=True, closed=False, fan=False):
    """Skin a list of rings (each a list of 3D points, same count). Ring direction is free, normals get fixed."""
    bm = bmesh.new()
    vs = [[bm.verts.new(Vector(p)) for p in r] for r in rings]
    m = len(rings)
    n = len(rings[0])
    span = m if closed else m - 1
    for i in range(span):
        a, b = vs[i], vs[(i + 1) % m]
        for j in range(n):
            k = (j + 1) % n
            bm.faces.new((a[j], a[k], b[k], b[j]))
    if not closed:
        for r, on in ((vs[0], cap0), (vs[-1], cap1)):
            if on:
                if fan:
                    c = bm.verts.new(sum((v.co for v in r), Vector()) / n)
                    for j in range(n):
                        bm.faces.new((r[j], r[(j + 1) % n], c))
                else:
                    bm.faces.new(r)
    return fix(bm)

def lathe(profile, seg=10, sx=1.0, sy=1.0, phase=0.0, ripple=0.0, ripple_n=0, tilt=None):
    """Revolve [(r, z), ...]. A radius of 0 at either end closes with a point."""
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        if r < 1e-5:
            rings.append([bm.verts.new((0, 0, z))])
            continue
        row = []
        for i in range(seg):
            a = 2 * math.pi * (i + phase) / seg
            rr = r * (1 + ripple * math.cos(ripple_n * a)) if ripple else r
            row.append(bm.verts.new((rr * math.cos(a) * sx, rr * math.sin(a) * sy, z)))
        rings.append(row)
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        if len(a) == 1:
            for j in range(seg):
                bm.faces.new((a[0], b[j], b[(j + 1) % seg]))
        elif len(b) == 1:
            for j in range(seg):
                bm.faces.new((a[j], a[(j + 1) % seg], b[0]))
        else:
            for j in range(seg):
                k = (j + 1) % seg
                bm.faces.new((a[j], a[k], b[k], b[j]))
    if len(rings[0]) > 1:
        bm.faces.new(rings[0])
    if len(rings[-1]) > 1:
        bm.faces.new(rings[-1])
    return fix(bm)

def sweep(path, radii, seg=6, ends=True, squash=1.0, phase=0.0):
    """Tube along a 3D path with a radius per point (or one radius). Parallel transport, so no twisting."""
    pts = [Vector(p) for p in path]
    if not hasattr(radii, '__len__'):
        radii = [radii] * len(pts)
    tangents = []
    for i in range(len(pts)):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        tangents.append(t.normalized())
    up = Vector((0, 0, 1)) if abs(tangents[0].z) < 0.9 else Vector((1, 0, 0))
    x = tangents[0].cross(up).normalized()
    rings = []
    for i, p in enumerate(pts):
        if i:
            q = tangents[i - 1].rotation_difference(tangents[i])
            x = (q @ x).normalized()
        y = tangents[i].cross(x).normalized()
        r = max(radii[i], 1e-3)
        rings.append([p + x * (r * math.cos(2 * math.pi * (j + phase) / seg)) + y * (r * squash * math.sin(2 * math.pi * (j + phase) / seg)) for j in range(seg)])
    return loft(rings, ends, ends, fan=True)

def prism(outline, z0, z1, axis='Z'):
    """Extrude a 2D outline from z0 to z1. Concave outlines are fine. axis: which world axis is the extrusion."""
    o = ccw(outline)
    bm = loft([[(x, y, z0) for x, y in o], [(x, y, z1) for x, y in o]])
    return _axis(bm, axis)

def _axis(bm, axis):
    if axis == 'Y':       # outline in XZ, extruded along Y
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, 'X'))
    elif axis == 'X':     # outline in YZ, extruded along X
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, 'Y'))
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, 'X'))
    return bm

def plate(outline, thick, chamfer=0.0, axis='Z', face_lift=0.0):
    """Flat shape with chamfered faces, centred on its thickness: blades, shields, emblems.
    chamfer cuts the outline inward on both faces. face_lift pushes the centre of each face out."""
    o = ccw(outline)
    t = thick / 2
    rings = []
    if chamfer > 0:
        inner = offset_poly(o, -chamfer)
        rings.append([(x, y, -t) for x, y in inner])
        rings.append([(x, y, -t + chamfer * 0.6) for x, y in o])
        rings.append([(x, y, t - chamfer * 0.6) for x, y in o])
        rings.append([(x, y, t) for x, y in inner])
    else:
        rings = [[(x, y, -t) for x, y in o], [(x, y, t) for x, y in o]]
    bm = loft(rings)
    return _axis(bm, axis)

def blade(outline, spine_t, edge_t=0.02, bevel_w=0.14, axis='Y'):
    """A sword or axe blade: thick spine, thin edge band. Returns (edge_bm, core_bm) so the
    silver edge and the inner panel are separate parts. bevel_w is the width of the edge band."""
    o = ccw(outline)
    inner = offset_poly(o, -bevel_w)
    et, st = edge_t / 2, spine_t / 2
    band = loft([[(x, y, -et) for x, y in o], [(x, y, -st) for x, y in inner], [(x, y, st) for x, y in inner], [(x, y, et) for x, y in o]], cap0=False, cap1=False, closed=True)
    core = loft([[(x, y, -st) for x, y in inner], [(x, y, st) for x, y in inner]])
    return _axis(band, axis), _axis(core, axis)

def box(sx, sy, sz, loc=(0, 0, 0), taper=1.0, chamfer=0.0, base=False, rot=(0, 0, 0), taper_y=None):
    """Chunky box, centred (base=True: bottom at z = 0). taper scales the top. chamfer cuts the edges."""
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    ty = taper if taper_y is None else taper_y
    z0, z1 = (0, sz) if base else (-hz, hz)
    bm = loft([[(-hx, -hy, z0), (hx, -hy, z0), (hx, hy, z0), (-hx, hy, z0)],
               [(-hx * taper, -hy * ty, z1), (hx * taper, -hy * ty, z1), (hx * taper, hy * ty, z1), (-hx * taper, hy * ty, z1)]])
    if chamfer > 0:
        do_chamfer(bm, chamfer)
    return xf(bm, loc, rot)

def do_chamfer(bm, w, seg=1):
    bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=w, offset_type='OFFSET', segments=seg, profile=0.5, affect='EDGES', clamp_overlap=True)
    return fix(bm)

def tube_ring(r_in, r_out, z0, z1, seg=12, phase=0.0):
    """Flat ring or band. Keeps the same segments as the body it wraps so faces stay parallel."""
    rs = [[(r * math.cos(2 * math.pi * (i + phase) / seg), r * math.sin(2 * math.pi * (i + phase) / seg), z) for i in range(seg)] for r, z in ((r_in, z0), (r_out, z0), (r_out, z1), (r_in, z1))]
    return loft(rs, closed=True)

def torus(R, r, seg=12, tube=5, phase=0.0, squash=1.0):
    rings = []
    for i in range(seg):
        a = 2 * math.pi * (i + phase) / seg
        c, s = math.cos(a), math.sin(a)
        row = []
        for j in range(tube):
            b = 2 * math.pi * j / tube
            rr = R + r * math.cos(b)
            row.append((rr * c, rr * s, r * squash * math.sin(b)))
        rings.append(row)
    return loft(rings, closed=True)

def blob(r=1.0, sub=2, lumps=0.15, seed=1, sq=(1, 1, 1), freq=1.6):
    """Low poly rounded mass: canopy, boulder, cloud. Low frequency noise keeps it a shape, not a texture."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    off = Vector((seed * 3.7, seed * 1.3, seed * 5.1))
    for v in bm.verts:
        d = noise.noise(v.co * freq + off)
        v.co *= 1 + d * lumps * 2
        v.co = Vector((v.co.x * r * sq[0], v.co.y * r * sq[1], v.co.z * r * sq[2]))
    return fix(bm)

def rock(r=1.0, seed=1, sq=(1, 1, 0.75), cuts=7):
    """Boulder with big planar facets: cut a ball with random planes, so faces are large and readable."""
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r)
    for _ in range(cuts):
        n = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.6, 1))).normalized()
        co = n * r * rnd.uniform(0.62, 0.86)
        geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
        res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=n, clear_outer=True, clear_inner=False)
        edges = [e for e in res['geom_cut'] if isinstance(e, bmesh.types.BMEdge)]
        if edges:
            bmesh.ops.holes_fill(bm, edges=edges, sides=0)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(4), verts=list(bm.verts), edges=list(bm.edges))
    for v in bm.verts:
        v.co = Vector((v.co.x * sq[0], v.co.y * sq[1], v.co.z * sq[2]))
    return fix(bm)

def crystal(r=0.3, h=1.0, sides=6, tip=0.26, waist=0.72, skew=0.0, phase=0.0, seed=0):
    """Pointed crystal shard, base at z = 0. Slightly uneven so a cluster does not look stamped."""
    rnd = random.Random(seed)
    def ring(rad, z, wob=0.0):
        return [((rad * (1 + rnd.uniform(-wob, wob))) * math.cos(2 * math.pi * (i + phase) / sides) + skew * z, (rad * (1 + rnd.uniform(-wob, wob))) * math.sin(2 * math.pi * (i + phase) / sides), z) for i in range(sides)]
    rings = [ring(r * waist, 0), ring(r, h * 0.16, 0.05), ring(r * 0.9, h * (1 - tip), 0.08)]
    bm = loft(rings, cap0=True, cap1=False)
    apex = bm.verts.new((skew * h, 0, h))
    top = [v for v in bm.verts if abs(v.co.z - h * (1 - tip)) < 1e-4]
    top.sort(key=lambda v: math.atan2(v.co.y, v.co.x - skew * h * (1 - tip)))
    for i in range(len(top)):
        bm.faces.new((top[i], top[(i + 1) % len(top)], apex))
    return fix(bm)

def rivet(r=0.04, h=0.022, seg=5):
    return lathe([(r, 0), (r * 0.9, h * 0.6), (r * 0.45, h), (0, h * 1.05)], seg=seg)

def beam(p0, p1, w=0.08, d=None):
    """Square timber between two points."""
    return sweep([Vector(p0), Vector(p1)], w / 2 * 1.414, seg=4, squash=(d / w) if d else 1.0, phase=0.5)

def star_outline(r1, r0, n=5, rot=90.0, c=(0, 0)):
    return [(c[0] + (r1 if i % 2 == 0 else r0) * math.cos(math.radians(rot + 180.0 * i / n)),
             c[1] + (r1 if i % 2 == 0 else r0) * math.sin(math.radians(rot + 180.0 * i / n))) for i in range(2 * n)]

def clip_x(pts, x0, x1):
    """Keep the part of a closed polygon between two vertical lines. Cuts boards out of a shape."""
    def clip(poly, keep, cross):
        out = []
        for i in range(len(poly)):
            a, b = poly[i], poly[(i + 1) % len(poly)]
            if keep(a):
                out.append(a)
            if keep(a) != keep(b):
                out.append(cross(a, b))
        return out
    def at(x):
        return lambda a, b: (x, a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]))
    p = clip(pts, lambda q: q[0] >= x0, at(x0))
    return clip(p, lambda q: q[0] <= x1, at(x1)) if p else p

def bow(bm, k, axis='X', out='Y'):
    """Curve a flat thing: moves `out` by k * axis^2. A shield face, a bent plank."""
    a, b = 'XYZ'.index(axis), 'XYZ'.index(out)
    for v in bm.verts:
        v.co[b] += k * v.co[a] ** 2
    return bm

def cut(bm, cutter):
    """Boolean difference. Both inputs are consumed. Use for real recesses: eye sockets, cracks.
    Faces made by the cut are tagged (material_index 1), so Asset.add(recess=(colour, kind)) can
    paint the inside of the recess with a perfectly clean edge. Keep cutters simple: every cut adds
    triangles."""
    keep = bpy.data.materials.get('_slp_keep') or bpy.data.materials.new('_slp_keep')
    tag = bpy.data.materials.get('_slp_cut') or bpy.data.materials.new('_slp_cut')
    me, mc = bpy.data.meshes.new('_cutA'), bpy.data.meshes.new('_cutB')
    bm.to_mesh(me); bm.free()
    cutter.to_mesh(mc); cutter.free()
    me.materials.append(keep); me.materials.append(tag)
    mc.materials.append(tag)
    oa, oc = bpy.data.objects.new('_cutA', me), bpy.data.objects.new('_cutB', mc)
    sc = bpy.context.scene.collection
    sc.objects.link(oa); sc.objects.link(oc)
    mod = oa.modifiers.new('cut', 'BOOLEAN')
    mod.operation = 'DIFFERENCE'
    mod.solver = 'EXACT'
    mod.material_mode = 'TRANSFER'
    mod.object = oc
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    ev = oa.evaluated_get(dg)
    res = bmesh.new()
    res.from_mesh(ev.to_mesh())
    ev.to_mesh_clear()
    bpy.data.objects.remove(oa, do_unlink=True)
    bpy.data.objects.remove(oc, do_unlink=True)
    bpy.data.meshes.remove(me)
    bpy.data.meshes.remove(mc)
    return fix(res)

def merge(*bms):
    """Join bmeshes into the first. Consumes the others."""
    out = bms[0]
    tmp = bpy.data.meshes.new('_tmp')
    for b in bms[1:]:
        b.to_mesh(tmp)
        out.from_mesh(tmp)
        b.free()
    bpy.data.meshes.remove(tmp)
    return out

def groove(bm, axis='Z', cuts=(), width=0.012, depth=0.012):
    """Cut a shallow V groove around a mesh at each position along an axis: plank lines, stave lines."""
    i = 'XYZ'.index(axis)
    for c in cuts:
        for off in (-width, 0, width):
            geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
            n = Vector((0, 0, 0)); n[i] = 1
            co = Vector((0, 0, 0)); co[i] = c + off
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=n, clear_outer=False, clear_inner=False)
        for v in bm.verts:
            if abs(v.co[i] - c) < 1e-4:
                d = Vector((v.co.x, v.co.y, v.co.z)); d[i] = 0
                if d.length > 1e-5:
                    v.co -= d.normalized() * depth
    return fix(bm)

# ------------------------------------------------------------------------------- asset class
class Asset:
    """One game asset: named parts, one collection, base centre on the world origin.

    a = Asset('Barrel', look='painted', category='small', seed=3)
    a.add('Body', bm, 'wood', 'wood', grain='Z')
    a.add('Hoops', bm2, 'iron', 'metal')
    a.touch('Body', 'Hoops')          # a designed contact, allowed by the overlap test
    a.finish()                        # builds the objects, wonk, shading, materials, returns a
    """
    variant = ''    # a map sets this while it builds, so two different trees can live in one scene

    def __init__(self, name, look='painted', category='hero', seed=1, wonk=1.0, pal=None, scale=1.0, prefix=None):
        name = name + Asset.variant
        self.name = name
        self.look = look
        self.category = category
        self.seed = seed
        self.wonk = wonk
        self.pal = pal or {}
        self.scale = scale
        self.prefix = prefix or (name + '_')
        self.parts = {}      # part -> list of (bm, color, kind, opts)
        self.touches = set()
        self.objects = []
        self.coll = None
        self.pivot_note = 'base centre'
        self.notes = {}
        self.attachments = {}    # name -> (x, y, z) marker for grips, hinges, spawn points

    def add(self, part, bm, color='wood', kind='wood', smooth=None, grain='Z', noedge=False, paint=None, top=None, recess=None):
        """Add geometry to a part. Adding to the same part name again merges it, so rigid pieces
        stay one mesh. paint = [(test(face_centre) -> bool, color, kind), ...] recolours single
        faces: first match wins. Use it for liquid levels, grass caps, eye sockets, rock strata.
        top = a second colour for a bottom-to-top gradient (lime leaves, a crystal turning pink)."""
        color = self.pal.get(color, color)
        paint = [(p[0], self.pal.get(p[1], p[1]), p[2], (p[3] if len(p) > 3 else None)) for p in (paint or [])]
        top = self.pal.get(top, top)
        self.parts.setdefault(part, []).append((bm, color, kind, dict(smooth=smooth, grain=grain, noedge=noedge, paint=paint, top=top, recess=recess)))
        return self

    def touch(self, *names):
        """Declare designed contacts: touch('A', 'B') or touch('A', 'B', 'C') for every pair."""
        for i in range(len(names)):
            for j in range(i + 1, len(names)):
                self.touches.add(frozenset((self.prefix + names[i], self.prefix + names[j])))
        return self

    def mark(self, name, loc):
        """A named point the game needs: grip, hinge, muzzle. Exported in the manifest."""
        self.attachments[name] = tuple(round(c, 4) for c in loc)
        return self

    def finish(self, recentre=True):
        L = LOOKS[self.look]
        old = bpy.data.collections.get(self.name)
        if old:
            remove_collection(old)
        self.coll = bpy.data.collections.new(self.name)
        bpy.context.scene.collection.children.link(self.coll)

        # one world-space wonk field for the whole asset, so touching parts stay touching
        amp = 0.018 * L['wonk'] * self.wonk
        off = Vector((self.seed * 2.3, self.seed * 4.1, self.seed * 1.7))
        allpts = []
        for part, items in self.parts.items():
            for bm, *_ in items:
                allpts += [v.co.copy() for v in bm.verts]
        if allpts:
            lo = Vector((min(p.x for p in allpts), min(p.y for p in allpts), min(p.z for p in allpts)))
            hi = Vector((max(p.x for p in allpts), max(p.y for p in allpts), max(p.z for p in allpts)))
            size = max((hi - lo).length, 0.5)
        else:
            lo, hi, size = Vector(), Vector(), 1
        cx, cy = ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2) if recentre else (0, 0)
        freq = 2.2 / size

        for part, items in self.parts.items():
            mesh = bpy.data.meshes.new(self.prefix + part)
            ob = bpy.data.objects.new(self.prefix + part, mesh)
            self.coll.objects.link(ob)
            joined = bmesh.new()
            tmp = bpy.data.meshes.new('_t')
            slots = {}
            sharp_all = True
            def slot(color, kind, grain, noedge, top):
                key = (color, kind, grain, noedge, top)
                if key not in slots:
                    slots[key] = len(slots)
                    mesh.materials.append(get_material(color, kind, self.look, grain, noedge, top))
                return slots[key]
            for bm, color, kind, o in items:
                main = slot(color, kind, o['grain'], o['noedge'], o['top'])
                for f in bm.faces:
                    made_by_cut = f.material_index == 1
                    f.material_index = main
                    if o['recess'] and made_by_cut:
                        f.material_index = slot(self.pal.get(o['recess'][0], o['recess'][0]), o['recess'][1], o['grain'], o['noedge'], None)
                    elif o['paint']:
                        c = f.calc_center_median()
                        for test, pc, pk, pt in o['paint']:
                            if test(c):
                                f.material_index = slot(pc, pk, o['grain'], o['noedge'], pt)
                                break
                    # smooth: None follows the look; True or False forces it. Facet is always flat.
                    want = (not L['flat'] if o['smooth'] is None else o['smooth'])
                    f.smooth = want and self.look != 'facet'
                bm.to_mesh(tmp)
                joined.from_mesh(tmp)
                bm.free()
            bpy.data.meshes.remove(tmp)
            for v in joined.verts:
                d = noise.noise_vector(v.co * freq + off)
                v.co += Vector((d.x, d.y, d.z * 0.5)) * size * amp
                v.co.x -= cx
                v.co.y -= cy
                v.co *= self.scale
            joined.normal_update()
            joined.to_mesh(mesh)
            joined.free()
            if L['sm_angle'] and not self.look == 'facet':
                if any(p.use_smooth for p in mesh.polygons):
                    mesh.set_sharp_from_angle(angle=math.radians(L['sm_angle']))
            self.objects.append(ob)
        # centre on the finished shape, after the wonk moved it, and stand it on z = 0
        pts = [ob.matrix_world @ Vector(c) for ob in self.objects for c in ob.bound_box]
        bottom = min(p.z for p in pts)
        ex = (min(p.x for p in pts) + max(p.x for p in pts)) / 2 if recentre else 0.0
        ey = (min(p.y for p in pts) + max(p.y for p in pts)) / 2 if recentre else 0.0
        for ob in self.objects:
            ob.data.transform(Matrix.Translation((-ex, -ey, -bottom)))
            ob.data.update()
        s = self.scale
        self.attachments = {k: ((v[0] - cx) * s - ex, (v[1] - cy) * s - ey, v[2] * s - bottom) for k, v in self.attachments.items()}
        self.shift = (cx * s + ex, cy * s + ey, bottom)     # built point p ends up at p * scale - shift
        return self

    def place(self, x, y, z=0, rz=0):
        """Move the whole asset (for overview sheets). Export uses the mesh origin, not this."""
        for ob in self.objects:
            ob.location = (x, y, z)
            ob.rotation_euler = (0, 0, math.radians(rz))
        return self

    def tris(self):
        return tri_count(self.objects)

    def size(self):
        pts = [ob.matrix_world @ Vector(c) for ob in self.objects for c in ob.bound_box]
        return (max(p.x for p in pts) - min(p.x for p in pts), max(p.y for p in pts) - min(p.y for p in pts), max(p.z for p in pts) - min(p.z for p in pts))

def remove_collection(c):
    for ob in list(c.objects):
        me = ob.data
        bpy.data.objects.remove(ob, do_unlink=True)
        if isinstance(me, bpy.types.Mesh) and me.users == 0:
            bpy.data.meshes.remove(me)
    for ch in list(c.children):
        remove_collection(ch)
    bpy.data.collections.remove(c)

def clear_scene():
    """Fresh start: remove every object and collection in the open file. Only for a throwaway scene."""
    for c in list(bpy.context.scene.collection.children):
        remove_collection(c)
    for ob in list(bpy.context.scene.collection.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for db in (bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras, bpy.data.curves):
        for x in list(db):
            if x.users == 0:
                db.remove(x)

# ------------------------------------------------------------------------------- the painted shader
def get_material(color, kind='wood', look='painted', grain='Z', noedge=False, top=None):
    name = 'SLP_%s_%s_%s_%s%s%s' % (look, kind, str(color).replace('#', ''), grain, '_ne' if noedge else '', '_' + str(top).replace('#', '') if top else '')
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    L = LOOKS[look]
    K = KINDS[kind]
    S, B, H, E = tones(color)
    if top:
        H = to_linear(rgb(top))
        E = tuple(min(1, c + (1 - c) * 0.45) for c in H)
    m.diffuse_color = (*B, 1)
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.inputs['Roughness'].default_value = K['rough']
    bsdf.inputs['Metallic'].default_value = 0.0
    nt.links.new(bsdf.outputs[0], out.inputs['Surface'])

    def ramp(fac, a, b):
        mix = nt.nodes.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        nt.links.new(fac, mix.inputs[0])
        # the Mix node has float, vector and colour sockets with the same names: pick the colour ones
        sockets = [s for s in mix.inputs if s.type == 'RGBA']
        for target, val in zip(sockets, (a, b)):
            if isinstance(val, tuple):
                target.default_value = (*val[:3], 1)
            else:
                nt.links.new(val, target)
        return next(s for s in mix.outputs if s.type == 'RGBA')

    def mapr(val, a, b, c=0.0, d=1.0, stepped=False):
        n = nt.nodes.new('ShaderNodeMapRange')
        n.clamp = True
        if stepped:
            n.interpolation_type = 'SMOOTHSTEP'
        nt.links.new(val, n.inputs['Value'])
        n.inputs['From Min'].default_value = a
        n.inputs['From Max'].default_value = b
        n.inputs['To Min'].default_value = c
        n.inputs['To Max'].default_value = d
        return n.outputs['Result']

    def mathn(op, a, b=None):
        n = nt.nodes.new('ShaderNodeMath')
        n.operation = op
        for i, val in enumerate((a, b)):
            if val is None:
                continue
            if isinstance(val, (int, float)):
                n.inputs[i].default_value = val
            else:
                nt.links.new(val, n.inputs[i])
        return n.outputs[0]

    col = B
    tc = nt.nodes.new('ShaderNodeTexCoord')
    geo = nt.nodes.new('ShaderNodeNewGeometry')
    sep_n = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(geo.outputs['Normal'], sep_n.inputs[0])
    sep_g = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Generated'], sep_g.inputs[0])

    if kind == 'glow' or kind == 'ink':
        if kind == 'glow':
            # deep at the foot, bright at the crown, and never white: a glow keeps its colour
            core = H if top else tuple(min(1, c + (1 - c) * 0.30) for c in B)
            deep = tuple(c * 0.72 for c in B)
            nt.links.new(ramp(mapr(sep_g.outputs['Z'], 0.0, 1.0), deep, core), bsdf.inputs['Base Color'])
            nt.links.new(ramp(mapr(sep_g.outputs['Z'], 0.0, 1.0), deep, core), bsdf.inputs['Emission Color'])
            bsdf.inputs['Emission Strength'].default_value = K.get('glow', 0.8)
        else:
            bsdf.inputs['Base Color'].default_value = (*B, 1)
        return m

    # 1. height gradient over each part, plus top-facing light: this is the fake baked sun
    if L['grad'] > 0:
        h = mapr(sep_g.outputs['Z'], 0.0, 1.0, 1 - L['grad'] * K.get('grad', 1.0), 1.0)
        col = ramp(h, S, B)
        lit = mapr(sep_n.outputs['Z'], 0.1, 1.0, 0.0, L['grad'], stepped=True)
        col = ramp(lit, col, H)
        if top:
            col = ramp(mapr(sep_g.outputs['Z'], 0.30, 1.0, 0.0, 0.95), col, H)

    # 1b. metal gets a painted sheen: a bright band that slides over the form, not a real reflection,
    # plus a diagonal gradient, so even a flat face reads as polished
    if kind in ('metal', 'gem', 'glass', 'liquid') and L['edge'] > 0:
        col = ramp(mapr(mathn('ADD', sep_g.outputs['X'], sep_g.outputs['Z']), 0.45, 1.75, 0.0, 0.8), col, H)
        nx = nt.nodes.new('ShaderNodeVectorMath')
        nx.operation = 'DOT_PRODUCT'
        nx.inputs[1].default_value = (0.42, -0.62, 0.66)
        nt.links.new(geo.outputs['Normal'], nx.inputs[0])
        col = ramp(mapr(nx.outputs['Value'], 0.30, 0.86, 0.0, 0.85, stepped=True), col, H)
        col = ramp(mapr(nx.outputs['Value'], 0.80, 0.97, 0.0, 0.9, stepped=True), col, E)
        if kind in ('glass', 'liquid'):
            hot = nt.nodes.new('ShaderNodeVectorMath')
            hot.operation = 'DOT_PRODUCT'
            hot.inputs[1].default_value = (-0.52, -0.72, 0.46)
            nt.links.new(geo.outputs['Normal'], hot.inputs[0])
            col = ramp(mapr(hot.outputs['Value'], 0.955, 0.972, 0.0, 0.95), col, (1.0, 1.0, 1.0))
        nx2 = nt.nodes.new('ShaderNodeVectorMath')
        nx2.operation = 'DOT_PRODUCT'
        nx2.inputs[1].default_value = (-0.5, 0.2, -0.84)
        nt.links.new(geo.outputs['Normal'], nx2.inputs[0])
        under = mapr(nx2.outputs['Value'], 0.0, 0.9, 0.0, 0.7)
        col = ramp(under, col, S)

    # 2. big soft paint blotches
    bl = L['blotch'] * K['blotch']
    if bl > 0:
        ntex = nt.nodes.new('ShaderNodeTexNoise')
        ntex.inputs['Scale'].default_value = 3.4
        ntex.inputs['Detail'].default_value = 3.0
        ntex.inputs['Roughness'].default_value = 0.55
        ntex.inputs['Distortion'].default_value = 0.5
        nt.links.new(tc.outputs['Object'], ntex.inputs['Vector'])
        hi = mapr(ntex.outputs[0], 0.5, 0.72, 0.0, bl * 0.75)
        lo = mapr(ntex.outputs[0], 0.5, 0.30, 0.0, bl * 0.85)
        if isinstance(col, tuple):
            col = ramp(hi, col, H)
        else:
            col = ramp(hi, col, H)
        col = ramp(lo, col, S)

    # 3. wood grain: long streaks, offset per plank
    gr = L['grain'] * K['grain']
    if gr > 0:
        rnd = nt.nodes.new('ShaderNodeNewGeometry')
        map_ = nt.nodes.new('ShaderNodeMapping')
        scale = {'X': (0.14, 1.7, 1.7), 'Y': (1.7, 0.14, 1.7), 'Z': (1.7, 1.7, 0.14)}[grain]
        map_.inputs['Scale'].default_value = scale
        nt.links.new(tc.outputs['Object'], map_.inputs['Vector'])
        wv = nt.nodes.new('ShaderNodeTexWave')
        wv.wave_type = 'BANDS'
        wv.bands_direction = {'X': 'Y', 'Y': 'X', 'Z': 'X'}[grain]
        wv.inputs['Scale'].default_value = 6.0
        wv.inputs['Distortion'].default_value = 7.0
        wv.inputs['Detail'].default_value = 2.5
        wv.inputs['Detail Scale'].default_value = 1.4
        wv.inputs['Detail Roughness'].default_value = 0.55
        nt.links.new(map_.outputs[0], wv.inputs['Vector'])
        mask = mapr(wv.outputs[1], 0.20, 0.06, 0.0, min(1.0, 0.9 * gr))
        light = mapr(wv.outputs[1], 0.62, 0.86, 0.0, 0.32 * gr)
        col = ramp(light, col, H)
        dark = tuple(c * 0.42 for c in S) if L['ink'] else S
        col = ramp(mask, col, dark)

    # 4. cavities: AO darkens creases, with a cool hue, so plank gaps read as painted lines
    cav = L['cavity']
    if cav > 0:
        ao = nt.nodes.new('ShaderNodeAmbientOcclusion')
        ao.samples = 10
        ao.inputs['Distance'].default_value = 0.14 * K.get('ao', 1.0)
        ao.only_local = True
        dark = tuple(c * 0.55 for c in S)
        m_ = mapr(ao.outputs['AO'], 0.92, 0.35, 0.0, cav)
        col = ramp(m_, col, dark)

    # 5. edges: light wear (painted) or dark ink (ink), from the bevel-normal trick
    ew = L['edge_w']
    if ew > 0 and (L['edge'] > 0 or L['ink'] > 0) and not noedge:
        bev = nt.nodes.new('ShaderNodeBevel')
        bev.samples = 6
        bev.inputs['Radius'].default_value = ew
        dot = nt.nodes.new('ShaderNodeVectorMath')
        dot.operation = 'DOT_PRODUCT'
        nt.links.new(bev.outputs[0], dot.inputs[0])
        nt.links.new(geo.outputs['True Normal'], dot.inputs[1])
        crease = mathn('SUBTRACT', 1.0, dot.outputs['Value'])
        if L['ink'] > 0:
            mask = mapr(crease, 0.02, 0.10, 0.0, L['ink'])
            ink = tuple(c * 0.28 for c in S)
            col = ramp(mask, col, ink)
        else:
            nb = nt.nodes.new('ShaderNodeTexNoise')
            nb.inputs['Scale'].default_value = 9.0
            nb.inputs['Detail'].default_value = 2.0
            nt.links.new(tc.outputs['Object'], nb.inputs['Vector'])
            chip = mapr(nb.outputs[0], 0.32, 0.56, 0.35, 1.0)
            mask = mapr(crease, 0.02, 0.14, 0.0, min(1.0, L['edge'] * K['edge']))
            mask = mathn('MULTIPLY', mask, chip)
            col = ramp(mask, col, E)

    if isinstance(col, tuple):
        bsdf.inputs['Base Color'].default_value = (*col[:3], 1)
    else:
        nt.links.new(col, bsdf.inputs['Base Color'])
        if K.get('soft_glow'):
            nt.links.new(col, bsdf.inputs['Emission Color'])
            bsdf.inputs['Emission Strength'].default_value = K['soft_glow']
    return m

# ------------------------------------------------------------------------------- QA
def tri_count(objs):
    dg = bpy.context.evaluated_depsgraph_get()
    n = 0
    for o in objs:
        me = o.evaluated_get(dg).to_mesh()
        n += sum(len(p.vertices) - 2 for p in me.polygons)
        o.evaluated_get(dg).to_mesh_clear()
    return n

def _bvh(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    return BVHTree.FromObject(ob, dg)

def overlap_report(objs, allowed=()):
    """Vault overlap test: every pair of parts whose surfaces intersect, minus the designed contacts."""
    trees = {o.name: _bvh(o) for o in objs}
    names = list(trees)
    bad, ok = [], []
    for i in range(len(names)):
        for j in range(i + 1, len(names)):
            if trees[names[i]].overlap(trees[names[j]]):
                (ok if frozenset((names[i], names[j])) in allowed else bad).append((names[i], names[j]))
    return bad, ok

def open_edges(ob):
    """Number of open or non-manifold edges. Roblox wants watertight geometry."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    n = sum(1 for e in bm.edges if not e.is_manifold)
    bm.free()
    return n

def qa_report(asset):
    """Run every numeric check. pass=True only when all clear. Fix the builder and rerun on any failure."""
    bad, ok = overlap_report(asset.objects, asset.touches)
    t = asset.tris()
    per_mesh = {o.name: len(o.data.polygons) for o in asset.objects}
    budget = BUDGETS[asset.category]
    pts = [o.matrix_world @ Vector(c) for o in asset.objects for c in o.bound_box]
    loc = asset.objects[0].location
    centre = ((min(p.x for p in pts) + max(p.x for p in pts)) / 2 - loc.x, (min(p.y for p in pts) + max(p.y for p in pts)) / 2 - loc.y)
    dots = [o.name for o in asset.objects if not o.name.startswith(asset.prefix) or '.0' in o.name]
    leaks = {o.name: open_edges(o) for o in asset.objects}
    leaks = {k: v for k, v in leaks.items() if v}
    sz = asset.size()
    r = dict(
        name=asset.name, look=asset.look, tris=t, budget=budget, parts=len(asset.objects),
        over_budget=t > budget, overlaps=[list(p) for p in bad], contacts=len(ok),
        off_centre=[round(c, 3) for c in centre] if max(abs(centre[0]), abs(centre[1])) > 0.011 else None,
        bad_names=dots, open_edges=leaks,
        size_studs=[round(s * STUDS, 1) for s in sz],
    )
    r['ok'] = not (r['over_budget'] or r['overlaps'] or r['off_centre'] or r['bad_names'] or r['open_edges'])
    return r

# ------------------------------------------------------------------------------- render setup
def use_gpu():
    """Use the graphics card for Cycles when one is there. Falls back to CPU."""
    try:
        cp = bpy.context.preferences.addons['cycles'].preferences
        for t in ('OPTIX', 'CUDA', 'HIP', 'METAL'):
            try:
                cp.compute_device_type = t
                cp.refresh_devices()
                if any(d.type == t for d in cp.devices):
                    for d in cp.devices:
                        d.use = d.type == t
                    bpy.context.scene.cycles.device = 'GPU'
                    return t
            except TypeError:
                continue
    except Exception:
        pass
    bpy.context.scene.cycles.device = 'CPU'
    return 'CPU'

def stage(bg=(0.16, 0.17, 0.21), samples=48, res=(1600, 1000), floor=True):
    """Soft studio: warm key, cool fill, even ambient. Same for every sheet, so looks can be compared."""
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    use_gpu()
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = False
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    w = bpy.data.worlds.get('SLP_World') or bpy.data.worlds.new('SLP_World')
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    # the camera sees the backdrop colour, but the models are lit by a bright even ambient
    wo = nt.nodes.new('ShaderNodeOutputWorld')
    seen = nt.nodes.new('ShaderNodeBackground')
    seen.inputs[0].default_value = (*to_linear(bg), 1)
    amb = nt.nodes.new('ShaderNodeBackground')
    amb.inputs[0].default_value = (0.92, 0.94, 1.0, 1)
    amb.inputs[1].default_value = 0.62
    mix = nt.nodes.new('ShaderNodeMixShader')
    lp = nt.nodes.new('ShaderNodeLightPath')
    nt.links.new(lp.outputs['Is Camera Ray'], mix.inputs[0])
    nt.links.new(amb.outputs[0], mix.inputs[1])
    nt.links.new(seen.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], wo.inputs[0])
    sc.world = w
    coll = bpy.data.collections.get('SLP_Stage')
    if coll:
        remove_collection(coll)
    coll = bpy.data.collections.new('SLP_Stage')
    sc.collection.children.link(coll)
    def sun(name, rot, energy, color):
        l = bpy.data.lights.get(name) or bpy.data.lights.new(name, 'SUN')
        l.energy = energy
        l.color = color
        l.angle = math.radians(28)
        o = bpy.data.objects.new(name, l)
        o.rotation_euler = [math.radians(a) for a in rot]
        coll.objects.link(o)
    sun('SLP_Key', (48, 12, 38), 1.5, (1.0, 0.95, 0.86))
    sun('SLP_Fill', (62, -8, -118), 0.3, (0.78, 0.86, 1.0))
    if floor:
        fm = bpy.data.materials.get('SLP_Floor') or bpy.data.materials.new('SLP_Floor')
        fm.use_nodes = True
        b = next(n for n in fm.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        b.inputs['Base Color'].default_value = (*to_linear(bg), 1)
        b.inputs['Roughness'].default_value = 0.9
        fm.diffuse_color = (*to_linear(bg), 1)
        me = bpy.data.meshes.new('SLP_FloorMesh')
        me.from_pydata([(-200, -200, 0), (200, -200, 0), (200, 200, 0), (-200, 200, 0)], [], [(0, 1, 2, 3)])
        me.materials.append(fm)
        o = bpy.data.objects.new('SLP_Floor', me)
        o.is_shadow_catcher = False
        coll.objects.link(o)
    return coll

def camera_fit(objs_or_pts, pitch=55, yaw=35, margin=1.12, res=None):
    """Orthographic camera at the vault's 55 degree angle, framed from the real bounds so nothing crops."""
    sc = bpy.context.scene
    pts = []
    for o in objs_or_pts:
        if isinstance(o, Vector):
            pts.append(o)
        else:
            pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    cam = bpy.data.objects.get('SLP_Cam')
    if not cam:
        cd = bpy.data.cameras.new('SLP_Cam')
        cam = bpy.data.objects.new('SLP_Cam', cd)
        coll = bpy.data.collections.get('SLP_Stage') or sc.collection
        coll.objects.link(cam)
    cam.data.type = 'ORTHO'
    cam.data.clip_end = 2000
    cam.rotation_euler = (math.radians(pitch), 0, math.radians(yaw))
    bpy.context.view_layer.update()
    rot = cam.rotation_euler.to_matrix()
    rx, ry, rz = rot.col[0], rot.col[1], rot.col[2]
    xs = [p.dot(rx) for p in pts]
    ys = [p.dot(ry) for p in pts]
    zs = [p.dot(rz) for p in pts]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    aspect = sc.render.resolution_x / sc.render.resolution_y
    cam.data.ortho_scale = max(w, h * aspect) * margin
    cam.location = rx * cx + ry * cy + rz * (max(zs) + 60)
    sc.camera = cam
    return cam

def label(text, loc, size=0.26, coll=None, color=(1, 1, 1)):
    cu = bpy.data.curves.new('SLP_Lbl', 'FONT')
    cu.body = text
    cu.size = size
    cu.align_x = 'CENTER'
    o = bpy.data.objects.new('SLP_Lbl', cu)
    o.location = loc
    (coll or bpy.data.collections['SLP_Stage']).objects.link(o)
    m = bpy.data.materials.get('SLP_LabelMat') or bpy.data.materials.new('SLP_LabelMat')
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (0, 0, 0, 1)
    b.inputs['Emission Color'].default_value = (*color, 1)
    b.inputs['Emission Strength'].default_value = 1.0
    cu.materials.append(m)
    return o

def render(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.context.scene.render.filepath = path
    bpy.context.scene.render.image_settings.file_format = 'PNG'
    bpy.ops.render.render(write_still=True)
    return path

def three_views(asset, path, bg=(0.16, 0.17, 0.21), samples=48, res=(1800, 640)):
    """Side A, side B, top: the vault's QA views, joined side by side. Other meshes are hidden for it."""
    stage(bg, samples, (res[0] // 3, res[1]))
    others = [o for o in bpy.data.objects if o.type == 'MESH' and o not in asset.objects and not o.name.startswith('SLP_') and not o.hide_render]
    for o in others:
        o.hide_render = True
    asset.place(0, 0, 0)
    base = os.path.splitext(path)[0]
    out = []
    for tag, pitch, yaw in (('a', 72, 35), ('b', 72, 215), ('top', 0, 0)):
        camera_fit(asset.objects, pitch=pitch, yaw=yaw, margin=1.2)
        out.append(render('%s_%s.png' % (base, tag)))
    join_images(out, path)
    for p in out:
        os.remove(p)
    for o in others:
        o.hide_render = False
    return path

def join_images(paths, out, cols=None):
    """Paste same-size images into a grid. cols=None makes one row."""
    import numpy as np
    imgs = [bpy.data.images.load(p) for p in paths]
    cols = cols or len(imgs)
    rows = math.ceil(len(imgs) / cols)
    w, h = imgs[0].size
    sheet_px = np.zeros((rows * h, cols * w, 4), dtype=np.float32)
    sheet_px[..., 3] = 1
    for i, im in enumerate(imgs):
        px = np.zeros(w * h * 4, dtype=np.float32)
        im.pixels.foreach_get(px)
        px = px.reshape(h, w, 4)
        r, c = i // cols, i % cols
        y0 = (rows - 1 - r) * h          # Blender images start at the bottom row
        sheet_px[y0:y0 + h, c * w:(c + 1) * w] = px
    res = bpy.data.images.new('SLP_Join', cols * w, rows * h, alpha=False)
    res.pixels.foreach_set(sheet_px.ravel())
    res.filepath_raw = out
    res.file_format = 'PNG'
    res.save()
    for im in imgs:
        bpy.data.images.remove(im)
    bpy.data.images.remove(res)
    return out

def sheet(assets, path, cols=5, cell=(420, 420), bg=(0.16, 0.17, 0.21), samples=48, pitch=68, yaw=-22, names=None):
    """Review sheet: every asset fills its own labelled cell, framed from its real bounds, so tiny
    and huge assets can be judged side by side. The label is drawn in the camera plane, so it never
    sits on a model. Nothing is cropped because the frame comes from the bounds."""
    tmp = []
    base = os.path.splitext(path)[0]
    for a in assets:
        for ob in a.objects:
            ob.hide_render = True
    stage(bg, samples, cell)
    sc = bpy.context.scene
    for i, a in enumerate(assets):
        for ob in a.objects:
            ob.hide_render = False
        a.place(0, 0, 0)
        cam = camera_fit(a.objects, pitch=pitch, yaw=yaw, margin=1.28)
        bpy.context.view_layer.update()
        txt = (names[i] if names else a.notes.get('label', a.name.replace('_', ' ')))
        lb = label(txt, cam.matrix_world @ Vector((0, -cam.data.ortho_scale * 0.455, -4)), size=cam.data.ortho_scale * 0.052)
        lb.rotation_euler = cam.rotation_euler
        p = '%s_%03d.png' % (base, i)
        render(p)
        tmp.append(p)
        cu = lb.data
        bpy.data.objects.remove(lb, do_unlink=True)
        bpy.data.curves.remove(cu)
        for ob in a.objects:
            ob.hide_render = True
    for a in assets:
        for ob in a.objects:
            ob.hide_render = False
    join_images(tmp, path, cols)
    for p in tmp:
        os.remove(p)
    return path

def later(fn):
    """Run long work after this MCP call returns, so the call does not time out. Blender stays busy
    until it is done, so wait for the output file on disk rather than calling Blender again."""
    def go():
        try:
            fn()
        except Exception as e:
            import traceback
            bpy.app.driver_namespace['slp_error'] = traceback.format_exc()
        return None
    bpy.app.driver_namespace.pop('slp_error', None)
    bpy.app.timers.register(go, first_interval=0.1)

# ------------------------------------------------------------------------------- bake
def bake_size(asset):
    """Texture size from the model's size: one texture holds every face, so it runs one step above
    the vault's per-surface table. Under 7 studs 512, under 16 studs 1024, bigger 2048."""
    big = max(asset.size()) * STUDS
    return 512 if big < 7 else (1024 if big < 16 else 2048)

def bake_asset(asset, size=None, margin=6, samples=32):
    """Bake the look into ONE texture for the whole asset and swap to a simple material.
    Keeps part names. After this the asset renders the same in any engine and exports to Roblox.
    A baked render matches the live shader: judge the look before baking, then check once after."""
    size = size or bake_size(asset)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    use_gpu()
    sc.cycles.samples = samples
    sc.cycles.bake_type = 'EMIT'
    img_name = asset.prefix + 'Albedo'
    old = bpy.data.images.get(img_name)
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.new(img_name, size, size, alpha=False)
    img.colorspace_settings.name = 'sRGB'

    bpy.ops.object.select_all(action='DESELECT')
    for o in asset.objects:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = asset.objects[0]

    # UVs: one packed atlas across all the parts
    for o in asset.objects:
        if not o.data.uv_layers:
            o.data.uv_layers.new(name='UVMap')
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0.012, area_weight=0.0, correct_aspect=True, scale_to_bounds=True)
    bpy.ops.uv.pack_islands(margin=0.012, rotate=True)
    bpy.ops.object.mode_set(mode='OBJECT')

    # hook each material up for emission bake: col -> emission -> output
    undo = []
    seen = []
    for o in asset.objects:
        for ms in o.material_slots:
            m = ms.material
            if m is None or m in seen:
                continue
            seen.append(m)
            nt = m.node_tree
            out = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
            bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
            base = bsdf.inputs['Base Color']
            em = nt.nodes.new('ShaderNodeEmission')
            if base.is_linked:
                nt.links.new(base.links[0].from_socket, em.inputs['Color'])
            else:
                em.inputs['Color'].default_value = base.default_value
            nt.links.new(em.outputs[0], out.inputs['Surface'])
            tn = nt.nodes.new('ShaderNodeTexImage')
            tn.image = img
            tn.select = True
            nt.nodes.active = tn
            undo.append((m, bsdf, out, em, tn))
    bpy.ops.object.bake(type='EMIT', margin=margin, margin_type='EXTEND', use_clear=True, target='IMAGE_TEXTURES')
    for m, bsdf, out, em, tn in undo:
        nt = m.node_tree
        nt.nodes.remove(em)
        nt.nodes.remove(tn)
        nt.links.new(bsdf.outputs[0], out.inputs['Surface'])

    # the baked material
    bm = bpy.data.materials.get(asset.prefix + 'Baked') or bpy.data.materials.new(asset.prefix + 'Baked')
    bm.use_nodes = True
    nt = bm.node_tree
    nt.nodes.clear()
    o_ = nt.nodes.new('ShaderNodeOutputMaterial')
    b_ = nt.nodes.new('ShaderNodeBsdfPrincipled')
    b_.inputs['Roughness'].default_value = 0.7
    t_ = nt.nodes.new('ShaderNodeTexImage')
    t_.image = img
    nt.links.new(t_.outputs['Color'], b_.inputs['Base Color'])
    nt.links.new(b_.outputs[0], o_.inputs['Surface'])
    for o in asset.objects:
        o.data.materials.clear()
        o.data.materials.append(bm)
        for p in o.data.polygons:
            p.material_index = 0
    asset.baked = img
    return img

# ------------------------------------------------------------------------------- export
def export_json(asset, path):
    """Mesh JSON in the vault's format (see Blender to Roblox Export), read by studio_build_meshparts.luau.
    One entry per part per material: name, color (raw linear), v, n, f, plus uv when the asset is baked.
    Positions are in studs and Roblox axes, measured from the asset's base centre."""
    dg = bpy.context.evaluated_depsgraph_get()
    parts = []
    for o in asset.objects:
        me = o.evaluated_get(dg).to_mesh()
        me.calc_loop_triangles()
        uvl = me.uv_layers.active.data if me.uv_layers else None
        groups = {}
        for t in me.loop_triangles:
            groups.setdefault(t.material_index, []).append(t)
        for mi, tris in groups.items():
            mat = o.material_slots[mi].material if mi < len(o.material_slots) else None
            V, N, U, F = [], [], [], []
            for t in tris:
                base = len(V)
                for li, vi in zip(t.loops, t.vertices):
                    p = me.vertices[vi].co
                    n = me.corner_normals[li].vector
                    V.append([round(p.x * STUDS, 4), round(p.z * STUDS, 4), round(-p.y * STUDS, 4)])
                    N.append([round(n.x, 3), round(n.z, 3), round(-n.y, 3)])
                    if uvl:
                        uv = uvl[li].uv
                        U.append([round(uv.x, 5), round(1 - uv.y, 5)])
                F.append([base, base + 1, base + 2])
            c = mat.diffuse_color if mat else (0.8, 0.8, 0.8, 1)
            e = dict(name=o.name[len(asset.prefix):], color=[c[0], c[1], c[2]], v=V, n=N, f=F)
            if uvl:
                e['uv'] = U
            parts.append(e)
        o.evaluated_get(dg).to_mesh_clear()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    json.dump({'parts': parts}, open(path, 'w'))
    return len(parts), sum(len(p['f']) for p in parts)

def export_asset(asset, folder):
    """Writes <folder>/<name>.fbx with the vault's FBX settings, <name>_Albedo.png when baked,
    <name>_mesh.json for the Studio builder, and <name>.json: the part list, pivot, size in studs and
    marks, so Studio or a map can place it with PivotTo."""
    os.makedirs(folder, exist_ok=True)
    export_json(asset, os.path.join(folder, asset.name + '_mesh.json'))
    fbx = os.path.join(folder, asset.name + '.fbx')
    png = None
    img = getattr(asset, 'baked', None)
    if img is not None:
        png = os.path.join(folder, asset.name + '_Albedo.png')
        img.filepath_raw = png
        img.file_format = 'PNG'
        img.save()
    sc = bpy.context.scene
    saved_unit = sc.unit_settings.system
    sc.unit_settings.system = 'NONE'
    asset.place(0, 0, 0)
    bpy.ops.object.select_all(action='DESELECT')
    for o in asset.objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = asset.objects[0]
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, apply_scale_options='FBX_SCALE_UNITS', axis_forward='Z', axis_up='Y',
                             object_types={'MESH'}, use_mesh_modifiers=True, mesh_smooth_type='FACE', add_leaf_bones=False, bake_anim=False,
                             path_mode='COPY', embed_textures=bool(png), global_scale=STUDS * 1.0)
    sc.unit_settings.system = saved_unit
    man = dict(name=asset.name, look=asset.look, category=asset.category, tris=asset.tris(),
               size_studs=[round(s * STUDS, 2) for s in asset.size()],
               parts=[o.name[len(asset.prefix):] for o in asset.objects],
               marks={k: [round(v[0] * STUDS, 3), round(v[2] * STUDS, 3), round(-v[1] * STUDS, 3)] for k, v in asset.attachments.items()},
               texture=os.path.basename(png) if png else None)
    json.dump(man, open(os.path.join(folder, asset.name + '.json'), 'w'), indent=1)
    return fbx
