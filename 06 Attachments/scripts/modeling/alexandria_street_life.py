"""Alexandria street life props (2026-11-14): things that make a pavement look lived in. Same style as the vehicles:
chunky shapes, small round bevels on hard corners, smooth shading with hardened normals, few triangles (many copies).
Run headless: blender -b --factory-startup --python alexandria_street_life.py   (writes street_life_v1.* next to the kit)
Units: metres, +z up, front faces -y, origin = middle of the footprint at pavement level. Parts <ID>_<Part>__<look>.
  P01 Kiosk     1.8 x 1.4 m snack and newspaper kiosk: painted box, a serving window with a counter, an awning,
                a roof slab with a blank sign board, a fridge of drinks at the side.
  P02 CafeSet   a round metal table and two plastic chairs, 1.8 x 0.9 m.
  P03 Crates    three fruit crates (two side by side, one on top), oranges and green melons showing.
"""
import bpy, bmesh, math
KIT = "<vault>/06 Attachments/scripts/modeling/alexandria_city_kit.py"
_g = {'__name__': 'city_kit_as_library'}
exec(open(KIT, encoding='utf-8').read(), _g)
box, lathe_z, bar, Kit, KITS, COL, mat, clear = _g['box'], _g['lathe_z'], _g['bar'], _g['Kit'], _g['KITS'], _g['COL'], _g['mat'], _g['clear']
OUT = _g['OUT']
COL.update({
    'kioskgreen': ((0.10, 0.28, 0.20), 0.0, 0.6), 'kioskcream': ((0.80, 0.70, 0.50), 0.0, 0.6),
    'chairwhite': ((0.85, 0.85, 0.82), 0.0, 0.5), 'chairred': ((0.55, 0.08, 0.06), 0.0, 0.5),
    'cratewood': ((0.55, 0.38, 0.20), 0.0, 0.8), 'orange_fruit': ((0.95, 0.40, 0.05), 0.0, 0.6),
    'melon': ((0.20, 0.42, 0.12), 0.0, 0.6), 'drinks': ((0.12, 0.45, 0.62), 0.0, 0.3),
})
for k, v in {'awnA': ((0.72, 0.07, 0.05), 0.0, 0.6), 'awnwhite': ((0.92, 0.90, 0.85), 0.0, 0.6), 'archdark': ((0.025, 0.022, 0.02), 0.0, 0.8),
             'trim': ((0.92, 0.90, 0.85), 0.0, 0.5), 'iron': ((0.035, 0.04, 0.045), 0.0, 0.45)}.items(): COL.setdefault(k, v)

def kiosk():
    K = Kit('P01', 'Kiosk')
    box(K('Body', 'kioskgreen'), -.9, .9, -.7, .7, 0, 2.2, .03)
    box(K('Window', 'archdark'), -.6, .6, -.72, -.70, .95, 1.85)                       # serving window
    box(K('Counter', 'kioskcream'), -.7, .7, -.95, -.68, .92, 1.0, .02)
    box(K('Roof', 'kioskcream'), -1.05, 1.05, -.85, .85, 2.2, 2.32, .03)
    box(K('Sign', 'kioskcream'), -.85, .85, -.80, -.74, 2.32, 2.72, .02)                # blank board for a name
    aw = K('Awning', 'awnA')
    for i in range(5):                                                                 # striped, sloping
        x0 = -1.0 + i*.4
        bm = aw if i % 2 == 0 else K('AwningStripe', 'awnwhite')
        v = [bm.verts.new(p) for p in ((x0, -.72, 2.05), (x0+.4, -.72, 2.05), (x0+.4, -1.25, 1.75), (x0, -1.25, 1.75))]
        bm.faces.new(v)
    box(K('Fridge', 'trim'), .92, 1.42, -.45, .25, 0, 1.6, .03)                         # drinks fridge at the side
    box(K('FridgeGlass', 'drinks'), 1.0, 1.34, -.47, -.45, .15, 1.45)
    for z in (.5, .9, 1.3): box(K('Shelf', 'iron'), 1.0, 1.34, -.47, -.43, z, z+.03)
    return K.flush()

def cafe():
    K = Kit('P02', 'CafeSet')
    lathe_z(K('Table', 'iron'), [(.30, .0), (.30, .03), (.05, .06), (.04, .70)], 0, 0, 12)
    lathe_z(K('TableTop', 'trim'), [(.0, .70), (.40, .70), (.40, .74), (.0, .74)], 0, 0, 16)
    for sx in (-1, 1):
        x = sx * .62; c = K('Chair', 'chairwhite' if sx < 0 else 'chairred')
        box(c, x-.21, x+.21, -.20, .20, .42, .46, .02)                                    # seat
        bx0, bx1 = x + sx*.19, x + sx*.23
        box(c, min(bx0, bx1), max(bx0, bx1), -.20, .20, .46, .86, .02)                    # back, away from the table
        for dx in (-.17, .17):
            for dy in (-.16, .16): bar(c, (x+dx, dy, 0), (x+dx*.9, dy*.9, .42), .018, 6)
    return K.flush()

def crates():
    K = Kit('P03', 'Crates')
    def crate(x0, y0, z0, fruit):
        w = K('Crate', 'cratewood')
        box(w, x0, x0+.6, y0, y0+.4, z0, z0+.04)                                          # bottom
        for (a, b, c, d) in ((x0, x0+.6, y0, y0+.03), (x0, x0+.6, y0+.37, y0+.4), (x0, x0+.03, y0, y0+.4), (x0+.57, x0+.6, y0, y0+.4)):
            box(w, a, b, c, d, z0+.04, z0+.30, .005)                                      # four sides
        f = K('Fruit', fruit)
        for i in range(3):
            for j in range(2):
                cx, cy = x0+.12+i*.18, y0+.11+j*.18
                lathe_z(f, [(.0, z0+.20), (.07, z0+.24), (.08, z0+.29), (.06, z0+.33), (.0, z0+.35)], cx, cy, 8)
    crate(-.62, -.2, 0, 'orange_fruit'); crate(.02, -.2, 0, 'melon'); crate(-.30, -.2, .30, 'orange_fruit')
    return K.flush()

def polish(objs):
    for o in objs:
        for pl in o.data.polygons: pl.use_smooth = True
        bv = o.modifiers.new('Bevel', 'BEVEL'); bv.width = .012; bv.segments = 1; bv.limit_method = 'ANGLE'
        bv.angle_limit = math.radians(55); bv.harden_normals = True; bv.use_clamp_overlap = True
        wn = o.modifiers.new('WNormals', 'WEIGHTED_NORMAL'); wn.keep_sharp = True

if __name__ == '__main__':
    clear()
    allobjs = []
    for i, fn in enumerate((kiosk, cafe, crates)):
        objs = fn(); polish(objs)
        for o in objs: o.location.x += i * 3.5
        allobjs += objs
    dg = bpy.context.evaluated_depsgraph_get(); tri = {}
    for o in allobjs:
        me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); tri[o.name[:3]] = tri.get(o.name[:3], 0) + len(me.loop_triangles); o.evaluated_get(dg).to_mesh_clear()
    print('TRIS', tri)
