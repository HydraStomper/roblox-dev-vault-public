"""Alexandria building kit, batches 1 and 2, in the approved car look (same helpers, colours and QA as alexandria_city_kit.py).
Run headless:  blender -b --factory-startup --python alexandria_buildings.py -- batch1 build export render
               (batch2 instead of batch1 builds B04-B07 and writes buildings_v2.*; no batch word means batch 1)
Units: metres, +z up, export 4.0 studs per metre. Same naming as the kit: <ID>_<Part>__<look>, one shared origin per piece,
plus a marker cube <ID>_Origin__ref at the origin.
ORIGIN of every building: the middle of the front (street) face at pavement level. The front faces -y, the body runs
from y = 0 back to y = depth, x is centred. Nothing sticks out past the side walls (x = +-width/2), so buildings stand
shoulder to shoulder; balconies, awnings and the tower's canopy stick out over the pavement (-y) only.
The walls go 0.2 m below z = 0 (a hidden footing), nothing else does.
Each type is built at three heights (a short, b mid, c tall) by a floor loop:
  B01a/b/c OldFlats       12 x 12 m, shop + 3 / 5 / 6 flats floors (4 / 6 / 7 floors), Italianate block
  B02a/b/c NarrowShopRow   8 x 10 m, shop + 1 / 2 / 3 floors (2 / 3 / 4 floors)
  B03a/b/c ModernTower    14 x 14 m, lobby + 7 / 11 / 15 office floors (8 / 12 / 16 floors)
Paint: walls are built once (look wallA for B01/B02, wallB for B03); Studio recolours per copy from PAINTS.
Sign text is not modelled: the part <ID>_Sign__signA is a blank board with a flat front (-y) for a SurfaceGui; names in SIGNS.
Optional parts (hide per copy for variety): see OPTIONAL.
"""
import bpy, bmesh, math, sys
from mathutils import Vector

KIT = "C:<vault>/06 Attachments/scripts/modeling/alexandria_city_kit.py"
exec(open(KIT).read(), globals())  # box, obox, xprism, zprism, lathe_z, sweep, bar, Kit, qa, dummy, taxi, shot, ...

COL.update({
    # default looks of the recolourable parts (what the fbx carries)
    'wallA': ((0.93, 0.84, 0.64), 0.0, 0.7), 'wallB': ((0.62, 0.63, 0.64), 0.0, 0.7),
    'shutterA': ((0.0, 0.42, 0.40), 0.0, 0.45), 'awnA': ((0.72, 0.07, 0.05), 0.0, 0.5),
    'signA': ((0.03, 0.06, 0.18), 0.0, 0.4), 'shopA': ((0.72, 0.07, 0.05), 0.0, 0.45),
    # wall paints, B01 / B02
    'paintcream': ((0.93, 0.84, 0.64), 0.0, 0.7), 'paintochre': ((0.86, 0.58, 0.16), 0.0, 0.7),
    'paintsalmon': ((0.88, 0.50, 0.40), 0.0, 0.7), 'paintblue': ((0.50, 0.70, 0.84), 0.0, 0.7),
    'paintsand': ((0.74, 0.60, 0.40), 0.0, 0.7), 'paintmint': ((0.52, 0.80, 0.64), 0.0, 0.7),
    'paintwhite': ((0.90, 0.88, 0.82), 0.0, 0.7), 'paintterracotta': ((0.72, 0.34, 0.20), 0.0, 0.7),
    # wall paints, B03
    'paintconcrete': ((0.62, 0.63, 0.64), 0.0, 0.7), 'paintbeige': ((0.78, 0.66, 0.50), 0.0, 0.7),
    'paintpearl': ((0.88, 0.88, 0.86), 0.0, 0.6),
    # shutter, awning, sign and shopfront options
    'shutterteal': ((0.0, 0.42, 0.40), 0.0, 0.45), 'shuttergreen': ((0.07, 0.30, 0.10), 0.0, 0.45),
    'shutterbrown': ((0.34, 0.18, 0.08), 0.0, 0.5), 'shutterblue': ((0.08, 0.24, 0.50), 0.0, 0.45),
    'shuttergrey': ((0.55, 0.57, 0.56), 0.0, 0.5),
    'awnred': ((0.72, 0.07, 0.05), 0.0, 0.5), 'awngreen': ((0.05, 0.42, 0.16), 0.0, 0.5),
    'awnblue': ((0.05, 0.25, 0.70), 0.0, 0.5), 'awnorange': ((0.95, 0.38, 0.03), 0.0, 0.5),
    'signnavy2': ((0.03, 0.06, 0.18), 0.0, 0.4), 'signred': ((0.62, 0.05, 0.04), 0.0, 0.4),
    'signgreen': ((0.03, 0.30, 0.12), 0.0, 0.4), 'signteal': ((0.0, 0.34, 0.38), 0.0, 0.4),
    'signblack': ((0.04, 0.04, 0.045), 0.0, 0.4),
    # fixed looks
    'towerglass': ((0.05, 0.34, 0.42), 0.0, 0.3), 'concrete': ((0.50, 0.50, 0.48), 0.0, 0.8),
    'tank': ((0.20, 0.38, 0.66), 0.0, 0.5), 'shedroof': ((0.50, 0.20, 0.10), 0.0, 0.6),
    'washred': ((0.80, 0.10, 0.08), 0.0, 0.7), 'washblue': ((0.10, 0.32, 0.80), 0.0, 0.7),
    'beacon': ((0.85, 0.06, 0.04), 0.0, 0.3),
    # batch 2
    'domeA': ((0.08, 0.40, 0.28), 0.0, 0.35), 'domegreen': ((0.08, 0.40, 0.28), 0.0, 0.35),
    'domecopper': ((0.58, 0.28, 0.10), 0.0, 0.35), 'domeverdigris': ((0.22, 0.58, 0.50), 0.0, 0.35),
    'domelead': ((0.42, 0.45, 0.50), 0.0, 0.35), 'domegold': ((0.85, 0.60, 0.10), 0.0, 0.3),
    'brass': ((0.80, 0.56, 0.10), 0.0, 0.3), 'rooftile': ((0.60, 0.22, 0.12), 0.0, 0.6),
    'roseglass': ((0.16, 0.14, 0.60), 0.0, 0.15), 'archdark': ((0.025, 0.022, 0.02), 0.0, 0.9),
    # look pass 2 (photo-matched, 2026-11-14): dark window panes, a damp street-level band, black roof tanks
    'glass': ((0.07, 0.09, 0.11), 0.0, 0.10), 'towerglass': ((0.09, 0.15, 0.18), 0.0, 0.2),
    'plinth': ((0.22, 0.20, 0.17), 0.0, 0.85), 'tank': ((0.06, 0.06, 0.065), 0.0, 0.6),
})
import random, zlib
def rng(kid): return random.Random(zlib.crc32(kid.encode()))   # same choices every run, different per building

# Studio colours. c is the Blender colour (linear, like the kit's COL); ImportCityKit shows a look as c^(1/1.6).
PAINTS = {
    'wallA': ['paintcream', 'paintochre', 'paintsalmon', 'paintblue', 'paintsand', 'paintmint', 'paintwhite', 'paintterracotta'],
    'wallB': ['paintconcrete', 'paintbeige', 'paintpearl'],
    'shutterA': ['shutterteal', 'shuttergreen', 'shutterbrown', 'shutterblue', 'shuttergrey'],
    'awnA': ['awnred', 'awngreen', 'awnblue', 'awnorange', 'awnyellow'],
    'signA': ['signnavy2', 'signred', 'signgreen', 'signteal', 'signblack'],
    'shopA': ['awnred', 'awngreen', 'awnblue', 'awnorange', 'signteal', 'awnyellow'],
    'domeA': ['domegreen', 'domecopper', 'domeverdigris', 'domelead', 'domegold'],
}
SIGNS = ['SEA BREEZE JUICE', 'KOSHERI CORNER', 'LUCKY PHONE SHOP', 'UNCLE SAMI SWEETS', 'CORNICHE BAKERY', 'PHARAOH TOYS',
         'BLUE WAVE FISH', 'SUNNY MANGO', 'TRAM STOP SNACKS', 'LIGHTHOUSE BOOKS', 'GOLDEN FALAFEL', 'HAPPY KITE SHOP',
         'NILE ICE CREAM', 'TAXI TEA HOUSE', 'PEARL BARBER', 'STAR SPICE MARKET']
TOWER_SIGNS = ['SEA VIEW TOWER', 'BLUE BAY OFFICES', 'CORNICHE HOTEL', 'PEARL TOWER',
               'SEASIDE PALACE HOTEL', 'GRAND LIGHTHOUSE HOTEL', 'PEARL OF THE SEA HOTEL']   # the last three are for B04
OPTIONAL = {
    'B01': ['Balcony', 'BalconyRail', 'WashLine', 'Wash', 'AC', 'Dish', 'Tank', 'TankStand'],
    'B02': ['Balcony', 'BalconyRail', 'Awning', 'AC', 'Dish', 'Shed', 'ShedRoof', 'ShedDoor'],
    'B03': ['Shades', 'Canopy', 'CanopyEdge', 'CanopyPosts', 'AC', 'Dish', 'Antenna', 'Beacon'],
    'B04': ['Balcony', 'BalconyRail', 'Awning', 'AwningPosts', 'Canopy', 'Flags', 'FlagPoles', 'AC'],
    'B05': ['Balcony', 'BalconyRail', 'AC'],
    'B06': ['Crenels', 'CourtWall', 'CourtCap'],
    'B07': [],
}
HEIGHTS = {'B01': (4, 6, 7), 'B02': (2, 3, 4), 'B03': (8, 12, 16)}
WIDTH = {'B01': 12.0, 'B02': 8.0, 'B03': 14.0, 'K03': 16.0, 'B04': 24.0, 'B05': 14.0, 'B06': 18.0, 'B07': 16.0}
DEPTH = {'B01': 12.0, 'B02': 10.0, 'B03': 14.0}
SIGN_SIZE = {}  # filled while building: id (or id/Sign2) -> (width, height) in metres

# ---------------- extra helpers ----------------
def arch(x0, x1, z0, zs, n=6):
    r = (x1 - x0) / 2; cx = (x0 + x1) / 2
    pts = [(x0, z0), (x1, z0), (x1, zs)]
    for i in range(1, n):
        a = math.pi * i / n
        pts.append((cx + r*math.cos(a), zs + r*math.sin(a)))
    pts.append((x0, zs))
    return pts

def face_prism(bm, origin, right, normal, outline, d0, d1, back=True):
    o, r, n, up = Vector(origin), Vector(right), Vector(normal), Vector((0, 0, 1))
    a = [bm.verts.new(o + r*u + up*v + n*d0) for u, v in outline]
    b = [bm.verts.new(o + r*u + up*v + n*d1) for u, v in outline]
    k = len(outline)
    for i in range(k):
        j = (i+1) % k; bm.faces.new((a[i], a[j], b[j], b[i]))
    if back: bm.faces.new(a)   # back=False: the d0 cap sits flat on a wall and is never seen
    bm.faces.new(b)

def _ring(bm, a0, a1, b0, b1, c0, c1, t, f):
    """A rectangular frame (bar thickness t) between c0 and c1; f maps (a, b, c) to a point. Closed, 32 triangles."""
    o = [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]; i = [(a0+t, b0+t), (a1-t, b0+t), (a1-t, b1-t), (a0+t, b1-t)]
    O0 = [bm.verts.new(f(a, b, c0)) for a, b in o]; O1 = [bm.verts.new(f(a, b, c1)) for a, b in o]
    I0 = [bm.verts.new(f(a, b, c0)) for a, b in i]; I1 = [bm.verts.new(f(a, b, c1)) for a, b in i]
    for k in range(4):
        j = (k+1) % 4
        bm.faces.new((O0[k], O0[j], I0[j], I0[k])); bm.faces.new((O1[k], O1[j], I1[j], I1[k]))
        bm.faces.new((O0[k], O0[j], O1[j], O1[k])); bm.faces.new((I0[k], I0[j], I1[j], I1[k]))

