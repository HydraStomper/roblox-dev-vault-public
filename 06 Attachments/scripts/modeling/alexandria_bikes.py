"""Alexandria bike generator. Run inside Blender (unrestricted): exec(open(path).read(), ns); ns['RESULT'].
Reuses the helpers at the top of alexandria_cars.py (everything above its "specs" marker), so keep the two files together.
Parts are named <ID>_<Group>__<look>. Groups starting with "Steer" turn with the handlebar. Wheels are TyreF/RimF and TyreR/RimR.
Units: metres, +y forward. Export scale SCALE studs per metre.
"""
import bpy, bmesh, math
_src = open(bpy.path.abspath("<vault>/06 Attachments/scripts/modeling/alexandria_cars.py")).read()
exec(_src[:_src.index("# ---------------- specs ----------------")], globals())

# v3 look (2026-11-14, from Sketchfab's best-liked stylized bikes): flat facets, few segments, fat tyres, a muted warm palette,
# tank stripes, frame / engine / metal as separate colour blocks. Bike-only colour names, so the cars keep theirs.
COL.update({
    'bkframe': ((0.05, 0.07, 0.08), 0.0, 0.6), 'bkmetal': ((0.55, 0.62, 0.66), 0.3, 0.4), 'bkengine': ((0.16, 0.18, 0.20), 0.0, 0.6),
    'bktyre': ((0.06, 0.045, 0.04), 0.0, 0.9), 'bkrim': ((0.38, 0.50, 0.55), 0.2, 0.45), 'bkseat': ((0.07, 0.06, 0.055), 0.0, 0.8),
    'cream': ((0.86, 0.74, 0.52), 0.0, 0.5), 'rust': ((0.62, 0.16, 0.09), 0.0, 0.5), 'mint': ((0.35, 0.66, 0.58), 0.0, 0.5),
    'sky': ((0.25, 0.45, 0.65), 0.0, 0.5), 'mustard': ((0.80, 0.58, 0.12), 0.0, 0.5), 'oxblood': ((0.36, 0.06, 0.07), 0.0, 0.45),
    'olive': ((0.30, 0.40, 0.16), 0.0, 0.5), 'tangerine': ((0.85, 0.38, 0.10), 0.0, 0.5), 'sandy': ((0.80, 0.68, 0.46), 0.0, 0.5),
    'slate': ((0.22, 0.30, 0.34), 0.0, 0.5),
})

def done(bm, name, look, group):
    if len(bm.verts): finish(bm, name, look, group)
    else: bm.free()

def loft(bm, keys, rt=.05, rb=.04, K=2):
    """Rounded cross-sections (y, half width, z bottom, z top) joined into one closed shape."""
    rings = [body_ring(bm, y, w, zb, zt, 0, K, min(rt, w*.8, (zt-zb)*.45), min(rb, w*.8, (zt-zb)*.45)) for y, w, zb, zt in keys]
    for a, b in zip(rings, rings[1:]):
        n = len(a)
        for i in range(n): bm.faces.new((a[i], a[(i+1) % n], b[(i+1) % n], b[i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])

def rbox(bm, c, hx, hy, hz, tilt=0.0):
    """Box centred at c with half sizes, turned tilt degrees about x (positive leans its top toward +y)."""
    a = math.radians(tilt); c = Vector(c)
    X, Y, Z = Vector((1, 0, 0)), Vector((0, math.cos(a), -math.sin(a))), Vector((0, math.sin(a), math.cos(a)))
    v = [bm.verts.new(c + X*sx*hx + Y*sy*hy + Z*sz*hz) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)): bm.faces.new([v[i] for i in f])

