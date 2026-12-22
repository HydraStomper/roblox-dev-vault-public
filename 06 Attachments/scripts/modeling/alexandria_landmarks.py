"""Alexandria slice landmarks, in the approved car look (same helpers, colours and QA as alexandria_city_kit.py).
Run headless:  blender -b --python alexandria_landmarks.py -- [build|render|export]
Units: metres, +z up, export 4.0 studs per metre. Same naming as the kit: <ID>_<Part>__<look>, one shared origin per piece,
plus a marker cube <ID>_Origin__ref at the origin for ImportCityKit.
  L01 Fort         the Citadel of Qaitbay, our own simplified take: curtain wall, round corner towers, keep, minaret.
                   Origin: centre of the gate's threshold (front wall face, ground level). Gate faces +y, toward the causeway.
  L02 Causeway     50 m dyke from the promenade to the fort gate, deck at road level. Origin: deck centre of the shore end;
                   runs toward -y (to the fort).
  L03 TunnelMouth  stone portal where the road leaves the map. Origin: road centre on the portal face, ground level.
                   The road runs along y and enters the tunnel toward +y. The sea side is +x (kit convention).
"""
import bpy, bmesh, math, os, sys
from mathutils import Vector

KIT = "C:<vault>/06 Attachments/scripts/modeling/alexandria_city_kit.py"
exec(open(KIT).read(), globals())  # box, obox, zprism, lathe_z, sweep, bar, Kit, qa, dummy, taxi, shot, ...

COL.update({
    'fortstone': ((0.66, 0.55, 0.38), 0.0, 0.8),   # warm limestone, a touch deeper than the apartment walls
    'fortshade': ((0.48, 0.39, 0.27), 0.0, 0.8),   # bands, window surrounds
    'rock': ((0.20, 0.19, 0.18), 0.0, 0.9),
    'archdark': ((0.025, 0.022, 0.02), 0.0, 0.9),  # window and arch openings
    'tunnelin': ((0.018, 0.018, 0.02), 0.0, 0.9),
    'gatewood': ((0.30, 0.17, 0.08), 0.0, 0.6),
    'glasspane': ((0.30, 0.50, 0.58), 0.0, 0.10),  # see-through in Studio (ImportCityKit sets it half transparent)
    'floortile': ((0.80, 0.81, 0.83), 0.0, 0.3),
    'concrete': ((0.50, 0.50, 0.48), 0.0, 0.8),
})

# ---------------- extra helpers ----------------
def arch(x0, x1, z0, zs, n=10):
    """Outline of a round-topped opening (x, z), counter-clockwise: straight sides from z0 to zs, a half circle on top."""
    r = (x1 - x0) / 2; cx = (x0 + x1) / 2
    pts = [(x0, z0), (x1, z0), (x1, zs)]
    for i in range(1, n):
        a = math.pi * i / n
        pts.append((cx + r*math.cos(a), zs + r*math.sin(a)))
    pts.append((x0, zs))
    return pts

def face_prism(bm, origin, right, normal, outline, d0, d1):
    """Extrude a 2D outline (u along `right`, v up +z) between offsets d0 and d1 along `normal`."""
    o, r, n, up = Vector(origin), Vector(right), Vector(normal), Vector((0, 0, 1))
    a = [bm.verts.new(o + r*u + up*v + n*d0) for u, v in outline]
    b = [bm.verts.new(o + r*u + up*v + n*d1) for u, v in outline]
    k = len(outline)
    for i in range(k):
        j = (i+1) % k; bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(a); bm.faces.new(b)

def window(K, origin, right, normal, x0, x1, z0, zs, frame=.18):
    """Arched window on a flat face: a darker stone surround with the dark opening on top of it, both touching the face."""
    s = arch(x0 - frame, x1 + frame, z0 - frame, zs)
    face_prism(K('Surrounds', 'fortshade'), origin, right, normal, s, 0, .02)
    face_prism(K('Openings', 'archdark'), origin, right, normal, arch(x0, x1, z0, zs), .02, .045)

def merlons_x(bm, x0, x1, y0, y1, z, w=.8, h=1.0, gap=.8):
    n = max(1, int((x1 - x0 + gap) / (w + gap)))
    pad = ((x1 - x0) - (n*w + (n-1)*gap)) / 2
    for i in range(n):
        a = x0 + pad + i*(w + gap); box(bm, a, a+w, y0, y1, z, z+h, .02, 1)

def merlons_y(bm, x0, x1, y0, y1, z, w=.8, h=1.0, gap=.8):
    n = max(1, int((y1 - y0 + gap) / (w + gap)))
    pad = ((y1 - y0) - (n*w + (n-1)*gap)) / 2
    for i in range(n):
        a = y0 + pad + i*(w + gap); box(bm, x0, x1, a, a+w, z, z+h, .02, 1)

def merlons_ring(bm, cx, cy, r, z, n, w=.8, h=1.0, d=.6):
    for k in range(n):
        a = 2*math.pi*(k + .5)/n
        rad = Vector((math.cos(a), math.sin(a), 0)); tan = Vector((-math.sin(a), math.cos(a), 0))
        c = Vector((cx, cy, z + h/2)) + rad*(r - d/2)
        obox(bm, c, tan*(w/2), rad*(d/2), Vector((0, 0, h/2)))

def tower(bm, cx, cy, r, h, n=24):
    """Round tower with a slight batter at the foot."""
    lathe_z(bm, [(r*1.07, 0), (r*1.03, 1.2), (r, 2.4), (r, h)], cx, cy, n)

def marker(kid):
    bm = bmesh.new(); box(bm, -.05, .05, -.05, .05, 0, .1)
    nm = kid + '_Origin__ref'
    me = bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(nm, me); coll(kid + '_marker').objects.link(ob); me.materials.append(mat('ref'))
    return ob