def vring(bm, x0, x1, z0, z1, y0, y1, t):
    """Frame standing on a wall face: outer x0..x1, z0..z1, from y0 (front) to y1 (the wall)."""
    _ring(bm, x0, x1, z0, z1, y0, y1, t, lambda a, b, c: Vector((a, c, b)))

def hring(bm, x0, x1, y0, y1, z0, z1, t):
    """Band lying flat round a block: outer x0..x1, y0..y1, between z0 and z1."""
    _ring(bm, x0, x1, y0, y1, z0, z1, t, lambda a, b, c: Vector((a, b, c)))

def shell(bm, x0, x1, y0, y1, z0, zr, zt, t):
    """Wall block with the roof well in it: outer faces up to the parapet top zt, well floor at zr. Closed, 28 triangles."""
    def r4(a0, a1, b0, b1, z): return [bm.verts.new(p) for p in ((a0, b0, z), (a1, b0, z), (a1, b1, z), (a0, b1, z))]
    B = r4(x0, x1, y0, y1, z0); T = r4(x0, x1, y0, y1, zt); I = r4(x0+t, x1-t, y0+t, y1-t, zt); Fl = r4(x0+t, x1-t, y0+t, y1-t, zr)
    bm.faces.new(B); bm.faces.new(Fl)
    for k in range(4):
        j = (k+1) % 4
        bm.faces.new((B[k], B[j], T[j], T[k])); bm.faces.new((T[k], T[j], I[j], I[k])); bm.faces.new((I[k], I[j], Fl[j], Fl[k]))

def quad(bm, x0, x1, z0, z1, y):
    """One flat pane facing -y (window glass inside a frame: only its front can ever be seen)."""
    bm.faces.new([bm.verts.new(p) for p in ((x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0))])