def engine(S, trim, chrome):
    """v2 (2026-11-14): a real-looking engine instead of one block. Cruiser: V-twin; the others: a forward-leaning cylinder
    with fins, a round crankcase, a gearbox behind it and round side covers."""
    if S.get('vtwin'):
        cyl(trim, 'x', (.02, .26), .16, -.12, .12, 18)                                   # crankcase
        cyl(chrome, 'x', (.02, .26), .12, .12, .15, 18); cyl(chrome, 'x', (-.10, .24), .08, -.15, -.12, 14)
        for tilt in (28, -28):                                                            # front leans forward, rear back
            a = math.radians(tilt); ax = Vector((0, math.sin(a), math.cos(a))); o = Vector((0, .02, .26))
            for i in range(6): rbox(trim, o + ax*(.20 + i*.036), .085 + .012*(i % 2), .075 + .012*(i % 2), .013, tilt)
            rbox(chrome, o + ax*.43, .075, .068, .03, tilt)                               # rocker box
        cyl(chrome, 'x', (.02, .52), .075, .09, .14, 14)                                  # round air cleaner, right side
        return
    lean = S.get('lean', 18)
    cyl(trim, 'x', (.05, .29), .115, -.125, .125, 16)                                     # crankcase
    box(trim, -.115, .115, -.17, .06, .22, .40, .03)                                      # gearbox behind it
    cyl(chrome, 'x', (.05, .29), .09, .125, .155, 16); cyl(chrome, 'x', (-.07, .30), .065, -.15, -.12, 14)   # clutch and stator covers
    a = math.radians(lean); ax = Vector((0, math.sin(a), math.cos(a))); o = Vector((0, .05, .29))
    for i in range(5): rbox(trim, o + ax*(.17 + i*.04), .10 + .012*(i % 2), .085 + .012*(i % 2), .012, lean)   # finned barrel
    rbox(chrome, o + ax*.38, .09, .075, .028, lean)                                       # head cover

