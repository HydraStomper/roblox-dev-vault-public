"""
slp_assets.py - builders for the stylized low poly asset list. Load after slp_core.py, into the same namespace.

Every builder: name(look='painted', seed=1, pal=None) -> a finished Asset.
pal remaps colours, for example pal={'purple': 'teal', 'gold': 'silver'}: shapes stay, colours change.
seed changes the small hand-made wobble and any random layout, so copies do not look stamped.
Read any builder here as the pattern for a new asset.

Part rule used throughout (vault: Budgets and Scale): pieces that never move are merged into one part,
even across colours; only things that move or interact are separate parts (Lid, Door, Jaw, WheelL).
"""

# ------------------------------------------------------------------------------- shared small parts
def gem_set(x, y, z, r, side=-1, sides=4, depth=0.03, tall=1.5):
    """A raised gem in a frame on a flat face. side=-1 faces -Y, side=1 faces +Y.
    Four sides with tall > 1 gives the classic diamond. Returns (frame_bm, gem_bm)."""
    fr = lathe([(r * 1.34, 0), (r * 1.34, depth * 0.55), (r * 1.04, depth), (r * 0.98, depth * 0.7), (0, depth * 0.7)], seg=sides, sy=tall)
    gm = lathe([(r * 0.97, depth * 0.72), (r * 0.66, depth * 1.6), (0, depth * 2.0)], seg=sides, sy=tall)
    for b in (fr, gm):
        xf(b, (x, y, z), (-90 * side, 0, 0))
    return fr, gm

def filigree(x, z, s, flip=1, bend=None):
    """One flowing S-curl for flat panels: a stem that sweeps out and rolls into a spiral."""
    pts = [(0.0, -0.22), (0.05, -0.10), (0.26, 0.00), (0.46, 0.20), (0.40, 0.42), (0.20, 0.44), (0.14, 0.28), (0.25, 0.22)]
    path = spline([(flip * px * s + x, pz * s + z) for px, pz in pts], 3)
    if bend:
        path = [(px + bend(pz), pz) for px, pz in path]
    n = len(path)
    def w(i):
        t = i / (n - 1)
        return (0.010 + 0.085 * math.sin(math.pi * min(1, t * 1.15)) ** 0.8) * s
    left, right = [], []
    P = [Vector(p) for p in path]
    for i, p in enumerate(P):
        d = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
        nrm = Vector((-d.y, d.x))
        left.append(tuple(p + nrm * w(i)))
        right.append(tuple(p - nrm * w(i)))
    return left + right[::-1]

def band_on(radius_at, z0, z1, thick, seg, gap=0.004, steps=2, phase=0.0):
    """A metal hoop that follows a lathe body. radius_at(z) is the body's radius; the hoop sits just outside it."""
    zs = [lerp(z0, z1, i / steps) for i in range(steps + 1)]
    def ring(r, z):
        return [(r * math.cos(2 * math.pi * (i + phase) / seg), r * math.sin(2 * math.pi * (i + phase) / seg), z) for i in range(seg)]
    rings = [ring(radius_at(z) + gap, z) for z in zs] + [ring(radius_at(z) + thick, z) for z in reversed(zs)]
    return loft(rings, closed=True)

def plank(lx, ly, lz, rnd, jag=0.01, chamfer=0.012, axis='X'):
    """One chunky board with uneven corners. Length is along `axis`."""
    bm = box(lx, ly, lz, chamfer=chamfer)
    i = 'XYZ'.index(axis)
    for v in bm.verts:
        for k in range(3):
            if k != i:
                v.co[k] += rnd.uniform(-jag, jag) * 0.35
        v.co[i] += rnd.uniform(-jag, jag)
    return fix(bm)

def stone_block(sx, sy, sz, rnd, jag=0.03):
    """A cut stone: tapered, corners knocked off unevenly."""
    bm = box(sx, sy, sz, taper=rnd.uniform(0.9, 1.0), chamfer=min(sx, sy, sz) * 0.11)
    for v in bm.verts:
        v.co += Vector((rnd.uniform(-jag, jag), rnd.uniform(-jag, jag), rnd.uniform(-jag, jag)))
    return fix(bm)

def tuft(rnd, r=0.1, h=0.22, n=5):
    """A little clump of grass blades: scatter for maps and islands."""
    out = None
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.uniform(-0.3, 0.3)
        rr = r * rnd.uniform(0.2, 0.7)
        p0 = Vector((rr * math.cos(a), rr * math.sin(a), 0))
        p1 = p0 + Vector((r * 0.9 * math.cos(a), r * 0.9 * math.sin(a), h * rnd.uniform(0.75, 1.15)))
        w = Vector((-math.sin(a), math.cos(a), 0)) * r * 0.32
        depth = Vector((math.cos(a), math.sin(a), 0)) * r * 0.2
        b = loft([[p0 - w, p0 + w, p0 + w + depth, p0 - w + depth], [p1 - w * 0.08, p1 + w * 0.08, p1 + w * 0.08 + depth * 0.1, p1 - w * 0.08 + depth * 0.1]])
        out = b if out is None else merge(out, b)
    return out

def tree_shapes(kind='round', seed=1, H=2.4):
    """Trunk and foliage as (bm, colour, kind, smooth) lists, shared by the tree asset and maps."""
    rnd = random.Random(seed * 17 + 3)
    trunk, leaves = [], []
    if kind == 'pine':
        trunk.append((lathe([(0.20, 0), (0.15, 0.2), (0.11, 0.55), (0.09, H * 0.5)], 7), 'bark', 'bark', False))
        tiers = 4
        z = H * 0.20
        for i in range(tiers):
            t = i / (tiers - 1)
            r = lerp(1.0, 0.42, t) * H * 0.33
            h = lerp(0.62, 0.72, t) * H * 0.42
            sag = 0.10 * r
            prof = [(r * 0.45, z + sag * 2), (r, z - sag), (r * 0.94, z + h * 0.1), (r * 0.42, z + h * 0.62), (0, z + h)]
            leaves.append((lathe(prof, 9, ripple=0.10, ripple_n=4, phase=i * 0.3), 'grass_dark' if i % 2 == 0 else 'leaf', 'leaf', True))
            z += h * 0.56
        return trunk, leaves
    # round: a lean, two forks, lobed canopy
    lean = rnd.uniform(-0.14, 0.14)
    path = spline([(0, 0, 0), (0.02, 0, H * 0.16), (lean * 0.6, 0, H * 0.32), (lean, 0, H * 0.46)], 2)
    rads = [H * 0.135, H * 0.092, H * 0.078, H * 0.074, H * 0.068, H * 0.060, H * 0.055][:len(path)]
    trunk.append((sweep(path, rads, 7), 'bark', 'bark', False))
    # roots
    for i in range(4):
        a = 2 * math.pi * (i + 0.3) / 4
        r = H * 0.2
        p = [(0.02 * math.cos(a), 0.02 * math.sin(a), H * 0.07), (r * 0.5 * math.cos(a), r * 0.5 * math.sin(a), H * 0.03), (r * math.cos(a), r * math.sin(a), 0.0)]
        trunk.append((sweep(p, [H * 0.07, H * 0.05, H * 0.016], 5), 'bark', 'bark', False))
    # forks that hold the lobes
    top = Vector((lean, 0, H * 0.46))
    centres = []
    for i, (dx, dy, dz, s) in enumerate(((0.0, 0.0, 0.46, 0.36), (0.40, 0.10, 0.20, 0.30), (-0.40, 0.06, 0.24, 0.31), (0.05, -0.40, 0.17, 0.29), (-0.03, 0.40, 0.19, 0.27))):
        c = top + Vector((dx, dy, dz)) * H * 0.82
        centres.append((c, s * H))
        if i in (1, 2):
            mid = top.lerp(c, 0.55) + Vector((0, 0, 0.03 * H))
            trunk.append((sweep([top - Vector((0, 0, 0.03 * H)), mid, top.lerp(c, 0.85)], [H * 0.05, H * 0.036, H * 0.022], 5), 'bark', 'bark', False))
    # symmetric lobes, then re-centred by the Asset (vault: canopy bug)
    for i, (c, r) in enumerate(centres):
        b = blob(r, 2, 0.14, seed + i, (1.08, 1.08, 0.82), 1.3)
        leaves.append((xf(b, c), 'leaf', 'leaf', True))
    return trunk, leaves

# ------------------------------------------------------------------------------- 1. medieval sword
def sword(look='painted', seed=1, pal=None):
    a = Asset('Medieval_Sword', look, 'hero', seed, pal=pal)
    bend = lambda z: 0.17 * smooth((z - 0.55) / 1.6)
    right = spline([(0.20, 0.60), (0.20, 0.78), (0.27, 1.04), (0.35, 1.36), (0.385, 1.66), (0.31, 1.92)], 3)
    left = spline([(-0.30, 1.86), (-0.33, 1.52), (-0.28, 1.18), (-0.21, 0.94), (-0.20, 0.76), (-0.20, 0.60)], 3)
    tip = [(0.08, 2.28)]
    plain = [(x + bend(z), z) for x, z in right + tip + left]
    ears_r = [(0.36, 0.57), (0.47, 0.82), (0.29, 0.71)]
    ears_l = [(-0.29, 0.71), (-0.47, 0.82)]
    outline = [(-0.36, 0.57)] + ears_r + [(x + bend(z), z) for x, z in right[1:] + tip + left[:-1]] + ears_l
    edge, core = blade(outline, 0.10, 0.012, 0.085, 'Y')
    a.add('Blade', edge, 'silver', 'metal')
    a.add('Blade', core, 'purple', 'paint')

    # raised gold panel, dark fuller down the middle
    panel = offset_poly(ccw(plain), -0.125)
    a.add('Blade', plate(panel, 0.117, 0.008, 'Y'), 'gold', 'metal')
    fuller = [(bend(0.72) - 0.016, 0.76), (bend(0.72) + 0.016, 0.76), (bend(1.5) + 0.016, 1.5), (bend(2.1), 2.08), (bend(1.5) - 0.016, 1.5)]
    a.add('Blade', plate(fuller, 0.117, 0, 'Y'), 'purple_dark', 'ink')

    # filigree curls on both faces
    for side in (-1, 1):
        for z, s in ((1.05, 0.22), (1.36, 0.30), (1.70, 0.27)):
            for flip in (-1, 1):
                b = plate(filigree(flip * 0.026, z, s, flip, bend), 0.006, 0, 'Y')
                a.add('Blade', xf(b, (0, side * 0.0605, 0)), 'purple', 'paint', noedge=True)
        fr, gm = gem_set(bend(0.86), side * 0.058, 0.86, 0.06, side, 4, 0.03, 1.6)
        a.add('Blade', fr, 'purple', 'paint')
        a.add('Blade', gm, 'glow_gold', 'glow')

    # crossguard: chunky gold wings that kick up at the tips
    half = [(0.11, 0.38), (0.15, 0.46), (0.34, 0.445), (0.56, 0.50), (0.61, 0.66), (0.46, 0.59), (0.30, 0.61), (0.20, 0.64)]
    guard = [(-x, z) for x, z in reversed(half)] + half
    guard = ccw(guard)
    a.add('Guard', plate(guard, 0.20, 0.03, 'Y'), 'gold', 'metal')
    for side in (-1, 1):
        fr, gm = gem_set(0, side * 0.099, 0.525, 0.06, side, 4, 0.03, 1.5)
        a.add('Guard', fr, 'gold_dark', 'metal')
        a.add('Guard', gm, 'glow_gold', 'glow')

    # grip: wrapped leather, the wrap is real geometry so it catches light
    z = 0.10
    prof = [(0.055, 0.095)]
    while z < 0.395:
        prof += [(0.063, z), (0.052, z + 0.022)]
        z += 0.042
    prof.append((0.05, 0.402))
    a.add('Grip', lathe(prof, 7), 'leather', 'cloth', smooth=False)
    pom = lathe([(0.0, 0.0), (0.05, 0.004), (0.095, 0.03), (0.098, 0.062), (0.066, 0.09), (0.042, 0.097), (0.04, 0.098)], 8)
    a.add('Grip', pom, 'gold', 'metal')
    a.touch('Guard', 'Blade')
    a.touch('Guard', 'Grip')
    a.mark('Grip', (0, 0, 0.24))
    return a.finish()

