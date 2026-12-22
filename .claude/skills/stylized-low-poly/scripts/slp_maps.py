"""
slp_maps.py - build whole game maps from the stylized low poly assets. Load after slp_core.py and slp_assets.py.

A map is a walkable ground mesh plus instances: each prop is built once and every copy shares its mesh,
the same way Roblox copies share one MeshId. finish() writes a manifest in studs that
studio_place_map.luau reads to place the map in Studio.

    m = village_map(look='facet', seed=2)
    map_view(m, r'C:/.../village.png')
    m.finish(r'C:/.../Village_map.json')

Build your own with GameMap: ground(), then put(), scatter(), line_of(). The two recipes at the bottom
show the pattern. Vault rules built in: a closed map has no view past its edge (cliffs or buildings
all the way round, roads leave through dark tunnels, invisible walls on every edge), and props leave
the walking paths clear.
"""

def ground_mesh(size, cells, height, seed=1, jitter=0.28, skirt=3.0):
    """Low poly ground: a jittered grid, triangles laid alternately so it never looks like graph paper,
    with a skirt and a floor so the mesh is watertight. size may be a number or (sx, sy)."""
    sx, sy = size if hasattr(size, '__len__') else (size, size)
    nx = cells
    ny = max(2, round(cells * sy / sx))
    rnd = random.Random(seed * 31 + 7)
    bm = bmesh.new()
    grid = []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            x = -sx / 2 + sx * i / nx
            y = -sy / 2 + sy * j / ny
            if 0 < i < nx and 0 < j < ny:
                x += rnd.uniform(-jitter, jitter) * sx / nx
                y += rnd.uniform(-jitter, jitter) * sy / ny
            row.append(bm.verts.new((x, y, height(x, y))))
        grid.append(row)
    for j in range(ny):
        for i in range(nx):
            a, b, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            if (i + j) % 2:
                bm.faces.new((a, b, c)); bm.faces.new((a, c, d))
            else:
                bm.faces.new((a, b, d)); bm.faces.new((b, c, d))
    loop = grid[0][:] + [grid[j][nx] for j in range(1, ny + 1)] + grid[ny][nx - 1::-1] + [grid[j][0] for j in range(ny - 1, 0, -1)]
    low = min(v.co.z for v in bm.verts) - skirt
    under = [bm.verts.new((v.co.x, v.co.y, low)) for v in loop]
    n = len(loop)
    for i in range(n):
        k = (i + 1) % n
        bm.faces.new((loop[i], loop[k], under[k], under[i]))
    bm.faces.new(under)
    return fix(bm)

def poly_dist(path):
    """Distance from a point to a 2D polyline, as a closure."""
    P = [Vector((p[0], p[1])) for p in path]
    def d(x, y):
        q = Vector((x, y))
        best = 1e9
        for a, b in zip(P, P[1:]):
            ab = b - a
            t = max(0.0, min(1.0, (q - a).dot(ab) / max(ab.length_squared, 1e-9)))
            best = min(best, (q - (a + ab * t)).length)
        return best
    return d