def build_bike(S):
    global PRE
    PRE = S['id'] + '_'
    L = S['paint']; wb = S['wb']; yR, yF = -wb/2, wb/2
    rF, rR, tF, tR = S['wrF'], S['wrR'], S['twF']/2, S['twR']/2
    sz, hz = S['seat_z'], S['head_z']; hy = yF - S['rake']
    sport, scooter, dirt = S.get('fairing'), S.get('scooter'), S.get('plate')
    # ---- wheels: round tyre, rim ring, hub, spokes, brake disc; rear also carries the sprocket ----
    for nm, yc, wr, t in (('F', yF, rF, tF), ('R', yR, rR, tR)):
        ri = wr * .72
        bm = bmesh.new()
        t = t*1.15; ri = wr * .66
        lathe(bm, [(-t, ri), (-t, wr-.07), (-t*.85, wr-.025), (-t*.5, wr), (t*.5, wr), (t*.85, wr-.025), (t, wr-.07), (t, ri)], yc, wr, 24, closed=True)
        if S.get('plate'):                                                                   # knobby tread
            for k in range(22):
                a = 2*math.pi*k/22
                rbox(bm, (0, yc + (wr-.01)*math.sin(a), wr + (wr-.01)*math.cos(a)), t*.95, .02, .016, math.degrees(a))
        finish(bm, 'Tyre' + nm, 'bktyre', 'Tyre' + nm, 40)
        bm = bmesh.new()
        lathe(bm, [(-t*.8, ri), (t*.8, ri), (t*.8, ri-.035), (-t*.8, ri-.035)], yc, wr, 24, closed=True)
        cyl(bm, 'x', (yc, wr), .05, -.055, .055, 10)
        ns = S.get('spokes', 6); sr = .018 if ns <= 5 else .01
        for k in range(ns):
            a = 2*math.pi*k/ns
            tube(bm, (0, yc + .04*math.cos(a), wr + .04*math.sin(a)), (0, yc + (ri-.02)*math.cos(a), wr + (ri-.02)*math.sin(a)), sr, 6)
        cyl(bm, 'x', (yc, wr), ri*.62, t*.8 + .012, t*.8 + .02, 16)
        if nm == 'F' and S.get('twin_disc'): cyl(bm, 'x', (yc, wr), ri*.62, -(t*.8 + .02), -(t*.8 + .012), 16)
        if nm == 'R': cyl(bm, 'x', (yc, wr), ri*.42, -(t*.8 + .03), -(t*.8 + .02), 14)
        finish(bm, 'Rim' + nm, S.get('rim', 'bkrim'), 'Rim' + nm, 40)
    # ---- steering group ----
    sc_, sd, sp, sl, sw, so = (bmesh.new() for _ in range(6))
    fx = tF + .045; bw = S['bar_w']; bz = hz + S['bar']
    for sx in (1, -1):
        a, b = Vector((sx*fx, hy, hz)), Vector((sx*fx, yF, rF))
        tube(sc_, a, a + (b - a)*.58, .024); tube(sd, a + (b - a)*.52, b, .034)
    box(sd, -(fx+.03), fx+.03, hy-.045, hy+.045, hz-.03, hz+.03, .01)
    if not scooter: mbox(sd, fx-.025, fx+.025, yF-.13, yF-.05, rF+.03, rF+.13, .01)                   # brake caliper
    mtube(sd, (.06, hy, hz), (.10, hy-.05, bz), .014); tube(sd, (-bw, hy-.06, bz), (bw, hy-.06, bz), .014)
    mtube(sd, (bw-.11, hy-.06, bz), (bw+.01, hy-.06, bz), .022); mtube(sc_, (bw-.11, hy-.015, bz), (bw-.01, hy-.0, bz+.01), .006)
    if not dirt and not sport:
        mtube(sd, (bw-.14, hy-.06, bz), (bw-.08, hy-.09, bz+.15), .007); mbox(sd, bw-.14, bw-.02, hy-.10, hy-.088, bz+.12, bz+.19, .012)
    if S.get('fender', 'low') == 'deep':
        lathe(sp, [(-tF-.04, rF+.02), (tF+.04, rF+.02), (tF+.04, rF+.05), (-tF-.04, rF+.05)], yF, rF, 16, closed=True, a0=math.radians(10), a1=math.radians(185))
    elif S.get('fender', 'low') == 'low':
        lathe(sp, [(-tF-.02, rF+.02), (tF+.02, rF+.02), (tF+.02, rF+.04), (-tF-.02, rF+.04)], yF, rF, 12, closed=True, a0=math.radians(30), a1=math.radians(155))
    else:
        loft(sp, [(hy-.04, .08, hz-.26, hz-.215), (hy+.18, .11, hz-.27, hz-.225), (yF+.20, .10, hz-.29, hz-.25), (yF+.34, .07, hz-.33, hz-.30)], .02, .015)
    if dirt: box(sw, -.12, .12, hy+.05, hy+.07, hz-.20, hz+.08, .008)
    elif scooter:
        cyl(sc_, 'y', (0, hz-.02), .075, hy-.02, hy+.05, 14); cyl(sl, 'y', (0, hz-.02), .06, hy+.05, hy+.064, 14)
    elif not sport:
        cyl(sc_, 'y', (0, hz-.10), .09, hy+.05, hy+.15, 14); cyl(sl, 'y', (0, hz-.10), .072, hy+.15, hy+.165, 14)
    if not dirt and not sport: mbox(so, fx+.05, fx+.11, hy+.01, hy+.045, hz-.16, hz-.125, .008)
    for bmx, nm, lk in ((sc_, 'SteerChrome', 'bkmetal'), (sd, 'SteerDark', 'bkframe'), (sp, 'SteerPaint', L), (sl, 'SteerLens', 'lens'), (sw, 'SteerWhite', 'white'), (so, 'SteerOrange', 'orange')):
        done(bmx, nm, lk, nm)
    # ---- fixed parts ----
    dark, chrome, paint, trim, red, white, lens, glass, seat, orange, stripe = (bmesh.new() for _ in range(11))
    y_tail = yR + S.get('tail', .0)
    s0, s1 = S.get('seat', (yR+.16, .04))
    if scooter:
        box(paint, -.20, .20, -.40, hy-.12, .25, .31, .02)                                          # floorboard
        loft(paint, [(hy-.19, .21, .30, hz-.10), (hy-.11, .24, .28, hz-.04), (hy-.04, .17, .36, hz-.10)], .06, .04)  # leg shield
        loft(paint, [(yR-.27, .09, .46, sz-.06), (yR, .19, 2*rR+.03, sz), (-.44, .20, .31, sz), (-.31, .13, .31, sz-.12)], .07, .04)
        tube(dark, (0, hy-.10, .30), (0, hy, hz), .03)
        box(trim, -.045, .045, hy-.03, hy-.01, hz-.34, hz-.20, .01)                                       # horn grille on the shield
        box(dark, -.16, .16, -.36, hy-.22, .31, .318)                                                     # floor mats
        box(trim, .06, .19, yR-.05, -.38, rR-.10, rR+.10, .03)                                      # engine and belt case beside the wheel
    else:
        mtube(dark, (.06, hy, hz), (.07, .05, sz-.08), .024); tube(dark, (0, hy, hz-.04), (0, .32, .42), .026)
        tube(dark, (0, .32, .42), (0, .30, .21), .024); tube(dark, (0, .30, .21), (0, -.15, .21), .024); tube(dark, (0, -.15, .21), (0, -.14, .40), .024)
        mtube(dark, (.07, .05, sz-.08), (.07, y_tail+.08, sz+.01), .02); mtube(dark, (.07, -.10, .40), (.07, y_tail+.10, sz-.02), .018)
        engine(S, trim, chrome)
        if S.get('vtwin'): mbox(dark, .16, .32, .10, .36, .19, .22, .01)                            # floorboards
        else: mtube(dark, (.13, -.12, .30), (.25, -.12, .30), .014)                                 # foot pegs
        if S.get('radiator'): box(trim, -.13, .13, .33, .37, .30, .58, .02)
        if not sport and not dirt and not S.get('vtwin'):                                           # side panel under the seat
            mbox(paint, .10, .13, -.40, -.12, sz-.24, sz-.04, .02)
        xs = tR*.8 + .025
        tube(dark, (-xs, yR, rR+.055), (-xs, -.10, .37), .008, 6); tube(dark, (-xs, yR, rR-.055), (-xs, -.10, .31), .008, 6)  # chain
        tw_, t0, t1, th = S['tank']
        loft(paint, [(t0, tw_*.65, sz-.02, sz+th*.55), (t0+.10, tw_, sz-.04, sz+th*.9), (t1-.14, tw_, sz-.04, sz+th), (t1, tw_*.6, sz+.0, sz+th*.72)], .07, .04)
        cyl(chrome, 'z', (0, (t0+t1)/2 + .06), .03, sz+th*.9, sz+th+.012, 10)
        if S.get('vtwin'): box(chrome, -.03, .03, t0+.06, t1-.12, sz+th*.9, sz+th+.01, .006)            # tank console
    mtube(dark, (tR+.04, -.14, .38), (tR+.04, yR, rR), .026)                                        # swingarm
    if S.get('chainguard'): box(dark, tR*.8+.0, tR*.8+.05, yR+.08, -.12, rR+.04, rR+.10, .01)
    if S.get('rack'):
        mtube(chrome, (.12, s0-.02, sz+.02), (.12, y_tail-.10, sz+.06), .012)
        for yy in (s0-.12, y_tail-.04): tube(chrome, (-.12, yy, sz+.05), (.12, yy, sz+.05), .01)
    if S.get('shocks', True): mtube(chrome, (tR+.07, yR+.10, rR+.04), (.11, yR+.30, sz-.05), .02)
    loft(seat, [(s0, .09, sz+.02, sz+.10), (s0+.12, .15, sz, sz+.095), (s1-.10, .15, sz, sz+.085), (s1, .09, sz, sz+.07)], .04, .02)
    if S.get('fender') == 'deep':
        lathe(paint, [(-tR-.04, rR+.02), (tR+.04, rR+.02), (tR+.04, rR+.05), (-tR-.04, rR+.05)], yR, rR, 16, closed=True, a0=math.radians(40), a1=math.radians(205))
    elif S.get('rfender', True):
        lathe(paint, [(-tR-.02, rR+.025), (tR+.02, rR+.025), (tR+.02, rR+.045), (-tR-.02, rR+.045)], yR, rR, 12, closed=True, a0=math.radians(50), a1=math.radians(172))
    elif dirt:
        loft(paint, [(y_tail-.24, .07, sz+.07, sz+.10), (s0-.10, .11, sz+.02, sz+.07), (s0+.06, .12, sz-.02, sz+.04)], .02, .015)
    elif sport:                                                                                        # sharp up-swept tail
        loft(paint, [(s0+.14, .15, sz-.10, sz+.04), (s0-.06, .13, sz-.06, sz+.11), (s0-.22, .09, sz-.0, sz+.16), (s0-.34, .045, sz+.06, sz+.17)], .04, .03)
    else:
        loft(paint, [(s0-.24, .05, sz+.07, sz+.15), (s0-.06, .12, sz+.0, sz+.15), (s0+.08, .14, sz-.05, sz+.03)], .04, .02)   # tail cowl
    ty = (y_tail-.25) if dirt else (s0-.34 if sport else (s0-.26 if not S.get('rfender', True) else s0-.07))
    if dirt: mbox(white, .145, .165, -.44, -.12, sz-.20, sz-.03, .02)                                   # side number plates
    box(red, -.045, .045, ty-.02, ty, (sz+.09 if sport else sz+.03), (sz+.14 if sport else sz+.08), .008)
    if not dirt:
        mbox(orange, .09, .15, ty+.02, ty+.05, sz-.0, sz+.03, .008); box(white, -.08, .08, ty+.01, ty+.02, sz-.16, sz-.06)
    for i, (ex0, ex1) in enumerate(S.get('exhaust', [((.17, .22, .30), (.19, -.75, .36))])):
        a, b = Vector(ex0), Vector(ex1); mid = a + (b - a)*.6
        tube(chrome, a, mid, .026, 8); tube(chrome, mid, b, .052, 12)
        if not scooter and not S.get('vtwin'): tube(chrome, (a.x*.45, .27, .50), a, .022, 8)               # header from the head
        cyl(dark, 'y', (b.x, b.z), .036, b.y - .012, b.y + .002, 10)                                    # dark end cap
    if sport:
        # v2: side panels from the knees to the nose, a pointed nose between two lights, a belly pan, the frame spar showing
        loft(paint, [(-.04, .09, .56, sz-.12), (.08, .16, .36, sz-.04), (.28, .19, .25, sz-.0), (hy-.06, .19, .30, hz-.15), (hy+.16, .15, .42, hz-.20)], .06, .09)   # side panels: swept up at the back, nose to belly
        loft(paint, [(hy-.10, .17, hz-.24, hz+.06), (hy+.10, .16, hz-.22, hz+.04), (hy+.26, .11, hz-.18, hz-.03), (hy+.38, .04, hz-.15, hz-.10)], .06, .03)   # nose cowl
        loft(paint, [(-.22, .08, .16, .24), (.10, .14, .14, .28), (.34, .11, .20, .34)], .03, .03)        # belly pan
        loft(glass, [(hy-.08, .12, hz+.05, hz+.20), (hy+.10, .12, hz+.03, hz+.09)], .04, .01)
        for sx in (1, -1): rbox(lens, (sx*.07, hy+.25, hz-.08), .04, .012, .03, 40)                   # twin headlights
        box(dark, -.022, .022, hy+.30, hy+.38, hz-.16, hz-.11, .006)                                     # ram-air slot
        mbox(dark, .19, .26, hy+.02, hy+.06, hz+.06, hz+.11, .01)                                        # mirrors on the fairing
    if dirt: mbox(paint, .10, .16, .20, .52, sz-.14, sz+.10, .02)                                   # radiator shrouds
    if S.get('screen'): loft(glass, [(hy+.02, .15, hz+.02, hz+S['screen']), (hy+.045, .15, hz+.02, hz+S['screen']-.02)], .04, .01)   # thin screen
    if S.get('beak'):
        loft(paint, [(hy+.04, .09, hz-.22, hz-.13), (yF+.05, .08, hz-.22, hz-.16), (yF+.24, .04, hz-.20, hz-.17)], .02, .01)
        mtube(dark, (.16, .30, .26), (.20, .28, .62), .014); mtube(dark, (.20, .28, .62), (.10, .50, sz), .014)   # crash bars
    if S.get('sissy'): mtube(chrome, (.11, s0+.06, sz+.02), (.10, s0-.02, sz+.34), .012); 
    if S.get('panniers'): mbox(white, .20, .36, yR-.16, yR+.30, rR+.10, rR+.44, .03)
    if S.get('topbox'): box(white, -.21, .21, s0-.40, s0-.06, sz+.05, sz+.38, .04); box(dark, -.14, .14, s0-.36, s0-.10, sz+.02, sz+.05)   # box on a plate
    # stripes: a thin band round the tank (or the scooter's body, or the sport side panel), slightly proud of it
    st = S.get('stripe')
    if st and scooter:
        for z0, z1 in ((sz-.17, sz-.14), (sz-.11, sz-.09)): loft(stripe, [(-.66, .192, z0, z1), (-.42, .206, z0, z1)], .01, .01)
    elif st and sport:
        for z0, z1 in ((.50, .54), (.58, .61)): loft(stripe, [(.06, .17, z0, z1), (.30, .196, z0, z1)], .01, .01)
    elif st:
        tw_, t0, t1, th = S['tank']
        for f0, f1 in ((.34, .44), (.52, .58)): loft(stripe, [(t0+.10, tw_+.008, sz+th*f0, sz+th*f1), (t1-.14, tw_+.008, sz+th*f0, sz+th*f1)], .01, .01)
    for bmx, nm, lk in ((dark, 'Dark', 'bkframe'), (chrome, 'Chrome', 'bkmetal'), (paint, 'Paint', L), (trim, 'Trim', 'bkengine'), (red, 'Tail', 'red'),
                        (white, 'Box', S.get('box_look', 'cream')), (lens, 'Lens', 'lens'), (glass, 'Glass', 'glass'), (seat, 'Seat', 'bkseat'), (orange, 'Indicators', 'orange'),
                        (stripe, 'Stripe', st or 'cream')):
        done(bmx, nm, lk, nm)