# ---------------- L01 Fort ----------------
FW, FD = 22.0, 22.0      # half width (x) and half depth (y) of the curtain wall's outer face
WALL_T, WALL_H = 2.4, 8.0
def build_fort():
    K = Kit('L01', 'Fort')
    S = K('Walls', 'fortstone', 40)
    yc = -FD  # the whole fort is built around (0, yc); the gate's outer face is at y = 0
    # rock island the fort stands on
    rk = K('Rock', 'rock', 30)
    pts = []
    for i in range(16):
        a = 2*math.pi*i/16; rr = (FW + 4.5) * (1.0 + .06*math.sin(i*2.3) + .04*math.cos(i*5.1))
        pts.append((rr*math.cos(a), yc + rr*math.sin(a)))
    zprism(rk, pts, -4.0, 0)
    # courtyard floor (touches the inner wall faces)
    box(K('Courtyard', 'paving'), -FW + WALL_T, FW - WALL_T, yc - FD + WALL_T, yc + FD - WALL_T, 0, .06)
    # curtain walls with the walkway parapet
    box(S, -FW, FW, yc - FD, yc - FD + WALL_T, 0, WALL_H)                 # back (sea) wall
    box(S, -FW, -FW + WALL_T, yc - FD, yc + FD, 0, WALL_H)                # sides
    box(S, FW - WALL_T, FW, yc - FD, yc + FD, 0, WALL_H)
    GH = 3.2  # half width of the gate block
    box(S, -FW, -GH, -WALL_T, 0, 0, WALL_H); box(S, GH, FW, -WALL_T, 0, 0, WALL_H)   # front wall either side of the gate
    cr = K('Crenels', 'fortstone', 40)
    # crenels and bands stop short of the round towers so nothing cuts into them
    merlons_x(cr, -FW + 4.0, -GH - 3.5, -.7, 0, WALL_H); merlons_x(cr, GH + 3.5, FW - 4.0, -.7, 0, WALL_H)
    merlons_x(cr, -FW + 4.0, FW - 4.0, yc - FD, yc - FD + .7, WALL_H)
    merlons_y(cr, -FW, -FW + .7, yc - FD + 4.2, -5.2, WALL_H); merlons_y(cr, FW - .7, FW, yc - FD + 4.2, -5.2, WALL_H)
    band = K('Bands', 'fortshade')
    box(band, -FW + 3.8, -GH - 3.5, 0, .06, WALL_H - .5, WALL_H - .3); box(band, GH + 3.5, FW - 3.8, 0, .06, WALL_H - .5, WALL_H - .3)
    # corner towers
    TR, TH = 3.6, 10.5
    for sx in (-1, 1):
        for cy in (yc - FD, 0.0 - .0):
            cx = sx*FW; ty = cy if cy < -1 else -1.2
            tower(S, cx, ty, TR, TH)
            merlons_ring(cr, cx, ty, TR, TH, 12)
    # gate: two half-round towers flanking a tall arch
    for sx in (-1, 1):
        tower(S, sx*(GH + 1.2), -1.0, 2.2, 10.0, 20)
        merlons_ring(cr, sx*(GH + 1.2), -1.0, 2.2, 10.0, 8)
    box(S, -GH, GH, -WALL_T, 0, 0, 9.0)
    merlons_x(cr, -2.0, 2.0, -.7, 0, 9.0)  # the flanking towers start 2.2 from the middle
    o, rt, nm = (0, 0, 0), (1, 0, 0), (0, 1, 0)
    face_prism(K('Surrounds', 'fortshade'), o, rt, nm, arch(-2.05, 2.05, 0, 3.4), 0, .02)
    face_prism(K('Door', 'gatewood'), o, rt, nm, arch(-1.7, 1.7, 0, 3.4), .02, .06)
    st = K('Studs', 'iron')
    for x in (-1.15, -.4, .4, 1.15):
        for z in (.8, 1.8, 2.8):
            box(st, x - .06, x + .06, .06, .1, z - .06, z + .06)
    # windows in the outer walls (arrow-slit style)
    for x in (-15, -9, 9, 15):
        window(K, (x, 0, 0), rt, nm, -.25, .25, 3.0, 4.6, .14)
    for x in (-15, -9, -3, 3, 9, 15):
        window(K, (x, yc - FD, 0), (-1, 0, 0), (0, -1, 0), -.25, .25, 3.0, 4.6, .14)
    for y in (-34, -26, -18, -10):
        window(K, (-FW, y, 0), (0, -1, 0), (-1, 0, 0), -.25, .25, 3.0, 4.6, .14)
        window(K, (FW, y, 0), (0, 1, 0), (1, 0, 0), -.25, .25, 3.0, 4.6, .14)
    # the keep
    KW, KH = 9.0, 15.0
    ky = yc
    box(S, -KW, KW, ky - KW, ky + KW, 0, KH)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tower(S, sx*KW, ky + sy*KW, 2.4, KH + 2.0, 20)
            merlons_ring(cr, sx*KW, ky + sy*KW, 2.4, KH + 2.0, 8)
    merlons_x(cr, -KW + 2.6, KW - 2.6, ky + KW - .6, ky + KW, KH); merlons_x(cr, -KW + 2.6, KW - 2.6, ky - KW, ky - KW + .6, KH)
    merlons_y(cr, -KW, -KW + .6, ky - KW + 2.6, ky + KW - 2.6, KH); merlons_y(cr, KW - .6, KW, ky - KW + 2.6, ky + KW - 2.6, KH)
    box(band, -KW + 2.5, KW - 2.5, ky + KW, ky + KW + .06, 13.2, 13.45)
    # keep windows: two rows on every face, a big arched entrance on the front
    for side in range(4):
        a = side*math.pi/2
        nrm = Vector((math.sin(a), math.cos(a), 0)); rgt = Vector((math.cos(a), -math.sin(a), 0))
        org = Vector((0, ky, 0)) + nrm*KW
        for u in (-4.6, 0.0, 4.6):
            if side == 0 and u == 0.0:
                face_prism(K('Surrounds', 'fortshade'), org, rgt, nrm, arch(-1.7, 1.7, 0, 2.6), 0, .02)
                face_prism(K('Door', 'gatewood'), org, rgt, nrm, arch(-1.35, 1.35, 0, 2.6), .02, .06)
            else:
                window(K, org, rgt, nrm, u - .45, u + .45, 3.2, 5.0)
            window(K, org, rgt, nrm, u - .55, u + .55, 9.0, 11.2)
    # minaret on the keep roof
    my = ky + 3.0
    box(S, -1.6, 1.6, my - 1.6, my + 1.6, KH, KH + 3.0)
    oct8 = [(1.25*math.cos(2*math.pi*(i + .5)/8), my + 1.25*math.sin(2*math.pi*(i + .5)/8)) for i in range(8)]
    zprism(S, oct8, KH + 3.0, KH + 7.0)
    cap = K('Cap', 'stonecap', 40)
    lathe_z(cap, [(1.75, KH + 7.0), (1.75, KH + 7.3)], 0, my, 16)
    lathe_z(S, [(.85, KH + 7.3), (.85, KH + 9.6)], 0, my, 16)
    lathe_z(cap, [(1.15, KH + 9.6), (1.15, KH + 9.8), (.95, KH + 10.2), (.6, KH + 10.7), (.2, KH + 11.0), (.05, KH + 11.6)], 0, my, 16)
    objs = K.flush()
    return objs