def sqbar(bm, x, y, z0, z1, h):
    """Square upright bar without end caps (its ends sit on the slab and under the rail, so the caps would be hidden)."""
    a = [bm.verts.new((x+sx*h, y+sy*h, z0)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    b = [bm.verts.new((x+sx*h, y+sy*h, z1)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for k in range(4):
        j = (k+1) % 4; bm.faces.new((a[k], a[j], b[j], b[k]))

def box5(bm, x0, x1, y0, y1, z0, z1, skip='y1'):
    """box() without the one face that can never be seen: 'y1' = its back against a -y wall (default), 'z0' = its
    floor on a roof. 10 triangles instead of 12; the saving pays for the extra detail (hundreds of copies on phones)."""
    v = [bm.verts.new((x, y, z)) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    F = {'z0': (0, 2, 3, 1), 'z1': (4, 5, 7, 6), 'y0': (0, 1, 5, 4), 'y1': (2, 6, 7, 3), 'x0': (0, 4, 6, 2), 'x1': (1, 3, 7, 5)}
    for k, f in F.items():
        if k != skip: bm.faces.new([v[i] for i in f])

def tbar(bm, x, y, z0, z1, h):
    """Upright iron bar with a three-sided section and no end caps (they sit in the slab and the rail): 6 triangles."""
    a = [bm.verts.new((x + h*math.cos(math.radians(90 + 120*k)), y + h*math.sin(math.radians(90 + 120*k)), z)) for z in (z0, z1) for k in range(3)]
    for k in range(3):
        j = (k+1) % 3; bm.faces.new((a[k], a[j], a[3+j], a[3+k]))

def lathe_ax(bm, prof, o, ax, n=8):
    """lathe_z about any axis: prof is (radius, distance along the axis)."""
    o = Vector(o); ax = Vector(ax).normalized(); u = ax.orthogonal().normalized(); v = ax.cross(u)
    rings = [[bm.verts.new(o + ax*h + (u*math.cos(2*math.pi*k/n) + v*math.sin(2*math.pi*k/n))*r) for k in range(n)] for r, h in prof]
    for a, b in zip(rings, rings[1:]):
        for k in range(n):
            j = (k+1) % n; bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])

def face_front(ob):
    """Flat panes have no inside to tell the normals by: make every face look toward -y."""
    if not ob: return
    bm = bmesh.new(); bm.from_mesh(ob.data)
    for f in bm.faces:
        f.normal_update()
        if f.normal.y > 0: f.normal_flip()
    bm.to_mesh(ob.data); bm.free()

def marker(kid):
    bm = bmesh.new(); box(bm, -.05, .05, -.05, .05, 0, .1)
    nm = kid + '_Origin__ref'
    me = bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(nm, me); coll(kid + '_marker').objects.link(ob); me.materials.append(mat('ref'))
    return ob

# ---------------- shared building parts ----------------
def shutter2(K, x0, x1, z0, z1, y, slats=0):
    """Louvred shutter leaf (the Alexandria kind): a painted slab with thin dark gaps between the louvres. The gaps are
    front-only panes in ShutterBack (only panes live there, so face_front / face_out can turn them all outward)."""
    box5(K('Shutters', 'shutterA'), x0, x1, y-.06, y, z0, z1)
    m = .08; ns = (slats or 3) + 2
    h = (z1 - z0 - 2*m) / ns
    for i in range(1, ns):
        za = z0 + m + h*i; quad(K('ShutterBack', 'iron'), x0+m, x1-m, za-.025, za+.025, y-.062)

def window(K, cx, w, z0, z1, y=0.0, shut=.5, sill=True, hood=False, mull=False, slats=0, floor=False, closed=0):
    """Window or (floor=True) balcony door: a deep frame round a dark pane, louvred shutters each side.
    closed: 0 both leaves open against the wall, 1 one leaf shut over the pane, 2 both shut (most Alexandria windows)."""
    x0, x1 = cx - w/2, cx + w/2; t = .1; tr = K('Trim', 'trim')
    zb = z0 if floor else z0 - t
    vring(K('Frames', 'trim'), x0-t, x1+t, zb, z1+t, y-.24, y, t)     # 0.24 m deep: the sun throws a real shadow in it
    gz = z0 + t if floor else z0
    quad(K('Glass', 'glass'), x0, x1, gz, z1, y-.04)
    if mull and closed < 2: box5(K('Frames', 'trim'), cx-.035, cx+.035, y-.08, y-.04, gz, z1)
    if shut:
        ys = y - .045   # a shut leaf stands just in front of the pane, inside the frame
        L = (x0, cx, gz, z1, ys) if closed else (x0-t-.03-shut, x0-t-.03, zb, z1+t, y)
        R = (cx, x1, gz, z1, ys) if closed == 2 else (x1+t+.03, x1+t+.03+shut, zb, z1+t, y)
        shutter2(K, *L, slats); shutter2(K, *R, slats)
    if sill: box5(tr, x0-t-.08, x1+t+.08, y-.3, y, zb-.12, zb)
    if hood: box5(tr, x0-t-.08, x1+t+.08, y-.3, y, z1+t, z1+t+.12)

def balcony(K, cx, w, zf, depth=1.0, nb=7, ns=1, y=0.0, slab=True):
    """Slab with an iron railing: a U-shaped top rail, corner posts, upright bars. Returns the rail's outer corners."""
    xa, xb, yo = cx - w/2, cx + w/2, y - depth
    if slab:   # a thick slab with a moulded edge under it and two stone consoles, as on the old Alexandria blocks
        b = K('Balcony', 'trim')
        box5(b, xa, xb, yo, y, zf-.2, zf)
        box5(b, xa+.08, xb-.08, yo+.08, y, zf-.32, zf-.2)
        for x in (xa + .35, xb - .35):
            xprism(b, x-.11, x+.11, [(y, zf-.32), (y, zf-.55), (y-.18, zf-.55), (yo+.2, zf-.32)])
    r = K('BalconyRail', 'iron'); rw = .06; xa += .05; xb -= .05; yo += .05; zt = zf + 1.0
    zprism(r, [(xa, yo), (xb, yo), (xb, y), (xb-rw, y), (xb-rw, yo+rw), (xa+rw, yo+rw), (xa+rw, y), (xa, y)], zt-.06, zt)
    for i in range(nb + 2):
        x = xa + rw/2 + (xb - xa - rw)*i/(nb + 1)
        tbar(r, x, yo + rw/2, zf, zt-.06, .04 if i in (0, nb+1) else .028)
    for x in (xa + rw/2, xb - rw/2):
        for j in range(1, ns + 1):
            tbar(r, x, yo + rw/2 + (y - yo - rw/2)*j/(ns + 1), zf, zt-.06, .028)
    return xa, xb, yo, zt

def ac_unit(K, x0, x1, y0, y1, z0, z1, front=-1):
    """Air-con box with a dark fan grille on its front (front = -1 faces -y)."""
    box5(K('AC', 'trim'), x0, x1, y0, y1, z0, z1, 'y1' if y0 < 0 else 'z0')   # on a wall: no back; on a roof: no floor
    cx, cz, h = (x0 + x1)/2 - (x1 - x0)*.12, (z0 + z1)/2, min(x1 - x0, z1 - z0)*.36
    yg = y0 if front < 0 else y1
    quad(K('AC', 'iron'), cx-h, cx+h, cz-h, cz+h, yg + front*.012)   # the fan grille (a pane: AC__iron holds only panes)

def dish(K, base, h=1.2, r=.55, ax=(.25, -.6, .7)):
    """Satellite dish on a pole (pole and bowl are one part, so the joint is hidden inside it). Shallow 8-sided bowl."""
    d = K('Dish', 'trim', 40); b = Vector(base)
    tbar(d, b.x, b.y, b.z, b.z + h, .045)
    lathe_ax(d, [(.07, 0), (r, r*.34)], b + Vector((0, 0, h - .03)), ax, 8)

PANES = ('Glass__glass', 'ShopGlass__glass', 'ShutterBack__iron', 'AC__iron')
def turn_panes(K, cx=None, cy=None):
    """Front-only panes (glass, louvre gaps, fan grilles) have no inside to tell their normals by: turn them toward -y
    (one street front) or away from (cx, cy) (fronts on several sides)."""
    for o in K.objs:
        if any(o.name.startswith('%s_%s' % (K.id, p)) for p in PANES):
            face_front(o) if cx is None else face_out(o, cx, cy)

def damp_band(K, x0, x1, y, rnd, h=1.1):
    """The dark band of street grime and rising damp along the foot of a wall, in short runs of uneven height
    (a ruler-straight band is what makes it look generated). Uses the Plinth part, look plinth."""
    pl = K('Plinth', 'plinth'); x = x0
    while x < x1 - .01:
        xe = min(x1, x + rnd.uniform(1.6, 3.2))
        if x1 - xe < 1.0: xe = x1
        box5(pl, x, xe, y-.03, y, -.2, h + rnd.uniform(-.35, .3)); x = xe

def roof_clutter(K, x0, x1, y0, y1, z0, rnd, stubs=3, mast=True):
    """What a real Alexandria roof carries: concrete column stubs with rebar left for the next floor, and a TV mast.
    RoofJunk (concrete) and RoofRail (iron); both stand on the deck, so they have no floors."""
    j, r = K('RoofJunk', 'concrete'), K('RoofRail', 'iron')
    for i in range(stubs):
        x = x0 + (x1 - x0)*(i + .5)/stubs + rnd.uniform(-.4, .4); y = rnd.uniform(y0, y1)
        hz = rnd.uniform(.5, 1.1)
        box5(j, x-.2, x+.2, y-.2, y+.2, z0, z0+hz, 'z0')
        for dx, dy in ((-.1, -.1), (.1, .1)): tbar(r, x+dx, y+dy, z0+hz, z0+hz+rnd.uniform(.4, .8), .02)
    if mast:
        x, y = x0 + .3, y1 - .3
        tbar(r, x, y, z0, z0+3.2, .035)
        for zz, w in ((2.4, .7), (2.9, .5)): box5(r, x-w, x+w, y-.02, y+.02, z0+zz, z0+zz+.04, 'z0')

def sign_board(K, x0, x1, z0, z1, y, d=.08, part='Sign'):
    box(K(part, 'signA'), x0, x1, y-d, y, z0, z1)
    vring(K('SignBorder' if part == 'Sign' else part + 'Border', 'kerbyellow'), x0-.06, x1+.06, z0-.06, z1+.06, y-d-.03, y, .06)
    SIGN_SIZE[K.id if part == 'Sign' else K.id + '/' + part] = (round(x1 - x0, 2), round(z1 - z0, 2))

# ---------------- B01 OldFlats ----------------
def build_oldflats(kid, floors):
    K = Kit(kid, 'OldFlats'); U = floors - 1
    HW, D, G, F = 6.0, 12.0, 4.2, 3.4
    ROOF = G + F*U; ZT = ROOF + 1.0
    shell(K('Walls', 'wallA'), -HW, HW, 0, D, -.2, ROOF, ZT, .3)
    tr = K('Trim', 'trim')
    # ---- ground floor: a stone base with two arched shopfronts, the flats' door between them, one long sign board
    yb = -.06
    box(K('Base', 'stonecap'), -HW, HW, yb, 0, -.2, G-.32)
    o, rt, nm = (0, yb, 0), (1, 0, 0), (0, -1, 0)
    sb = K('ShopBars', 'iron')
    for cx, z0 in ((-3.6, .6), (3.6, 0.0)):
        fz = .15 if z0 else 0.0
        face_prism(K('Surrounds', 'trim'), o, rt, nm, arch(cx-1.45, cx+1.45, z0-fz, 1.6), 0, .05)
        face_prism(K('ShopGlass', 'glass'), o, rt, nm, arch(cx-1.3, cx+1.3, z0, 1.6), .05, .08)
        box(sb, cx-1.3, cx+1.3, yb-.11, yb-.08, 1.6, 1.68)                       # transom at the spring of the arch
        if not z0: box(sb, cx-.04, cx+.04, yb-.11, yb-.08, 0, 1.6)               # the shop's double door
    vring(K('DoorFrame', 'trim'), -.85, .85, 0, 2.7, yb-.1, yb, .1)
    box(K('Door', 'wood'), -.75, .75, yb-.04, yb, .1, 2.6)
    for x0, x1 in ((-.65, -.08), (.08, .65)): box(K('DoorPanels', 'wooddark'), x0, x1, yb-.06, yb-.04, .35, 2.35)
    box(tr, -1.1, 1.1, yb-.3, yb, 2.7, 2.82)
    rnd = rng(kid)
    for x0, x1 in ((-HW, -5.05), (-2.15, -.85), (.85, 2.15), (5.05, HW)): damp_band(K, x0, x1, yb, rnd, .9)
    box5(K('Plinth', 'plinth'), -5.05, -2.15, yb-.03, yb, -.2, .42)   # under the raised shop window
    sign_board(K, -5.4, 5.4, 3.15, 3.78, yb)
    # ---- flats: a string course, two louvred windows and a balcony door on every floor; most shutters are shut
    dish_floor = rnd.randrange(U)
    for k in range(U):
        zf = G + F*k
        box5(tr, -HW, HW, -.1, 0, zf-.32, zf-.14)
        for cx in (-3.9, 3.9): window(K, cx, 1.1, zf+.9, zf+2.7, sill=True, closed=rnd.choice((0, 1, 2, 2)))
        window(K, 0, 1.3, zf, zf+2.6, shut=.6, sill=False, mull=True, floor=True, closed=rnd.choice((0, 0, 2)))
        xa, xb, yo, zt = balcony(K, 0, 3.4, zf, 1.35, 7, 2)
        if k == 1:   # washing line on the second flats floor: two arms off the rail, a line, four cloths
            wl = K('WashLine', 'trim'); yl = yo - .3
            for x in (xa, xb - .04): box5(wl, x, x+.04, yl-.02, yo, zt-.2, zt-.16, 'z1')
            box5(wl, xa, xb, yl-.02, yl, zt-.2, zt-.18, 'z1')
            for x0, w, h, look in ((xa+.2, .6, .75, 'washred'), (xa+.95, .5, .5, 'trim'), (xa+1.6, .7, .85, 'washblue'), (xa+2.45, .55, .6, 'awnyellow')):
                box5(K('Wash', look), x0, x0+w, yl-.02, yl, zt-.2-h, zt-.2, 'z1')
        if k % 2 == 0:  # air-con box on the wall between the bays, swapping sides up the building
            s = 1 if k % 4 == 0 else -1
            ac_unit(K, min(s*1.8, s*2.65), max(s*1.8, s*2.65), -.35, 0, zf+1.5, zf+2.1)
        if k == dish_floor:   # a dish on a wall bracket beside one window, as on half the flats in town
            s = rnd.choice((-1, 1)); x = s*5.3
            box5(K('Dish', 'trim', 40), x-.15, x+.15, -.45, 0, zf+1.0, zf+1.1)
            dish(K, (x, -.35, zf+1.1), .5, .42, (.2*s, -.7, .5))
    # ---- top: bracketed cornice, parapet cap, a little gable, corner blocks
    box5(tr, -HW, HW, -.16, 0, ROOF-.6, ROOF-.35)
    box5(tr, -HW, HW, -.38, 0, ROOF-.35, ROOF-.1)
    for i in range(6):
        x = -5.4 + i*2.16; box5(tr, x-.14, x+.14, -.32, -.16, ROOF-.6, ROOF-.35, 'y1')
    hring(tr, -HW, HW, 0, D, ZT, ZT+.1, .3)
    face_prism(tr, (0, 0, 0), rt, nm, [(-2.3, ZT+.1), (2.3, ZT+.1), (0, ZT+1.0)], -.3, 0)
    for s in (-1, 1): box(tr, min(s*5.4, s*6), max(s*5.4, s*6), 0, .3, ZT+.1, ZT+.5)
    # ---- roof: deck, stair head, two black water tanks, dish, air-con, column stubs with rebar, a TV mast
    z0 = ROOF + .05
    box(K('RoofDeck', 'roofdeck'), -HW+.3, HW-.3, .3, D-.3, ROOF, z0)
    box(K('StairHead', 'wallA'), 2.2, 5.0, 7.8, 11.0, z0, z0+2.4)
    box(tr, 2.1, 5.1, 7.7, 11.1, z0+2.4, z0+2.52)
    box(K('StairDoor', 'wood'), 3.1, 4.0, 7.76, 7.8, z0, z0+2.0)
    box5(K('TankStand', 'concrete'), -4.6, -1.0, 1.6, 3.4, z0, z0+.9, 'z0')
    for tx in (-3.7, -1.9): lathe_z(K('Tank', 'tank', 40), [(.8, z0+.9), (.8, z0+2.3), (.45, z0+2.5)], tx, 2.5, 8)
    dish(K, (1.6, 1.3, z0), 1.7, .6)
    ac_unit(K, 3.6, 4.7, 1.2, 1.7, z0, z0+.75)
    roof_clutter(K, -5.0, 1.5, 6.0, 10.5, z0, rnd, 2)
    K.flush()
    turn_panes(K)
    return K.objs

# ---------------- B02 NarrowShopRow ----------------
def build_shoprow(kid, floors):
    K = Kit(kid, 'NarrowShopRow'); U = floors - 1
    HW, D, G, F = 4.0, 10.0, 4.6, 3.0
    ROOF = G + F*U; ZT = ROOF + .7
    shell(K('Walls', 'wallA'), -HW, HW, 0, D, -.2, ROOF, ZT, .25)
    tr = K('Trim', 'trim')
    # ---- the shop: a bright painted front, one big window, a double glass door, striped awning, big sign board
    sf = K('ShopFront', 'shopA')
    box(sf, -HW, -3.6, -.1, 0, -.2, 3.2); box(sf, 3.6, HW, -.1, 0, -.2, 3.2)      # piers
    box(sf, -3.6, 3.6, -.1, 0, 2.8, 3.2)                                          # lintel
    box(sf, -3.6, .9, -.1, 0, -.2, .5)                                            # stall riser under the window
    box(sf, .9, 1.3, -.1, 0, -.2, 2.8)                                            # pier between window and door
    box(sf, 1.3, 3.6, -.1, 0, -.2, 0)                                             # door step
    fr, g = K('ShopFrames', 'trim'), K('ShopGlass', 'glass')
    vring(fr, -3.6, .9, .5, 2.8, -.08, 0, .08); quad(g, -3.52, .82, .58, 2.72, -.04)
    for x in (-2.05, -.6): box(fr, x-.035, x+.035, -.07, -.04, .58, 2.72)
    vring(fr, 1.3, 3.6, 0, 2.8, -.08, 0, .08); quad(g, 1.38, 3.52, .08, 2.72, -.04)
    box(fr, 2.415, 2.485, -.07, -.04, .08, 2.2); box(fr, 1.38, 3.52, -.07, -.04, 2.2, 2.27)
    for x in (2.25, 2.58): box(K('Handles', 'iron'), x, x+.07, -.1, -.04, .95, 1.45)
    prof = [(0, 3.3), (-2.1, 2.6), (-2.1, 2.32), (-2.06, 2.32), (-2.06, 2.56), (0, 3.26)]
    n = 13; w = 2*HW / n
    for i in range(n):
        xprism(K('Awning', 'awnA' if i % 2 == 0 else 'awnwhite'), -HW + i*w, -HW + (i+1)*w, prof)
    sign_board(K, -3.7, 3.7, 3.42, 4.24, 0, .12)
    # ---- flats: the balcony swaps sides on every floor
    rnd = rng(kid)
    for k in range(U):
        zf = G + F*k; s = -1 if k % 2 == 0 else 1
        box5(tr, -HW, HW, -.1, 0, zf-.3, zf-.14)
        window(K, s*2.0, 1.1, zf, zf+2.3, shut=.5, sill=False, mull=True, slats=4, floor=True, closed=rnd.choice((0, 2)))
        balcony(K, s*2.0, 3.0, zf, 1.2, 7, 2)
        window(K, -s*2.0, 1.2, zf+.9, zf+2.3, shut=.5, sill=True, mull=True, slats=3, closed=rnd.choice((0, 1, 2, 2)))
        if k % 2 == 0: ac_unit(K, -s*.2 - .45, -s*.2 + .45, -.35, 0, zf+.25, zf+.85)
    # ---- top: cornice, low roof wall with a cap, shed, black tank on a stand, air-con, dish, column stubs
    box5(tr, -HW, HW, -.14, 0, ROOF-.42, ROOF-.25)
    box5(tr, -HW, HW, -.28, 0, ROOF-.25, ROOF-.05)
    hring(tr, -HW, HW, 0, D, ZT, ZT+.08, .25)
    z0 = ROOF + .05
    box(K('RoofDeck', 'roofdeck'), -HW+.25, HW-.25, .25, D-.25, ROOF, z0)
    box5(K('Shed', 'wallA'), -3.2, -.4, 5.6, 8.6, z0, z0+2.0, 'z0')
    xprism(K('ShedRoof', 'shedroof'), -3.35, -.25, [(5.3, z0+2.0), (8.75, z0+2.0), (8.75, z0+2.15), (5.3, z0+2.55)])
    box(K('ShedDoor', 'wood'), -2.3, -1.4, 5.56, 5.6, z0, z0+1.8)
    box5(K('RoofJunk', 'concrete'), 1.0, 2.6, 6.4, 8.0, z0, z0+.8, 'z0')
    lathe_z(K('Tank', 'tank', 40), [(.7, z0+.8), (.7, z0+2.0), (.4, z0+2.2)], 1.8, 7.2, 8)
    dish(K, (2.2, 1.2, z0), 1.5, .55, (-.2, -.6, .7))
    ac_unit(K, .4, 1.4, 3.0, 3.5, z0, z0+.75)
    roof_clutter(K, -3.0, 3.0, 9.0, 9.4, z0, rnd, 2, mast=False)
    K.flush()
    turn_panes(K)
    return K.objs

# ---------------- B03 ModernTower ----------------
def build_tower(kid, floors):
    K = Kit(kid, 'ModernTower'); U = floors - 1
    HW, D, L, F, T = 7.0, 14.0, 4.6, 3.2, .25
    ROOF = L + F*U; ZT = ROOF + 1.1
    CX = 2.33  # the two columns that split each front into three bays
    box(K('Glass', 'towerglass'), -HW+T, HW-T, T, D-T, -.2, ROOF)
    W = K('Walls', 'wallB')
    for k in range(U):
        zf = L + F*k
        hring(W, -HW, HW, 0, D, zf-.45, zf+.65, T)
    hring(W, -HW, HW, 0, D, ROOF-.45, ZT, T)
    # columns on the front and the back only (nothing may stick out past the side walls): one tall block each, standing
    # 6 cm proud of the floor bands (was one block per floor: the same look for a tenth of the triangles)
    for y0, y1 in ((-.06, T), (D-T, D+.06)):
        for x0, x1 in ((-HW+.02, -6.2), (6.2, HW-.02), (-CX-.2, -CX+.2), (CX-.2, CX+.2)): box(W, x0, x1, y0, y1, -.2, ZT)
    # window mullions behind the bands, one down the middle of each bay, front and back
    mu = K('Mullions', 'iron')
    for xm in (-4.27, 0.0, 4.27):
        box5(mu, xm-.04, xm+.04, T-.06, T, L-.45, ROOF-.45)
        box5(mu, xm-.04, xm+.04, D-T, D-T+.06, L-.45, ROOF-.45, 'y0')
    rnd = rng(kid)
    for k in range(U):   # split air-con boxes hung under the sun shades, on about every third flat
        if rnd.random() < .35:
            x = rnd.choice((-1, 1))*rnd.uniform(3.2, 5.4); zz = L + F*k + 1.75
            ac_unit(K, x-.45, x+.45, -.1, T, zz, zz+.6)
    sh = K('Shades', 'trim')   # sun shades over the glass of the side bays, front only
    for k in range(U):
        zt = L + F*k + 2.75
        for s in (-1, 1): box(sh, min(s*(CX+.2), s*6.2), max(s*(CX+.2), s*6.2), -.55, 0, zt-.1, zt)
    # ---- lobby: kerb, glass doors, canopy on two posts, name board
    pl = K('Plinth', 'plinth')
    for x0, x1 in ((-6.2, -CX-.2), (CX+.2, 6.2)): box(pl, x0, x1, 0, T, -.2, .35)
    for x0, x1 in ((-6.2, -CX-.2), (-CX+.2, CX-.2), (CX+.2, 6.2)): box(pl, x0, x1, D-T, D, -.2, .35)
    box(pl, -HW, -HW+T, T, D-T, -.2, .35); box(pl, HW-T, HW, T, D-T, -.2, .35)
    vring(K('DoorFrame', 'iron'), -1.7, 1.7, 0, 2.6, .1, T, .1)
    box(K('Doors', 'glass'), -1.6, 1.6, .2, T, .1, 2.5)
    df = K('DoorFrame', 'iron'); box(df, -.04, .04, .16, .2, .1, 2.5)
    for x in (-.3, .22): box(K('Handles', 'trim'), x, x+.08, .13, .2, .9, 1.5)
    box(K('Canopy', 'trim'), -CX+.2, CX-.2, -2.6, T, 2.9, 3.15)
    box(K('CanopyEdge', 'railteal'), -CX+.2, CX-.2, -2.68, -2.6, 2.9, 3.15)
    for s in (-1, 1): bar(K('CanopyPosts', 'iron'), (s*1.85, -2.3, 0), (s*1.85, -2.3, 2.9), .07, 6)
    sign_board(K, -5.6, 5.6, 4.25, 5.15, 0, .08)
    # ---- crown: roof deck, plant room with louvres, a wide cap, mast with a red beacon, dish and air-con
    z0 = ROOF + .05
    box(K('RoofDeck', 'roofdeck'), -HW+T, HW-T, T, D-T, ROOF, z0)
    box(K('Crown', 'wallB'), -4, 4, 3.5, 10.5, z0, z0+3.0)
    lv = K('Louvres', 'iron')
    for i in range(4):
        z = z0 + .5 + i*.55; box(lv, -3.2, 3.2, 3.44, 3.5, z, z+.3)
    box(K('CrownCap', 'trim'), -4.5, 4.5, 3.0, 11.0, z0+3.0, z0+3.35)
    box(K('CrownBand', 'railteal'), -4.5, 4.5, 2.94, 3.0, z0+3.05, z0+3.3)
    zm = z0 + 3.35
    an = K('Antenna', 'iron', 40)
    lathe_z(an, [(.16, zm), (.12, zm+5.0), (.05, zm+5.0), (.05, zm+8.0)], 0, 7, 6)
    box(an, -1.0, 1.0, 6.97, 7.03, zm+3.0, zm+3.08); box(an, -.6, .6, 6.97, 7.03, zm+4.2, zm+4.28)
    lathe_z(K('Beacon', 'beacon', 40), [(.05, zm+8.0), (.2, zm+8.15), (.2, zm+8.3), (.05, zm+8.45)], 0, 7, 6)
    dish(K, (-5.3, 1.6, z0), 2.2, .9)
    for x in (4.9, 3.2): ac_unit(K, x, x+1.3, 1.2, 1.9, z0, z0+.9)
    box5(K('RoofJunk', 'concrete'), 4.4, 6.4, 5.0, 12.6, z0, z0+.7, 'z0')       # a plinth with three black tanks
    for ty in (6.0, 8.8, 11.6): lathe_z(K('Tank', 'tank', 40), [(.85, z0+.7), (.85, z0+2.1), (.5, z0+2.3)], 5.4, ty, 8)
    roof_clutter(K, -6.2, -4.6, 11.0, 13.2, z0, rnd, 2, mast=False)
    K.flush()
    turn_panes(K)   # only the AC grilles: the tower's Glass is a solid core (look towerglass), not a pane
    return K.objs

# ======================================================================================================
# BATCH 2: four special buildings (one height each). Same rules: origin = middle of the front at pavement
# level, front faces -y, nothing past the side walls, <ID>_<Part>__<look>.
#   B04 GrandHotel  24 x 16 m, 7 floors, symmetrical front with a middle pavilion, long balcony on floor 2,
#                   entrance canopy + striped doorman awning, name board on the roof gable, flag poles.
#   B05 DomeCorner  14 x 14 m, 5 floors, for a junction. TWO fronts: -y and -x (the -x front is the mirror image
#                   of the -y one). The corner between them (at x = -7, y = 0) is rounded and carries a drum, a dome
#                   and a lantern. Two sign boards: Sign (faces -y) and Sign2 (faces -x).
#   B06 Mosque      18 m wide plot, 23 m deep: a 5 m courtyard behind a low wall, then the 17.6 x 18 m prayer hall
#                   with the main dome; one minaret (35.6 m) in the courtyard's left corner. No text.
#   B07 Church      16 x 26 m: twin bell towers, rose window, three arched doors, crosses. No text.
# ======================================================================================================
from mathutils import Matrix

def placed(K, M, fn):
    """Run fn (which models on a -y face) and move everything it made by M: other faces reuse the front's helpers."""
    before = {k: len(bm.verts) for k, bm in K.parts.items()}
    fn()
    for k, bm in K.parts.items():
        for v in list(bm.verts)[before.get(k, 0):]: v.co = M @ v.co

def face_M(ang, px, py):
    """Turn a -y face so it looks toward ang degrees (270 is -y, 0 is +x, 180 is -x, 90 is +y), origin moved to (px, py)."""
    return Matrix.Translation((px, py, 0)) @ Matrix.Rotation(math.radians(ang - 270), 4, 'Z')

def face_out(ob, cx, cy):
    """Flat panes: make every face look away from the building's middle."""
    if not ob: return
    bm = bmesh.new(); bm.from_mesh(ob.data)
    for f in bm.faces:
        f.normal_update(); c = f.calc_center_median()
        if f.normal.x*(c.x - cx) + f.normal.y*(c.y - cy) < 0: f.normal_flip()
    bm.to_mesh(ob.data); bm.free()

def shell_poly(bm, outer, inner, z0, zr, zt):
    """shell() for any outline: outer and inner are matching point lists (inner = the roof well)."""
    B = [bm.verts.new((x, y, z0)) for x, y in outer]; T = [bm.verts.new((x, y, zt)) for x, y in outer]
    I = [bm.verts.new((x, y, zt)) for x, y in inner]; Fl = [bm.verts.new((x, y, zr)) for x, y in inner]
    bm.faces.new(B); bm.faces.new(Fl); n = len(outer)
    for k in range(n):
        j = (k+1) % n
        bm.faces.new((B[k], B[j], T[j], T[k])); bm.faces.new((T[k], T[j], I[j], I[k])); bm.faces.new((I[k], I[j], Fl[j], Fl[k]))

def strip(bm, xa, za, xb, zb, y0, y1, th):
    """Sloping slab between (xa, za) and (xb, zb) (its top), th thick, from y0 to y1."""
    v = [bm.verts.new(p) for p in ((xa, y0, za-th), (xb, y0, zb-th), (xb, y1, zb-th), (xa, y1, za-th),
                                   (xa, y0, za), (xb, y0, zb), (xb, y1, zb), (xa, y1, za))]
    for f in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): bm.faces.new([v[i] for i in f])

def pyramid(bm, x0, x1, y0, y1, z0, z1):
    b = [bm.verts.new(v) for v in ((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0))]
    t = bm.verts.new(((x0+x1)/2, (y0+y1)/2, z1))
    for i in range(4): bm.faces.new((b[i], b[(i+1) % 4], t))
    bm.faces.new(list(reversed(b)))

def dome_prof(r, h, z0, angs=(0, 18, 36, 54, 68, 80)):
    return [(r*math.cos(math.radians(a)), z0 + h*math.sin(math.radians(a))) for a in angs]

def arch_win(K, cx, hw, z0, zs, y=0.0, fr=.18, n=5, glass=('ArchGlass', 'glass'), door=False):
    """Arched window or door on a -y face at y: a pale surround with the dark pane (or door leaf) on top of it."""
    o, rt, nm = (0, y, 0), (1, 0, 0), (0, -1, 0)
    face_prism(K('Surrounds', 'trim'), o, rt, nm, arch(cx-hw-fr, cx+hw+fr, z0 if door else z0-fr, zs, n), 0, .06, False)
    face_prism(K(*glass), o, rt, nm, arch(cx-hw, cx+hw, z0, zs, n), .06, .09, False)

def crescent(bm, c, r=.3, th=.05):
    """Flat crescent, horns up, facing -y, centred on c."""
    out = [(r*math.cos(math.radians(150 + 30*i)), r*math.sin(math.radians(150 + 30*i))) for i in range(9)]
    inn = [(.72*r*math.cos(math.radians(380 - 44*i)), .28*r + .72*r*math.sin(math.radians(380 - 44*i))) for i in range(6)]
    face_prism(bm, c, (1, 0, 0), (0, -1, 0), out + inn, -th/2, th/2)

# ---------------- B04 GrandHotel ----------------
def build_hotel(kid='B04'):
    K = Kit(kid, 'GrandHotel')
    HW, D, G, F, U, PW, yp = 12.0, 16.0, 5.0, 3.6, 6, 5.1, -.3
    ROOF = G + F*U; ZT = ROOF + 1.0; PT = ZT + 2.4
    W = K('Walls', 'wallA'); tr = K('Trim', 'trim')
    shell(W, -HW, HW, 0, D, -.2, ROOF, ZT, .3)
    box(K('Pavilion', 'wallA'), -PW, PW, yp, 0, -.2, ZT)          # the middle three bays stand 0.3 m forward
    box(K('Pediment', 'wallA'), -PW, PW, yp, .3, ZT, PT)          # and carry the raised roof front with the name board
    def fy(x): return yp if abs(x) < PW else 0.0
    segs = ((-HW, -PW, 0.0), (-PW, PW, yp), (PW, HW, 0.0))
    # ---- ground floor: stone base, six arched windows, the entrance
    bs, pl = K('Base', 'stonecap'), K('Plinth', 'plinth')
    for x0, x1, y in segs: box(bs, x0, x1, y-.06, y, -.2, G-.4)
    rnd = rng(kid)
    for x0, x1, y in ((-HW, -PW, 0.0), (-PW, -1.5, yp), (1.5, PW, yp), (PW, HW, 0.0)): damp_band(K, x0, x1, y-.06, rnd, .42)
    BX = (-10.2, -6.8, -3.4, 0.0, 3.4, 6.8, 10.2)
    for cx in BX:
        if cx: arch_win(K, cx, 1.0, .93, 2.9, fy(cx)-.06, .18)
    ye = yp - .06
    arch_win(K, 0, 1.3, 0, 2.1, ye, .2, 6, ('Door', 'wood'), door=True)
    for x0, x1 in ((-1.1, -.12), (.12, 1.1)): box(K('DoorGlass', 'glass'), x0, x1, ye-.11, ye-.09, .35, 2.2)
    box(K('Canopy', 'trim'), -3.0, 3.0, ye-1.5, ye, 4.1, 4.3)
    # doorman awning: a striped barrel roof from the door out toward the kerb, on two brass posts
    n, aw, ya = 6, 1.9, ye - 3.2
    def az(x): return 3.4 + .6*math.cos(math.pi/2 * x/aw)
    for i in range(n):
        xa, xb = -aw + 2*aw*i/n, -aw + 2*aw*(i+1)/n; a = K('Awning', 'awnA' if i % 2 == 0 else 'awnwhite')
        strip(a, xa, az(xa), xb, az(xb), ya, ye, .06)
        strip(a, xa, az(xa)-.06, xb, az(xb)-.06, ya, ya+.04, .3)
    for s in (-1, 1): bar(K('AwningPosts', 'brass'), (s*1.75, ya+.15, 0), (s*1.75, ya+.15, az(1.75)-.1), .05, 6)
    # ---- six hotel floors: seven tall windows each; floor 2 has the long balcony, floor 5 a balcony on the pavilion
    for k in range(U):
        zf = G + F*k
        for cx in BX:
            y = fy(cx); door = k == 0 or (k == 3 and abs(cx) < PW)
            if door: window(K, cx, 1.2, zf, zf+2.9, y, shut=0, sill=False, hood=(k == 0), mull=True, floor=True)
            else: window(K, cx, 1.2, zf+.8, zf+2.8, y, shut=0, sill=True)
        if k in (0, 3):
            for x0, x1, y in segs: box(tr, x0, x1, y-.1, y, zf-.32, zf-.14)
    z2 = G
    for x0, x1, y in segs: box(K('Balcony', 'trim'), max(x0, -HW+.2), min(x1, HW-.2), -1.3, y, z2-.14, z2)
    balcony(K, 0, 2*HW-.4, z2, 1.3, 31, 1, slab=False)
    balcony(K, 0, 9.2, G + F*3, 1.0, 13, 1, y=yp)
    for s in (-1, 1): box(tr, min(s*4.7, s*PW), max(s*4.7, s*PW), yp-.08, yp, G, ROOF-.6)   # pilasters on the pavilion's edges
    # ---- top: bracketed cornice, parapet cap, gable with the name board, flags
    for x0, x1, y in segs:
        box(tr, x0, x1, y-.16, y, ROOF-.6, ROOF-.35); box(tr, x0, x1, y-.4, y, ROOF-.35, ROOF-.1)
        for i in range(4):
            x = x0 + (x1 - x0)*(i + .5)/4; box(tr, x-.15, x+.15, y-.34, y-.16, ROOF-.6, ROOF-.35)
    for x0, x1, y0, y1 in ((-HW, -PW, 0, .3), (PW, HW, 0, .3), (-HW, -HW+.3, .3, D), (HW-.3, HW, .3, D), (-HW+.3, HW-.3, D-.3, D)):
        box(tr, x0, x1, y0, y1, ZT, ZT+.1)
    box(tr, -PW, PW, yp-.1, .3, PT, PT+.15)
    face_prism(tr, (0, yp, 0), (1, 0, 0), (0, -1, 0), [(-PW, PT+.15), (PW, PT+.15), (0, PT+1.5)], -.6, 0)
    sign_board(K, -4.3, 4.3, ZT+.55, ZT+1.85, yp)
    for x, zb, look in ((-11.6, ZT+.1, 'washred'), (-4.7, PT+.15, 'washblue'), (4.7, PT+.15, 'washred'), (11.6, ZT+.1, 'washblue')):
        bar(K('FlagPoles', 'trim'), (x, .15, zb), (x, .15, zb+4.0), .05, 6)
        s = 1 if x < 0 else -1
        box(K('Flags', look), min(x + s*.05, x + s*1.4), max(x + s*.05, x + s*1.4), .14, .16, zb+3.1, zb+3.9)
    z0 = ROOF + .05
    box(K('RoofDeck', 'roofdeck'), -HW+.3, HW-.3, .3, D-.3, ROOF, z0)
    for s in (-1, 1):
        box(K('StairHead', 'wallA'), min(s*6, s*9), max(s*6, s*9), 9.5, 13, z0, z0+2.4)
        box(tr, min(s*5.9, s*9.1), max(s*5.9, s*9.1), 9.4, 13.1, z0+2.4, z0+2.52)
        ac_unit(K, s*8 - .6, s*8 + .6, 3.0, 3.6, z0, z0+.8)
    box5(K('RoofJunk', 'concrete'), -2.4, 2.4, 11.0, 13.4, z0, z0+.7, 'z0')   # a plinth with two black tanks
    for tx in (-1.2, 1.2): lathe_z(K('Tank', 'tank', 40), [(.85, z0+.7), (.85, z0+2.1), (.5, z0+2.3)], tx, 12.2, 8)
    roof_clutter(K, -10.5, -2.0, 4.5, 8.0, z0, rnd, 3)
    K.flush()
    turn_panes(K, 0, D/2)
    return K.objs

# ---------------- B05 DomeCorner ----------------
def build_domecorner(kid='B05'):
    K = Kit(kid, 'DomeCorner')
    HW, D, G, F, U, R, t = 7.0, 14.0, 4.6, 3.3, 4, 2.6, .3
    ROOF = G + F*U; ZT = ROOF + .9
    cx, cy = -HW + R, R           # middle of the rounded corner
    def arcp(r): return [(cx + r*math.cos(math.pi + i*math.pi/6), cy + r*math.sin(math.pi + i*math.pi/6)) for i in range(4)]
    outer = [(HW, 0), (HW, D), (-HW, D)] + arcp(R)
    inner = [(HW-t, t), (HW-t, D-t), (-HW+t, D-t)] + arcp(R-t)
    shell_poly(K('Walls', 'wallA'), outer, inner, -.2, ROOF, ZT)
    tr = K('Trim', 'trim'); XA = cx   # a front runs from the end of the round corner (x = -4.4) to x = 7
    def front(sign_part):
        # shop: painted front, two windows, a double door, the sign board
        sf = K('ShopFront', 'shopA')
        for x0, x1, z1 in ((XA, -4.0, 3.2), (6.6, HW, 3.2), (-.2, .2, 2.8), (2.4, 2.8, 2.8)): box(sf, x0, x1, -.1, 0, -.2, z1)
        box(sf, -4.0, 6.6, -.1, 0, 2.8, 3.2)
        box(sf, -4.0, -.2, -.1, 0, -.2, .5); box(sf, 2.8, 6.6, -.1, 0, -.2, .5); box(sf, .2, 2.4, -.1, 0, -.2, 0)
        fr, g = K('ShopFrames', 'trim'), K('Glass', 'glass')
        for x0, x1 in ((-4.0, -.2), (2.8, 6.6)):
            vring(fr, x0, x1, .5, 2.8, -.08, 0, .08); quad(g, x0+.08, x1-.08, .58, 2.72, -.04)
            box(fr, (x0+x1)/2-.035, (x0+x1)/2+.035, -.07, -.04, .58, 2.72)
        vring(fr, .2, 2.4, 0, 2.8, -.08, 0, .08); quad(g, .28, 2.32, .08, 2.72, -.04)
        box(fr, 1.265, 1.335, -.07, -.04, .08, 2.72)
        sign_board(K, -3.9, 6.5, 3.36, 4.12, 0, .1, part=sign_part)
        for k in range(U):
            zf = G + F*k
            box(tr, XA, HW, -.1, 0, zf-.32, zf-.14)
            for bx in (-2.2, 4.8): window(K, bx, 1.1, zf+.9, zf+2.6, sill=False)
            if k % 2 == 0:
                window(K, 1.3, 1.5, zf, zf+2.6, shut=0, sill=False, mull=True, floor=True)
                balcony(K, 1.3, 3.0, zf, .9, 5, 1)
            else: window(K, 1.3, 1.5, zf+.9, zf+2.6, shut=0, sill=True, mull=True)
        box(tr, XA, HW, -.16, 0, ROOF-.6, ROOF-.35); box(tr, XA, HW, -.38, 0, ROOF-.35, ROOF-.1)
    front('Sign')
    placed(K, Matrix(((0, 1, 0, -HW), (1, 0, 0, HW), (0, 0, 1, 0), (0, 0, 0, 1))), lambda: front('Sign2'))   # mirror: the -x front
    # ---- the round corner: bands that carry the courses and the cornice round, a door and a window per floor
    def band(r1, z0, z1):
        a, b = arcp(R), arcp(r1)
        zprism(tr, b + a[::-1], z0, z1)
    for k in range(U): band(R+.1, G + F*k - .32, G + F*k - .14)
    band(R+.16, ROOF-.6, ROOF-.35); band(R+.38, ROOF-.35, ROOF-.1)
    ap = R*math.cos(math.pi/12)
    def corner():
        vring(K('DoorFrame', 'trim'), -.6, .6, 0, 2.7, -.1, 0, .1)
        box(K('Door', 'wood'), -.5, .5, -.04, 0, .1, 2.6)
        box(K('DoorPanels', 'wooddark'), -.38, .38, -.06, -.04, .35, 2.35)
        box(K('ShopFront', 'shopA'), -.66, .66, -.1, 0, 2.8, 3.2)
        for k in range(U): window(K, 0, .8, G + F*k + .9, G + F*k + 2.6, shut=0, sill=False, mull=True)
    placed(K, face_M(225, cx + ap*math.cos(math.radians(225)), cy + ap*math.sin(math.radians(225))), corner)
    # ---- roof: deck, drum with three arched windows, ring, dome, lantern
    z0 = ROOF + .05; rd = R - t; ZD = ROOF + 3.9
    zprism(K('RoofDeck', 'roofdeck'), inner, ROOF, z0)
    lathe_z(K('Drum', 'wallA', 40), [(rd, z0), (rd, ZD)], cx, cy, 12)
    apd = rd*math.cos(math.pi/12)
    for ang in (195, 225, 255):
        placed(K, face_M(ang, cx + apd*math.cos(math.radians(ang)), cy + apd*math.sin(math.radians(ang))),
               lambda: arch_win(K, 0, .32, ROOF+1.5, ROOF+2.7, 0, .12, 4, ('DrumGlass', 'glass')))
    lathe_z(K('DrumRing', 'trim', 40), [(rd+.2, ZD), (rd+.2, ZD+.25)], cx, cy, 12)
    zd = ZD + .25; DH = 2.7
    lathe_z(K('Dome', 'domeA', 40), dome_prof(rd, DH, zd), cx, cy, 12)
    zl = zd + DH*math.sin(math.radians(80))
    lathe_z(K('Lantern', 'trim', 40), [(.4, zl), (.4, zl+.9), (.52, zl+.9), (.52, zl+1.0)], cx, cy, 8)
    lathe_z(K('LanternCap', 'domeA', 40), [(.52, zl+1.0), (.3, zl+1.35), (.06, zl+1.6)], cx, cy, 8)
    bar(K('Finial', 'brass'), (cx, cy, zl+1.6), (cx, cy, zl+2.5), .04, 6)
    box(K('StairHead', 'wallA'), 2.5, 5.5, 8.5, 12, z0, z0+2.4); box(tr, 2.4, 5.6, 8.4, 12.1, z0+2.4, z0+2.52)
    ac_unit(K, 3.5, 4.6, 2.0, 2.5, z0, z0+.75)
    roof_clutter(K, 0.5, 5.5, 4.0, 6.5, z0, rng(kid), 2)
    K.flush()
    turn_panes(K, 0, D/2)
    return K.objs

# ---------------- B06 Mosque ----------------
def build_mosque(kid='B06'):
    K = Kit(kid, 'Mosque')
    PW, BW, CY, DB, HB = 9.0, 8.8, 5.0, 18.0, 9.0     # plot half width, hall half width, courtyard depth, hall depth, hall height
    Y0, Y1, ZT, ZC = CY, CY + DB, HB + .8, .03
    W = K('Walls', 'wallA'); tr = K('Trim', 'trim')
    shell(W, -BW, BW, Y0, Y1, -.2, HB, ZT, .4)
    box(K('RoofDeck', 'roofdeck'), -BW+.4, BW-.4, Y0+.4, Y1-.4, HB, HB+.05)
    # arched windows: front, both sides, back
    def win(xs):
        for x in xs: arch_win(K, x, .75, 2.4, 5.0, 0, .2)
    placed(K, face_M(270, 0, Y0), lambda: win((-4.25, 4.25, 7.0)))
    placed(K, face_M(0, BW, 0), lambda: win((Y0+2.7, Y0+6.9, Y0+11.1, Y0+15.3)))
    placed(K, face_M(180, -BW, 0), lambda: win((-Y0-2.7, -Y0-6.9, -Y0-11.1, -Y0-15.3)))
    placed(K, face_M(90, 0, Y1), lambda: win((-5.0, 0.0, 5.0)))
    box(tr, -BW, -3.0, Y0-.12, Y0, 7.6, 7.85); box(tr, 3.0, BW, Y0-.12, Y0, 7.6, 7.85)
    cr = K('Crenels', 'wallA')      # stepped cresting along the front and the two sides
    for i in range(11):
        x = -8.0 + i*1.6; box(cr, x-.4, x+.4, Y0, Y0+.4, ZT, ZT+.6)
    for s in (-1, 1):
        for i in range(10):
            y = Y0 + 2.0 + i*1.6; box(cr, min(s*BW, s*(BW-.4)), max(s*BW, s*(BW-.4)), y-.4, y+.4, ZT, ZT+.6)
    # entrance porch with a tall arched doorway
    yq = Y0 - 1.8
    box(K('Porch', 'wallA'), -3.0, 3.0, yq, Y0, ZC, 7.0)
    box(tr, -3.0, 3.0, yq-.12, Y0, 7.0, 7.25)
    box(K('Steps', 'stonecap'), -2.4, 2.4, yq-.6, yq, ZC, .2)
    arch_win(K, 0, 1.5, .2, 3.1, yq, .25, 6, ('Door', 'wood'), door=True)
    box(K('DoorPanels', 'wooddark'), -.04, .04, yq-.11, yq-.09, .2, 4.5)
    # main dome on a drum with eight small arched windows
    dx, dy, rdm = 0.0, Y0 + DB/2, 4.6
    zb = HB + .05; ZD = HB + 2.8
    lathe_z(K('Drum', 'wallA', 40), [(rdm, zb), (rdm, ZD)], dx, dy, 16)
    apd = rdm*math.cos(math.pi/16)
    for i in range(8):
        ang = 11.25 + 45*i
        placed(K, face_M(ang, dx + apd*math.cos(math.radians(ang)), dy + apd*math.sin(math.radians(ang))),
               lambda: arch_win(K, 0, .34, HB+1.3, HB+2.1, 0, .12, 4, ('DrumGlass', 'glass')))
    lathe_z(K('DrumRing', 'trim', 40), [(rdm+.15, ZD), (rdm+.15, ZD+.25)], dx, dy, 16)
    zd = ZD + .25; DH = 5.2
    lathe_z(K('Dome', 'domeA', 40), dome_prof(rdm, DH, zd, (0, 15, 30, 45, 58, 70, 80)), dx, dy, 16)
    zt = zd + DH*math.sin(math.radians(80))
    fn = K('Finial', 'brass')
    lathe_z(fn, [(.8, zt), (.3, zt+.35), (.08, zt+.6), (.08, zt+1.5)], dx, dy, 8)
    crescent(fn, (dx, dy, zt+1.5+.42), .42, .06)
    # minaret: square foot, eight-sided shaft, two balcony rings, pointed cap
    mx, my = -6.9, Y0 - 1.4
    M = K('Minaret', 'wallA', 40); mt = K('MinaretTrim', 'trim', 40)
    box(M, mx-1.4, mx+1.4, my-1.4, my+1.4, ZC, 11.0)
    box(mt, mx-1.4, mx+1.4, my-1.4, my+1.4, 11.0, 11.3)
    def sec(bm, prof): lathe_z(bm, prof, mx, my, 8)
    sec(M, [(1.2, 11.3), (1.2, 15.5)]); sec(mt, [(1.3, 15.5), (1.3, 15.8)]); sec(M, [(1.2, 15.8), (1.2, 20.0)])
    sec(M, [(1.2, 20.0), (1.9, 20.7), (1.9, 21.6), (1.75, 21.6), (1.75, 20.85), (1.0, 20.85)])
    sec(M, [(1.0, 20.85), (1.0, 27.0)])
    sec(M, [(1.0, 27.0), (1.45, 27.5), (1.45, 28.2), (1.32, 28.2), (1.32, 27.62), (.8, 27.62)])
    sec(M, [(.8, 27.62), (.8, 31.0)]); sec(mt, [(.95, 31.0), (.95, 31.25)])
    sec(K('MinaretCap', 'domeA', 40), [(.95, 31.25), (.82, 32.2), (.45, 33.3), (.1, 34.1)])
    bar(fn, (mx, my, 34.1), (mx, my, 35.0), .04, 6)
    crescent(fn, (mx, my, 35.3), .3, .05)
    # courtyard: paved floor, low wall with caps, two gate piers
    box(K('Court', 'paving'), -PW, PW, 0, CY, -.2, ZC)
    cw, cc = K('CourtWall', 'wallA'), K('CourtCap', 'trim')
    for x0, x1, y0, y1 in ((-PW, -2.5, 0, .35), (2.5, PW, 0, .35), (-PW, -PW+.35, .35, CY), (PW-.35, PW, .35, CY)):
        box(cw, x0, x1, y0, y1, ZC, 1.5); box(cc, x0, x1, y0, y1, 1.5, 1.62)
    for s in (-1, 1):
        x0, x1 = min(s*2.0, s*2.5), max(s*2.0, s*2.5)
        box(cw, x0, x1, 0, .5, ZC, 2.3); pyramid(cc, x0, x1, 0, .5, 2.3, 2.65)
    rnd = rng(kid)
    for x0, x1 in ((-PW, -2.5), (2.5, PW)): damp_band(K, x0, x1, 0, rnd, .55)
    return K.flush()

# ---------------- B07 Church ----------------
def build_church(kid='B07'):
    K = Kit(kid, 'Church')
    HW, D, NX, TO, TD, TH = 8.0, 26.0, 3.6, 7.85, 4.4, 19.0   # nave half width, towers' outer x, tower depth, tower height
    NE, NR, AH = 12.5, 15.6, 7.5                                # nave eaves and ridge, aisle wall height
    tr = K('Trim', 'trim'); T = K('Towers', 'wallA'); RF = K('Roof', 'rooftile'); rnd = rng(kid)
    yn = .5   # the nave front stands half a metre behind the tower fronts
    face_prism(K('Nave', 'wallA'), (0, yn, 0), (1, 0, 0), (0, 1, 0), [(-NX, -.2), (NX, -.2), (NX, NE), (0, NR), (-NX, NE)], 0, D-yn)
    for s in (-1, 1):
        x0, x1 = min(s*NX, s*TO), max(s*NX, s*TO); tc = s*(NX+TO)/2
        box(T, x0, x1, 0, TD, -.2, TH)
        box(K('Aisles', 'wallA'), x0, x1, TD, D, -.2, AH)
        strip(RF, s*NX, NE+.2, 0, NR+.2, yn-.2, D, .2)
        face_prism(RF, (0, TD, 0), (1, 0, 0), (0, 1, 0), [(s*NX, AH), (s*TO, AH), (s*NX, AH+1.9)], 0, D-TD)
        # tower: door, two slit windows, belfry openings on all four faces, courses, spire, cross
        arch_win(K, tc, .75, 0, 2.0, 0, .2, 5, ('Door', 'wood'), door=True)
        box(K('DoorPanels', 'wooddark'), tc-.03, tc+.03, -.11, -.09, 0, 2.7)
        for z in (5.6, 10.2): arch_win(K, tc, .32, z, z+2.4, 0, .15, 4)
        for ang, px, py in ((270, tc, 0), (90, tc, TD), (0, x1, TD/2), (180, x0, TD/2)):
            placed(K, face_M(ang, px, py), lambda: arch_win(K, 0, .7, 15.4, 17.0, 0, .16, 5, ('Belfry', 'archdark')))
        for z in (14.3, TH-.25): hring(tr, x0-.12, x1+.12, -.12, TD+.12, z, z+.25, .12)
        pyramid(K('Spire', 'rooftile'), x0-.12, x1+.12, -.12, TD+.12, TH, TH+6.5)
        zc = TH + 6.5   # the cross stands on the spire's tip
        c = K('Cross', 'brass'); cy = TD/2
        box(c, tc-.07, tc+.07, cy-.07, cy+.07, zc, zc+1.9); box(c, tc-.5, tc+.5, cy-.07, cy+.07, zc+1.15, zc+1.29)
        # aisle side windows
        ys = (7.0, 11.0, 15.0, 19.0, 23.0)
        placed(K, face_M(0 if s > 0 else 180, s*TO, 0), lambda: [arch_win(K, s*y, .6, 2.6, 4.9, 0, .16) for y in ys])
        for a0, a1 in ((x0, tc-.95), (tc+.95, x1)): damp_band(K, a0, a1, 0, rnd, .8)
        placed(K, face_M(0 if s > 0 else 180, s*TO, 0), lambda: damp_band(K, min(s*TD, s*D), max(s*TD, s*D), 0, rnd, .9))
    # nave front: platform step, big arched door, rose window, small cross on the gable
    box(K('Steps', 'stonecap'), -NX, NX, -.6, yn, 0, .2)
    arch_win(K, 0, 1.35, .2, 2.7, yn, .25, 6, ('Door', 'wood'), door=True)
    box(K('DoorPanels', 'wooddark'), -.04, .04, yn-.11, yn-.09, .2, 4.0)
    o, rt, nm, rz = (0, yn, 0), (1, 0, 0), (0, -1, 0), 9.4
    def circ(r, n): return [(r*math.cos(2*math.pi*i/n), rz + r*math.sin(2*math.pi*i/n)) for i in range(n)]
    face_prism(K('Surrounds', 'trim'), o, rt, nm, circ(1.95, 16), 0, .08)
    face_prism(K('RoseGlass', 'roseglass'), o, rt, nm, circ(1.7, 16), .08, .11)
    rb = K('RoseBars', 'trim')
    for i in range(4):
        a = math.pi*i/4; d = Vector((math.cos(a), 0, math.sin(a))); p = Vector((-math.sin(a), 0, math.cos(a)))
        obox(rb, (0, yn-.125, rz), d*1.7, Vector((0, .015, 0)), p*.06)
    face_prism(rb, o, rt, nm, circ(.38, 8), .11, .16)
    box(tr, -NX, NX, yn-.1, yn, 5.6, 5.85)
    c = K('Cross', 'brass'); zg = NR + .2
    box(c, -.06, .06, yn-.2, yn-.08, zg, zg+1.3); box(c, -.38, .38, yn-.2, yn-.08, zg+.75, zg+.87)
    return K.flush()

BATCH2 = (('B04', build_hotel, 7), ('B05', build_domecorner, 5), ('B06', build_mosque, 1), ('B07', build_church, 1))

# ---------------- build ----------------
BUILDERS = {'B01': build_oldflats, 'B02': build_shoprow, 'B03': build_tower}
def _qa(kid, n):
    q = qa(KITS[kid]); q['floors'] = n
    q['parts_tris'] = {o.name.split('_', 1)[1]: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in KITS[kid].objs}
    q['sign_m'] = {k: v for k, v in SIGN_SIZE.items() if k.split('/')[0] == kid}
    return q

def build_all(batch=1):
    clear(); out = {}
    if batch == 2:
        for kid, fn, n in BATCH2:
            fn(kid); marker(kid); out[kid] = _qa(kid, n)
        return out
    for t in ('B01', 'B02', 'B03'):
        for sfx, n in zip('abc', HEIGHTS[t]):
            kid = t + sfx; BUILDERS[t](kid, n); marker(kid)
            out[kid] = _qa(kid, n)
    return out

def export_fbx(path, step=30.0):
    """Studio import: Scale Factor 4 (like landmarks), Insert Using Scene Position on, Anchored on.
    Blender (x, y, z) arrives as Roblox (-x, z, y). The pieces stand in a row, step m apart (30 for batch 1, 40 for batch 2), each with its own marker."""
    bpy.ops.object.select_all(action='DESELECT')
    for i, (k, K) in enumerate(KITS.items()):
        off = (i*step, 0, 0)
        for o in K.objs:
            o.hide_set(False); o.rotation_euler = (0, 0, 0); o.location = off; o.select_set(True)
        m = bpy.data.objects.get(k + '_Origin__ref'); m.location = off; m.select_set(True)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options='FBX_SCALE_ALL', global_scale=SCALE,
                             mesh_smooth_type='FACE', use_mesh_modifiers=True, axis_forward='-Z', axis_up='Y')
    return path

# ---------------- review renders (REF_ objects are never exported) ----------------
H = math.pi/2
def label(parent, text, loc, size, look='trim', rz=0.0):
    """Stand-in for the words Studio puts on with a SurfaceGui."""
    cu = bpy.data.curves.new('REF_txt', 'FONT'); cu.body = text; cu.size = size; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'
    cu.extrude = .005; cu.materials.append(mat(look))
    ob = bpy.data.objects.new('REF_txt', cu); coll('REF').objects.link(ob)
    ob.parent = parent; ob.location = loc; ob.rotation_euler = (math.pi/2, 0, rz)
    return ob

def inst(kid, loc, rz, paints=None, text=None, hide=()):
    """A review copy of a piece with its own paints, sign words and hidden optional parts."""
    for o in KITS[kid].objs:
        part = o.name.split('_')[1]
        if part in hide: continue
        c = o.copy(); c.name = 'REF_i_' + o.name; coll('REF').objects.link(c)
        c.location = loc; c.rotation_euler = (0, 0, rz); c.hide_render = False
        lk = o['look']
        if paints and lk in paints:
            c.data = o.data.copy(); c.data.materials[0] = mat(paints[lk])
        tx = text.get(part) if isinstance(text, dict) else (text if part == 'Sign' else None)
        if tx:
            xs = [v.co.x for v in o.data.vertices]; ys = [v.co.y for v in o.data.vertices]; zs = [v.co.z for v in o.data.vertices]
            side = max(xs) - min(xs) < max(ys) - min(ys)     # a board on a -x front (B05's Sign2)
            w, h = (max(ys) - min(ys)) if side else (max(xs) - min(xs)), max(zs) - min(zs)
            size = min(h*.62, w*.9 / (len(tx)*.62))
            if side: label(c, tx, (min(xs)-.012, (min(ys)+max(ys))/2, (min(zs)+max(zs))/2), size, rz=-math.pi/2)
            else: label(c, tx, ((min(xs)+max(xs))/2, min(ys)-.012, (min(zs)+max(zs))/2), size)

def side_row(side, y, seq):
    """Stand pieces shoulder to shoulder along one side of the road (side -1: x < 0), starting at y. Returns the end y."""
    for kid, paints, text, hide in seq:
        w = WIDTH[kid[:3]]; yc = y + w/2
        if kid == 'K03': copy('K03', (side*17.1, yc, 0), -side*H)
        else: inst(kid, (side*12.1, yc, .15), -side*H, paints, text, hide)
        y += w
    return y

def context(y0, y1, both=True, gap=None):
    """Road and sidewalks from the kit along y, lamps on the median. gap = (ya, yb), on the piece grid: a side street
    opens on the left there, so those pieces get no left sidewalk and no left kerb."""
    for b in (build_road, build_sidewalk, build_lamp, build_palm, build_apartment):
        if b.__name__ == 'build_road' and 'K01' in KITS: break
        b()
    for k in ('K01', 'K07', 'K04', 'K05', 'K03'):
        for o in KITS[k].objs: o.hide_render = True
    y = y0
    while y < y1:
        road = copy('K01', (0, y, 0))
        if gap and gap[0] <= y < gap[1]:
            for c in road:
                if '_Kerb__' in c.name:
                    c.data = c.data.copy(); bm = bmesh.new(); bm.from_mesh(c.data)
                    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x < -7.7], context='VERTS'); bm.to_mesh(c.data); bm.free()
        else: copy('K07', (-10.1, y, 0))
        if both: copy('K07', (10.1, y, 0))
        if int((y - y0) / 16) % 2 == 0: copy('K04', (0, y, .14))
        y += 16
    for o in bpy.data.collections['REF'].objects: o.hide_render = False
    ground(-300, 300, -300, 500, -.02, 'refground', 'REF_ground')