# ------------------------------------------------------------------------------- 2. fantasy potion bottle
def potion(look='painted', seed=1, pal=None):
    a = Asset('Fantasy_Potion', look, 'small', seed, pal=pal)
    level = 0.62
    prof = [(0.22, 0.0), (0.36, 0.02), (0.50, 0.12), (0.58, 0.30), (0.585, 0.46), (0.54, level - 0.03), (0.515, level + 0.02), (0.44, 0.74), (0.26, 0.86), (0.175, 0.94), (0.165, 1.12)]
    a.add('Bottle', lathe([(0, 0)] + prof + [(0, 1.12)], 10), '#A9E4EA', 'glass', smooth=True,
          paint=[(lambda c: c.z < level - 0.035, '#C2288E', 'liquid', '#FF6FC4'), (lambda c: c.z < level + 0.03, '#FF9BDA', 'liquid')])
    a.add('Bottle', lathe([(0.235, 1.09), (0.245, 1.14), (0.225, 1.18), (0.165, 1.18), (0.16, 1.09)], 10), '#C9F0F2', 'glass')
    # bubbles rising in the liquid; the highlight on the glass is painted by the shader
    rnd = random.Random(seed + 4)
    for th, z, r in ((4.10, 0.22, 0.05), (4.42, 0.38, 0.034), (4.72, 0.27, 0.042), (4.05, 0.47, 0.028), (4.62, 0.49, 0.024)):
        rad = {True: 0.50, False: 0.555}[z < 0.24]
        a.add('Bottle', xf(blob(r, 1, 0, 1), (rad * math.cos(th), rad * math.sin(th), z)), '#FFC4E8', 'ink', smooth=True, noedge=True)
    # cork, string and a paper tag that hangs on the front
    a.add('Cork', xf(lathe([(0.14, 1.12), (0.16, 1.20), (0.19, 1.36), (0.175, 1.40), (0, 1.41)], 8), (0.012, 0, 0.012), (0, 2.5, 0)), 'wood_pale', 'wood', smooth=False)
    a.add('Bottle', xf(torus(0.205, 0.034, 10, 5), (0, 0, 0.955)), 'leather', 'cloth')
    tag = plate([(-0.13, -0.27), (0.13, -0.27), (0.15, -0.04), (0.045, 0.06), (-0.045, 0.06), (-0.15, -0.04)], 0.02, 0.004, 'Y')
    rune = xf(plate(star_outline(0.085, 0.034, 4), 0.006, 0, 'Y'), (0, -0.0125, -0.115))
    tx, ty, tz = 0.17, -0.60, 0.62
    a.add('Bottle', xf(tag, (tx, ty, tz), (-12, 6, 10)), 'parchment', 'cloth')
    a.add('Bottle', xf(rune, (tx, ty, tz), (-12, 6, 10)), 'purple', 'ink', noedge=True)
    a.add('Bottle', sweep([(0.06, -0.21, 0.94), (0.11, -0.42, 0.80), (tx, ty + 0.02, tz + 0.05)], 0.012, 4), 'leather', 'cloth')
    a.touch('Bottle', 'Cork')
    return a.finish()

# ------------------------------------------------------------------------------- 3. treasure chest
def chest(look='painted', seed=1, pal=None):
    a = Asset('Treasure_Chest', look, 'furniture', seed, pal=pal)
    rnd = random.Random(seed * 7 + 3)
    W, D, H, z0 = 1.34, 0.92, 0.58, 0.10
    wf = lambda z: lerp(0.90, 1.0, (z - z0) / H)   # walls lean out: narrow waist, heavy lid

    # foot and core
    a.add('Body', box(W * 1.04, D * 1.10, z0 + 0.012, (0, 0, (z0 + 0.012) / 2), taper=0.94, chamfer=0.016), 'wood_dark', 'wood', grain='X')
    a.add('Body', box(W * 0.84, D * 0.84, H, (0, 0, z0 + H / 2), taper=1.1), 'wood_dark', 'wood', noedge=True)
    n = 3
    ph = H / n
    for i in range(n):
        z = z0 + (i + 0.5) * ph
        t = wf(z)
        for y in (-1, 1):
            p = plank(W * t, 0.085, ph * 0.93, rnd, 0.012, 0.014)
            a.add('Body', xf(p, (0, y * (D / 2 * t - 0.01), z)), 'wood' if (i + y) % 2 else 'wood_red', 'wood', grain='X')
        for x in (-1, 1):
            p = plank(0.085, D * t * 0.84, ph * 0.93, rnd, 0.012, 0.014, axis='Y')
            a.add('Body', xf(p, (x * (W / 2 * t - 0.01), 0, z)), 'wood', 'wood', grain='Y')

    # iron on the body: corners, straps, side handles
    def ww(z, off):
        return W / 2 * wf(z) + off
    def dd(z, off):
        return D / 2 * wf(z) + off
    zb, zt = z0 + 0.02, z0 + H - 0.01
    for sx in (-1, 1):
        for sy in (-1, 1):
            rings = []
            for z in (zb, zt):
                ox, oy = sx * ww(z, 0.04), sy * dd(z, 0.04)
                rings.append([(ox, oy, z), (ox, oy - sy * 0.15, z), (ox - sx * 0.022, oy - sy * 0.15, z), (ox - sx * 0.022, oy - sy * 0.022, z), (ox - sx * 0.15, oy - sy * 0.022, z), (ox - sx * 0.15, oy, z)])
            a.add('Body', loft(rings), 'iron', 'metal')
            for z in (zb + 0.09, zt - 0.09):
                a.add('Body', xf(rivet(0.024, 0.016, 5), (sx * ww(z, 0.0405) - sx * 0.09, sy * dd(z, 0.0405), z), (90 * -sy, 0, 0)), 'steel', 'metal')
                a.add('Body', xf(rivet(0.024, 0.016, 5), (sx * ww(z, 0.0405), sy * dd(z, 0.0405) - sy * 0.09, z), (0, 90 * sx, 0)), 'steel', 'metal')
    for sx in (-1, 1):
        px = sx * 0.33
        for sy in (-1, 1):
            rings = [[(px - 0.07, sy * dd(z, 0.058), z), (px + 0.07, sy * dd(z, 0.058), z), (px + 0.07, sy * dd(z, 0.030), z), (px - 0.07, sy * dd(z, 0.030), z)] for z in (zb, zt)]
            a.add('Body', loft(rings), 'iron', 'metal')
        # side handle: plate and a hanging ring
        hz = z0 + H * 0.56
        hx = ww(hz, 0.038)
        a.add('Body', xf(plate([(-0.09, -0.07), (0.09, -0.07), (0.07, 0.07), (-0.07, 0.07)], 0.03, 0.006, 'X'), (sx * hx, 0, hz)), 'iron_dark', 'metal')
        a.add('Body', xf(torus(0.095, 0.022, 9, 4), (sx * (hx + 0.045), 0, hz - 0.06), (90, 0, 0), (1, 1, 1)), 'steel', 'metal')

    # lock on the front
    fz = z0 + H - 0.285
    fy = -dd(fz + 0.14, 0.078)
    lock = [(-0.125, 0.0), (0.125, 0.0), (0.15, 0.165), (0.078, 0.285), (-0.078, 0.285), (-0.15, 0.165)]
    a.add('Body', xf(plate(lock, 0.04, 0.008, 'Y'), (0, fy, fz)), 'iron_dark', 'metal')
    key = [(-0.018, 0.0), (0.018, 0.0), (0.012, 0.05), (0.03, 0.08), (0.0, 0.118), (-0.03, 0.08), (-0.012, 0.05)]
    a.add('Body', xf(plate(key, 0.012, 0, 'Y'), (0, fy - 0.0195, fz + 0.09)), 'black', 'ink', noedge=True)

    # lid: arched, wider than the body, boards round a curve (a separate part: it opens)
    zl = z0 + H + 0.008
    Rx, Rz = D / 2 * 1.13, D / 2 * 1.02
    segs = 6
    prof = [(Rx * math.cos(math.radians(lerp(180, 0, i / segs))), Rz * math.sin(math.radians(lerp(180, 0, i / segs)))) for i in range(segs + 1)]
    lid_w = W * 1.08
    for i in range(segs):
        p0, p1 = Vector(prof[i]), Vector(prof[i + 1])
        c = (p0 + p1) / 2
        ang = math.degrees(math.atan2((p1 - p0).y, (p1 - p0).x))
        p = plank(lid_w, (p1 - p0).length * 0.96, 0.09, rnd, 0.01, 0.014)
        xf(p, (0, c.x, c.y + zl), (ang, 0, 0))
        a.add('Lid', p, 'wood_light' if i % 2 else 'wood', 'wood', grain='X')
    cap = [(x * 0.965, z * 0.965) for x, z in prof]
    a.add('Lid', xf(prism(cap, -lid_w / 2 + 0.03, lid_w / 2 - 0.03, 'X'), (0, 0, zl + 0.003)), 'wood_dark', 'wood', noedge=True)
    arc_out = [((Rx + 0.075) * math.cos(math.radians(lerp(180, 0, i / 6))), (Rz + 0.075) * math.sin(math.radians(lerp(180, 0, i / 6)))) for i in range(7)]
    arc_in = [((Rx + 0.03) * math.cos(math.radians(lerp(180, 0, i / 6))), (Rz + 0.03) * math.sin(math.radians(lerp(180, 0, i / 6)))) for i in range(7)]
    for sx in (-1, 1):
        px = sx * 0.33
        a.add('Lid', xf(prism(arc_out + arc_in[::-1], px - 0.075, px + 0.075, 'X'), (0, 0, zl)), 'iron', 'metal')
        for i in range(0, 7):
            ang = math.radians(lerp(180, 0, i / 6))
            rx, rz = (Rx + 0.074) * math.cos(ang), (Rz + 0.074) * math.sin(ang)
            nrm = Vector((0, math.cos(ang) / Rx, math.sin(ang) / Rz)).normalized()
            r_ = rivet(0.026, 0.018, 5)
            q = Vector((0, 0, 1)).rotation_difference(nrm).to_matrix().to_4x4()
            bmesh.ops.transform(r_, matrix=Matrix.Translation((px, rx, rz + zl)) @ q, verts=r_.verts)
            a.add('Lid', r_, 'steel', 'metal')
    # lid end caps of iron and the hasp that drops over the lock
    hasp = [(-0.062, -0.16), (0.062, -0.16), (0.062, 0.06), (0.04, 0.095), (-0.04, 0.095), (-0.062, 0.06)]
    a.add('Lid', xf(plate(hasp, 0.028, 0.006, 'Y'), (0, -Rx - 0.052, zl + 0.04)), 'steel', 'metal')
    a.mark('Hinge', (0, D / 2 + 0.02, zl))
    return a.finish()

# ------------------------------------------------------------------------------- 4. wooden barrel
def barrel(look='painted', seed=1, pal=None):
    a = Asset('Wooden_Barrel', look, 'small', seed, pal=pal)
    n = 12
    Hh = 1.2
    rmid, rend = 0.52, 0.385
    prof_z = [0.0, 0.22, 0.42, 0.6, 0.78, 0.98, 1.2]
    def rad(z):
        return lerp(rend, rmid, 1 - ((z / Hh - 0.5) * 2) ** 2)
    rnd = random.Random(seed)
    gap = 0.018
    for i in range(n):
        a0 = 2 * math.pi * (i + gap / 0.26) / n
        a1 = 2 * math.pi * (i + 1 - gap / 0.26) / n
        rings = []
        o = rnd.uniform(0.0, 0.016)
        cap_extra = rnd.uniform(-0.012, 0.022)
        for z in prof_z:
            zz = z + (cap_extra if z == Hh else 0)
            r = rad(z) + o
            ri = r - 0.08
            rings.append([(r * math.cos(a0), r * math.sin(a0), zz), (r * math.cos(a1), r * math.sin(a1), zz), (ri * math.cos(a1), ri * math.sin(a1), zz), (ri * math.cos(a0), ri * math.sin(a0), zz)])
        col = 'wood' if i % 3 else ('wood_light' if i % 2 else 'wood_red')
        a.add('Barrel', loft(rings), col, 'wood', grain='Z')
    # dark core so gaps read as deep painted lines
    a.add('Barrel', lathe([(0, 0.04)] + [(rad(z) - 0.075, z) for z in prof_z[1:-1]] + [(0, 1.14)], n), 'wood_dark', 'wood', noedge=True)
    top = rend - 0.02
    for i, x in enumerate((-0.2, 0.0, 0.2)):
        half = math.sqrt(max(0.01, top * top - x * x))
        a.add('Barrel', box(0.19, half * 1.9, 0.06, (x, 0, Hh - 0.03), chamfer=0.01), 'wood_light', 'wood', grain='Y')
    for z0, z1 in ((0.13, 0.25), (0.40, 0.46), (0.74, 0.80), (0.95, 1.07)):
        a.add('Barrel', band_on(lambda z: rad(z) + 0.016, z0, z1, 0.03, n, 0.002, 1), 'iron', 'metal')
    for z in (0.19, 1.01):
        for i in range(0, n, 3):
            ang = 2 * math.pi * (i + 0.5) / n
            r = (rad(z) + 0.046) * math.cos(math.pi / n)
            a.add('Barrel', xf(rivet(0.022, 0.016, 5), (r * math.cos(ang), r * math.sin(ang), z), (90, 0, math.degrees(ang) + 90)), 'steel', 'metal')
    return a.finish()