# ---------------- L02 Causeway ----------------
def build_causeway():
    K = Kit('L02', 'Causeway')
    L, HW = 50.0, 5.0
    box(K('Deck', 'paving'), -HW, HW, -L, 0, -.3, .15)
    t = K('Tiles', 'tile')
    for x in (-HW + .3, HW - .6):
        box(t, x, x + .3, -L, 0, .15, .165)
    box(K('Embankment', 'stone'), -HW - .6, HW + .6, -L, 0, -4.0, -.3)
    rk = K('Rock', 'rock', 30)
    for i in range(10):
        y = -L + 2.5 + i*5
        for s in (-1, 1):
            x0 = s*(HW + .6); x1 = s*(HW + 2.2 + .5*math.sin(i*1.7))
            zprism(rk, [(min(x0, x1), y - 2.4), (max(x0, x1), y - 2.0), (max(x0, x1), y + 2.0), (min(x0, x1), y + 2.4)], -4.0, -1.4 + .3*math.cos(i*2.1))
    w, c = K('Parapet', 'stone'), K('Cap', 'stonecap')
    for s in (-1, 1):
        x0, x1 = (HW - .5, HW) if s > 0 else (-HW, -HW + .5)
        box(w, x0, x1, -L, 0, .15, .85)
        box(c, x0 - .06, x1 + .06, -L, 0, .85, .97, .02)
    return K.flush()

# ---------------- L03 Tunnel mouth ----------------
# v2 (2026-11-13, sea road widened, ROAD_KERB_OUT 10.125): opening 10.4 half width = 83.2 studs, crown still 25.6 studs high
# (v1: OW 8.3, OH 4.6, RISE 1.8, SEA 6.8, CITY 15.8). The headwall's outer ends did not move (OW + SEA and OW + CITY stay 15.1 and 24.1).
# v3 (2026-11-17, road +6 studs): OW 11.15 (89.2 studs), SEA 3.95, CITY 12.95, v2 was 10.4, 4.7, 13.7.
OW, OH, RISE = 11.15, 4.2, 2.2   # opening: half width, side height, arch rise (83.2 studs wide, 25.6 studs at the crown)
SEA, CITY = 3.95, 12.95      # how far the headwall runs past the opening on each side
HH, DEPTH = 25.0, 10.0     # headwall height (100 studs, as tall as the backdrop) and tunnel depth to the dark end wall
def build_tunnel(kid='L03', name='TunnelMouth'):
    K = Kit(kid, name)
    S = K('Headwall', 'stone', 40)
    x0, x1 = -OW - CITY, OW + SEA
    box(S, x0, -OW, 0, 1.6, 0, HH); box(S, OW, x1, 0, 1.6, 0, HH)        # either side of the opening
    # the opening: straight sides to OH, then a shallow stone arch rising RISE to the crown
    R = (OW*OW + RISE*RISE) / (2*RISE); zc = OH + RISE - R; N = 16
    def arc(rad):
        a0 = math.asin(OW / R)
        return [(rad*math.sin(-a0 + 2*a0*i/N), zc + rad*math.cos(-a0 + 2*a0*i/N)) for i in range(N + 1)]
    inner, rt, nm = arc(R), (1, 0, 0), (0, 1, 0)
    for (ax, az), (bx, bz) in zip(inner, inner[1:]):   # wall above the arch, one column per arch segment
        face_prism(S, (0, 0, 0), rt, nm, [(ax, az), (bx, bz), (bx, HH), (ax, HH)], 0, 1.6)
    crown = OH + RISE
    # inside: walls, a ceiling above the crown, and a black end wall so the tunnel reads deep
    tin = K('Inside', 'tunnelin')
    box(tin, -OW - .5, -OW, 1.6, DEPTH, 0, crown + .4); box(tin, OW, OW + .5, 1.6, DEPTH, 0, crown + .4)
    box(tin, -OW - .5, OW + .5, 1.6, DEPTH, crown + .4, crown + .9)
    box(K('EndWall', 'archdark'), -OW - .5, OW + .5, DEPTH, DEPTH + .5, 0, crown + .9)
    ln = K('Lights', 'lens')
    for y in (3.0, 5.5, 8.0):
        box(ln, -.6, .6, y - .15, y + .15, crown + .35, crown + .4)
    # face details: a stone ring round the opening, hazard stripes over the crown, bands, pilasters, cornice
    cp = K('Frame', 'stonecap', 40)
    box(cp, -OW - .9, -OW, -.25, 0, 0, OH); box(cp, OW, OW + .9, -.25, 0, 0, OH)
    outer = arc(R + .9)
    a0 = math.asin(OW / R)
    outer[0] = (-OW - .9, OH); outer[-1] = (OW + .9, OH)  # the ring's ends sit square on the side pieces
    for (ax, az), (bx, bz), (cx, cz), (dx, dz) in zip(inner, inner[1:], outer[1:], outer):
        face_prism(cp, (0, -.25, 0), rt, nm, [(ax, az), (bx, bz), (cx, cz), (dx, dz)], 0, .25)
    n = 12; w = 7.2 / n
    for i in range(n):
        a = -3.6 + i*w
        box(K('Stripes', 'kerbyellow' if i % 2 == 0 else 'kerbblack'), a, a + w, -.06, 0, crown + 1.25, crown + 1.85)
    bd = K('Bands', 'stonecap', 40)   # bands, pilasters and cornice are one part, so where they cross is hidden inside it
    for z in (9.0, 16.5):
        box(bd, x0, x1, -.12, 0, z, z + .3)
    box(bd, x0 - .15, x1 + .15, -.45, 0, HH - .6, HH)
    for xp in (-OW - 4.5, -OW - 11.0, OW + 2.75):
        box(bd, xp - .7, xp + .7, -.35, 0, .6, HH - .6)
    # a darker base course along the side walls, kerb height; the pilasters stand on it
    pl = K('Plinth', 'plinth')
    box(pl, x0, -OW - .9, -.35, 0, 0, .6); box(pl, OW + .9, x1, -.35, 0, 0, .6)
    return K.flush()