def hide_originals():
    for K in KITS.values():
        for o in K.objs: o.hide_render = True
    for o in bpy.data.objects:
        if o.name.endswith('_Origin__ref'): o.hide_render = True

def sun(deg):
    """Fix the review light in the world (deg about z) or hand it back to the camera (None), as the kit renders have it."""
    sh = setup_render() and bpy.context.scene.display.shading
    sh.use_world_space_lighting = deg is not None
    if deg is not None: sh.studiolight_rotate_z = math.radians(deg if deg <= 180 else deg - 360)

def P(wall=None, shut=None, awn=None, sign=None, shop=None, dome=None):
    d = {}
    for look, v in (('wallA', wall), ('wallB', wall), ('shutterA', shut), ('awnA', awn), ('signA', sign), ('shopA', shop), ('domeA', dome)):
        if v: d[look] = v
    return d

def render_type(name, t, rows, cam, tgt, lens=24):
    clear_refs(); hide_originals(); context(-48, 64, both=False)
    y = -WIDTH[t]*1.5 - 2.5
    for sfx, (paints, text, hide) in zip('abc', rows):
        side_row(-1, y, [(t + sfx, paints, text, hide)]); y += WIDTH[t] + 2.5
    taxi((-5.6, -3, 0)); dummy((-10.6, 4, .15), -H); dummy((-9.4, -9, .15), H)
    copy('K05', (-8.9, WIDTH[t]*.5 + 1.25, .15))
    shot(name, cam, tgt, lens=lens)

