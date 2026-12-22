#!/usr/bin/env python3
"""Full-size store art from Roblox Studio captures (Studio's screen_capture returns 1088x612 at most).

The camera stays in one place and takes a grid of narrower shots ("tiles"), each turned toward one part of the
final frame; this script plans those tile cameras and stitches the captures back into one frame of any size
(1920x1080 thumbnails). Shots from one camera position line up exactly, so nothing is guessed.

  plan:   python -I tile_stitch.py plan  <shot.json>      reads "main" (12 CFrame components), "fov" (vertical,
          degrees), "w", "h", "rows", "cols", "margin"; writes the tiles into the same file and prints them as Luau
          (CFrame.new(...) and a FieldOfView) to set one by one before each capture
  stitch: python -I tile_stitch.py stitch <shot.json> <out.bgr> <tile1.bgr> ... (tiles in plan order)
          .bgr = raw 24-bit BGR pixels, top row first (img_raw.ps1 converts jpg/png <-> .bgr)

Roblox camera: CFrame columns are Right, Up and -Look; FieldOfView is vertical across the whole viewport; the
capture is the whole viewport (16:9). Tested 2026-10-30 on the Make a Burger store art.
"""
import json
import math
import sys

import numpy as np

CAP_W, CAP_H = 1088, 612


def basis(c):
    """12 CFrame components -> position, right, up, look."""
    p = np.array(c[0:3], float)
    m = np.array(c[3:12], float).reshape(3, 3)
    right, up, back = m[:, 0], m[:, 1], m[:, 2]
    return p, right, up, -back


def norm(v):
    return v / np.linalg.norm(v)


def x_range(s, T):
    """The output's horizontal extent in the main camera's tangent units: the whole width of a frame w/h wide,
    or "crop": [x0, x1] (0..1) of the main camera's 16:9 view (a tall slice for a split thumbnail)."""
    if "crop" in s:
        am = s.get("main_aspect", CAP_W / CAP_H)
        c0, c1 = s["crop"]
        X0, X1 = (2 * c0 - 1) * T * am, (2 * c1 - 1) * T * am
        want = (X1 - X0) / (2 * T)
        if abs(want - s["w"] / s["h"]) > 0.01:
            print(f"warning: crop aspect {want:.3f} vs w/h {s['w'] / s['h']:.3f}")
        return X0, X1
    a = s["w"] / s["h"]
    return -T * a, T * a


def plan(path):
    s = json.load(open(path))
    p, R, U, L = basis(s["main"])
    T = math.tan(math.radians(s["fov"]) / 2)
    X0, X1 = x_range(s, T)
    rows, cols, m = s["rows"], s["cols"], s.get("margin", 0.08)
    cap_a = CAP_W / CAP_H
    tiles = []
    for r in range(rows):
        for c in range(cols):
            # this tile's part of the frame, in the main camera's tangent units, grown by the margin
            x0, x1 = X0 + (X1 - X0) * c / cols, X0 + (X1 - X0) * (c + 1) / cols
            y1, y0 = T - 2 * T * r / rows, T - 2 * T * (r + 1) / rows
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            hx, hy = (x1 - x0) / 2 * (1 + m), (y1 - y0) / 2 * (1 + m)
            Lt = norm(L + cx * R + cy * U)
            Rt = norm(np.cross(Lt, U))
            Ut = np.cross(Rt, Lt)
            need = 0.0
            for sx in (-1, 1):
                for sy in (-1, 1):
                    d = L + (cx + sx * hx) * R + (cy + sy * hy) * U
                    z = d @ Lt
                    need = max(need, abs(d @ Ut) / z, abs(d @ Rt) / z / cap_a)
            fov = math.degrees(2 * math.atan(need))
            comps = list(p) + [Rt[0], Ut[0], -Lt[0], Rt[1], Ut[1], -Lt[1], Rt[2], Ut[2], -Lt[2]]
            tiles.append({"cframe": [round(x, 6) for x in comps], "fov": round(fov, 4)})
    s["tiles"] = tiles
    json.dump(s, open(path, "w"), indent=1)
    dens = (CAP_H / (2 * math.tan(math.radians(tiles[0]["fov"]) / 2))) / (s["h"] / (2 * T))
    print(f"-- {len(tiles)} tiles, tile fov {tiles[0]['fov']:.2f} (main {s['fov']}); detail vs output: {dens:.2f}x")
    for i, t in enumerate(tiles):
        print(f"TILES[{i + 1}] = {{ CFrame.new({', '.join(f'{x:.6f}' for x in t['cframe'])}), {t['fov']} }}")


def sample(img, u, v):
    """Bilinear sample of img (H, W, 3) at float pixel centres u, v (arrays)."""
    h, w = img.shape[:2]
    u = np.clip(u - 0.5, 0, w - 1.001)
    v = np.clip(v - 0.5, 0, h - 1.001)
    x0, y0 = np.floor(u).astype(int), np.floor(v).astype(int)
    fx, fy = (u - x0)[..., None], (v - y0)[..., None]
    a = img[y0, x0] * (1 - fx) + img[y0, x0 + 1] * fx
    b = img[y0 + 1, x0] * (1 - fx) + img[y0 + 1, x0 + 1] * fx
    return a * (1 - fy) + b * fy


def stitch(path, out, tile_files):
    s = json.load(open(path))
    _, R, U, L = basis(s["main"])
    T = math.tan(math.radians(s["fov"]) / 2)
    W, H = s["w"], s["h"]
    X0, X1 = x_range(s, T)
    i = X0 + (np.arange(W) + 0.5) / W * (X1 - X0)
    j = 1 - (np.arange(H) + 0.5) / H * 2
    X, Y = np.meshgrid(i, j * T)
    D = L[None, None, :] + X[..., None] * R[None, None, :] + Y[..., None] * U[None, None, :]
    acc = np.zeros((H, W, 3))
    wsum = np.zeros((H, W, 1))
    feather = 40.0
    cap_a = CAP_W / CAP_H
    for t, f in zip(s["tiles"], tile_files):
        img = np.fromfile(f, np.uint8).reshape(CAP_H, CAP_W, 3).astype(float)
        _, Rt, Ut, Lt = basis(t["cframe"])
        Tt = math.tan(math.radians(t["fov"]) / 2)
        z = D @ Lt
        xt = (D @ Rt) / z
        yt = (D @ Ut) / z
        u = (xt / (Tt * cap_a) + 1) / 2 * CAP_W
        v = (1 - yt / Tt) / 2 * CAP_H
        edge = np.minimum.reduce([u, CAP_W - u, v, CAP_H - v])
        w = np.clip(edge / feather, 0, 1)[..., None] * (z[..., None] > 0)
        acc += sample(img, u, v) * w
        wsum += w
    if (wsum <= 0).any():
        print(f"warning: {(wsum <= 0).sum()} pixels covered by no tile")
    res = np.clip(acc / np.maximum(wsum, 1e-6) + 0.5, 0, 255).astype(np.uint8)
    res.tofile(out)
    print(f"wrote {out} {W}x{H}")


if __name__ == "__main__":
    if sys.argv[1] == "plan":
        plan(sys.argv[2])
    elif sys.argv[1] == "stitch":
        stitch(sys.argv[2], sys.argv[3], sys.argv[4:])