# ---------------- run ----------------
def build_tunnel_east():
    """L04: L03 mirrored left to right, for the east end where the sea is on the other side of the road."""
    from mathutils import Matrix
    objs = build_tunnel('L04', 'TunnelMouthEast')
    for o in objs:
        o.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
        o.data.flip_normals()  # a mirror turns every face inside out
    return objs

# ---------------- batch 2: Raml Station square, bus stop ----------------
def circle(cx, cz, r, n=24):
    return [(cx + r*math.cos(2*math.pi*i/n), cz + r*math.sin(2*math.pi*i/n)) for i in range(n)]

def clock(K, origin, right, normal, cz, r=1.1, hour=10, minute=2):
    """A clock face on a flat wall: iron ring, white face, two hands, stacked so each only touches the one below."""
    face_prism(K('ClockRing', 'iron'), origin, right, normal, circle(0, cz, r + .12), 0, .04)
    face_prism(K('ClockFace', 'trim'), origin, right, normal, circle(0, cz, r), .04, .07)
    for ang, L, w in ((math.radians(90 - 30*hour - minute*.5), r*.55, .07), (math.radians(90 - 30*minute), r*.82, .05)):
        d = (math.cos(ang), math.sin(ang)); p = (-d[1]*w, d[0]*w)
        face_prism(K('ClockHands', 'iron'), origin, right, normal,
                   [(p[0], cz + p[1]), (-p[0], cz - p[1]), (d[0]*L - p[0], cz + d[1]*L - p[1]), (d[0]*L + p[0], cz + d[1]*L + p[1])], .07, .09)

def pyramid(bm, x0, x1, y0, y1, z0, z1):
    cx, cy = (x0 + x1)/2, (y0 + y1)/2
    b = [bm.verts.new(v) for v in ((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0))]
    t = bm.verts.new((cx, cy, z1))
    for i in range(4): bm.faces.new((b[i], b[(i+1) % 4], t))
    bm.faces.new(list(reversed(b)))