def render_street():
    clear_refs(); hide_originals(); context(-64, 260)
    S = SIGNS; no = ()
    left = [('B01b', P('paintochre', 'shuttergreen', sign='signgreen'), S[1], no),
            ('B02a', P('paintblue', 'shutterbrown', 'awnblue', 'signnavy2', 'awnblue'), S[0], no),
            ('B03a', P('paintbeige'), TOWER_SIGNS[1], no),
            ('B02c', P('paintsalmon', 'shuttergreen', 'awngreen', 'signgreen', 'awngreen'), S[10], ('Dish',)),
            ('K03', None, None, no),
            ('B01a', P('paintmint', 'shutterbrown', sign='signred'), S[3], ('AC',)),
            ('B02b', P('paintcream', 'shutterblue', 'awnorange', 'signblack', 'awnorange'), S[11], no),
            ('B03c', P('paintconcrete'), TOWER_SIGNS[0], no),
            ('B01c', P('paintsalmon', 'shutterteal', sign='signteal'), S[6], ('WashLine', 'Wash')),
            ('B02a', P('paintsand', 'shuttergreen', 'awnyellow', 'signred', 'awnyellow'), S[7], no),
            ('K03', None, None, no),
            ('B01b', P('paintblue', 'shutterbrown', sign='signnavy2'), S[9], ('Balcony', 'BalconyRail', 'WashLine', 'Wash')),
            ('B03b', P('paintpearl'), TOWER_SIGNS[3], no),
            ('B02c', P('paintochre', 'shutterteal', 'awnred', 'signred', 'awnred'), S[12], no),
            ('B01a', P('paintwhite', 'shutterblue', sign='signblack'), S[14], no)]
    right = [('B02b', P('paintmint', 'shutterbrown', 'awnred', 'signred', 'awnred'), S[2], no),
             ('B01c', P('paintcream', 'shutterteal', sign='signnavy2'), S[4], no),
             ('B02a', P('paintterracotta', 'shuttergrey', 'awnyellow', 'signblack', 'signteal'), S[8], no),
             ('B03b', P('paintconcrete'), TOWER_SIGNS[2], no),
             ('B01a', P('paintsalmon', 'shuttergreen', sign='signgreen'), S[5], no),
             ('K03', None, None, no),
             ('B02c', P('paintblue', 'shutterblue', 'awnblue', 'signnavy2', 'awnblue'), S[13], no),
             ('B01b', P('paintsand', 'shuttergreen', sign='signred'), S[15], ('AC', 'Dish')),
             ('B03a', P('paintpearl'), TOWER_SIGNS[0], ('Shades',)),
             ('B02b', P('paintochre', 'shutterbrown', 'awngreen', 'signgreen', 'awngreen'), S[10], ('Balcony', 'BalconyRail')),
             ('B01c', P('paintmint', 'shutterbrown', sign='signteal'), S[0], no),
             ('K03', None, None, no),
             ('B03c', P('paintbeige'), TOWER_SIGNS[1], no),
             ('B02a', P('paintcream', 'shutterteal', 'awnorange', 'signred', 'awnorange'), S[3], no),
             ('B01b', P('paintterracotta', 'shuttergrey', sign='signblack'), S[6], no)]
    yl = side_row(-1, -58, left); yr = side_row(1, -54, right)
    for i, kid in enumerate(('B03c', 'B01c', 'K03', 'B03b', 'B01b')):   # closes the far end of the street
        x = -34 + i*15
        if kid == 'K03': copy('K03', (x, 215, 0), 0)
        else: inst(kid, (x, 210, .15), 0, P('paintsand'))
    for y in (-30, -2, 22, 58, 90, 130): copy('K05', (-8.9, y, .15))
    for y in (-16, 12, 40, 74, 112): copy('K05', (8.9, y, .15))
    for o in bpy.data.collections['REF'].objects:
        if not o.name.startswith('REF_txt'): o.hide_render = False
    taxi((4.3, -36, 0))
    dummy((-10.5, -24, .15), -H); dummy((10.2, -20, .15), H); dummy((-9.6, -8, .15), 0)
    sun(270)   # sun from behind on the right: lights the left fronts, soft shade on the right
    bpy.context.scene.view_settings.exposure = .45
    shot('buildings_v1_D_street.jpg', (4.6, -47, 3.0), (0.5, 20, 6.5), lens=22)
    shot('buildings_v1_D2_street_left.jpg', (4.5, -40, 3.0), (-14, -8, 7.5), lens=20)
    sun(None); bpy.context.scene.view_settings.exposure = 0