D = dict(wb=1.40, wrF=.30, wrR=.30, twF=.11, twR=.14, seat_z=.78, head_z=1.02, rake=.24, bar=.12, bar_w=.36, tank=(.14, .04, .52, .20))
BIKES = [
    dict(D, id='B01', name='Classic Scooter', paint='mint', stripe='cream', scooter=True, shield=True, rack=True, wb=1.24, wrF=.21, wrR=.21, twF=.11, twR=.12, seat_z=.74, head_z=.98, rake=.10, bar=.10, bar_w=.30, seat=(-.66, -.20), tail=-.02, shocks=False, exhaust=[((.17, -.30, .22), (.19, -.72, .24))]),
    dict(D, id='B02', name='Delivery Scooter', paint='rust', stripe='cream', scooter=True, shield=True, topbox=True, wb=1.28, wrF=.22, wrR=.22, twF=.11, twR=.13, seat_z=.76, head_z=1.0, rake=.10, bar=.10, bar_w=.30, seat=(-.56, -.18), tail=-.02, shocks=False, screen=.36, exhaust=[((.17, -.30, .22), (.19, -.74, .24))]),
    dict(D, id='B03', name='Commuter', paint='sky', stripe='cream', seat=(-.58, .04), rack=True, chainguard=True),
    dict(D, id='B04', name='Street Naked', paint='mustard', stripe='slate', radiator=True, chainguard=True, lean=12, wb=1.44, twR=.18, seat_z=.80, head_z=1.04, tank=(.16, .02, .54, .24), seat=(-.52, .02), rfender=False, shocks=False, bar=.08, exhaust=[((.18, .22, .30), (.20, -.55, .50))]),
    dict(D, id='B05', name='Cruiser', paint='oxblood', stripe='cream', sissy=True, vtwin=True, fender='deep', twin_disc=True, spokes=12, wb=1.70, wrF=.33, wrR=.30, twF=.16, twR=.22, seat_z=.64, head_z=1.02, rake=.42, bar=.15, bar_w=.40, tank=(.15, .0, .56, .20), seat=(-.62, .0), exhaust=[((.19, .20, .28), (.21, -.95, .30)), ((.19, .20, .37), (.21, -.85, .39))]),
    dict(D, id='B06', name='Dirt 125', paint='olive', stripe='cream', lean=6, wb=1.30, wrF=.31, wrR=.28, twF=.09, twR=.12, seat_z=.84, head_z=1.10, rake=.26, bar=.14, bar_w=.38, fender='high', plate=True, rfender=False, shocks=False, tank=(.12, .06, .46, .14), seat=(-.60, .10), exhaust=[((.14, .20, .34), (.16, -.50, .62))]),
    dict(D, id='B07', name='Dirt 450', paint='tangerine', stripe='slate', lean=6, radiator=True, wb=1.48, wrF=.35, wrR=.32, twF=.10, twR=.14, seat_z=.92, head_z=1.18, rake=.28, bar=.14, bar_w=.40, fender='high', plate=True, rfender=False, shocks=False, tank=(.13, .06, .50, .15), seat=(-.68, .10), exhaust=[((.15, .20, .36), (.17, -.56, .68))]),
    dict(D, id='B08', name='Sport 600', paint='cream', stripe='rust', spokes=5, fairing=True, twin_disc=True, lean=30, radiator=True, wb=1.38, twF=.12, twR=.18, seat_z=.80, head_z=.98, rake=.20, bar=.0, bar_w=.28, tank=(.16, .0, .50, .24), seat=(-.50, .0), rfender=False, shocks=False, exhaust=[((.17, .10, .28), (.20, -.62, .52))]),
    dict(D, id='B09', name='Sport 1000', paint='rust', stripe='cream', spokes=5, fairing=True, twin_disc=True, lean=30, radiator=True, wb=1.44, wrF=.31, wrR=.31, twF=.12, twR=.20, seat_z=.82, head_z=1.0, rake=.20, bar=.0, bar_w=.28, tank=(.17, .0, .52, .26), seat=(-.52, .0), rfender=False, shocks=False, rim='bkframe', exhaust=[((.17, .10, .28), (.20, -.60, .56)), ((-.17, .10, .28), (-.20, -.60, .56))]),
    dict(D, id='B10', name='Adventure', paint='sandy', stripe='slate', panniers=True, twin_disc=True, radiator=True, wb=1.54, wrF=.34, wrR=.31, twF=.11, twR=.16, seat_z=.88, head_z=1.14, rake=.28, bar=.14, bar_w=.40, tank=(.18, .0, .56, .26), seat=(-.60, .0), beak=True, screen=.34, topbox=True, box_look='bkmetal', exhaust=[((.17, .20, .32), (.20, -.66, .56))]),
]