SL, SD = 16.0, 5.75   # station half length (x) and depth (the front face is y = 0, the back y = SD)
def build_station():
    """L05: Raml Station front with its clock tower. Origin: middle of the front face, ground level; front faces -y."""
    K = Kit('L05', 'RamlStation')
    W = K('Walls', 'wall', 40)
    box(W, -SL, SL, 0, SD, 0, 9.6)
    box(W, -2.2, 2.2, -1.0, 0, 0, 15.5)          # the tower stands half out of the front
    box(W, -2.2, 2.2, 0, 4.0, 9.6, 15.5)          # and rises above the roof
    tr = K('Trim', 'trim', 40)
    o, rt, nm = (0, 0, 0), (-1, 0, 0), (0, -1, 0)  # the front face, seen from the road: right is -x, out is -y
    # ground floor: an arcade of 4 bays each side of the tower; the two nearest the tower are doors
    for s in (-1, 1):
        for k in range(4):
            cx = s*(3.8 + 3.2*k); u = -cx
            door = k < 2
            face_prism(K('Surrounds', 'trim'), o, rt, nm, arch(u - 1.05, u + 1.05, 0 if door else .45, 2.9), 0, .03)
            face_prism(K('Doors' if door else 'Windows', 'archdark' if door else 'glass'), o, rt, nm,
                       arch(u - .85, u + .85, 0 if door else .6, 2.9), .03, .06)
            # first floor window with a little cornice over it
            face_prism(K('Surrounds', 'trim'), o, rt, nm, [(u - .75, 5.4), (u + .75, 5.4), (u + .75, 7.6), (u - .75, 7.6)], 0, .03)
            face_prism(K('Windows', 'glass'), o, rt, nm, [(u - .58, 5.55), (u + .58, 5.55), (u + .58, 7.45), (u - .58, 7.45)], .03, .06)
            box(tr, cx - .9, cx + .9, -.18, 0, 7.75, 7.95, .02)
        for k in range(1, 4):  # pilasters between the bays
            px = s*(5.4 + 3.2*(k - 1))
            box(tr, px - .25, px + .25, -.12, 0, .6, 4.6)
        x0, x1 = (2.2, SL) if s > 0 else (-SL, -2.2)
        box(tr, x0, x1, -.18, 0, 4.6, 4.85, .02)                                    # string course
        box(tr, x0, x1, -.35, 0, 8.4, 8.8, .03)                                     # cornice
    # tower front: the main entrance, the name board (text goes on in Studio), a tall window, the clock
    to = (0, -1.0, 0)
    face_prism(K('Surrounds', 'trim'), to, rt, nm, arch(-1.45, 1.45, 0, 2.9), 0, .03)
    face_prism(K('Doors', 'archdark'), to, rt, nm, arch(-1.2, 1.2, 0, 2.9), .03, .06)
    box(K('Sign', 'signnavy'), -1.9, 1.9, -1.06, -1.0, 4.75, 5.55)
    sb = K('SignBorder', 'kerbyellow')
    box(sb, -1.94, 1.94, -1.08, -1.0, 5.55, 5.6); box(sb, -1.94, 1.94, -1.08, -1.0, 4.7, 4.75)
    box(sb, -1.94, -1.9, -1.08, -1.0, 4.75, 5.55); box(sb, 1.9, 1.94, -1.08, -1.0, 4.75, 5.55)
    face_prism(K('Surrounds', 'trim'), to, rt, nm, arch(-.6, .6, 6.6, 10.6), 0, .03)
    face_prism(K('Windows', 'glass'), to, rt, nm, arch(-.45, .45, 6.75, 10.6), .03, .06)
    tb = K('TowerBands', 'trim', 40)   # one part, so the band's corners meet inside it
    box(tb, -2.45, 2.45, -1.25, 4.25, 12.6, 12.85, .02)
    clock(K, to, rt, nm, 14.2)
    for s in (-1, 1):
        so, srt, snm = (s*2.2, 1.5, 0), (0, s, 0), (s, 0, 0)
        face_prism(K('Surrounds', 'trim'), so, srt, snm, arch(-.5, .5, 10.0, 11.6), 0, .03)
        face_prism(K('Windows', 'glass'), so, srt, snm, arch(-.36, .36, 10.12, 11.6), .03, .06)
        clock(K, so, srt, snm, 14.2)
    # top: cornice, lantern, teal pyramid roof, flag pole
    box(tb, -2.5, 2.5, -1.3, 4.3, 15.5, 15.9, .03)
    box(W, -1.8, 1.8, -.6, 3.6, 15.9, 16.9)
    box(tb, -2.0, 2.0, -.8, 3.8, 16.9, 17.1, .02)
    pyramid(K('Roof', 'shutter', 30), -2.0, 2.0, -.8, 3.8, 17.1, 19.2)
    bar(K('Pole', 'iron'), (0, 1.5, 19.2), (0, 1.5, 20.6), .04, 8)   # stands on the roof's tip
    # roof: a parapet cap and the flat roof deck
    box(tr, -SL, -2.2, -.35, .4, 9.6, 9.75); box(tr, 2.2, SL, -.35, .4, 9.6, 9.75)
    rd = K('RoofDeck', 'roofdeck')
    box(rd, -SL + .4, -2.2, .4, SD - .4, 9.6, 9.65); box(rd, 2.2, SL - .4, .4, SD - .4, 9.6, 9.65)
    box(rd, -2.2, 2.2, 4.0, SD - .4, 9.6, 9.65)
    pl = K('Plinth', 'stonecap')
    box(pl, -SL, -2.2, -.08, 0, 0, .45); box(pl, 2.2, SL, -.08, 0, 0, .45)
    return K.flush()

def build_plaza():
    """L06: the square in front of the station, one per road piece: 5.9 m deep (from the sidewalk to just under the
    station front), 16 m long, the same paving and tiles as the sidewalk. Origin: centre, ground level."""
    K = Kit('L06', 'Plaza')
    paving(K, -2.95, 2.95)
    return K.flush()

def build_busstop():
    """L07: bus shelter for the sidewalk. Origin: middle of the front edge, at sidewalk level; front faces -y."""
    K = Kit('L07', 'BusStop')
    ir = K('Frame', 'iron', 40)
    for x in (-2.0, 2.0):
        for y in (.1, 1.45):
            bar(ir, (x, y, 0), (x, y, 2.5), .05, 8)
    box(K('Roof', 'railteal', 30), -2.25, 2.25, -.25, 1.7, 2.5, 2.66, .03)
    box(K('RoofEdge', 'kerbyellow'), -2.25, 2.25, -.29, -.25, 2.51, 2.65)
    gl = K('Glass', 'glasspane')
    box(gl, -1.95, 1.95, 1.43, 1.47, .3, 2.3)       # back pane
    box(gl, 1.955, 1.995, .16, 1.39, .3, 2.3)        # one side pane, between the two posts on the right
    fr = K('PaneFrames', 'iron', 40)
    box(fr, -1.95, 1.95, 1.42, 1.48, 2.3, 2.36); box(fr, -1.95, 1.95, 1.42, 1.48, .24, .3)
    box(fr, 1.95, 2.0, .16, 1.39, 2.3, 2.36); box(fr, 1.95, 2.0, .16, 1.39, .24, .3)
    # bench on two legs in front of the back pane
    box(K('Bench', 'benchwood'), -1.5, 1.5, .95, 1.4, .45, .5, .01)
    lg = K('BenchLegs', 'iron')
    for x in (-1.2, 1.2): box(lg, x - .04, x + .04, 1.05, 1.3, 0, .45)
    # stop sign on its own pole beside the shelter
    bar(K('SignPole', 'iron'), (-2.6, .2, 0), (-2.6, .2, 2.62), .04, 8)
    so, srt, snm = (-2.6, .2 - .045, 0), (-1, 0, 0), (0, -1, 0)
    face_prism(K('SignRim', 'kerbblack'), so, srt, snm, circle(0, 2.95, .34), 0, .03)
    face_prism(K('SignFace', 'awnyellow'), so, srt, snm, circle(0, 2.95, .29), .03, .05)
    return K.flush()