def render_all():
    bpy.context.scene.render.image_settings.quality = 88
    S = SIGNS
    render_type('buildings_v1_A_oldflats.jpg', 'B01',
                [(P('paintochre', 'shuttergreen', sign='signgreen'), S[1], ()),
                 (P('paintsalmon', 'shutterteal', sign='signnavy2'), S[3], ()),
                 (P('paintblue', 'shutterbrown', sign='signred'), S[4], ())], (9, -31, 2.0), (-13, -1, 10.5), 20)
    render_type('buildings_v1_B_shoprow.jpg', 'B02',
                [(P('paintmint', 'shutterbrown', 'awnred', 'signred', 'awnred'), S[0], ()),
                 (P('paintcream', 'shutterblue', 'awnblue', 'signnavy2', 'awnblue'), S[2], ()),
                 (P('paintsalmon', 'shuttergreen', 'awngreen', 'signgreen', 'awngreen'), S[10], ())], (8, -24, 2.2), (-12.5, 1, 6), 24)
    render_type('buildings_v1_C_tower.jpg', 'B03',
                [(P('paintconcrete'), TOWER_SIGNS[0], ()), (P('paintbeige'), TOWER_SIGNS[1], ()),
                 (P('paintpearl'), TOWER_SIGNS[3], ())], (14, -54, 2.0), (-14, -2, 25), 20)
    render_street()
    return 'rendered'