# ------------------------------------------------------------------------------- 5. magic staff
def staff(look='painted', seed=1, pal=None):
    a = Asset('Magic_Staff', look, 'hero', seed, pal=pal)
    path = spline([(0, 0, 0.08), (0.07, 0, 0.5), (-0.07, 0.03, 1.0), (0.05, -0.03, 1.42), (0.0, 0, 1.74)], 3)
    rads = []
    for i, p in enumerate(path):
        t = i / (len(path) - 1)
        rads.append(lerp(0.078, 0.128, t ** 1.4) * (1.0 + (0.20 if i % 4 == 2 else 0.0)))
    a.add('Staff', sweep(path, rads, 6), 'bark', 'bark', smooth=False, grain='Z')
    a.add('Staff', lathe([(0.0, 0.0), (0.05, 0.0), (0.105, 0.09), (0.105, 0.18), (0.08, 0.21), (0.0, 0.21)], 6), 'iron', 'metal')
    wp = [p for p in path if 0.82 < p.z < 1.22]
    a.add('Staff', sweep(wp, [0.148 + (0.012 if i % 2 else -0.004) for i in range(len(wp))], 6), 'leather', 'cloth')
    top = path[-1]
    a.add('Staff', xf(lathe([(0.17, -0.06), (0.205, -0.02), (0.205, 0.05), (0.15, 0.09), (0.0, 0.10)], 8), (top.x, top.y, top.z - 0.02)), 'gold', 'metal')
    # three claws curl round the crystal
    for i in range(3):
        ang = math.radians(90 + 120 * i)
        c, s = math.cos(ang), math.sin(ang)
        pts = [(0.12, 1.80), (0.33, 1.90), (0.45, 2.14), (0.40, 2.44), (0.22, 2.60), (0.07, 2.56)]
        p3 = spline([(r * c, r * s, z) for r, z in pts], 2)
        rr = [lerp(0.092, 0.016, (j / (len(p3) - 1)) ** 1.2) for j in range(len(p3))]
        a.add('Head', sweep(p3, rr, 5), 'bark', 'bark', smooth=False)
        band = spline([(r * c, r * s, z) for r, z in pts[1:3]], 1)
        a.add('Head', sweep(band, 0.082, 6), 'gold', 'metal')
    # the crystal floats, it can spin in game
    cz = 2.20
    upper = crystal(0.20, 0.38, 6, tip=0.5, waist=1.0, seed=1)
    lower = crystal(0.20, 0.27, 6, tip=0.7, waist=1.0, seed=2)
    xf(lower, (0, 0, 0), (180, 0, 0))
    a.add('Crystal', xf(merge(upper, lower), (0, 0, cz)), '#0A6CF0', 'gem', smooth=False, top='#55E6FF')
    a.touch('Staff', 'Head')
    a.mark('Grip', (0, 0, 1.03))
    a.mark('Crystal', (0, 0, cz))
    return a.finish()