# ---------------- batch 3: showroom, fuel station, rooftop billboard ----------------
def build_showroom():
    """L08: car showroom, glass front with mullions, navy fascia (name in Studio), taxi-check band, two turntables.
    32 m long (pieces 41 and 42), 10.2 m deep. Origin: middle of the front, ground level; front faces -y."""
    K = Kit('L08', 'Showroom')
    W = K('Walls', 'trim', 40)
    box(W, -16, 16, 9.8, 10.2, 0, 9.0); box(W, -16, -15.6, 0, 10.2, 0, 9.0); box(W, 15.6, 16, 0, 10.2, 0, 9.0)
    box(W, -16, 16, 0, 10.2, 8.2, 9.0)                      # roof slab
    box(W, -15.6, 15.6, 4.5, 9.8, 4.3, 4.6)                 # gallery floor at the back
    box(K('Floor', 'floortile'), -15.6, 15.6, 0, 9.8, 0, .15)
    box(K('Glass', 'glasspane'), -15.6, 15.6, 0, .06, .15, 8.2)
    m = K('Mullions', 'iron', 40)
    for k in range(1, 10):
        x = -15.6 + k*3.12; box(m, x - .05, x + .05, -.08, 0, 0, 6.8)
    box(m, -15.6, -3.12, -.08, 0, 3.0, 3.1); box(m, 3.12, 15.6, -.08, 0, 3.0, 3.1)
    box(m, -3.12, 3.12, -.08, 0, 2.6, 2.7)                  # door head over the two sliding doors
    box(K('Fascia', 'signnavy'), -16, 16, -.3, 0, 6.8, 8.2)
    fb = K('FasciaBorder', 'kerbyellow')
    box(fb, -16, 16, -.32, -.3, 8.08, 8.2); box(fb, -16, 16, -.32, -.3, 6.8, 6.92)
    n = 40; w = 32 / n
    for i in range(n):
        box(K('Checks', 'kerbyellow' if i % 2 == 0 else 'kerbblack'), -16 + i*w, -16 + (i+1)*w, -.3, 0, 8.2, 8.6)
    for cx in (-7.5, 7.5):  # turntables: a yellow ring under a white top
        lathe_z(K('TurntableRing', 'kerbyellow'), [(2.95, .15), (2.95, .25)], cx, 4.6, 32)
        lathe_z(K('Turntable', 'trim'), [(2.8, .25), (2.8, .38)], cx, 4.6, 32)
    ln = K('Lights', 'lens')
    for x in (-12, -6, 0, 6, 12):
        for y in (1.6, 3.4):
            box(ln, x - .5, x + .5, y - .25, y + .25, 8.15, 8.2)
    return K.flush()

def build_fuel():
    """L09: fuel station for one road piece (16 m): concrete forecourt at sidewalk level, canopy on four pillars,
    two pump islands, kiosk at the back, a FUEL sign by the road. Origin: middle of the front edge; front faces -y."""
    K = Kit('L09', 'FuelStation')
    box(K('Forecourt', 'concrete'), -8, 8, 0, 11.3, -.2, .15)
    ks = K('Kiosk', 'wall', 40)
    box(ks, -7.5, -1.0, 7.5, 11.3, .15, 3.6)
    ko, kr, kn = (0, 7.5, 0), (-1, 0, 0), (0, -1, 0)
    face_prism(K('KioskGlass', 'glass'), ko, kr, kn, [(3.2, .9), (6.8, .9), (6.8, 2.6), (3.2, 2.6)], 0, .04)
    face_prism(K('KioskDoor', 'wood'), ko, kr, kn, [(1.6, .15), (2.6, .15), (2.6, 2.4), (1.6, 2.4)], 0, .04)
    box(K('KioskSign', 'signnavy'), -7.5, -1.0, 7.42, 7.5, 2.85, 3.45)
    box(K('KioskRoof', 'trim'), -7.6, -.9, 7.4, 11.4, 3.6, 3.8)
    pl = K('Pillars', 'trim', 40)
    for x in (-5.5, 5.5):
        for y in (2.0, 6.0): box(pl, x - .2, x + .2, y - .2, y + .2, .15, 5.0)
    box(K('Canopy', 'railteal', 30), -7, 7, .8, 7.2, 5.0, 5.7)
    box(K('CanopyStripe', 'kerbyellow'), -7, 7, .74, .8, 5.25, 5.45)
    ln = K('Lights', 'lens')
    for x in (-2.5, 2.5):
        for y in (2.5, 5.5): box(ln, x - .4, x + .4, y - .4, y + .4, 4.95, 5.0)
    isl, body, pan, scr = K('Islands', 'stonecap'), K('Pumps', 'trim'), K('PumpPanels', 'railteal'), K('PumpScreens', 'archdark')
    hose = K('Hoses', 'iron')
    for sx in (-1, 1):
        box(isl, sx*1.5 if sx > 0 else -4.5, 4.5 if sx > 0 else -1.5, 3.5, 4.5, .15, .35, .02)
        cx = sx*3.0
        box(body, cx - .4, cx + .4, 3.75, 4.25, .35, 1.95, .02)
        box(pan, cx - .4, cx + .4, 3.73, 3.75, 1.2, 1.8)
        box(scr, cx - .25, cx + .25, 3.71, 3.73, 1.35, 1.65)
        sweep(hose, [(cx + .435, 4.0, 1.5), (cx + .55, 3.95, 1.25), (cx + .58, 3.9, .95)], .03, 6, ref=(0, 0, 1))  # starts on the pump's side
    box(K('TotemPole', 'trim'), 7.0, 7.3, .4, .7, .15, 3.2)
    box(K('TotemBoard', 'signnavy'), 6.45, 7.85, .38, .72, 3.2, 4.6)
    tb = K('TotemBorder', 'kerbyellow')
    box(tb, 6.45, 7.85, .36, .38, 4.48, 4.6); box(tb, 6.45, 7.85, .36, .38, 3.2, 3.32)
    return K.flush()