# ---------------- batch 2 review renders ----------------
def need_batch1():
    """The street picture mixes in batch 1 (built after the export, so it never reaches buildings_v2.fbx)."""
    for t in ('B01', 'B02', 'B03'):
        for sfx, n in zip('abc', HEIGHTS[t]):
            if t + sfx not in KITS: BUILDERS[t](t + sfx, n)

def show_refs():
    for o in bpy.data.collections['REF'].objects:
        if not o.name.startswith('REF_txt'): o.hide_render = False

def junction(yc, n=3):
    """A side street leaving the left side of the main road at yc (lay the main road there with context(gap=))."""
    for i in range(n): copy('K01', (-16.1 - 16*i, yc, 0), H)
    for s in (-1, 1):
        bm = bmesh.new(); box(bm, -8.1 - 16*n, -8.1, yc + min(s*8.1, s*16), yc + max(s*8.1, s*16), -.2, .15)
        ref_obj('REF_sidepave', bm, 'paving')
    show_refs()

def render_one(name, kid, paints, text, cam, tgt, lens=20):
    clear_refs(); hide_originals(); context(-48, 64, both=False)
    w = WIDTH[kid]
    side_row(-1, -w/2, [(kid, paints, text, ())])
    taxi((-5.6, -w/2 - 2, 0)); dummy((-10.6, 3, .15), -H); dummy((-9.4, -6, .15), H)
    copy('K05', (-8.9, w/2 + 2, .15)); show_refs()
    shot(name, cam, tgt, lens=lens)