RESULT = {'bikes': {}}
for i, S in enumerate(BIKES):
    before = set(bpy.data.objects)
    build_bike(S)
    objs = [o for o in bpy.data.objects if o not in before]
    groups = {}
    for o in objs: groups.setdefault((o['group'], o['look']), []).append(o)
    merged = []
    for (grp, look), obs in groups.items():
        bm = bmesh.new()
        for o in obs: bm.from_mesh(o.data)
        me = bpy.data.meshes.new('m'); bm.to_mesh(me); bm.free()
        for o in obs: bpy.data.objects.remove(o, do_unlink=True)
        # v4 polish (owner: no boxy look, smooth edges): every hard edge gets a small round bevel, smooth shading, and
        # hardened normals so flat panels stay crisp while the edges catch the light (bevel + weighted normals).
        for pl in me.polygons: pl.use_smooth = True
        ob = bpy.data.objects.new('%s_%s__%s' % (S['id'], grp, look), me); C.objects.link(ob); me.materials.append(mat(look))
        bv = ob.modifiers.new('Bevel', 'BEVEL'); bv.width = .009; bv.segments = 2; bv.limit_method = 'ANGLE'
        bv.angle_limit = math.radians(55)   # real corners only: tubes and lathes (45 degrees or less per facet) are already round; bv.harden_normals = True; bv.use_clamp_overlap = True
        wn = ob.modifiers.new('WNormals', 'WEIGHTED_NORMAL'); wn.keep_sharp = True
        merged.append(ob)
    vs = [v.co for o in merged for v in o.data.vertices]
    s0, s1 = S.get('seat', (-S['wb']/2 + .16, .04))
    RESULT['bikes'][S['id']] = dict(name=S['name'], parts=len(merged), tris=sum(len(p.vertices) - 2 for o in merged for p in o.data.polygons),
        min_z=round(min(v.z for v in vs), 3), size=[round(max(getattr(v, a) for v in vs) - min(getattr(v, a) for v in vs), 2) for a in 'xyz'],
        seat=[0, round((S['seat_z'] + .08) * SCALE, 2), round(-((s0 + s1) / 2 + .12) * SCALE, 2)], axles=[round(S['wb'] / 2 * SCALE, 2)])
    gx, gy = (i % 5) * 2.6, -(i // 5) * 4.0
    for o in merged: o.location = (gx, gy, 0)
    cu = bpy.data.curves.new('REF_label', 'FONT'); cu.body = S['name']; cu.size = .2; cu.align_x = 'CENTER'
    lab = bpy.data.objects.new('REF_label_' + S['id'], cu); lab.location = (gx, gy + 1.5, .01); lab.rotation_euler = (0, 0, math.pi)
    bpy.context.scene.collection.objects.link(lab); cu.materials.append(mat('black'))

gb = bmesh.new(); box(gb, -6, 18, -12, 8, -.02, 0)
gm = bpy.data.meshes.new('REF_ground'); gb.to_mesh(gm); gb.free()
go = bpy.data.objects.new('REF_ground', gm); bpy.context.scene.collection.objects.link(go)
m = bpy.data.materials.get('REF_groundM') or bpy.data.materials.new('REF_groundM'); m.diffuse_color = (.42, .44, .46, 1); gm.materials.append(m)
sc = bpy.context.scene
cam = bpy.data.objects.new('QACam', bpy.data.cameras.new('QACam')); sc.collection.objects.link(cam); sc.camera = cam
sc.render.engine = 'BLENDER_WORKBENCH'
sh = sc.display.shading; sh.light = 'STUDIO'; sh.color_type = 'MATERIAL'; sh.show_shadows = True; sh.shadow_intensity = .35
sh.show_cavity = True; sh.show_specular_highlight = True
sc.render.image_settings.file_format = 'PNG'
def shot(name, pos, tgt, lens=34, res=(1600, 560)):
    cam.data.lens = lens; sc.render.resolution_x, sc.render.resolution_y = res
    cam.location = Vector(pos); cam.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = OUT + name; bpy.ops.render.render(write_still=True)
for r in (0, 1):
    for o in C.objects: o.hide_render = (round(-o.location.y / 4.0) != r)
    shot('bikes_row%d.png' % (r + 1), (5.2 + 4.5, -4.0*r + 8.5, 3.0), (5.2, -4.0*r, .5), 30)
for o in C.objects: o.hide_render = False
bpy.ops.wm.save_as_mainfile(filepath=OUT + 'bikes_batch1.blend')
RESULT['rendered'] = True