def build_billboard():
    """L10: rooftop billboard on steel legs with a catwalk and two lamps. The ad goes on in Studio (text on the
    white face). Origin: middle of the legs' line, roof level; the face looks toward -y."""
    K = Kit('L10', 'Billboard')
    ir = K('Steel', 'iron', 40)
    for x in (-3.2, 0.0, 3.2): box(ir, x - .1, x + .1, .2, .4, 0, 2.0)
    box(ir, -4.2, 4.2, -.7, .2, 1.9, 2.0)                    # catwalk
    box(ir, -4.2, 4.2, .2, .4, 2.0, 6.2)                     # frame behind the face
    for x in (-3.2, 3.2): bar(ir, (x, .46, 4.0), (x, 2.2, .05), .05, 8)   # back braces, ending on the roof
    rl = K('Railing', 'iron')
    for x in (-4.15, 0.0, 4.15): bar(rl, (x, -.65, 2.0), (x, -.65, 2.9), .025, 6)
    bar(rl, (-4.15, -.65, 2.9), (4.15, -.65, 2.9), .025, 6)
    box(K('Face', 'trim'), -4.0, 4.0, .17, .2, 2.2, 6.0)
    for x in (-2.2, 2.2):
        box(ir, x - .04, x + .04, -.8, .3, 6.2, 6.28)
        box(K('Lamps', 'lens'), x - .25, x + .25, -1.0, -.6, 6.06, 6.2)
    return K.flush()

BATCHES = {1: (build_fort, build_causeway, build_tunnel, build_tunnel_east), 2: (build_station, build_plaza, build_busstop),
           3: (build_showroom, build_fuel, build_billboard)}

def build_all(batch=1):
    clear()
    for f in BATCHES[batch]: f()
    for kid in KITS: marker(kid)
    return {k: qa(K) for k, K in KITS.items()}

def render_batch2():
    """Station square on a stretch of street, figures and the taxi for scale; then the bus stop."""
    clear_refs()
    for o in bpy.data.objects:
        if o.name.endswith('_Origin__ref'): o.hide_render = True
    H = math.pi/2
    road, side, palm = build_road(), build_sidewalk(), build_palm()  # kit context (K01, K07, K05), never exported
    for o in road + side + palm: o.hide_render = True
    for y in (-24, -8, 8, 24, 40):
        copy('K01', (0, y, 0)); copy('K07', (-10.1, y, 0))
    for y in (-8, 8): copy('L06', (-15.05, y, 0))
    for o in KITS['L06'].objs: o.hide_render = True
    for o in KITS['L05'].objs: o.location = (-17.55, 0, 0); o.rotation_euler = (0, 0, H)
    for o in KITS['L07'].objs: o.location = (-8.35, 30, .15); o.rotation_euler = (0, 0, H)
    copy('K05', (-13.2, -10, .15)); copy('K05', (-13.2, 10, .15))
    for o in bpy.data.collections['REF'].objects: o.hide_render = False  # copies inherit the originals' hidden flag
    ground(-60, 60, -60, 70, -.2, 'refground', 'REF_ground')
    dummy((-14.5, -2.5, .15), H); dummy((-11, 3, .15), -H); dummy((-9.5, 30.5, .15), H)
    taxi((2.55, -14, 0))
    shot('landmark_raml_view_2026-11-12.jpg', (16, -30, 6), (-14, 2, 6), lens=26)
    shot('landmark_raml_front_2026-11-12.jpg', (8, 0, 3.5), (-17, 0, 9), lens=24)
    shot('landmark_busstop_2026-11-12.jpg', (-1.5, 22.5, 2.2), (-9.3, 30, 1.4), lens=28)
    return 'rendered'

def render_all():
    import json
    clear_refs()
    for k, K in KITS.items():
        for o in K.objs: o.hide_render = False; o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0)
    for o in bpy.data.objects:
        if o.name.endswith('_Origin__ref'): o.hide_render = True
    # fort + causeway in the sea, seen from the promenade at the shore end of the causeway
    for o in KITS['L03'].objs: o.hide_render = True
    for o in KITS['L02'].objs: o.location = (0, 50.0, 0)
    ground(-400, 400, -400, 400, -1.2, 'refsea', 'REF_sea')
    dummy((1.5, 30, .15), math.pi); dummy((0, 1.2, 0), math.pi)
    shot('landmark_fort_view_2026-11-12.jpg', (-30, 88, 9), (0, -18, 9), lens=30)
    shot('landmark_fort_air_2026-11-12.jpg', (-55, 70, 48), (0, -10, 4), lens=32)
    shot('landmark_fort_gate_2026-11-12.jpg', (7, 14, 2.2), (0, -6, 5), lens=26)
    clear_refs()
    # tunnel on its own, with a road strip, a figure and the taxi
    for K in (KITS['L01'], KITS['L02']):
        for o in K.objs: o.hide_render = True
    for o in KITS['L03'].objs: o.hide_render = False
    ground(-30, 20, -60, 12, 0, 'asphalt', 'REF_road')
    dummy((OW + 1.8, -3, 0), 0); taxi((-4.0, -9, 0), math.pi)
    shot('landmark_tunnel_view_2026-11-12.jpg', (4, -42, 3.2), (0, 0, 6), lens=28)
    shot('landmark_tunnel_angle_2026-11-12.jpg', (22, -30, 10), (-3, 2, 8), lens=26)
    return 'rendered'