def render_batch2():
    bpy.context.scene.render.image_settings.quality = 88
    S, T = SIGNS, TOWER_SIGNS
    need_batch1()
    render_one('buildings_v2_A_hotel.jpg', 'B04', P('paintcream', awn='awnred', sign='signnavy2'), T[4], (20, -20, 2.0), (-14, -1, 13.5), 20)
    render_one('buildings_v2_C_mosque.jpg', 'B06', P('paintcream', dome='domegreen'), None, (20, -18, 2.0), (-17, -1, 14.5), 20)
    render_one('buildings_v2_D_church.jpg', 'B07', P('paintsand'), None, (12, -30, 2.0), (-17, 1, 12), 20)
    corner = ('B05', P('paintochre', 'shuttergreen', sign='signnavy2', shop='signteal', dome='domeverdigris'), {'Sign': S[1], 'Sign2': S[9]}, ())
    # B: the dome corner where a side street meets the main road
    clear_refs(); hide_originals(); context(-48, 96, both=False, gap=(-8, 24)); junction(8)
    side_row(-1, -28, [('B02b', P('paintmint', 'shutterbrown', 'awnred', 'signred', 'awnred'), S[0], ()),
                       ('B01a', P('paintsalmon', 'shuttergreen', sign='signgreen'), S[4], ())])
    side_row(-1, 24, [corner, ('B01b', P('paintblue', 'shutterbrown', sign='signred'), S[3], ()),
                      ('B02c', P('paintcream', 'shutterblue', 'awnblue', 'signnavy2', 'awnblue'), S[2], ())])
    inst('B02b', (-30.1, 24, .15), 0, P('paintsand', 'shutterteal', 'awngreen', 'signgreen', 'awngreen'), S[10])
    inst('B01a', (-40.1, 24, .15), 0, P('paintwhite', 'shutterblue', sign='signblack'), S[14])
    taxi((4.3, 2, 0)); dummy((-10.5, 22, .15), H); dummy((-14, 21.5, .15), 0)
    copy('K05', (-8.9, 44, .15)); show_refs()
    shot('buildings_v2_B_domecorner.jpg', (7, -9, 2.4), (-15, 27, 10.5), lens=20)
    # E: chase-camera street mixing both batches; a side street at y 24..56 with the dome corner beyond it
    clear_refs(); hide_originals(); context(-64, 260, gap=(24, 56)); junction(40)
    no = ()
    left = [('B04', P('paintcream', awn='awnred', sign='signnavy2'), T[4], no),
            ('B02b', P('paintblue', 'shutterbrown', 'awnblue', 'signnavy2', 'awnblue'), S[0], no),
            ('B06', P('paintcream', dome='domegreen'), None, no),
            ('B01a', P('paintsalmon', 'shuttergreen', sign='signgreen'), S[3], no),
            ('B03a', P('paintbeige'), T[1], no),
            ('B02c', P('paintmint', 'shutterbrown', 'awnorange', 'signblack', 'awnorange'), S[11], no)]
    left2 = [corner, ('B01c', P('paintblue', 'shutterbrown', sign='signred'), S[6], no), ('K03', None, None, no),
             ('B02a', P('paintsand', 'shuttergreen', 'awnyellow', 'signred', 'awnyellow'), S[7], no),
             ('B03b', P('paintpearl'), T[3], no), ('B01b', P('paintmint', 'shutterbrown', sign='signteal'), S[9], no),
             ('B07', P('paintwhite'), None, no), ('B02c', P('paintochre', 'shutterteal', 'awnred', 'signred', 'awnred'), S[12], no),
             ('B03c', P('paintconcrete'), T[0], no), ('B01a', P('paintwhite', 'shutterblue', sign='signblack'), S[14], no)]
    right = [('B01b', P('paintsand', 'shuttergreen', sign='signred'), S[15], no),
             ('B02c', P('paintterracotta', 'shuttergrey', 'awnyellow', 'signblack', 'signteal'), S[8], no),
             ('B07', P('paintsand'), None, no),
             ('B02a', P('paintmint', 'shutterbrown', 'awnred', 'signred', 'awnred'), S[2], no),
             ('B03b', P('paintconcrete'), T[2], no), ('K03', None, None, no),
             ('B01a', P('paintochre', 'shuttergreen', sign='signgreen'), S[5], no),
             ('B04', P('paintsalmon', awn='awngreen', sign='signgreen'), T[5], no),
             ('B02b', P('paintcream', 'shutterblue', 'awnblue', 'signnavy2', 'awnblue'), S[13], no),
             ('B01c', P('paintmint', 'shutterbrown', sign='signteal'), S[0], no),
             ('B06', P('paintsand', dome='domecopper'), None, no),
             ('B03c', P('paintbeige'), T[1], no), ('B02a', P('paintcream', 'shutterteal', 'awnorange', 'signred', 'awnorange'), S[3], no),
             ('B01b', P('paintterracotta', 'shuttergrey', sign='signblack'), S[6], no), ('K03', None, None, no)]
    side_row(-1, 24 - sum(WIDTH[k[0][:3]] for k in left), left); side_row(-1, 56, left2); side_row(1, -54, right)
    for i, kid in enumerate(('B03c', 'B01c', 'K03', 'B03b', 'B01b')):
        x = -34 + i*15
        if kid == 'K03': copy('K03', (x, 235, 0), 0)
        else: inst(kid, (x, 230, .15), 0, P('paintsand'))
    for y in (-33, 3, 20, 74, 100, 130): copy('K05', (-8.9, y, .15))
    for y in (-16, 12, 40, 74, 112): copy('K05', (8.9, y, .15))
    show_refs()
    taxi((4.3, -48, 0))
    dummy((-10.5, -24, .15), -H); dummy((10.2, -20, .15), H); dummy((-9.6, -8, .15), 0)
    sun(270); bpy.context.scene.view_settings.exposure = .45
    shot('buildings_v2_E_street.jpg', (4.6, -59, 3.0), (0.2, 8, 9.0), lens=22)
    shot('buildings_v2_E2_junction.jpg', (5.5, 14, 3.0), (-16, 62, 9), lens=22)
    sun(None); bpy.context.scene.view_settings.exposure = 0
    return 'rendered'

if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['build']
    import json, os
    batch = 2 if 'batch2' in args else 1
    res = build_all(batch)
    for k, q in res.items():
        print('QA %s floors=%d tris=%d parts=%d size_m=%s lo=%s hi=%s pen=%s bad=%s sign=%s' % (
            k, q['floors'], q['tris'], q['parts'], [round(h - l, 2) for l, h in zip(q['lo'], q['hi'])], q['lo'], q['hi'], q['pen'], q['bad_names'], q['sign_m']))
        if 'parts' in args: print('   ', json.dumps(q['parts_tris']))
    if 'export' in args:   # before the render, which adds kit context pieces
        stem = OUT + 'buildings_v%d' % batch
        print(export_fbx(stem + '.fbx', 30.0 if batch == 1 else 40.0))
        bpy.ops.wm.save_as_mainfile(filepath=stem + '.blend')
        if os.path.exists(stem + '.blend1'): os.remove(stem + '.blend1')
    if 'render' in args: print(render_all() if batch == 1 else render_batch2())