class GameMap:
    def __init__(self, name, look='painted', seed=1):
        self.name, self.look, self.seed = name, look, seed
        self.rnd = random.Random(seed * 41 + 3)
        self.library = {}      # variant key -> finished Asset, built once
        self.instances = []
        self.taken = []        # (x, y, r): spots already used, so props never stand in each other
        self.ground = None
        self.spawn = (0, 0, 0)
        self.walls = []        # invisible walls: (x, y, half_x, half_y) in Blender units
        self.notes = {}
        self.tree = None
        old = bpy.data.collections.get(name + '_Props')
        if old:
            remove_collection(old)
        self.coll = bpy.data.collections.new(name + '_Props')
        bpy.context.scene.collection.children.link(self.coll)

    # ---- ground
    def set_ground(self, asset):
        self.ground = asset
        dg = bpy.context.evaluated_depsgraph_get()
        dg.update()
        self.tree = BVHTree.FromObject(next(o for o in asset.objects if o.name.endswith('Ground')), dg)
        return asset

    def z(self, x, y):
        hit = self.tree.ray_cast(Vector((x, y, 500)), Vector((0, 0, -1)))
        return hit[0].z if hit[0] else 0.0

    # ---- props
    def prop(self, key, **kw):
        tag = key + ''.join('_%s' % str(v).replace('.', 'p') for v in kw.values())
        if tag not in self.library:
            seed = kw.pop('seed', 1)
            Asset.variant = '_' + self.name + '_' + tag
            a = ASSETS[key](self.look, seed, **kw)
            Asset.variant = ''
            for ob in a.objects:
                ob.hide_viewport = True
                ob.hide_render = True
            self.library[tag] = a
        return tag, self.library[tag]

    def put(self, key, x, y, rz=0.0, s=1.0, z=None, r=None, dz=0.0, **kw):
        """Place one copy. rz in degrees, s = uniform scale, r = keep-out radius for later scatter."""
        tag, a = self.prop(key, **kw)
        zz = self.z(x, y) if z is None else z
        zz += dz
        i = len(self.instances)
        for ob in a.objects:
            o = bpy.data.objects.new('%s_%03d_%s' % (self.name, i, ob.name), ob.data)
            o.location = (x, y, zz)
            o.rotation_euler = (0, 0, math.radians(rz))
            o.scale = (s, s, s)
            self.coll.objects.link(o)
        self.instances.append(dict(asset=a.name, x=x, y=y, z=zz, rz=rz, s=s))
        size = a.size()
        self.taken.append((x, y, r if r is not None else max(size[0], size[1]) * s * 0.5))
        return a

    def face(self, x, y, tx, ty):
        """Rotation that turns a prop's front (-Y) toward a point: houses face the plaza."""
        return math.degrees(math.atan2(tx - x, -(ty - y)))

    def free(self, x, y, r):
        return all(math.hypot(x - tx, y - ty) > r + tr for tx, ty, tr in self.taken)

    def scatter(self, key, n, test, gap=1.2, s=(0.85, 1.25), tries=60, area=None, **kw):
        """Drop up to n copies where test(x, y) is True, never closer than gap to anything else."""
        (x0, x1), (y0, y1) = area or self.area
        placed = 0
        for _ in range(n * tries):
            if placed >= n:
                break
            x, y = self.rnd.uniform(x0, x1), self.rnd.uniform(y0, y1)
            if test(x, y) and self.free(x, y, gap):
                self.put(key, x, y, self.rnd.uniform(0, 360), self.rnd.uniform(*s), r=gap * 0.7, **kw)
                placed += 1
        return placed

    def line_of(self, key, path, every, offset=0.0, s=1.0, both=False, **kw):
        """Copies along a path, for lanterns and fences, standing to the side of it."""
        pts = [Vector((p[0], p[1])) for p in path]
        dist, count = every * 0.5, 0
        for a, b in zip(pts, pts[1:]):
            L = (b - a).length
            d = (b - a).normalized()
            n_ = Vector((-d.y, d.x))
            while dist < L:
                p = a + d * dist
                sides = (-1, 1) if both else (1 if count % 2 else -1,)
                for sd in sides:
                    q = p + n_ * offset * sd
                    if self.free(q.x, q.y, 0.25):
                        self.put(key, q.x, q.y, 0.0, s, r=0.5, **kw)
                count += 1
                dist += every
            dist -= L

    # ---- finish
    def stats(self):
        ground_tris = self.ground.tris() if self.ground else 0
        inst = 0
        per = {}
        for tag, a in self.library.items():
            per[a.name] = a.tris()
        for i in self.instances:
            inst += per[i['asset']]
        return dict(ground_tris=ground_tris, prop_tris=inst, total_tris=ground_tris + inst, copies=len(self.instances), unique_models=len(self.library))

    def finish(self, path=None):
        """Manifest in studs and Roblox axes: x, z, -y. Every copy shares its model."""
        def rb(x, y, z):
            return [round(x * STUDS, 2), round(z * STUDS, 2), round(-y * STUDS, 2)]
        man = dict(
            name=self.name, look=self.look, seed=self.seed, stats=self.stats(),
            spawn=rb(*self.spawn),
            walls=[dict(pos=rb(x, y, 20), size=[round(hx * 2 * STUDS, 2), 120, round(hy * 2 * STUDS, 2)]) for x, y, hx, hy in self.walls],
            models=sorted({a.name for a in self.library.values()}),
            copies=[dict(model=i['asset'], pos=rb(i['x'], i['y'], i['z']), rotY=round(i['rz'], 1), scale=round(i['s'], 3)) for i in self.instances],
        )
        if path:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            json.dump(man, open(path, 'w'), indent=0)
        return man