def label(parent, text, loc, size, look='trim', rx=math.pi/2):
    """Review-render stand-in for the words Studio puts on with a SurfaceGui (REF_: never exported)."""
    cu = bpy.data.curves.new('REF_txt', 'FONT'); cu.body = text; cu.size = size; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'
    cu.extrude = .005; cu.materials.append(mat(look))
    ob = bpy.data.objects.new('REF_txt', cu); coll('REF').objects.link(ob)
    ob.parent = parent; ob.location = loc; ob.rotation_euler = (rx, 0, 0)
    return ob

ADS = [('CORNICHE CARS', 'NEW TAXIS EVERY DAY', 'railteal', 'awnyellow'),
       ('SUNNY MANGO', 'FRESH JUICE', 'awnyellow', 'kerbblack'),
       ('PHARAOH PIZZA', 'HOT AND FAST', 'red', 'trim')]
COL.setdefault('red', ((0.70, 0.08, 0.06), 0.0, 0.5))

def render_batch3():
    """Showroom (pieces 41-42), fuel station (piece 44) and a billboard on an apartment roof, on a straight street."""
    clear_refs()
    for o in bpy.data.objects:
        if o.name.endswith('_Origin__ref'): o.hide_render = True
    H = math.pi/2
    road, side, apt = build_road(), build_sidewalk(), build_apartment()   # kit context, never exported
    for o in road + side + apt: o.hide_render = True
    for y in range(-40, 72, 16):
        copy('K01', (0, y, 0)); copy('K07', (-10.1, y, 0))
    copy('K03', (-17.1, -40, 0), H); copy('K03', (-17.1, 56, 0), H)
    for o in bpy.data.collections['REF'].objects: o.hide_render = False
    for o in KITS['L08'].objs: o.location = (-12.15, -8, 0); o.rotation_euler = (0, 0, H)
    for o in KITS['L09'].objs: o.location = (-12.1, 24, .0); o.rotation_euler = (0, 0, H)
    # billboard on the roof of the apartment block at y 56, 3 m back from its front
    for o in KITS['L10'].objs: o.location = (-15.1, 56, 15.65); o.rotation_euler = (0, 0, H)
    sr, fu, bb = KITS['L08'].get('Fascia'), KITS['L09'].get('TotemBoard'), KITS['L10'].get('Face')
    label(sr, 'CORNICHE CARS', (0, -.31, 7.5), 1.0)
    label(fu, 'FUEL', (7.15, .37, 3.9), .55)
    t, s, bg, fg = ADS[0]
    pan = bmesh.new(); box(pan, -3.95, 3.95, .165, .17, 2.25, 5.95)
    p = ref_obj('REF_adbg', pan, bg); p.parent = bb
    label(bb, t, (0, .16, 4.6), .95, fg); label(bb, s, (0, .16, 3.3), .55, fg)
    ground(-80, 80, -60, 90, -.2, 'refground', 'REF_ground')
    dummy((-9.5, -6, .15), H); dummy((-10.5, 22, .15), H)
    taxi((2.55, 6, 0))
    shot('landmark_showroom_view_2026-11-12.jpg', (18, -40, 7), (-12, 6, 5), lens=26)
    shot('landmark_fuel_view_2026-11-12.jpg', (10, 6, 4), (-14, 26, 3), lens=26)
    shot('landmark_billboard_view_2026-11-12.jpg', (14, 30, 6), (-15, 56, 18), lens=28)
    return 'rendered'

def export_fbx(path, kids=None):
    """Studio import: Scale Factor 4 (this file reads as metres; the 2026-11-12 city kit file needed 0.01),
    Insert Using Scene Position on, Anchored on. Blender (x, y, z) arrives as Roblox (-x, z, y)."""
    kids = kids or list(KITS)
    bpy.ops.object.select_all(action='DESELECT')
    # spread the pieces apart so the importer never overlaps them; each keeps its own marker
    offs = {'L01': (0, 0, 0), 'L02': (80, 0, 0), 'L03': (160, 0, 0), 'L04': (240, 0, 0),
            'L05': (0, 0, 0), 'L06': (60, 0, 0), 'L07': (100, 0, 0),
            'L08': (0, 0, 0), 'L09': (60, 0, 0), 'L10': (100, 0, 0)}
    for k, K in KITS.items():
        for o in K.objs:
            o.hide_set(False); o.rotation_euler = (0, 0, 0); o.location = offs[k]; o.select_set(k in kids)
        m = bpy.data.objects.get(k + '_Origin__ref')
        if m: m.location = offs[k]; m.select_set(k in kids)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_scale_options='FBX_SCALE_ALL', global_scale=SCALE,
                             mesh_smooth_type='FACE', use_mesh_modifiers=True, axis_forward='-Z', axis_up='Y')
    return path

if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['build']
    import json
    batch = 3 if 'batch3' in args else 2 if 'batch2' in args else 1
    res = build_all(batch)
    print('QA_JSON ' + json.dumps(res))
    if batch == 3:
        if 'export' in args:
            print(export_fbx(OUT + 'landmarks_v3.fbx', ['L08', 'L09', 'L10']))
            bpy.ops.wm.save_as_mainfile(filepath=OUT + 'landmarks_v3.blend')
        if 'render' in args: print(render_batch3())
    elif batch == 1:
        if 'render' in args: print(render_all())
        if 'export' in args:
            print(export_fbx(OUT + 'landmarks_v1.fbx', ['L01', 'L02', 'L03']))
            print(export_fbx(OUT + 'landmarks_v1_east.fbx', ['L04']))
            bpy.ops.wm.save_as_mainfile(filepath=OUT + 'landmarks_v1.blend')
    else:
        if 'export' in args:  # before the render, which adds kit context pieces
            print(export_fbx(OUT + 'landmarks_v2.fbx', ['L05', 'L06', 'L07']))
            bpy.ops.wm.save_as_mainfile(filepath=OUT + 'landmarks_v2.blend')
        if 'render' in args: print(render_batch2())