# ------------------------------------------------------------------------------- 6. crystal gem
def gem(look='painted', seed=1, pal=None):
    a = Asset('Crystal_Gem', look, 'small', seed, pal=pal)
    n = 8
    bm = bmesh.new()
    culet = bm.verts.new((0, 0, 0))
    girdle_z, table_z = 0.72, 1.06
    R, Rt = 0.66, 0.40
    gir = [bm.verts.new((R * math.cos(2 * math.pi * i / n), R * math.sin(2 * math.pi * i / n), girdle_z + (0.018 if i % 2 else -0.018))) for i in range(n)]
    mid = [bm.verts.new((R * 0.84 * math.cos(2 * math.pi * (i + 0.5) / n), R * 0.84 * math.sin(2 * math.pi * (i + 0.5) / n), girdle_z + 0.17)) for i in range(n)]
    tab = [bm.verts.new((Rt * math.cos(2 * math.pi * i / n), Rt * math.sin(2 * math.pi * i / n), table_z)) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((culet, gir[j], gir[i]))
        bm.faces.new((gir[i], gir[j], mid[i]))
        bm.faces.new((mid[i], gir[j], mid[j]) if False else (mid[i], gir[j], tab[j]))
        bm.faces.new((gir[j], mid[j], tab[j]))
        bm.faces.new((tab[i], mid[i], tab[j]))
    bm.faces.new(tab)
    fix(bm)
    a.add('Gem', bm, '#1788D8', 'gem', smooth=False,
          paint=[(lambda c: c.z > table_z - 0.01, '#A8F0FF', 'gem'), (lambda c: c.z > girdle_z + 0.08, '#3CC4F0', 'gem', '#9DEEFF')])
    return a.finish()

# ------------------------------------------------------------------------------- 7. ancient temple statue
def statue(look='painted', seed=1, pal=None):
    """A stone guardian: huge head and shoulders, both hands resting on a great sword planted in front."""
    a = Asset('Temple_Statue', look, 'hero', seed, pal=pal, scale=1.4)
    S = 'stone_warm'
    a.add('Statue', box(3.0, 3.0, 0.30, (0, 0, 0.15), taper=0.96, chamfer=0.04), 'stone_dark', 'stone')
    a.add('Statue', box(2.46, 2.46, 0.34, (0, 0, 0.47), taper=0.95, chamfer=0.04), 'stone', 'stone')
    for x in (-0.7, 0, 0.7):
        a.add('Statue', xf(plate(star_outline(0.12, 0.045, 4), 0.012, 0, 'Y'), (x, -1.195, 0.47)), 'glow_blue', 'glow')
    z0 = 0.63
    # robe: a heavy bell, fluted, sits on the plinth
    prof = [(1.02, z0), (0.96, z0 + 0.30), (0.82, z0 + 0.84), (0.76, z0 + 1.2), (0.80, z0 + 1.42), (0.70, z0 + 1.58), (0.0, z0 + 1.60)]
    a.add('Statue', lathe(prof, 12, sx=1.08, sy=0.84, ripple=0.05, ripple_n=6), S, 'stone')
    sash = band_on(lambda z: 0.77, z0 + 1.08, z0 + 1.22, 0.05, 12, 0.03)
    a.add('Statue', xf(sash, (0, 0, 0), (0, 0, 0), (1.08, 0.84, 1)), 'stone_dark', 'stone')
    # shoulders and arms reaching to the hilt
    sz = z0 + 1.42
    hilt = (0, -1.0, z0 + 1.02)
    for s in (-1, 1):
        a.add('Statue', xf(blob(0.40, 1, 0.05, 2 + s, (1.12, 1.0, 0.84)), (s * 0.84, -0.02, sz)), 'stone', 'stone')
        pts = spline([(s * 0.96, -0.08, sz - 0.08), (s * 1.0, -0.30, sz - 0.46), (s * 0.58, -0.82, sz - 0.42), (s * 0.20, -1.0, sz - 0.40)], 2)
        a.add('Statue', sweep(pts, [0.27, 0.26, 0.25, 0.235, 0.215, 0.20, 0.18][:len(pts)], 7), S, 'stone')
        a.add('Statue', box(0.26, 0.28, 0.25, (s * 0.145, -1.0, hilt[2]), rot=(0, 0, s * 8), chamfer=0.03), S, 'stone')
    # the great sword: point on the plinth, hilt under the hands
    bx = -1.0
    blade_o = [(-0.15, z0 + 0.74), (0.15, z0 + 0.74), (0.13, z0 + 0.20), (0.0, z0 + 0.0), (-0.13, z0 + 0.20)]
    a.add('Statue', xf(plate(blade_o, 0.13, 0.03, 'Y'), (0, bx, 0)), 'stone', 'stone')
    a.add('Statue', box(0.74, 0.20, 0.13, (0, bx, z0 + 0.80), taper=1.08, chamfer=0.022), 'gold', 'metal')
    a.add('Statue', xf(lathe([(0.075, z0 + 0.86), (0.075, z0 + 1.22)], 6), (0, bx, 0)), 'stone_dark', 'stone')
    pommel = blob(0.13, 1, 0, 1)
    a.add('Orb', xf(pommel, (0, bx, z0 + 1.34)), 'glow_blue', 'glow', smooth=False)
    # head: a stern block, big, the first thing players read
    hz = z0 + 1.60
    k = 1.22
    def hd(bm):
        return xf(xf(bm, (0, 0, -hz)), (0, 0, hz), (0, 0, 0), (k, k, k))
    a.add('Statue', hd(box(0.46, 0.46, 0.14, (0, 0, hz + 0.05), taper=0.92)), S, 'stone')
    a.add('Statue', hd(box(0.86, 0.80, 0.94, (0, 0, hz + 0.57), taper=0.97, taper_y=1.0, chamfer=0.06)), S, 'stone')
    fy = -0.405
    a.add('Statue', hd(box(0.78, 0.11, 0.11, (0, fy - 0.01, hz + 0.70), chamfer=0.016)), S, 'stone')
    nose = loft([[(-0.07, fy, hz + 0.66), (0.07, fy, hz + 0.66), (0.12, fy, hz + 0.38), (-0.12, fy, hz + 0.38)], [(-0.03, fy - 0.04, hz + 0.66), (0.03, fy - 0.04, hz + 0.66), (0.07, fy - 0.16, hz + 0.39), (-0.07, fy - 0.16, hz + 0.39)]])
    a.add('Statue', hd(nose), S, 'stone')
    for s in (-1, 1):
        a.add('Statue', hd(box(0.21, 0.04, 0.07, (s * 0.22, fy - 0.004, hz + 0.585))), 'glow_blue', 'glow')
        a.add('Statue', hd(box(0.11, 0.18, 0.40, (s * 0.47, 0.0, hz + 0.55), chamfer=0.024)), S, 'stone')
    a.add('Statue', hd(box(0.34, 0.03, 0.05, (0, fy - 0.003, hz + 0.27))), 'stone_dark', 'ink', noedge=True)
    a.add('Statue', hd(box(0.74, 0.14, 0.17, (0, fy + 0.03, hz + 0.13), taper=1.1, chamfer=0.022)), S, 'stone')
    # crown: stepped, gold band, chunky
    a.add('Statue', hd(box(1.04, 0.98, 0.17, (0, 0, hz + 1.10), taper=0.98, chamfer=0.026)), 'gold', 'metal')
    a.add('Statue', hd(box(0.74, 0.72, 0.34, (0, 0, hz + 1.35), taper=0.74, chamfer=0.026)), 'stone', 'stone')
    a.add('Statue', hd(box(0.42, 0.40, 0.25, (0, 0, hz + 1.63), taper=0.5, chamfer=0.018)), 'gold', 'metal')
    # moss where rain would sit, rubble at the foot
    for p, r in (((-0.92, 0.72, 0.65), 0.34), ((0.80, -0.92, 0.65), 0.26), ((1.2, 1.1, 0.31), 0.28), ((-1.2, -1.2, 0.31), 0.24), ((-0.8, 0.0, sz + 0.28), 0.22)):
        a.add('Statue', xf(blob(r, 1, 0.16, int(p[0] * 10) + 20, (1.1, 1.1, 0.30)), p), 'moss', 'leaf', smooth=True, noedge=True)
    for x, y, r in ((-1.34, -1.36, 0.13), (1.32, -1.32, 0.09), (1.06, -1.42, 0.11)):
        a.add('Statue', xf(rock(r, int(x * 11) + 40), (x, y, 0.33 + r * 0.45)), 'stone', 'stone')
    a.touch('Orb', 'Statue')
    a.mark('Orb', (0, bx, z0 + 1.34))
    return a.finish()

# ------------------------------------------------------------------------------- 8. medieval shield
def shield(look='painted', seed=1, pal=None):
    a = Asset('Medieval_Shield', look, 'hero', seed, pal=pal)
    rnd = random.Random(seed + 9)
    right = spline([(0.0, 1.78), (0.34, 1.74), (0.70, 1.80), (0.74, 1.30), (0.60, 0.72), (0.0, 0.02)], 3)
    # keep the top a soft double curve, sides a strong heater curve
    outline = right + [(-x, z) for x, z in reversed(right[1:-1])]
    outline = ccw(outline)
    inner = offset_poly(outline, -0.105)
    T = 0.09
    bk = 0.30   # curvature

    # boards, cut from the inner shape, in two heraldic colours
    xs = [-0.63, -0.38, -0.13, 0.13, 0.38, 0.63]
    for i in range(5):
        p = clip_x(inner, xs[i] + 0.006, xs[i + 1] - 0.006)
        if len(p) < 3:
            continue
        b = plate(p, T, 0.008, 'Y')
        a.add('Shield', bow(b, bk), 'red' if i in (0, 1, 3, 4) else 'cream', 'paint', grain='Z')
    a.add('Shield', bow(plate(offset_poly(inner, -0.012), T * 0.55, 0, 'Y'), bk), 'wood_dark', 'wood', noedge=True)

    # the rim: steel, chunky, chamfered
    ring_rings = [[(x, 0.058, z) for x, z in outline], [(x, 0.058, z) for x, z in inner], [(x, -0.078, z) for x, z in inner], [(x, -0.078, z) for x, z in offset_poly(outline, -0.02)], [(x, -0.062, z) for x, z in outline]]
    rim = bow(loft(ring_rings, closed=True), bk)
    a.add('Shield', rim, 'silver', 'metal')

    # gold cross straps
    def strap(p):
        return bow(plate(p, T + 0.038, 0.008, 'Y'), bk)
    a.add('Shield', strap([(-0.075, 0.20), (0.075, 0.20), (0.075, 1.68), (-0.075, 1.68)]), 'gold', 'metal')
    a.add('Shield', strap([(-0.62, 1.13), (0.62, 1.13), (0.62, 1.27), (-0.62, 1.27)]), 'gold', 'metal')

    # central boss
    boss = lathe([(0.27, 0), (0.27, 0.035), (0.22, 0.06), (0.13, 0.145), (0.0, 0.17)], 8)
    a.add('Shield', xf(boss, (0, -0.075, 1.2), (90, 0, 0)), 'steel', 'metal', smooth=False)
    # rivets round the rim
    n = len(outline)
    for i in range(0, n, 2):
        x, z = outline[i]
        ix, iz = offset_poly(outline, -0.06)[i]
        y = bk * ix * ix - 0.078
        a.add('Shield', xf(rivet(0.03, 0.02, 5), (ix, y, iz), (90, 0, 0)), 'steel', 'metal')
    # handle on the back
    bar = spline([(-0.34, 0.08, 1.2), (-0.26, 0.22, 1.2), (0.26, 0.22, 1.2), (0.34, 0.08, 1.2)], 2)
    a.add('Handle', sweep([V(p) + V(0, bk * p[0] * p[0], 0) for p in bar], 0.04, 5), 'leather', 'cloth')
    a.touch('Shield', 'Handle')
    a.mark('Grip', (0, 0.2, 1.2))
    return a.finish()

# ------------------------------------------------------------------------------- 9. cartoon mushroom
def mushroom(look='painted', seed=1, pal=None):
    a = Asset('Cartoon_Mushroom', look, 'small', seed, pal=pal)
    path = spline([(0, 0, 0), (0.05, 0, 0.36), (-0.03, 0, 0.74), (-0.09, 0, 1.08)], 2)
    rads = [0.40, 0.335, 0.27, 0.235, 0.215, 0.215, 0.235]
    a.add('Mushroom', sweep(path, rads, 9), 'cream', 'bone', smooth=True, noedge=True)
    prof = [(0.26, 0.0), (0.62, -0.015), (0.84, -0.10), (0.92, -0.03), (0.87, 0.17), (0.70, 0.40), (0.42, 0.58), (0.18, 0.66), (0, 0.675)]
    tip = (-0.09, 0, 1.05)
    tilt = (6, -8, 0)
    # skirt ring under the cap
    skirt = lathe([(0.20, 0.00), (0.30, -0.075), (0.325, -0.09), (0.30, -0.06), (0.20, 0.03)], 9)
    a.add('Mushroom', xf(skirt, (-0.075, 0, 0.92)), 'bone', 'bone', smooth=True, noedge=True)
    a.add('Mushroom', xf(lathe([(0, 0.0)] + prof[:4], 11, phase=0.25), tip, tilt), 'bone', 'cloth', smooth=False,
          paint=[(lambda c: False, 'bone', 'cloth')])
    a.add('Mushroom', xf(lathe(prof[3:], 11, phase=0.25), tip, tilt), 'red', 'paint', smooth=True, noedge=True)
    m = Matrix.Translation(tip) @ Euler([math.radians(x) for x in tilt]).to_matrix().to_4x4()
    pr = prof[3:][::-1]
    def cap_h(r):
        for (r0, z0), (r1, z1) in zip(pr, pr[1:]):
            if r0 <= r <= r1:
                return lerp(z0, z1, (r - r0) / (r1 - r0))
        return 0.0
    for ang, r, s in ((0.0, 0.03, 0.135), (0.52, 0.44, 0.125), (2.2, 0.46, 0.15), (3.8, 0.50, 0.105), (5.1, 0.40, 0.115),
                      (1.2, 0.74, 0.115), (3.1, 0.78, 0.125), (4.5, 0.77, 0.105), (5.9, 0.73, 0.105)):
        p = Vector((r * math.cos(ang), r * math.sin(ang), cap_h(r)))
        dz = (cap_h(r + 0.04) - cap_h(max(0.0, r - 0.04))) / 0.08
        nrm = Vector((-dz * math.cos(ang), -dz * math.sin(ang), 1)).normalized()
        sp = lathe([(s, -0.03), (s * 0.97, 0.016), (s * 0.68, 0.038), (0, 0.046)], 8)
        q = Vector((0, 0, 1)).rotation_difference(nrm).to_matrix().to_4x4()
        bmesh.ops.transform(sp, matrix=m @ Matrix.Translation(p) @ q, verts=sp.verts)
        a.add('Mushroom', sp, 'white', 'paint', smooth=True, noedge=True)
    return a.finish()

# ------------------------------------------------------------------------------- 10. fantasy house
def house(look='painted', seed=1, pal=None):
    a = Asset('Fantasy_House', look, 'building', seed, pal=pal, scale=2.0)
    rnd = random.Random(seed * 13 + 1)
    W, D = 2.7, 2.15
    H1, H2, over = 1.42, 0.82, 0.17
    roof_cols = ('#4C63B8', '#4F5DB4', '#4358AE', '#5A62BC')

    # foundation stones
    z = 0.0
    for side in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        L = W + 0.24 if side[0] == 0 else D + 0.24
        pos = -L / 2
        while pos < L / 2 - 0.1:
            w = min(rnd.uniform(0.28, 0.46), L / 2 - pos)
            h = rnd.uniform(0.2, 0.30)
            s = stone_block(w * 0.96, 0.2, h, rnd, 0.012)
            c = pos + w / 2
            loc = (c, side[1] * (D / 2 + 0.02), h / 2) if side[0] == 0 else (side[0] * (W / 2 + 0.02), c, h / 2)
            a.add('House', xf(s, loc, (0, 0, 90 if side[0] else 0)), 'stone' if rnd.random() < 0.6 else 'stone_warm', 'stone')
            pos += w

    # walls: plaster, lower floor flares out at the foot
    a.add('House', box(W * 1.02, D * 1.02, H1, (0, 0, H1 / 2), taper=0.97), 'plaster', 'cloth')
    u = (W * 0.99 + 2 * over, D * 0.99 + 2 * over)
    uz = H1 + 0.10
    a.add('House', box(u[0], u[1], H2, (0, 0, uz + H2 / 2), taper=1.015), 'plaster', 'cloth')
    # jetty beam ring and little rafters
    a.add('House', box(u[0] + 0.05, u[1] + 0.05, 0.11, (0, 0, uz - 0.03)), 'wood_dark', 'wood', grain='X')
    a.add('House', box(u[0] + 0.05, u[1] + 0.05, 0.09, (0, 0, uz + H2 + 0.02)), 'wood_dark', 'wood', grain='X')
    for i in range(7):
        x = lerp(-W / 2 + 0.1, W / 2 - 0.1, i / 6)
        for s in (-1, 1):
            a.add('House', box(0.09, over + 0.08, 0.09, (x, s * (D / 2 + over / 2 - 0.02), H1 - 0.03)), 'wood', 'wood', grain='Y')

    # timbers on the walls, a bit crooked on purpose
    fy = -D * 1.0 / 2
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.add('House', beam((sx * (W / 2 + 0.0), sy * (D / 2 + 0.0), 0.22), (sx * (W / 2 - 0.02), sy * (D / 2 - 0.02), H1 + 0.0), 0.14), 'wood_dark', 'wood')
            a.add('House', beam((sx * (u[0] / 2 + 0.005), sy * (u[1] / 2 + 0.005), uz), (sx * (u[0] / 2 + 0.01), sy * (u[1] / 2 + 0.01), uz + H2), 0.13), 'wood_dark', 'wood')
    uy = -u[1] / 2 - 0.018
    for x0, x1 in ((-1.40, -0.55), (0.55, 1.40)):
        a.add('House', beam((x0, uy, uz + 0.05), (x1, uy, uz + H2 - 0.03), 0.09), 'wood', 'wood', grain='X')
        a.add('House', beam((x1, uy, uz + 0.05), (x0, uy, uz + H2 - 0.03), 0.09), 'wood', 'wood', grain='X')
        a.add('House', beam((x0 * 0.62 + x1 * 0.38, uy + 0.0, uz + 0.03), (x0 * 0.62 + x1 * 0.38, uy, uz + H2), 0.08), 'wood_dark', 'wood')

    # door, arched, in a stone frame, a separate part: it opens
    dw, dh, dz = 0.62, 1.12, 0.03
    dy = -D * 1.02 / 2 - 0.012
    door_o = [(-dw / 2, dz), (dw / 2, dz)] + [(x, z) for x, z in arc(dw / 2, 0, 180, 8, (0, dz + dh - dw / 2))[0:]]
    door_o = ccw(door_o)
    xs = [-dw / 2 + i * dw / 4 for i in range(5)]
    for i in range(4):
        p = clip_x(door_o, xs[i] + 0.004, xs[i + 1] - 0.004)
        a.add('Door', xf(plate(p, 0.07, 0.006, 'Y'), (0, dy, 0)), 'wood_red' if i % 2 else 'wood', 'wood', grain='Z')
    for z_ in (dz + 0.26, dz + 0.72):
        st = [(-dw / 2 + 0.03, z_), (dw / 2 - 0.05, z_), (dw / 2 - 0.05, z_ + 0.06), (-dw / 2 + 0.03, z_ + 0.06)]
        a.add('Door', xf(plate(st, 0.022, 0, 'Y'), (0, dy - 0.042, 0)), 'iron', 'metal')
    a.add('Door', xf(torus(0.05, 0.013, 8, 4), (dw / 2 - 0.13, dy - 0.058, dz + 0.5), (90, 0, 0)), 'gold', 'metal')
    # arch stones
    n = 9
    R0, R1 = dw / 2 + 0.025, dw / 2 + 0.17
    cz = dz + dh - dw / 2
    for i in range(n):
        a0, a1 = 180 * i / n + 1.2, 180 * (i + 1) / n - 1.2
        extra = 0.03 if i % 2 else 0.0
        ring = [(R0 * math.cos(math.radians(a0)), R0 * math.sin(math.radians(a0)) + cz), ((R1 + extra) * math.cos(math.radians(a0)), (R1 + extra) * math.sin(math.radians(a0)) + cz),
                ((R1 + extra) * math.cos(math.radians(a1)), (R1 + extra) * math.sin(math.radians(a1)) + cz), (R0 * math.cos(math.radians(a1)), R0 * math.sin(math.radians(a1)) + cz)]
        a.add('House', xf(plate(ring, 0.20, 0.018, 'Y'), (0, dy, 0)), 'stone', 'stone')
    for s in (-1, 1):
        for k in range(3):
            h = (cz - 0.0) / 3
            st = stone_block(0.17 + (0.04 if k == 1 else 0), 0.20, h * 0.95, rnd, 0.008)
            a.add('House', xf(st, (s * (dw / 2 + 0.10), dy, h * (k + 0.5))), 'stone', 'stone')
    # step
    a.add('House', box(1.1, 0.42, 0.09, (0, dy - 0.2, 0.045), taper=0.94, chamfer=0.016), 'stone_warm', 'stone')

    # windows
    def window(x, z, yface, w=0.44, h=0.56, shutters=True):
        glow = [(-w / 2, -h / 2), (w / 2, -h / 2)] + arc(w / 2, 0, 180, 6, (0, h / 2 - w / 2))
        glow = ccw(glow)
        a.add('House', xf(plate(glow, 0.03, 0, 'Y'), (x, yface, z)), 'glow_gold', 'glow')
        frame = offset_poly(glow, 0.052)
        ring = [[(px + x, yface - 0.03, pz + z) for px, pz in frame], [(px + x, yface - 0.03, pz + z) for px, pz in offset_poly(glow, 0.005)], [(px + x, yface + 0.02, pz + z) for px, pz in offset_poly(glow, 0.005)], [(px + x, yface + 0.02, pz + z) for px, pz in frame]]
        a.add('House', loft(ring, closed=True), 'wood_dark', 'wood')
        a.add('House', box(0.032, 0.03, h - 0.02, (x, yface - 0.016, z + 0.0)), 'wood_dark', 'wood')
        a.add('House', box(w - 0.02, 0.03, 0.032, (x, yface - 0.016, z + 0.02)), 'wood_dark', 'wood')
        a.add('House', box(w + 0.2, 0.15, 0.07, (x, yface - 0.05, z - h / 2 - 0.06), chamfer=0.012), 'wood', 'wood', grain='X')
        if shutters:
            for s in (-1, 1):
                sh = box(w * 0.46, 0.035, h * 0.98, (x + s * (w / 2 + 0.14), yface - 0.018, z + 0.0), chamfer=0.006)
                a.add('House', sh, '#2F9E8F', 'paint', grain='Z')
    wf_y = -u[1] / 2 - 0.022
    window(-0.92, uz + H2 * 0.5 + 0.0, wf_y, 0.42, 0.5, False)
    window(0.92, uz + H2 * 0.5 + 0.0, wf_y, 0.42, 0.5, False)
    window(0.0, uz + H2 * 0.5 + 0.0, wf_y, 0.40, 0.48, False)
    gy = -D * 1.0 / 2 - 0.042
    window(-0.92, 0.82, gy, 0.44, 0.58)
    window(0.92, 0.82, gy, 0.44, 0.58)

    # the roof: big, steep, slightly swaybacked, curling up at the eaves
    Wr, Dr = u[0] + 0.62, u[1] / 2 + 0.40
    zr, Hr = uz + H2 + 0.06, 2.02
    def roof(u_, v, s):
        x = u_ * (Wr / 2) * (1 - 0.03 * v)
        y = s * Dr * (1 - v ** 0.8) + s * 0.0
        z = zr + Hr * v ** 1.28 + 0.10 * (1 - v) ** 3 + 0.14 * u_ * u_ * v - 0.06 * (1 - u_ * u_) * v
        return Vector((x, y, z))
    # attic: solid, as wide as the walls, its ends are the plaster gables
    steps = 7
    ue = u[0] / Wr
    def section(u_, lift, squeeze=1.0):
        left = [roof(u_, i / steps, -1) for i in range(steps + 1)]
        right = [roof(u_, i / steps, 1) for i in range(steps - 1, -1, -1)]
        return [Vector((p.x, p.y * squeeze, p.z - lift)) for p in left + right]
    attic = [section(k * ue, 0.10, 0.97) for k in (-1, -0.5, 0, 0.5, 1)]
    a.add('Roof', loft(attic), '#28346E', 'stone', noedge=True,
          paint=[(lambda c: abs(c.x) > u[0] / 2 - 0.1, 'plaster', 'cloth')])
    # the overhang: a thin shell the shingles lie on, so the roof sails out past the walls
    shell = []
    for k in (-1, -0.5, 0, 0.5, 1):
        topr = section(k * 1.0, 0.012)
        shell.append(topr + [Vector((p.x, p.y, p.z - 0.075)) for p in reversed(topr)])
    a.add('Roof', loft(shell), '#28346E', 'stone', noedge=True)
    # shingle rows
    rows = 8
    for side in (-1, 1):
        for r in range(rows):
            v0, v1 = r / rows, (r + 1) / rows
            cols = 11 - r // 3
            off = 0.5 if r % 2 else 0.0   # half a shingle, like laid slates
            for c in range(cols):
                t = (c + 0.5 + off - (0.5 if off and c == cols - 1 else 0.0)) / cols
                u_ = -1 + 2 * t
                j = rnd.uniform(-0.02, 0.02)
                p0, p1 = roof(u_, v0, side), roof(u_, min(1.0, v1 + 0.06), side)
                wv = (roof(u_ + 1.0 / cols, v0, side) - roof(u_ - 1.0 / cols, v0, side)).length * 0.5 * 1.04
                L = (p1 - p0).length
                mid = (p0 + p1) / 2
                dv = (p1 - p0).normalized()
                du = Vector((1, 0, 0))
                n_ = du.cross(dv).normalized()
                if n_.z < 0:
                    n_ = -n_
                m = Matrix((du, dv, n_)).transposed().to_4x4()
                m.translation = mid + n_ * (0.012 + j * 0.1 + (v1 * 0.0))
                sh = box(wv, L, 0.04, taper=0.96, chamfer=0.008)
                for vt in sh.verts:
                    vt.co += Vector((rnd.uniform(-0.008, 0.008), rnd.uniform(-0.012, 0.012), rnd.uniform(-0.004, 0.004)))
                bmesh.ops.transform(sh, matrix=m @ Matrix.Rotation(math.radians(rnd.uniform(-1.0, 1.0)), 4, 'Z'), verts=sh.verts)
                a.add('Roof', sh, rnd.choice(roof_cols), 'stone', noedge=False)
    # ridge log
    ridge = [roof(-1.03 + 2.06 * i / 6, 1.0, 1) + Vector((0, 0, 0.02)) for i in range(7)]
    a.add('Roof', sweep(ridge, 0.075, 6), 'wood_dark', 'bark', grain='X')
    # gable ends: timber frame and a round lit window
    for sg in (-1, 1):
        x = sg * (u[0] / 2 + 0.016)
        a.add('Roof', beam((x, 0, zr + 0.02), (x, 0, zr + 0.50), 0.09), 'wood_dark', 'wood')
        for sy in (-1, 1):
            a.add('Roof', beam((x, sy * 1.10, zr + 0.02), (x, sy * 0.30, zr + 0.86), 0.09), 'wood_dark', 'wood')
        a.add('Roof', beam((x, -1.25, zr + 0.02), (x, 1.25, zr + 0.02), 0.10), 'wood_dark', 'wood')
        wz = zr + 0.94
        a.add('Roof', xf(lathe([(0, 0), (0.20, 0), (0.20, 0.03), (0, 0.03)], 10), (x - sg * 0.02, 0, wz), (0, 90 * sg, 0)), 'glow_gold', 'glow')
        a.add('Roof', xf(torus(0.215, 0.042, 10, 5), (x, 0, wz), (0, 90, 0)), 'wood_dark', 'wood')
    # chimney: leaning stack of chunky stones
    cx, cy = 1.0, -0.62
    base_z = roof(cx / (Wr / 2), 0.55, -1).z - 0.7
    zc = base_z
    lean = 0.0
    for i in range(8):
        h = 0.26
        w = 0.54 - i * 0.012
        for k in range(1):
            s_ = stone_block(w, w, h * 0.97, rnd, 0.016)
            a.add('Roof', xf(s_, (cx + lean, cy + lean * 0.3, zc + h / 2), (0, 0, rnd.uniform(-5, 5))), 'stone' if i % 2 else 'stone_warm', 'stone')
        zc += h
        lean += 0.012
    a.add('Roof', box(0.66, 0.66, 0.1, (cx + lean, cy + lean * 0.3, zc + 0.04), chamfer=0.018), 'stone_dark', 'stone')
    a.add('Roof', box(0.34, 0.34, 0.20, (cx + lean, cy + lean * 0.3, zc + 0.17), taper=1.15, chamfer=0.012), 'clay', 'stone')

    a.touch('House', 'Door')
    a.touch('House', 'Roof')
    a.mark('Hinge', (dw / 2, dy, dz))
    a.mark('Doorstep', (0, dy - 0.5, 0.06))
    return a.finish()

# ------------------------------------------------------------------------------- 11. vintage lantern
def lantern(look='painted', seed=1, pal=None):
    a = Asset('Vintage_Lantern', look, 'small', seed, pal=pal)
    n = 6
    R0, R1 = 0.36, 0.42
    z0, z1 = 0.17, 0.92
    # base and foot
    a.add('Lantern', lathe([(0, 0), (0.40, 0.0), (0.43, 0.04), (0.42, 0.09), (0.44, 0.13), (0.42, 0.17), (0.0, 0.18)], n), 'bronze', 'metal')
    # lit glass body
    a.add('Lantern', lathe([(0, z0), (R0 - 0.02, z0), (R1 - 0.03, z1), (0, z1)], n), 'flame', 'glow')
    # corner bars
    for i in range(n):
        t = 2 * math.pi * i / n
        c, s = math.cos(t), math.sin(t)
        a.add('Lantern', sweep([(R0 * c * 1.0, R0 * s, z0 - 0.01), (R1 * c, R1 * s, z1 + 0.01)], 0.032, 4, phase=0.5), 'bronze', 'metal')
    # mid ring
    mid = (z0 + z1) / 2
    a.add('Lantern', band_on(lambda z: lerp(R0, R1, (z - z0) / (z1 - z0)) - 0.015, mid - 0.025, mid + 0.025, 0.03, n, 0.0, 1), 'bronze', 'metal')
    # roof: a flared hex cap with a chimney and a ring
    a.add('Lantern', lathe([(0.0, z1 - 0.02), (0.47, z1 - 0.02), (0.53, z1 + 0.04), (0.46, z1 + 0.10), (0.20, z1 + 0.28), (0.13, z1 + 0.32), (0.13, z1 + 0.40), (0.17, z1 + 0.42), (0.17, z1 + 0.46), (0.0, z1 + 0.47)], n), 'iron_dark', 'metal')
    a.add('Lantern', xf(torus(0.145, 0.03, 10, 5), (0, 0, z1 + 0.60), (90, 0, 12)), 'bronze', 'metal')
    a.touch('Lantern')
    a.mark('Light', (0, 0, (z0 + z1) / 2))
    return a.finish()

# ------------------------------------------------------------------------------- 12. treasure coin
def coin(look='painted', seed=1, pal=None):
    a = Asset('Treasure_Coin', look, 'small', seed, pal=pal)
    t = 0.09
    R = 0.62
    n = 14
    prof = [(0, -t + 0.03), (R - 0.14, -t + 0.03), (R - 0.10, -t), (R - 0.02, -t), (R, -t + 0.03), (R, t - 0.03), (R - 0.02, t), (R - 0.10, t), (R - 0.14, t - 0.03), (0, t - 0.03)]
    body = lathe(prof, n)
    a.add('Coin', body, 'gold', 'metal')
    for side in (-1, 1):
        s_ = plate(star_outline(0.34, 0.15, 5), 0.05, 0.012)
        xf(s_, (0, 0, side * (t - 0.008)))
        a.add('Coin', s_, 'yellow', 'metal')
    # stands on its edge, tipped back a little, so the star faces the player
    for part in a.parts.values():
        for bm, *_ in part:
            xf(bm, (0, 0, 0), (82, 0, 0))
    a.mark('Centre', (0, 0, 0))
    return a.finish()

# ------------------------------------------------------------------------------- 13. wizard hat
def wizard_hat(look='painted', seed=1, pal=None):
    a = Asset('Wizard_Hat', look, 'small', seed, pal=pal)
    # brim: wavy, droopy
    prof = [(0.0, 0.07), (0.50, 0.075), (0.80, 0.045), (1.02, -0.03), (1.08, -0.075), (1.04, -0.11), (0.80, -0.03), (0.50, 0.03), (0.0, 0.03)]
    a.add('Hat', lathe(prof, 16, ripple=0.04, ripple_n=5), 'purple_dark', 'cloth', smooth=True, noedge=True)
    # cone: tall, and it flops over
    path = spline([(0, 0, 0.05), (0, 0, 0.52), (0.04, 0, 1.0), (0.20, 0, 1.42), (0.52, 0, 1.68), (0.80, 0, 1.56)], 2)
    m = len(path)
    rads = []
    for i in range(m):
        t = i / (m - 1)
        rads.append(max(0.012, 0.55 * (1 - t) ** 1.06 + 0.012))
    a.add('Hat', sweep(path, rads, 10), 'purple', 'cloth', smooth=True, noedge=True)
    # band
    band = sweep([(0, 0, 0.11), (0, 0, 0.32)], [0.565, 0.505], 10, phase=0.0)
    a.add('Hat', band, 'gold', 'metal')
    # buckle
    bk = ccw([(-0.19, -0.16), (0.19, -0.16), (0.19, 0.16), (-0.19, 0.16)])
    hole = offset_poly(bk, -0.06)
    rr = [[(x, 0.0, z) for x, z in bk], [(x, 0.0, z) for x, z in hole], [(x, 0.035, z) for x, z in hole], [(x, 0.035, z) for x, z in bk]]
    a.add('Hat', xf(loft(rr, closed=True), (0.0, -0.585, 0.215), (2, 0, 0)), 'yellow', 'metal')
    # stars on the cone
    def on_cone(i, angle, s):
        p = path[i]
        t = (path[min(i + 1, m - 1)] - path[i - 1]).normalized()
        r = rads[i]
        x = t.cross(Vector((0, 1, 0))).normalized()
        y = t.cross(x).normalized()
        d = (x * math.cos(angle) + y * math.sin(angle)).normalized()
        st = plate(star_outline(s, s * 0.44, 5), 0.02, 0.004)
        q = Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
        bmesh.ops.transform(st, matrix=Matrix.Translation(p + d * (r * 0.965)) @ q, verts=st.verts)
        return st
    for i, ang, s in ((2, 1.25, 0.15), (3, 2.05, 0.125), (4, 1.2, 0.10), (6, 1.7, 0.09), (5, 2.2, 0.075)):
        a.add('Hat', on_cone(i, ang, s), 'yellow', 'paint', noedge=True)
    return a.finish()

# ------------------------------------------------------------------------------- 14. skull
def skull(look='painted', seed=1, pal=None):
    a = Asset('Skull', look, 'small', seed, pal=pal)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    for v in bm.verts:
        x, y, z = v.co
        k = 1.0 if z > -0.1 else lerp(1.0, 0.70, min(1, (-z - 0.1) / 0.9))
        ny = y * (0.86 if y < 0 else 1.05)
        if ny < -0.70:
            ny = lerp(ny, -0.70, 0.75)
        v.co = Vector((x * 0.74 * k, ny * k, z * 0.70 + (0.10 if z > 0 else 0)))
    fix(bm)
    # sockets and nose are real recesses, then painted dark
    eyes = ((-0.27, -0.66, -0.02), (0.27, -0.66, -0.02))
    for e in eyes:
        c = blob(0.19, 1, 0, 1, (1.1, 1.0, 1.0))
        bm = cut(bm, xf(c, e, (0, 0, 0)))
    bm = cut(bm, xf(prism([(-0.105, -0.13), (0.105, -0.13), (0.0, 0.11)], -0.25, 0.25, 'Y'), (0, -0.64, -0.26)))
    # crack across the brow
    crack = [(-0.07, 0.70), (-0.05, 0.56), (-0.12, 0.46), (-0.06, 0.34), (-0.035, 0.34), (-0.075, 0.46), (0.0, 0.56), (-0.03, 0.70)]
    bm = cut(bm, xf(prism(crack, -0.04, 0.0, 'Y'), (0.28, -0.60, 0.05), (10, 0, 0), (1.25, 12.0, 1.0)))
    a.add('Skull', bm, 'bone', 'bone', recess=('black', 'ink'))
    # cheekbones and brow give the face its bones
    for s in (-1, 1):
        a.add('Skull', sweep([(s * 0.60, -0.14, -0.26), (s * 0.54, -0.34, -0.30), (s * 0.42, -0.50, -0.32)], [0.04, 0.07, 0.05], 5), 'bone', 'bone')
        a.add('Skull', sweep([(s * 0.52, -0.46, 0.16), (s * 0.32, -0.66, 0.135), (s * 0.08, -0.68, 0.075)], [0.05, 0.085, 0.05], 5), 'bone', 'bone')
    # upper teeth: chunky, not quite even
    rnd = random.Random(seed * 3 + 1)
    for i in range(6):
        x = lerp(-0.25, 0.25, i / 5)
        y = -0.585 + abs(x) * 0.32
        h = rnd.uniform(0.12, 0.15)
        a.add('Skull', box(0.088, 0.1, h, (x, y, -0.525), taper=0.8, chamfer=0.012, rot=(0, 0, x * 40)), 'white', 'bone')
    # maxilla bridges teeth and face
    a.add('Skull', box(0.50, 0.42, 0.22, (0, -0.40, -0.41), taper=1.14, taper_y=1.0, chamfer=0.035), 'bone', 'bone')
    # the jaw is separate so it can chatter
    path = [(-0.40, 0.14, -0.70), (-0.41, -0.16, -0.76), (-0.29, -0.42, -0.79), (-0.1, -0.56, -0.80), (0.1, -0.56, -0.80), (0.29, -0.42, -0.79), (0.41, -0.16, -0.76), (0.40, 0.14, -0.70)]
    j = sweep(path, [0.09, 0.105, 0.11, 0.115, 0.115, 0.11, 0.105, 0.09], 5)
    a.add('Jaw', j, 'bone', 'bone')
    for s in (-1, 1):
        a.add('Jaw', sweep([(s * 0.40, 0.12, -0.72), (s * 0.45, 0.11, -0.58), (s * 0.48, 0.08, -0.46)], [0.08, 0.07, 0.05], 5), 'bone', 'bone')
    for i in range(6):
        x = lerp(-0.25, 0.25, i / 5)
        y = -0.555 + abs(x) * 0.32
        a.add('Jaw', box(0.08, 0.09, 0.09, (x, y, -0.655), taper=0.8, chamfer=0.01, rot=(0, 0, x * 40)), 'white', 'bone')
    a.touch('Skull', 'Jaw')
    a.mark('Jaw', (0, 0.15, -0.5))
    return a.finish()

# ------------------------------------------------------------------------------- 15. stylized tree
def tree(look='painted', seed=1, pal=None, kind='round', H=3.0):
    a = Asset('Stylized_Tree', look, 'nature', seed, pal=pal)
    trunk, leaves = tree_shapes(kind, seed, H)
    for b, c, k, sm in trunk:
        a.add('Trunk', b, c, k, smooth=sm)
    for b, c, k, sm in leaves:
        a.add('Canopy', b, c, k, smooth=sm, noedge=True, top='leaf_lime')
    a.touch('Trunk', 'Canopy')
    a.notes['collider'] = 'trunk only'
    return a.finish()

# ------------------------------------------------------------------------------- 16. floating island
def island(look='painted', seed=1, pal=None, R=3.0):
    a = Asset('Floating_Island', look, 'terrain', seed, pal=pal)
    rnd = random.Random(seed * 3 + 7)
    n = 30
    ph = seed * 1.3
    def outline(th):
        return R * (1 + 0.15 * math.sin(2 * th + ph) + 0.10 * math.sin(3 * th + ph * 2.1) + 0.05 * math.sin(5 * th + ph * 0.7))
    def ring(scale, z, wob=0.0, zig=0.0, zn=0.0):
        pts = []
        for i in range(n):
            th = 2 * math.pi * i / n
            d = noise.noise(Vector((math.cos(th) * 1.4 + seed, math.sin(th) * 1.4, z * 0.8))) if wob else 0
            r = outline(th) * scale * (1 + d * wob)
            pts.append((r * math.cos(th), r * math.sin(th), z + (zig if i % 2 else -zig)))
        return pts
    # top rings, nearly flat so the player can walk on it
    rings = [ring(0.34, 0.08), ring(0.66, 0.07), ring(0.90, 0.04), ring(1.0, -0.03), ring(1.035, -0.12), ring(1.02, -0.30, 0.0, 0.085),
             ring(0.97, -0.56, 0.1), ring(0.84, -1.05, 0.18), ring(0.63, -1.75, 0.26), ring(0.40, -2.5, 0.34), ring(0.17, -3.2, 0.3)]
    bm = loft(rings, cap0=True, cap1=True, fan=True)
    # sag the bottom point
    def grass(c):
        return c.z > -0.20
    patch = lambda c: grass(c) and noise.noise(Vector((c.x * 0.55 + seed, c.y * 0.55, 2.0))) > 0.12
    a.add('Island', bm, 'dirt', 'stone', paint=[(patch, 'grass_dark', 'leaf', 'grass'), (grass, 'grass', 'leaf', 'leaf_lime'),
                                                (lambda c: c.z < -1.9, 'stone_dark', 'stone'), (lambda c: c.z < -0.85, 'stone', 'stone')])
    # hanging shards
    for i in range(6):
        th = 2 * math.pi * (i + 0.4) / 6
        rr = R * rnd.uniform(0.25, 0.55)
        cr = crystal(rnd.uniform(0.22, 0.38), rnd.uniform(0.8, 1.5), 5, tip=0.55, waist=0.95, seed=i)
        xf(cr, (rr * math.cos(th), rr * math.sin(th), -1.55 + rr * 0.2), (180, rnd.uniform(-10, 10), rnd.uniform(0, 60)))
        a.add('Island', cr, 'stone_dark', 'stone')
    # dressing: rocks, tufts, a tree, crystals
    for i in range(6):
        th = rnd.uniform(0, 6.28)
        rr = R * rnd.uniform(0.35, 0.82)
        r_ = rnd.uniform(0.12, 0.26)
        a.add('Decor', xf(rock(r_, i + 2), (rr * math.cos(th), rr * math.sin(th), 0.05 + r_ * 0.2)), 'stone', 'stone')
    for i in range(int(R * 9)):
        th = rnd.uniform(0, 6.28)
        rr = R * rnd.uniform(0.15, 0.86)
        a.add('Decor', xf(tuft(rnd, 0.14, 0.34), (rr * math.cos(th), rr * math.sin(th), 0.055)), 'leaf_lime', 'leaf', noedge=True)
    for (x, y, h, sd) in ((-1.1, 0.75, 2.0, 2), (0.9, 1.1, 1.5, 3)):
        trunk, leaves = tree_shapes('round', seed + sd, h)
        for b, c, k, sm in trunk:
            a.add('Decor', xf(b, (x, y, 0.05)), c, k, smooth=sm)
        for b, c, k, sm in leaves:
            a.add('Decor', xf(b, (x, y, 0.05)), c, k, smooth=sm, noedge=True, top='leaf_lime')
    for i, (x, y) in enumerate(((1.3, -0.7), (1.55, -0.45), (1.1, -0.42))):
        c_ = crystal(0.14 + 0.03 * (2 - i), 0.5 + 0.28 * (2 - i), 6, seed=i)
        a.add('Decor', xf(c_, (x, y, 0.03), (rnd.uniform(-10, 10), rnd.uniform(-10, 10), 0)), 'glow_purple', 'glow')
    a.touch('Island', 'Decor')
    a.notes['walkable'] = 'Island top; give it its own collider'
    a.outline = outline
    a.mark('Top', (0, 0, 0.08))
    return a.finish()

# ------------------------------------------------------------------------------- 17. medieval cannon
def cannon(look='painted', seed=1, pal=None):
    a = Asset('Medieval_Cannon', look, 'furniture', seed, pal=pal)
    rnd = random.Random(seed * 2 + 5)
    n = 10
    L = 2.2
    # barrel: built along X, muzzle toward -X
    prof = [(0.0, -0.20), (0.07, -0.20), (0.10, -0.15), (0.07, -0.105), (0.07, -0.07), (0.27, -0.03), (0.34, 0.0), (0.355, 0.05), (0.335, 0.11),
            (0.33, 0.48), (0.355, 0.50), (0.355, 0.60), (0.31, 0.62), (0.285, 1.10), (0.31, 1.12), (0.31, 1.20), (0.265, 1.22), (0.235, 1.86), (0.285, 1.90), (0.325, 1.97), (0.30, 2.04), (0.21, 2.04), (0.17, 1.92), (0.0, 1.90)]
    bar = lathe(prof, n)
    xf(bar, (0, 0, 0), (0, -90, 0))
    # lift the muzzle a little
    elev = 11
    pivot = V(-0.72, 0, 0)
    xf(bar, (0.72, 0, 0))
    xf(bar, (0, 0, 0), (0, elev, 0))
    zc = 1.0
    xf(bar, (-0.72 + 0.72, 0, zc), (0, 0, 0))
    # trunnions
    tr = xf(lathe([(0, -0.56), (0.105, -0.56), (0.105, 0.56), (0, 0.56)], 8), (0, 0, zc), (90, 0, 0))
    a.add('Barrel', bar, 'iron_dark', 'metal', smooth=True)
    a.add('Barrel', tr, 'iron', 'metal')

    # carriage: two stepped cheeks and a long trail
    cheek = [(1.72, 0.20), (1.72, 0.32), (1.05, 0.46), (0.82, 0.74), (0.55, 0.78), (0.42, 1.0), (-0.42, 1.0), (-0.58, 0.82), (-0.62, 0.52), (-0.40, 0.38), (0.40, 0.30)]
    for s in (-1, 1):
        a.add('Carriage', xf(prism(cheek, s * 0.46 - 0.075, s * 0.46 + 0.075), (0, 0, 0), (90, 0, 0)), 'wood', 'wood', grain='X') if False else None
        c_ = plate(cheek, 0.16, 0.014, 'Y')
        a.add('Carriage', xf(c_, (0, s * 0.46, 0)), 'wood' if s < 0 else 'wood_red', 'wood', grain='X')
        # iron cap strap over the trunnion
        strap = [(-0.20, 0.97), (0.20, 0.97), (0.21, 1.03), (0.14, 1.18), (-0.14, 1.18), (-0.21, 1.03)]
        hole_r = 0.12
        a.add('Carriage', xf(plate(strap, 0.175, 0.01, 'Y'), (0, s * 0.46, 0)), 'iron', 'metal')
        for x in (-0.55, 0.15, 0.85, 1.4):
            z = {-0.55: 0.65, 0.15: 0.55, 0.85: 0.45, 1.4: 0.33}[x]
            a.add('Carriage', xf(rivet(0.03, 0.02, 5), (x, s * (0.46 + 0.08), z), (-90 * -s, 0, 0)), 'steel', 'metal')
    a.add('Carriage', box(0.26, 0.80, 0.34, (-0.42, 0, 0.66), chamfer=0.016), 'wood_dark', 'wood', grain='Y')
    a.add('Carriage', box(0.34, 0.80, 0.18, (0.84, 0, 0.42), chamfer=0.016), 'wood_dark', 'wood', grain='Y')
    a.add('Carriage', box(0.30, 0.80, 0.14, (1.5, 0, 0.28), chamfer=0.016), 'wood_dark', 'wood', grain='Y')
    # axle
    a.add('Carriage', xf(lathe([(0, -0.82), (0.075, -0.82), (0.075, 0.82), (0, 0.82)], 8), (-0.12, 0, 0.48), (90, 0, 0)), 'iron_dark', 'metal')

    # wheels: separate, the hub is the pivot
    def wheel(part, y):
        R = 0.48
        # rim: wooden felloes with an iron tyre
        seg = 14
        def ringz(r, yy):
            return [(r * math.cos(2 * math.pi * i / seg), yy, r * math.sin(2 * math.pi * i / seg)) for i in range(seg)]
        a.add(part, xf(loft([ringz(R, -0.075), ringz(R + 0.035, -0.06), ringz(R + 0.035, 0.06), ringz(R, 0.075), ringz(R - 0.11, 0.075), ringz(R - 0.11, -0.075)][::1], closed=True), (-0.12, y, 0.51)), 'wood', 'wood', grain='Z',
              paint=[(lambda c: math.hypot(c.x + 0.12, c.z - 0.51) > R + 0.002, 'iron', 'metal')])
        hub = lathe([(0.0, -0.13), (0.075, -0.13), (0.115, -0.09), (0.135, -0.03), (0.135, 0.03), (0.115, 0.09), (0.075, 0.13), (0.0, 0.13)], 8)
        a.add(part, xf(hub, (-0.12, y, 0.51), (90, 0, 0)), 'iron', 'metal')
        for i in range(8):
            t = 360 * (i + 0.5) / 8
            c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
            sp = sweep([(-0.12 + 0.11 * c, y, 0.51 + 0.11 * s), (-0.12 + (R - 0.09) * c, y, 0.51 + (R - 0.09) * s)], [0.05, 0.036], 4, phase=0.5)
            a.add(part, sp, 'wood_light', 'wood')
    wheel('WheelL', 0.72)
    wheel('WheelR', -0.72)
    a.touch('Barrel', 'Carriage')
    a.touch('Carriage', 'WheelL')
    a.touch('Carriage', 'WheelR')
    a.mark('Muzzle', (-1.35, 0, 1.3))
    a.mark('Axle', (-0.12, 0, 0.51))
    return a.finish()

# ------------------------------------------------------------------------------- 18. magic book
def book(look='painted', seed=1, pal=None):
    a = Asset('Magic_Book', look, 'small', seed, pal=pal)
    W, D, T = 1.0, 1.32, 0.34   # width, depth, closed thickness
    cov = 0.05
    # pages: bulge a little, inset from the covers
    inset = 0.055
    pg = box(W - inset, D - 2 * inset, T - 2 * cov + 0.01, (inset / 2 - 0.0, 0, T / 2))
    a.add('Book', pg, 'parchment', 'cloth', grain='Y', noedge=False)
    # page lines
    for i in range(3):
        z = lerp(cov + 0.05, T - cov - 0.05, i / 2)
        a.add('Book', box(0.008, D - 2 * inset - 0.02, 0.008, (W / 2 + 0.0015, 0, z)), '#B99B66', 'ink', noedge=True)
        a.add('Book', box(W - inset - 0.02, 0.008, 0.008, (inset / 2, -(D / 2 - inset) - 0.0015, z)), '#B99B66', 'ink', noedge=True)
    # covers and a rounded spine
    def cover(z):
        o = [(-W / 2 - 0.02, -D / 2), (W / 2 + 0.03, -D / 2), (W / 2 + 0.03, D / 2), (-W / 2 - 0.02, D / 2)]
        return xf(plate(o, cov, 0.012), (0, 0, z))
    a.add('Book', cover(cov / 2), 'purple', 'cloth')
    a.add('Book', cover(T - cov / 2), 'purple', 'cloth')
    pts = arc(T / 2 + 0.0, 90, 270, 6, (-W / 2 - 0.02, T / 2))
    pts2 = arc(T / 2 - cov, 270, 90, 6, (-W / 2 - 0.02 + 0.02, T / 2))
    spine = [(y, z) for y, z in pts] + [(y, z) for y, z in pts2]
    a.add('Book', xf(prism([(z, y) for y, z in spine][::-1] if False else spine, -D / 2, D / 2, 'Y'), (0, 0, 0)), 'purple', 'cloth', grain='Y') if False else None
    sp = loft([[(y_, yy, z_) for y_, z_ in spine] for yy in (-D / 2, D / 2)])
    a.add('Book', sp, 'purple_dark', 'cloth')
    for yy in (-0.42, 0.0, 0.42):
        rib = [(y_ - 0.0, z_) for y_, z_ in arc(T / 2 + 0.024, 90, 270, 6, (-W / 2 - 0.02, T / 2))]
        rin = [(y_, z_) for y_, z_ in arc(T / 2 - 0.012, 270, 90, 6, (-W / 2 - 0.02, T / 2))]
        rr = rib + rin
        a.add('Book', loft([[(y_, yy - 0.05, z_) for y_, z_ in rr], [(y_, yy + 0.05, z_) for y_, z_ in rr]]), 'gold', 'metal')
    # gold corners on the top cover
    zt = T + 0.0
    for sx, sy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        cx, cy = sx * (W / 2 + 0.035) if sx > 0 else -W / 2 + 0.0, sy * (D / 2 + 0.008)
        s_ = 0.235
        o = ccw([(cx, cy), (cx - sx * s_, cy), (cx - sx * 0.09, cy - sy * 0.09), (cx, cy - sy * s_)])
        a.add('Book', xf(plate(o, 0.034, 0.008), (0, 0, zt)), 'gold', 'metal')
        a.add('Book', xf(plate(o, 0.034, 0.008), (0, 0, 0.0)), 'gold', 'metal')
        a.add('Book', xf(rivet(0.022, 0.014, 5), (cx - sx * 0.06, cy - sy * 0.06, zt + 0.016)), 'steel', 'metal')
    # glowing rune in a gold ring on the cover
    ex, ey = 0.02, 0.0
    a.add('Book', xf(torus(0.285, 0.024, 16, 5), (ex, ey, zt + 0.012)), 'gold', 'metal')
    a.add('Book', xf(plate(star_outline(0.24, 0.085, 4), 0.022, 0.005), (ex, ey, zt + 0.006)), 'glow_blue', 'glow')
    a.add('Book', xf(plate(star_outline(0.13, 0.05, 4, rot=45), 0.022, 0.005), (ex, ey, zt + 0.012)), 'glow_purple', 'glow')
    # strap and clasp
    for yy in (-0.0,):
        a.add('Book', box(0.34, 0.20, 0.022, (W / 2 - 0.13, yy, zt + 0.0)), 'leather', 'cloth', grain='X') if False else None
    fz = T / 2
    a.add('Book', box(0.038, 0.22, T + 0.03, (W / 2 + 0.05, 0, fz)), 'leather', 'cloth')
    a.add('Book', box(0.05, 0.14, 0.14, (W / 2 + 0.07, 0, fz), chamfer=0.01), 'gold', 'metal')
    return a.finish()

# ------------------------------------------------------------------------------- 19. crystal tower
def crystal_tower(look='painted', seed=1, pal=None):
    a = Asset('Crystal_Tower', look, 'building', seed, pal=pal, scale=1.3)
    rnd = random.Random(seed * 19 + 2)
    n = 8
    # rock mound
    a.add('Tower', xf(lathe([(0, 0), (2.6, 0.0), (2.55, 0.16), (2.2, 0.42), (1.8, 0.62), (0, 0.66)], 12, ripple=0.05, ripple_n=5), (0, 0, 0)), 'stone_dark', 'stone', smooth=False)
    # shaft: fat foot, waist, flared top, stone bands
    prof = [(1.62, 0.56), (1.44, 0.95), (1.26, 1.7), (1.18, 2.6), (1.22, 3.2), (1.56, 3.62), (1.62, 3.86), (0, 3.86)]
    def rad(z):
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            if z0 <= z <= z1:
                return lerp(r0, r1, (z - z0) / max(z1 - z0, 1e-6))
        return 1.0
    a.add('Tower', lathe(prof, n), 'stone', 'stone')
    for z0, z1 in ((1.30, 1.44), (2.16, 2.30), (2.96, 3.08)):
        a.add('Tower', band_on(lambda z: rad(z) * math.cos(0) + 0.0, z0, z1, 0.055, n, 0.0, 1), 'stone_dark', 'stone')
    # merlons
    for i in range(n):
        t = 2 * math.pi * (i + 0.5) / n
        r = 1.47
        a.add('Tower', box(0.66, 0.30, 0.38, (r * math.cos(t), r * math.sin(t), 4.0), rot=(0, 0, math.degrees(t) + 90), chamfer=0.026), 'stone', 'stone')
    # door and glowing slits, front is -Y
    ang = -90
    for k, (z, w, h) in enumerate(((1.86, 0.26, 0.56), (2.64, 0.24, 0.5))):
        for i in (0, 3, 5) if k else (0, 2, 6):
            t = math.radians(-90 + i * 45 + 22.5 - 22.5)
            t = 2 * math.pi * (i + 0.5) / n - math.pi / 2 - math.pi / n
            r = rad(z) * math.cos(math.pi / n)
            o = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h * 0.28), (0, h / 2), (-w / 2, h * 0.28)]
            b = plate(o, 0.1, 0, 'Y')
            xf(b, (r * math.cos(t), r * math.sin(t), z), (0, 0, math.degrees(t) + 90))
            a.add('Tower', b, 'glow_blue', 'glow')
    door = ccw([(-0.34, 0), (0.34, 0)] + arc(0.34, 0, 180, 6, (0, 0.62)))
    a.add('Tower', xf(plate(door, 0.12, 0, 'Y'), (0, -1.40, 0.5), (-12, 0, 0)), 'black', 'ink', noedge=True)
    arch = ccw([(-0.50, 0), (0.50, 0)] + arc(0.50, 0, 180, 6, (0, 0.62)))
    a.add('Tower', xf(plate(arch, 0.10, 0.015, 'Y'), (0, -1.37, 0.5), (-12, 0, 0)), 'stone_dark', 'stone')
    # steps
    for i in range(3):
        a.add('Tower', box(1.3 - i * 0.14, 0.3, 0.14, (0, -2.28 + i * 0.3, 0.07 + i * 0.13), chamfer=0.018), 'stone', 'stone')

    # platform and stone claws at the top
    for i in range(4):
        t = 2 * math.pi * (i + 0.5) / 4
        c, s = math.cos(t), math.sin(t)
        pts = spline([(1.16, 3.86), (1.28, 4.4), (1.22, 4.9), (1.04, 5.2)], 2)
        p3 = [(r * c, r * s, z) for r, z in pts]
        a.add('Tower', sweep(p3, [lerp(0.26, 0.03, (j / (len(p3) - 1)) ** 1.3) for j in range(len(p3))], 5), 'stone', 'stone')
    # the big crystal floats: it can bob and spin in game
    top = crystal(0.84, 3.3, 6, tip=0.34, waist=0.55, seed=seed)
    bot = crystal(0.84 * 0.55, 0.5, 6, tip=0.6, waist=1.0, seed=seed + 1)
    xf(bot, (0, 0, 0), (180, 0, 0))
    a.add('Crystal', xf(merge(top, bot), (0, 0, 4.55)), '#5B3FE8', 'gem', smooth=False, top='#F0B8FF')
    # shards orbit it
    for i in range(3):
        t = 2 * math.pi * (i + 0.15) / 3
        h = rnd.uniform(0.55, 0.8)
        up = crystal(0.14, h, 5, tip=0.5, waist=0.8, seed=i)
        a.add('Crystal', xf(up, (1.45 * math.cos(t), 1.45 * math.sin(t), 5.5 + i * 0.28), (rnd.uniform(-12, 12), rnd.uniform(-12, 12), 0)), '#7A5CFF', 'gem', top='#E3B8FF')
    # crystals bursting out of the rock
    for i, (t, r, h, s) in enumerate(((0.3, 2.05, 1.35, 0.30), (0.72, 1.9, 0.95, 0.23), (2.5, 2.05, 1.55, 0.32), (2.95, 1.85, 1.0, 0.23), (3.75, 2.05, 1.1, 0.26), (5.55, 2.08, 1.2, 0.25))):
        c_ = crystal(s, h, 6, seed=i + 2)
        a.add('Tower', xf(c_, (r * math.cos(t), r * math.sin(t), 0.25), (rnd.uniform(-16, 16), rnd.uniform(-16, 16), rnd.uniform(0, 60))), '#5B3FE8', 'gem', top='#E3B8FF')
    a.mark('Door', (0, -1.6, 0.6))
    a.mark('Crystal', (0, 0, 5.8))
    return a.finish()