def export_map(m, folder):
    """Bake every unique model once, export it, then write the placement manifest. Copies share their
    model, so a map of 100 trees is still one tree here. Run it inside later(): a big map takes minutes."""
    os.makedirs(folder, exist_ok=True)
    assets = list(m.library.values()) + ([m.ground] if m.ground else [])
    done = []
    for a in assets:
        # library models are hidden from view and render so they do not show twice: the bake needs both on
        hidden = [(ob.hide_viewport, ob.hide_render) for ob in a.objects]
        for ob in a.objects:
            ob.hide_viewport = False
            ob.hide_render = False
        bpy.context.view_layer.update()
        if LOOKS[a.look]['bake']:
            bake_asset(a)
        export_asset(a, folder)
        for ob, (hv, hr) in zip(a.objects, hidden):
            ob.hide_viewport = hv
            ob.hide_render = hr
        done.append(a.name)
    m.finish(os.path.join(folder, m.name + '_map.json'))
    return done

def map_view(m, path, pitch=38, yaw=28, res=(1800, 1100), samples=48, sky=(0.60, 0.80, 0.95), margin=1.04):
    """A framed picture of the whole map, in the bright sky of a play session."""
    stage(sky, samples, res, floor=False)
    bpy.context.view_layer.update()     # new objects have no world position until this runs
    pts = [o.matrix_world @ Vector(c) for o in m.ground.objects for c in o.bound_box] if m.ground else []
    for o in m.coll.objects:
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    camera_fit(pts, pitch=pitch, yaw=yaw, margin=margin)
    return render(path)