# ------------------------------------------------------------------------------- 20. fantasy portal
def portal(look='painted', seed=1, pal=None):
    a = Asset('Fantasy_Portal', look, 'building', seed, pal=pal, scale=1.15)
    rnd = random.Random(seed * 23 + 1)
    # stepped base
    a.add('Portal', box(4.2, 2.1, 0.22, (0, 0, 0.11), taper=0.98, chamfer=0.03), 'stone_dark', 'stone')
    a.add('Portal', box(3.5, 1.5, 0.22, (0, 0, 0.33), taper=0.97, chamfer=0.03), 'stone', 'stone')
    # arch of wedge stones round a circle, the swirl sits inside
    cz = 2.05
    R0, R1 = 1.46, 1.92
    n = 15
    start, end = -38, 218
    for i in range(n):
        a0 = lerp(start, end, i / n) + 0.9
        a1 = lerp(start, end, (i + 1) / n) - 0.9
        big = i % 2 == 0
        key = i == n // 2
        ro = R1 + (0.09 if big else 0) + (0.2 if key else 0)
        ri = R0 - (0.03 if key else 0)
        c0, s0, c1, s1 = math.cos(math.radians(a0)), math.sin(math.radians(a0)), math.cos(math.radians(a1)), math.sin(math.radians(a1))
        o = [(ri * c0, ri * s0 + cz), (ro * c0, ro * s0 + cz), (ro * c1, ro * s1 + cz), (ri * c1, ri * s1 + cz)]
        depth = 0.62 + (0.08 if big else 0) + (0.16 if key else 0)
        a.add('Portal', plate(o, depth, 0.04, 'Y'), 'stone' if big else 'stone_warm', 'stone')
        am = math.radians((a0 + a1) / 2)
        rm = (ri + ro) / 2
        if not key and i % 2 == 0:
            for side in (-1, 1):
                r_ = plate(star_outline(0.115, 0.05, 4), 0.022, 0, 'Y')
                xf(r_, (rm * math.cos(am), side * (depth / 2 + 0.002), rm * math.sin(am) + cz), (0, 0, 0))
                a.add('Portal', r_, 'glow_blue', 'glow')
    # keystone gem
    for side in (-1, 1):
        fr, gm = gem_set(0, side * 0.45, cz + (R0 + R1 + 0.2) / 2, 0.10, side, 4, 0.05, 1.5)
        a.add('Portal', fr, 'gold', 'metal')
        a.add('Portal', gm, 'glow_blue', 'glow')
    # feet of the arch: chunky pillars down to the base
    for s in (-1, 1):
        x = s * 1.52
        a.add('Portal', box(0.86, 0.86, 0.72, (x, 0, 0.78), taper=0.82, chamfer=0.04), 'stone', 'stone')
        c_ = crystal(0.18, 0.86, 6, seed=3)
        a.add('Portal', xf(c_, (s * 2.05, -0.28, 0.42), (6, s * 12, 0)), 'glow_blue', 'glow')
        c_ = crystal(0.12, 0.52, 6, seed=4)
        a.add('Portal', xf(c_, (s * 1.88, -0.54, 0.42), (-8, s * 8, 40)), 'glow_purple', 'glow')
    # the swirl: a separate part so a script can spin it
    Rs = 1.44
    rings, seg = 6, 28
    twist = 3.4
    def pt(ri, j, y):
        r = Rs * ri / rings
        t = 2 * math.pi * j / seg + twist * (1 - ri / rings)
        return (r * math.cos(t), y, r * math.sin(t) + cz)
    grid = [[pt(max(0.02, i), j, -0.02) for j in range(seg)] for i in range(rings + 1)] + [[pt(max(0.02, i), j, 0.02) for j in range(seg)] for i in range(rings, -1, -1)]
    sw = loft(grid, cap0=True, cap1=True, fan=True)
    arms = 3
    def arm(c):
        r = math.hypot(c.x, c.z - cz)
        th = math.atan2(c.z - cz, c.x) - twist * (1 - r / Rs)
        return ((th * arms / (2 * math.pi)) % 1.0) < 0.5
    eye = lambda c: math.hypot(c.x, c.z - cz) < Rs * 0.22
    a.add('Swirl', sw, '#2A5CFF', 'glow', smooth=True, top='#3FA9FF',
          paint=[(eye, '#C9F4FF', 'glow'), (arm, '#7B2CF0', 'glow', '#C25CFF')])
    # the top of the circle is closed by the arch, the bottom by the base
    a.touch('Portal', 'Swirl')
    a.mark('Trigger', (0, 0, cz))
    return a.finish()

# ------------------------------------------------------------------------------- map pieces
def boulder(look='painted', seed=1, pal=None):
    a = Asset('Boulder', look, 'nature', seed, pal=pal)
    a.add('Rock', rock(0.8, seed, (1.15, 0.95, 0.72), 8), 'stone', 'stone')
    a.add('Rock', xf(rock(0.4, seed + 3, (1.1, 1.0, 0.7), 6), (0.72, -0.3, -0.25)), 'stone_dark', 'stone')
    return a.finish()

def bush(look='painted', seed=1, pal=None):
    a = Asset('Bush', look, 'nature', seed, pal=pal)
    for i, (x, y, r) in enumerate(((0, 0, 0.42), (0.36, 0.1, 0.30), (-0.34, 0.05, 0.31), (0.02, -0.26, 0.28))):
        a.add('Bush', xf(blob(r, 1, 0.14, seed + i, (1.08, 1.08, 0.8), 1.4), (x, y, r * 0.55)), 'leaf', 'leaf', smooth=True, noedge=True, top='leaf_lime')
    return a.finish()

def tunnel_gate(look='painted', seed=1, pal=None):
    """Where a road leaves a closed map: a stone arch and a black far wall. Spawn and despawn behind it."""
    a = Asset('Tunnel_Gate', look, 'building', seed, pal=pal)
    rnd = random.Random(seed + 5)
    W, Hh = 3.0, 2.6
    a.add('Gate', box(W * 2.5, 2.4, Hh + 2.1, (0, 1.0, (Hh + 2.1) / 2)), 'stone_dark', 'stone', noedge=True)
    a.add('Gate', xf(plate(ccw([(-W, 0), (W, 0), (W, Hh)] + arc(W, 0, 180, 10, (0, Hh))[1:] + [(-W, Hh)]), 0.5, 0, 'Y'), (0, -0.18, 0)), 'black', 'ink', noedge=True)
    n = 11
    R0, R1 = W, W + 0.86
    for i in range(n):
        a0, a1 = 180 * i / n + 1, 180 * (i + 1) / n - 1
        ro = R1 + (0.14 if i % 2 else 0)
        o = [(R0 * math.cos(math.radians(a0)), R0 * math.sin(math.radians(a0)) + Hh), (ro * math.cos(math.radians(a0)), ro * math.sin(math.radians(a0)) + Hh),
             (ro * math.cos(math.radians(a1)), ro * math.sin(math.radians(a1)) + Hh), (R0 * math.cos(math.radians(a1)), R0 * math.sin(math.radians(a1)) + Hh)]
        a.add('Gate', xf(plate(o, 0.9, 0.05, 'Y'), (0, -0.4, 0)), 'stone' if i % 2 else 'stone_warm', 'stone')
    for s in (-1, 1):
        z = 0.0
        for k in range(3):
            h = rnd.uniform(0.8, 0.96)
            st = stone_block(0.96, 1.0, h, rnd, 0.03)
            a.add('Gate', xf(st, (s * (W + 0.46), -0.4, z + h / 2)), 'stone' if k % 2 else 'stone_warm', 'stone')
            z += h
    return a.finish()