# ------------------------------------------------------------------------------- recipes
def village_map(look='painted', seed=1, size=56.0, cells=64, border='cliffs'):
    """A closed valley: road from a dark tunnel to a plaza, homes round it, a portal at the far end.
    Cliffs run all the way round, so players never see past the edge. border='buildings' adds a
    shoulder-to-shoulder row of houses in front of the cliffs on three sides, fronts facing in."""
    m = GameMap('Village', look, seed)
    S = size / 2
    gate_y = -S * 0.74
    m.area = ((-S * 0.80, S * 0.80), (-S * 0.80, S * 0.80))
    plaza = (0.0, 1.5)
    plaza_r = 7.2
    road = spline([(0.0, gate_y - 1.0), (1.2, gate_y + 6), (-1.6, gate_y + 12), (0.0, plaza[1] - plaza_r + 1)], 3)
    north = spline([(0.0, plaza[1] + plaza_r - 1), (2.5, 14.0), (0.0, 20.0)], 3)
    west = spline([(plaza[0] - plaza_r + 1, plaza[1]), (-13.0, 3.0), (-18.0, 0.0)], 3)
    east = spline([(plaza[0] + plaza_r - 1, plaza[1]), (12.0, -0.5), (17.5, 2.0)], 3)
    d_paths = [poly_dist(p) for p in (road, north, west, east)]
    pond = (15.0, -14.0, 4.6)
    def dpath(x, y):
        return min(d(x, y) for d in d_paths)
    def dplaza(x, y):
        return math.hypot(x - plaza[0], y - plaza[1])
    def dpond(x, y):
        return math.hypot((x - pond[0]) * 0.86, y - pond[1]) - pond[2]
    def rim(x, y):
        return smooth((max(abs(x), abs(y)) - S * 0.72) / (S * 0.26))
    def height(x, y):
        n = noise.noise(Vector((x * 0.09 + seed, y * 0.09, 0.3))) * 2.2 + noise.noise(Vector((x * 0.24, y * 0.24 + seed, 1.1))) * 0.5
        keep = min(smooth((dpath(x, y) - 1.6) / 3.2), smooth((dplaza(x, y) - plaza_r) / 3.0))
        z = n * keep
        z -= 1.3 * (1 - smooth((dpond(x, y) + 1.5) / 3.0))
        r = rim(x, y)
        cliff = 7.0 * r * r + r * (noise.noise(Vector((x * 0.16, y * 0.16, seed))) * 3.0 + 1.6)
        return z + cliff
    a = Asset('Map_Ground' + ('_' + str(seed)), look, 'terrain', seed, wonk=0.0)
    bm = ground_mesh(size, cells, height, seed)
    water_z = -0.55
    def rock(c):
        return c.z > 2.3 and rim(c.x, c.y) > 0.2
    def high_rock(c):
        return c.z > 5.2
    a.add('Ground', bm, 'grass', 'leaf', noedge=True, top='leaf_lime', smooth=False, paint=[
        (lambda c: max(abs(c.x), abs(c.y)) > S - 0.02, 'stone_dark', 'stone'),     # the outer skirt
        (lambda c: dplaza(c.x, c.y) < plaza_r - 0.4, 'stone_warm', 'stone'),
        (lambda c: dpath(c.x, c.y) < 1.5, 'dirt', 'stone'),
        (lambda c: dpond(c.x, c.y) < 0.2, 'sand', 'stone'),
        (high_rock, 'stone_dark', 'stone'),
        (rock, 'stone', 'stone'),
        (lambda c: noise.noise(Vector((c.x * 0.13, c.y * 0.13, 4.0))) > 0.16, 'grass_dark', 'leaf', 'grass'),
    ])
    # the pond's water is its own part, so a game can make it wet
    wr = pond[2] + 1.7
    wb = lathe([(0, water_z - 0.1), (wr / 0.86, water_z - 0.1), (wr / 0.86, water_z), (0, water_z)], 20, sy=0.86)
    a.add('Water', xf(wb, (pond[0], pond[1], 0)), 'water', 'glass', smooth=True, noedge=True, top='#7FD6F5')
    a.touch('Ground', 'Water')
    a.finish(recentre=False)
    m.set_ground(a)

    def clear(x, y):
        return dpath(x, y) > 2.2 and dplaza(x, y) > plaza_r + 0.6 and dpond(x, y) > 1.0

    # the heart of the village
    m.put('statue', plaza[0], plaza[1] + 1.0, 180, 1.0, r=3.4)
    ring = [(150, 1.0, 1), (205, 1.0, 2), (30, 1.0, 3), (-25, 1.0, 4), (95, 0.92, 5)]
    for ang, s_, sd in ring:
        t = math.radians(ang)
        hr = plaza_r + 6.0
        x, y = plaza[0] + hr * math.cos(t), plaza[1] + hr * math.sin(t)
        if dpath(x, y) < 5.0:
            x += 2.0 * math.cos(t) ; y += 2.0 * math.sin(t)
        m.put('house', x, y, m.face(x, y, *plaza), s_, seed=sd, r=5.6)
    # the far end of the road is the reason to walk it
    end = north[-1]
    m.put('portal', end[0], end[1] + 2.5, 180, 1.1, r=5.0)
    tx, ty = west[-1]
    m.put('crystal_tower', tx - 2.5, ty, 90, 1.0, r=6.0)
    # the way in: a road that leaves through a dark tunnel in the cliff
    m.put('tunnel_gate', 0.0, gate_y - 1.2, 180, 1.0, r=4.0)   # its front (-Y) turned to face into the map
    m.spawn = (0.0, gate_y + 2.0, m.z(0.0, gate_y + 2.0) + 0.2)

    if border == 'buildings':
        n = int((S * 1.2) // 7.0)
        for i in range(n):
            f = -S * 0.62 + i * 7.0
            for x, y, in ((-S * 0.74, f), (S * 0.74, f), (f, S * 0.74)):
                m.put('house', x, y, m.face(x, y, 0, 0), 0.95, seed=i % 3 + 1, r=3.2)

    # streets get lanterns, doors get barrels and chests
    for p in (road, north):
        m.line_of('lantern', p, 5.2, 2.3, 1.2)
    m.scatter('chest', 3, lambda x, y: clear(x, y) and rim(x, y) < 0.05 and dplaza(x, y) < plaza_r + 8, gap=1.6)
    m.scatter('barrel', 8, lambda x, y: clear(x, y) and rim(x, y) < 0.05 and dplaza(x, y) < plaza_r + 10, gap=1.0)

    # nature last, it fills what is left, and it packs the foot of the cliffs
    m.scatter('tree', 42, lambda x, y: clear(x, y) and 0.0 < rim(x, y) < 0.45, gap=2.2, s=(1.3, 2.1), kind='pine', seed=2, H=3.0)
    m.scatter('tree', 16, lambda x, y: clear(x, y) and rim(x, y) < 0.1, gap=3.0, s=(1.1, 1.7), seed=3)
    m.scatter('tree', 12, lambda x, y: clear(x, y) and rim(x, y) < 0.1, gap=3.0, s=(1.1, 1.7), seed=4)
    m.scatter('boulder', 22, lambda x, y: clear(x, y) and rim(x, y) < 0.6, gap=1.6, s=(0.7, 2.0), seed=1)
    m.scatter('mushroom', 18, lambda x, y: clear(x, y) and rim(x, y) < 0.3, gap=1.1, s=(0.4, 0.8))
    m.scatter('bush', 34, lambda x, y: clear(x, y) and rim(x, y) < 0.4, gap=1.1, s=(0.7, 1.3), seed=1)
    # invisible walls on every edge
    e = S * 0.86
    m.walls = [(0, -e, e, 0.5), (0, e, e, 0.5), (-e, 0, 0.5, e), (e, 0, 0.5, e)]
    return m

def sky_islands_map(look='painted', seed=1):
    """Open sky: islands joined by rope bridges, loot on the way and a portal on the last island.
    The edge is the drop, so the game needs a fall respawn instead of walls."""
    m = GameMap('SkyIslands', look, seed)
    spots = [(0.0, 0.0, 0.0, 6.0), (19.0, 5.0, 2.4, 4.6), (33.0, -7.0, 4.8, 4.0), (20.0, -20.0, 6.2, 4.6), (1.0, -23.0, 8.4, 5.6)]
    isles = []
    for i, (x, y, z, R) in enumerate(spots):
        a = m.put('island', x, y, 0, 1.0, z=z, r=0, seed=i + 2, R=R)
        top = z + a.attachments['Top'][2]
        cx, cy = x + a.attachments['Top'][0], y + a.attachments['Top'][1]   # the island's true centre
        isles.append((cx, cy, top, a))
    def rim_point(i, j):
        cx, cy, top, a = isles[i]
        th = math.atan2(isles[j][1] - cy, isles[j][0] - cx)
        r = a.outline(th) * 0.92
        return Vector((cx + r * math.cos(th), cy + r * math.sin(th), top))
    for i in range(len(isles) - 1):
        p, q = rim_point(i, i + 1), rim_point(i + 1, i)
        span = (Vector((q.x, q.y)) - Vector((p.x, p.y))).length
        rz = math.degrees(math.atan2(q.y - p.y, q.x - p.x))
        mid = (p + q) / 2
        kw = dict(L=round(span, 1), rise=round(q.z - p.z, 1))
        # an asset stands on z = 0, but a sagging bridge must hang from its ends: shift[2] is how far it was lifted
        _, b = m.prop('bridge', **kw)
        m.put('bridge', mid.x, mid.y, rz, 1.0, z=mid.z + b.shift[2] - 0.04, r=0, **kw)
    # things to reach: spawn, loot, a guardian, a home, and the way out
    c = isles[0]
    m.spawn = (c[0] - 1.5, c[1] - 1.5, c[2] + 0.2)
    m.put('lantern', c[0] - 3.0, c[1] - 2.0, z=c[2], s=1.3, r=0.6)
    m.put('barrel', c[0] - 0.6, c[1] - 3.2, 20, 1.0, z=c[2], r=0.8)
    c = isles[1]
    m.put('chest', c[0] - 0.6, c[1] - 1.4, 200, 1.1, z=c[2], r=1.2)
    m.put('mushroom', c[0] + 1.8, c[1] - 1.7, z=c[2], s=0.8, r=0.8)
    c = isles[2]
    m.put('statue', c[0] + 0.3, c[1] - 0.2, 150, 0.75, z=c[2], r=2.0)
    c = isles[3]
    m.put('house', c[0] + 0.2, c[1] + 0.6, 25, 0.62, z=c[2] - 0.02, r=3.0)
    c = isles[4]
    m.put('portal', c[0] - 1.6, c[1] - 1.4, 12, 0.85, z=c[2], r=3.0)
    m.put('crystal_tower', c[0] + 2.6, c[1] + 1.6, 200, 0.42, z=c[2], r=2.0)
    return m