def bridge(look='painted', seed=1, pal=None, L=8.0, W=1.5, sag=0.34, rise=0.0):
    """Rope bridge along X, its middle is the pivot. rise = height gained from end to end."""
    a = Asset('Rope_Bridge', look, 'furniture', seed, pal=pal, wonk=0.4)
    rnd = random.Random(seed + 2)
    n = max(5, int(L / 0.46))
    def deck(t):
        return Vector((lerp(-L / 2, L / 2, t), 0, rise * (t - 0.5) - sag * (1 - (2 * t - 1) ** 2)))
    for i in range(n):
        t = (i + 0.5) / n
        p = deck(t)
        q = (deck(t + 0.02) - deck(t - 0.02)).normalized()
        b = plank(L / n * 0.84, W * rnd.uniform(0.92, 1.06), 0.075, rnd, 0.012, 0.012)
        xf(b, (p.x + rnd.uniform(-0.01, 0.01), rnd.uniform(-0.04, 0.04), p.z), (0, -math.degrees(math.atan2(q.z, q.x)), rnd.uniform(-3, 3)))
        a.add('Bridge', b, 'wood' if i % 3 else 'wood_light', 'wood', grain='Y')
    for s in (-1, 1):
        y = s * (W / 2 + 0.05)
        low = [deck(i / 8) + Vector((0, y, -0.02)) for i in range(9)]
        a.add('Bridge', sweep(low, 0.032, 4), 'wood_pale', 'cloth')
        high = [deck(i / 8) + Vector((0, y, 0.72 + 0.1 * (2 * i / 8 - 1) ** 2)) for i in range(9)]
        a.add('Bridge', sweep(high, 0.04, 4), 'wood_pale', 'cloth')
        for i in range(1, 8):
            a.add('Bridge', sweep([low[i], high[i]], 0.018, 3), 'wood_pale', 'cloth')
        for t in (0.0, 1.0):
            e = deck(t)
            a.add('Bridge', xf(lathe([(0.12, 0), (0.09, 1.0), (0.11, 1.08), (0.0, 1.13)], 6), (e.x, y, e.z - 0.2)), 'wood_dark', 'wood')
    a.notes['collider'] = 'one flat invisible box per deck section'
    return a.finish()

# ------------------------------------------------------------------------------- registry
ASSETS = {
    'sword': sword, 'potion': potion, 'chest': chest, 'barrel': barrel, 'staff': staff, 'gem': gem,
    'statue': statue, 'shield': shield, 'mushroom': mushroom, 'house': house, 'lantern': lantern, 'coin': coin,
    'wizard_hat': wizard_hat, 'skull': skull, 'tree': tree, 'island': island, 'cannon': cannon, 'book': book,
    'crystal_tower': crystal_tower, 'portal': portal,
    'boulder': boulder, 'bush': bush, 'tunnel_gate': tunnel_gate, 'bridge': bridge,
}
SHOWCASE = ['sword', 'potion', 'chest', 'barrel', 'staff', 'gem', 'statue', 'shield', 'mushroom', 'house', 'lantern', 'coin',
            'wizard_hat', 'skull', 'tree', 'island', 'cannon', 'book', 'crystal_tower', 'portal']
