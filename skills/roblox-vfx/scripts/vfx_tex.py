"""Turns raw AI drawings (white on black) into aligned, game-ready texture layers, and makes the ones AI is bad at.

  python vfx_tex.py layers raw.png --name star --out tex     ONE drawing -> matching layers that line up exactly:
        star_body  the whole silhouette        (tint: saturated mid colour, LightEmission 0)
        star_hot   only its pure white part    (tint: near white, on top)
        star_heart a narrower hot fill, only in the thick parts (use it when _hot covers so much that the colour gets lost)
        star_ink   its black centre, filled    (Brightness 0 = solid black)
        star_back  the silhouette fattened     (Brightness 0, 1.05-1.15x size, behind everything = dark outline)
        star_rim   like _back, but the centre stays open: for effects with a LIGHT in the middle (rewards, heals)
        star_cel   body with the grey step kept as a darker shade (one-emitter version)
        star_out   four flat tones in one picture (black outline, dark step, body, hot heart): for anything emitted at random or in numbers
  python vfx_tex.py cells raw.png --grid 2 --name shard --out tex    cut a 2x2 or 4x4 sheet, re-centre every cell, rebuild as a flipbook sheet
  python vfx_tex.py flip raw.png --name star_flip --out tex          one drawing -> 4x4 one-shot flipbook that bursts, then erodes from its thin ends
  python vfx_tex.py strip raw.png --name strands --out tex           AI ribbon drawing -> beam texture that repeats along its length
  python vfx_tex.py grad tex/flame2x2_out.png --ramp "000000,3A0E00,D04400,FF9A1E,FFF3C0"    paint the tones with a dark-to-hot colour ramp (use with Color white, Brightness 1)
  python vfx_tex.py make glow streak flare ribbon noise dust --out tex       pure maths textures: exact black, exact centre, exact tiling
  python vfx_tex.py stroke shock brush petal splat --out tex      RING arcs as brush strokes (body, hot, back, worn, wornback) for Kit.ring. There is no plain circle on purpose
  python vfx_tex.py check tex                                        quality gate for every png in a folder
  python vfx_tex.py show tex --out sheet.png                         contact sheet on dark, mid and bright backgrounds

Output is white RGB with the shape in alpha (tint it in Roblox, no dark fringe), 512 px, flipbooks 1024 px. Needs numpy and opencv-python.
"""
import argparse, glob, pathlib, sys
import numpy as np, cv2

def smooth(a, b, x): t = np.clip((x - a) / (b - a + 1e-9), 0, 1); return t * t * (3 - 2 * t)
def mask_of(path):
    im = cv2.imread(str(path), cv2.IMREAD_UNCHANGED)
    if im is None: sys.exit(f"cannot read {path}")
    if im.dtype == np.uint16: im = (im // 257).astype(np.uint8)
    if im.ndim == 2: g = im.astype(np.float32) / 255
    elif im.shape[2] == 4 and im[..., 3].min() < 250: g = im[..., :3].max(2).astype(np.float32) / 255 * im[..., 3] / 255
    else: g = im[..., :3].max(2).astype(np.float32) / 255
    c = 24; floor = float(max(np.percentile(np.concatenate([g[:c, :c].ravel(), g[:c, -c:].ravel(), g[-c:, :c].ravel(), g[-c:, -c:].ravel()]), 99.9), .02))
    if floor > .12: print(f"  warning: background is not black ({floor * 255:.0f}/255). Regenerate rather than fix.")
    return np.clip((g - floor * 1.5) / (1 - floor * 1.5), 0, 1)

def fit(m, size, pad, about=None):
    """crop to the shape, keep its hub in the middle, scale into size x size with pad (0..1) empty on every side"""
    ys, xs = np.where(m > .08)
    if not len(xs): sys.exit("empty image")
    if isinstance(about, str): fx, fy = (float(v) for v in about.split(",")); about = (ys.min() + fy * (ys.max() - ys.min()), xs.min() + fx * (xs.max() - xs.min()))
    cy, cx = about if about else ((ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2)
    r = max(cx - xs.min(), xs.max() - cx, cy - ys.min(), ys.max() - cy) + 1; k = size * (1 - 2 * pad) / (2 * r)
    M = np.float32([[k, 0, size / 2 - k * cx], [0, k, size / 2 - k * cy]])
    if k < 1: m = cv2.GaussianBlur(m, (0, 0), max(.45 / k - .3, .01))
    return M, np.clip(cv2.warpAffine(m, M, (size, size), flags=cv2.INTER_LINEAR), 0, 1)

def hub(m):
    """centre of the black hole inside the drawing, or None. The hole is the empty area the shape surrounds."""
    b = (m > .2).astype(np.uint8); h, w = b.shape; best = None
    closed = cv2.morphologyEx(b, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(w * .09) | 1,) * 2))
    n, lab, st, ce = cv2.connectedComponentsWithStats((closed == 0).astype(np.uint8))
    for i in range(1, n):
        x, y, W, H, a = st[i]
        if x > 0 and y > 0 and x + W < w and y + H < h and a > w * h * .002 and (best is None or a > best[0]): best = (a, i)
    if best is None: return None, None
    cx, cy = ce[best[1]]; N = 1440; th = np.arange(N) * 2 * np.pi / N; rr = np.arange(0, w // 2)
    ray = m[np.clip((cy + np.outer(np.sin(th), rr)).astype(int), 0, h - 1), np.clip((cx + np.outer(np.cos(th), rr)).astype(int), 0, w - 1)] > .5
    first = np.where(ray.any(1), ray.argmax(1), w).astype(np.float32); mid = float(np.median(first[first < w])); gap = first > mid * 1.3
    s = int(np.argmin(gap)); first, gap = np.roll(first, -s), np.roll(gap, -s); i = 0; R = first + 2
    while i < N:  # where the ray slips out between two lobes, end the ink in a sharp point instead of a blob
        if not gap[i]: i += 1; continue
        j = i
        while j < N and gap[j]: j += 1
        x = np.abs(np.linspace(-1, 1, j - i + 2)[1:-1]); tip = min(float(first[i:j].max()), mid * (1.25 + min((j - i) / N * 14, .9))); R[i:j] = mid * 1.02 + (tip - mid * 1.02) * (1 - x) ** 1.25; i = j
    R = np.roll(np.minimum(R, mid * 2.2), s); pts = np.stack([cx + R * np.cos(th), cy + R * np.sin(th)], 1)
    ink = np.zeros((h, w), np.uint8); cv2.fillPoly(ink, [np.round(pts * 16).astype(np.int32)], 255, cv2.LINE_AA, 4); return (cy, cx), ink.astype(np.float32) / 255

def save(name, alpha, rgb=None):
    a = (np.clip(alpha, 0, 1) * 255 + .5).astype(np.uint8); a[0] = a[-1] = 0; a[:, 0] = a[:, -1] = 0
    c = np.full(a.shape + (3,), 255, np.uint8) if rgb is None else (np.clip(rgb, 0, 1) * 255 + .5).astype(np.uint8)
    cv2.imwrite(str(name), np.dstack([c, a])); print(" ", name)

def grow(m, px): return cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * px + 1,) * 2))

def heart_of(full):
    """the middle of the thick parts only: a hot fill that always leaves a wide coloured rim"""
    hot = smooth(.72, .92, full); dt = cv2.GaussianBlur(cv2.distanceTransform((hot > .5).astype(np.uint8), cv2.DIST_L2, 5), (0, 0), 1.2)
    k = max(9, full.shape[0] // 9) | 1; near = cv2.blur(cv2.dilate(dt, np.ones((k, k), np.uint8)), (k, k)); return smooth(.44, .52, dt / np.maximum(near, 3)) * hot

def outlined(path, full, px):
    """four flat tones in ONE picture: black outline, dark step, body, and a hot heart in the thick parts. Tint it, or colour it with grad.
    Black stays black under any tint, so every random particle keeps its outline"""
    body, hot, heart = smooth(.12, .42, full), smooth(.72, .92, full), heart_of(full)
    save(path, cv2.GaussianBlur(grow(body, px), (0, 0), .7), np.repeat((body * (.42 + .32 * hot + .26 * heart))[..., None], 3, 2))

def cmd_layers(o):
    m = mask_of(o.raw); about, ink = hub(m); about = o.about or about; M, full = fit(m, o.size, o.pad, about); d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True)
    body = smooth(.12, .42, full); hot = smooth(.72, .92, full)
    save(d / f"{o.name}_body.png", body); save(d / f"{o.name}_hot.png", hot); save(d / f"{o.name}_heart.png", heart_of(full))
    back = cv2.GaussianBlur(grow(body, max(2, o.size // 200)), (0, 0), .8)
    if ink is not None:
        save(d / f"{o.name}_rim.png", back)
        i = np.clip(cv2.warpAffine(ink, M, (o.size, o.size), flags=cv2.INTER_LINEAR), 0, 1); i = np.maximum(cv2.GaussianBlur(grow(i, 1), (0, 0), .6), 0)
        save(d / f"{o.name}_ink.png", i); back = np.maximum(back, i)
    else: print("  no black centre found, so no ink layer")
    save(d / f"{o.name}_back.png", back)
    tone = .5 + .5 * smooth(.62, .88, full); save(d / f"{o.name}_cel.png", body, np.repeat(tone[..., None], 3, 2)); outlined(d / f"{o.name}_out.png", full, max(3, o.size // 110))

def cmd_cells(o):
    m = mask_of(o.raw); n = o.grid; H, W = m.shape; c = 1024 // n; out = np.zeros((1024, 1024), np.float32); d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True)
    cells = [m[H * y // n:H * (y + 1) // n, W * x // n:W * (x + 1) // n] for y in range(n) for x in range(n)]
    size = lambda a: max(np.ptp(np.where(a > .08)[0]), np.ptp(np.where(a > .08)[1])) if (a > .08).any() else 0
    big = max(size(a) for a in cells); pad = max(1 / 16, o.pad)
    for i, a in enumerate(cells):
        edge = float(max(a[0].max(), a[-1].max(), a[:, 0].max(), a[:, -1].max()))
        if edge > .15: print(f"  warning: cell {i + 1} touches its border, the drawing crosses the grid")
        if not (a > .08).any(): print(f"  warning: cell {i + 1} is empty"); continue
        if o.sequence:  # frames of one motion: same scale and same crop for all, so real movement is kept
            k = c * (1 - 2 * pad) / a.shape[0]; q = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); f = np.zeros((c, c), np.float32); s = (c - q.shape[0]) // 2, (c - q.shape[1]) // 2; f[s[0]:s[0] + q.shape[0], s[1]:s[1] + q.shape[1]] = q
        else: _, f = fit(a, c, pad + (1 - size(a) / big) * .25 * (1 - 2 * pad), o.about)
        y, x = divmod(i, n); out[y * c:(y + 1) * c, x * c:(x + 1) * c] = f
    save(d / f"{o.name}{n}x{n}_body.png", smooth(.12, .42, out)); save(d / f"{o.name}{n}x{n}_hot.png", smooth(.72, .92, out)); save(d / f"{o.name}{n}x{n}_cel.png", smooth(.12, .42, out), np.repeat((.5 + .5 * smooth(.62, .88, out))[..., None], 3, 2))
    outlined(d / f"{o.name}{n}x{n}_out.png", out, max(3, c // 85))
    print(f"  flipbook Grid{n}x{n}. Variants: FlipbookStartRandom = true, FlipbookFramerate 0. Sequence: FlipbookMode OneShot.")

def noise(size, base=4, octs=5, seed=1):
    r = np.random.default_rng(seed); out = np.zeros((size, size), np.float32)
    for i in range(octs):
        n = base * 2 ** i
        if n > size: break
        g = np.pad(r.random((n, n)).astype(np.float32), 2, mode="wrap"); v = ((np.arange(size) + .5) / size * n + 1.5).astype(np.float32)
        out += cv2.remap(g, *np.meshgrid(v, v), cv2.INTER_CUBIC) * .5 ** i
    out -= out.min(); return out / out.max()

def cmd_flip(o):
    m = mask_of(o.raw); about = o.about or hub(m)[0]; c = 256; S = c * 2; _, full = fit(m, S, .02, about); d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True)
    body = smooth(.12, .42, full); thick = cv2.distanceTransform((body > .5).astype(np.uint8), cv2.DIST_L2, 5); thick = np.sqrt(thick / thick.max()); n1, n2 = noise(S, 5, 4, o.seed), noise(S, 3, 3, o.seed + 7)
    y, x = np.mgrid[0:S, 0:S].astype(np.float32); cx = S / 2; r = np.hypot(x - cx, y - cx) / cx; sheet = np.zeros((1024, 1024), np.float32); hot = sheet.copy(); fill = heart_of(full) if o.heart else smooth(.72, .92, full); keep = .72 * thick + .28 * n1
    for i in range(16):
        t = i / 15; s = (.62 + .30 * (1 - (1 - min(t * 1.6, 1)) ** 3)); w = 16 * t * (n2 - .5) * r  # quick growth, then the thin ends go first
        sx = (x - cx) / s + cx + w; sy = (y - cx) / s + cx - w; e = max(0, (t - .22) / .78) ** 1.15 * 1.02
        a = cv2.remap(body, sx, sy, cv2.INTER_LINEAR) * smooth(e - .03, e + .05, cv2.remap(keep, sx, sy, cv2.INTER_LINEAR) + (.06 if t < .22 else 0))
        h = cv2.remap(fill, sx, sy, cv2.INTER_LINEAR) * (a > .5) * (1 - smooth(.45, .8, t))
        a, h = (cv2.resize(q, (c, c), interpolation=cv2.INTER_AREA) if i < 15 else np.zeros((c, c), np.float32) for q in (a, h)); p = 14
        for q in (a, h): q[:p] = q[-p:] = 0; q[:, :p] = q[:, -p:] = 0
        yy, xx = divmod(i, 4); sheet[yy * c:(yy + 1) * c, xx * c:(xx + 1) * c] = a; hot[yy * c:(yy + 1) * c, xx * c:(xx + 1) * c] = h
    save(d / f"{o.name}_body.png", sheet); save(d / f"{o.name}_hot.png", hot); print("  Grid4x4, FlipbookMode OneShot, FlipbookBlendFrames false for a hard anime look")

def cmd_strip(o):  # an AI ribbon -> beam texture that repeats along its length
    m = mask_of(o.raw); ys = np.where(m.max(1) > .1)[0]; a = m[max(ys[0] - 12, 0):ys[-1] + 12]; w = a.shape[1]; k = int(w * .22); t = smooth(0, 1, np.linspace(0, 1, k))[None]
    joins = np.abs(cv2.GaussianBlur(a[:, 1:2], (1, 9), 0) - cv2.GaussianBlur(a[:, -2:-1], (1, 9), 0)).mean() < .05; print("  repeats as drawn" if joins else "  ends did not match, blended the seam: check it by eye")
    if joins: k = 0; out = a
    else: out = a[:, :w - k].copy(); out[:, :k] = np.maximum(a[:, :k] * t, a[:, w - k:] * (1 - t))
    d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True); out = cv2.resize(out, (512, 256), interpolation=cv2.INTER_AREA); out[:3] = out[-3:] = 0
    for n, q in (("", smooth(.12, .42, out)), ("_hot", smooth(.72, .92, out))): q = np.rot90(q, -1); cv2.imwrite(str(d / f"{o.name}{n}.png"), np.dstack([np.full(q.shape + (3,), 255, np.uint8), (q * 255).astype(np.uint8)]))  # a Beam reads a texture along its HEIGHT
    print("  strip runs along the beam; TextureMode Wrap, TextureLength in studs")

def cmd_grad(o):
    im = cv2.imread(o.raw, -1).astype(np.float32) / 255; g = im[..., :3].max(2) if im[..., :3].min() < .98 else im[..., 3]
    cols = np.array([[int(h.strip("# ")[i:i + 2], 16) / 255 for i in (4, 2, 0)] for h in o.ramp.split(",")]); u = np.linspace(0, 1, len(cols)); lo, hi = np.percentile(g[im[..., 3] > .5], [2, 98]); g = np.clip((g - lo) / max(hi - lo, 1e-3), 0, 1)
    p = pathlib.Path(o.raw); save(p.with_name(p.stem + "_grad.png"), im[..., 3], np.dstack([np.interp(g, u, cols[:, k]) for k in range(3)]))

def cmd_make(o):
    d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True); S = 512; y, x = np.mgrid[0:S, 0:S].astype(np.float32); u, v = (x + .5) / S * 2 - 1, (y + .5) / S * 2 - 1; r = np.hypot(u, v); th = np.arctan2(v, u)
    for k in o.what:
        if k == "glow": a = np.clip(1 - r / .97, 0, 1) ** 2.4; a = np.where(a < .035, 0, (a - .035) / .965)
        elif k == "streak": a = np.clip(1 - np.abs(u) / (.16 * np.clip((1 - np.abs(v)) * 1.05, 0, 1) ** .8 + 1e-4), 0, 1) ** .9 * smooth(1, .82, np.abs(v))  # points up
        elif k == "flare":  # long thin 4-point ignition glint
            f = lambda p, q, l, w: np.clip(1 - np.abs(q) / (w * np.clip(1 - np.abs(p) / l, 0, 1) ** 1.5 + 1e-4), 0, 1); a = np.maximum(np.maximum(f(u, v, .97, .035), f(v, u, .62, .03)), np.clip(1 - r / .16, 0, 1) ** 1.5)
        elif k == "ribbon":  # runs left to right, tiles along x, fibrous, soft ends across the width
            n = noise(S, 3, 5, 5); fib = cv2.resize(n[:, :], (S, S)); q = cv2.resize(np.repeat(noise(S, 24, 3, 9)[:, :1], S, 1), (S, S)); wob = v + .10 * np.sin(2 * np.pi * (x / S) + 1) + .05 * np.sin(4 * np.pi * (x / S)); a = smooth(.86, .5, np.abs(wob)) * (.35 + .65 * smooth(.35, .7, .55 * q + .45 * fib)); a = np.maximum(a, smooth(.12, .03, np.abs(wob)))
        elif k == "noise": a = noise(S, 5, 5, 3)
        elif k == "dust": rr = r + .22 * (noise(S, 4, 4, 11) - .5); a = smooth(.86, .2, rr) * (.55 + .45 * noise(S, 6, 4, 12))
        elif k == "lines":  # manga speed lines: thin wedges from the edge towards an empty middle, uneven length and gaps
            g = np.random.default_rng(7); a = np.zeros((S, S), np.float32)
            for t in np.linspace(-np.pi, np.pi, 84, endpoint=False) + g.uniform(-.03, .03, 84):
                w, r0 = g.uniform(.006, .022), g.uniform(.42, .72); dt = np.abs((th - t + np.pi) % (2 * np.pi) - np.pi); a = np.maximum(a, np.clip((w * np.clip((r - r0) / (1 - r0), 0, 1) - dt) / .004, 0, 1))
            a *= smooth(1, .96, r)
        elif k == "rays":  # sunburst behind a prize: eleven broad wedges, uneven widths, crisp sides, fading out towards the rim
            g = np.random.default_rng(4); a = np.zeros((S, S), np.float32); n = 11
            for i in range(n):
                t, w, l = -np.pi + (i + g.uniform(-.16, .16)) * 2 * np.pi / n, g.uniform(.085, .19), g.uniform(.74, .97); dt = np.abs((th - t + np.pi) % (2 * np.pi) - np.pi)
                a = np.maximum(a, np.clip((w - dt) * np.maximum(r, .02) / .008, 0, 1) * smooth(l, l * .3, r))
        elif k == "bar": a = smooth(.98, .55, np.abs(v))  # solid beam core: soft across the width, constant along the length
        elif k == "softbar": a = np.clip(1 - np.abs(v) / .97, 0, 1) ** 2.2; a = np.where(a < .035, 0, (a - .035) / .965)  # light round a beam
        elif k == "slash":  # one sword-cut stroke, needle ends, belly off centre, a thin second scratch
            f = lambda uu, vv, l, w: np.clip((w * np.clip(1 - np.abs(uu / l) ** 1.6, 0, 1) ** 1.2 - np.abs(vv)) / .006, 0, 1); a = np.maximum(f(u + .05, v - .05 * u * u, .95, .055), f(u - .2, v + .11, .6, .012))
        else: sys.exit(f"unknown texture {k}: glow streak flare ribbon noise dust lines rays slash bar softbar")
        if k in ("ribbon", "bar", "softbar"): a = np.rot90(a, -1)  # a Beam reads a texture along its HEIGHT
        if k in ("ribbon", "noise", "bar", "softbar"): cv2.imwrite(str(d / f"{k}.png"), np.dstack([np.full((S, S, 3), 255, np.uint8), (np.clip(a, 0, 1) * 255).astype(np.uint8)])); print(" ", d / f"{k}.png")
        else: save(d / f"{k}.png", a)

STROKES = ("shock", "brush", "petal", "splat")
def stroke(style, seed, W=512, H=1024):
    """one arc of a ring as a brush stroke. x = across (right side = outer, leading edge), y = along the arc, needle ends.
    Returns body, hot fill, worn body (torn into streaks for the break-up) and the black back of body and worn"""
    g = np.random.default_rng(seed); SS = 2; w, h = W * SS, H * SS
    s = ((np.arange(w) + .5) / w * 2 - 1)[None].astype(np.float32); t = ((np.arange(h) + .5) / h)[:, None].astype(np.float32)
    n = lambda k, sd: np.interp(np.linspace(0, 1, h), np.linspace(0, 1, k), np.random.default_rng(sd).uniform(-1, 1, k))[:, None].astype(np.float32)
    belly = {"shock": .62, "brush": .7, "petal": .5, "splat": .55}[style]  # the thick part sits off centre: a stroke has a start and an end
    e = np.where(t < belly, t / belly, (1 - t) / (1 - belly)); e = np.clip((e - .02) / .98, 0, 1)
    fat = np.sin(e * np.pi / 2) ** (.75 if style != "petal" else .6)
    edge = .28 + .05 * n(9, seed + 1); outer = np.broadcast_to(edge * fat, (h, 1)).copy(); inner = -(.30 + .10 * n(7, seed + 2)) * fat
    teeth = np.zeros((h, w), bool); S = np.broadcast_to(s, (h, w))
    def tooth(at, wide, reach, lean, side, power):  # concave needle that leans along the stroke
        q = np.clip((side * S - side * base) / reach, 0, 1.2); c = at + lean * q; return (q <= 1) & (side * S >= side * base - .02) & (np.abs(t - c) < wide * np.clip(1 - q, 0, 1) ** power)
    env = lambda at: float(np.interp(at, [0, .12, belly, .9, 1], [.05, .45, 1, .4, .05]))
    if style == "shock":  # a few big blades swept along the stroke, uneven like torn metal. Many small even ones look like hair
        base = outer * .55; at = g.uniform(.14, .2)
        while at < .84:
            big = g.random() < .45; teeth |= tooth(at, g.uniform(.045, .07) if big else g.uniform(.022, .038), env(at) * (g.uniform(.6, .78) if big else g.uniform(.28, .45)), g.uniform(.09, .15) if big else g.uniform(.05, .09), 1, 1.35); at += g.uniform(.07, .15)
        base = inner * .55; at = g.uniform(.2, .3)
        while at < .74: teeth |= tooth(at, g.uniform(.025, .045), env(at) * g.uniform(.3, .7), -g.uniform(.1, .2), -1, 1.2); at += g.uniform(.12, .22)
    elif style == "petal":
        k = 6; u = t * k; lobe = np.sqrt(np.clip(1 - (2 * (u % 1) - 1) ** 2, 0, 1)); outer = (.16 + .42 * lobe * (.8 + .2 * n(k, seed + 3))) * np.clip(fat * 1.15, 0, 1); inner = -(.22 + .06 * n(6, seed + 2)) * fat
    elif style == "splat":  # ink thrown outwards: clumps of blunt fingers, long next to short, a few drops off the longest
        base = outer * .5; at = .1
        while at < .9:
            for _ in range(g.integers(2, 5)):
                if at > .92: break
                r = env(at) * g.uniform(.3, .85); wd = g.uniform(.014, .03); teeth |= tooth(at, wd * 1.5, r, g.uniform(.0, .05), 1, .62)
                if r > .5: c, rr = float(outer.max()) * .5 + r + g.uniform(.0, .06), g.uniform(.03, .05); teeth |= ((S - c) / rr) ** 2 + ((t - at - .045) / (rr * .2)) ** 2 < 1
                at += g.uniform(.022, .05)
            at += g.uniform(.05, .12)
    body = ((S < outer) & (S > inner)) | teeth
    bristle = np.zeros((h, w), bool)  # dry-brush slits: they follow the stroke, open towards its tail, and never cross the leading edge
    for _ in range({"shock": 7, "brush": 15, "petal": 0, "splat": 4}[style]):
        c, a, l = g.uniform(-.34, .10 if style != "brush" else .2), g.uniform(.02, .3), g.uniform(.16, .5); q = np.clip((t - a) / l, 0, 1); bristle |= (np.abs(S - c * np.maximum(fat, .2) - .02 * np.sin(q * 5)) < g.uniform(.008, .026) * np.clip(1 - q, 0, 1) ** .7) & (t > a - .0) & (t < a + l)
    body &= ~bristle
    if style == "brush":  # loose hairs hug the stroke, one outside, two inside
        for off, wd, a, b, top in ((.10, .016, .3, .95, 1), (-.09, .02, .1, .8, 0), (-.19, .012, .25, .72, 0)):
            q = np.clip((t - a) / (b - a), 0, 1); body |= np.abs(S - (outer if top else inner) - off * np.sin(q * np.pi)) < wd * np.sin(q * np.pi)
    hot = (S < outer * .72) & (S > np.maximum(inner * .12, outer - .30 * fat)) & body  # narrow hot band right behind the leading edge
    if style == "petal": hot = (S < outer - .13) & (S > inner + .13) & (fat > .4)
    m = cv2.resize(noise(1024, 8, 5, seed + 9)[:, :512], (w, h)); f = cv2.resize(noise(1024, 32, 3, seed + 4)[:96], (w, h))  # f is stretched along the stroke, so it tears into streaks like dry paint
    order = .45 * m + .4 * f + .3 * fat * (1 - np.abs(S)); worn = body & (order > np.quantile(order[body], .5))
    for q in (body, hot, worn): q[:18 * SS] = q[-18 * SS:] = False; q[:, :18 * SS] = q[:, -18 * SS:] = False
    k = lambda q: cv2.resize(cv2.GaussianBlur(q.astype(np.float32), (0, 0), .9), (W, H), interpolation=cv2.INTER_AREA)
    fatten = lambda q: cv2.dilate(q.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (57, 25)))  # an arc is about 5x longer than it is wide, so the picture is squeezed: this outline comes out even
    return k(body), k(hot), k(worn), k(fatten(body)), k(fatten(worn))

def cmd_stroke(o):
    d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True)
    for st in o.what:
        for i, v in enumerate("ab"):
            for part, a in zip(("body", "hot", "worn", "back", "wornback"), stroke(st, o.seed * 100 + i * 17 + STROKES.index(st) * 31)): save(d / f"stroke_{st}{v}_{part}.png", a)

def cmd_check(o):
    bad = 0
    for f in sorted(glob.glob(str(pathlib.Path(o.dir) / "*.png"))):
        im = cv2.imread(f, -1); n = pathlib.Path(f).stem; e = []
        if im.ndim < 3 or im.shape[2] != 4: print(f"{n:24} FAIL no alpha channel"); bad += 1; continue
        a = im[..., 3].astype(int); h, w = a.shape; tile = n.startswith(("ribbon", "noise", "strands", "bar", "softbar"))
        if a.max() < 200: e.append("too faint")
        if not tile and max(a[0].max(), a[-1].max(), a[:, 0].max(), a[:, -1].max()): e.append("touches the border")
        if tile and np.abs(a[:, 0] - a[:, -1]).mean() > 3 * np.abs(np.diff(a, axis=1)).mean() + 1: e.append("visible seam")
        if h not in (128, 256, 512, 1024) or w not in (128, 256, 512, 1024): e.append(f"odd size {w}x{h}")
        ghost = ((a > 0) & (a < 9)).mean() * 100
        if ghost > 12: e.append(f"{ghost:.0f}% ghost pixels (a faint square will show)")
        edge = im[..., :3][(a > 8) & (a < 90)]
        if edge.size and edge.max(1).mean() < 90 and "_out" not in n: e.append("dark fringe")
        if h == 1024 and w == 1024:
            c = 256 if "2x2" not in n else 512; g = max(a[c - 2:c + 2].max(), a[:, c - 2:c + 2].max())
            if g: e.append("cell gutter not empty")
        print(f"{n:24} {w}x{h} filled {(a > 128).mean() * 100:4.1f}%  {'ok' if not e else 'FIX ' + '; '.join(e)}"); bad += bool(e)
    print("all clean" if not bad else f"{bad} to look at")

def cmd_show(o):
    t = []
    for f in sorted(glob.glob(str(pathlib.Path(o.dir) / "*.png"))):
        im = cv2.resize(cv2.imread(f, -1), (170, 170), interpolation=cv2.INTER_AREA).astype(np.float32)
        if im.ndim < 3 or im.shape[2] < 4: continue
        a = im[..., 3:] / 255; ink = pathlib.Path(f).stem.rsplit("_", 1)[-1] in ("ink", "back"); c = im[..., :3] * (0 if ink else 1)
        s = np.hstack([(c * a + np.array(b, np.float32) * (1 - a)).astype(np.uint8) for b in ((24, 18, 18), (150, 120, 105), (235, 205, 160))]); s = cv2.copyMakeBorder(s, 0, 22, 0, 6, cv2.BORDER_CONSTANT); cv2.putText(s, pathlib.Path(f).stem, (4, 187), 0, .45, (255, 255, 255), 1, cv2.LINE_AA); t.append(s)
    while len(t) % 3: t.append(np.zeros_like(t[0]))
    s = np.vstack([np.hstack(t[i:i + 3]) for i in range(0, len(t), 3)]); cv2.imwrite(o.out, s); print(o.out, s.shape[1], "x", s.shape[0])

if __name__ == "__main__":
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); s = a.add_subparsers(dest="c", required=True)
    for n in ("layers", "cells", "flip", "strip"):
        p = s.add_parser(n); p.add_argument("raw"); p.add_argument("--name", required=True); p.add_argument("--out", default="tex"); p.add_argument("--size", type=int, default=512); p.add_argument("--pad", type=float, default=.04); p.add_argument("--grid", type=int, default=2); p.add_argument("--sequence", action="store_true"); p.add_argument("--heart", action="store_true", help="flip: narrow hot fill, for drawings with little grey in them"); p.add_argument("--seed", type=int, default=1); p.add_argument("--about", help="hub as x,y fractions of the drawing's box, e.g. 0.95,0.5 for a crescent opening right: it then turns round the hit point")
    p = s.add_parser("grad"); p.add_argument("raw"); p.add_argument("--ramp", required=True)
    p = s.add_parser("make"); p.add_argument("what", nargs="+"); p.add_argument("--out", default="tex")
    p = s.add_parser("stroke"); p.add_argument("what", nargs="+", choices=STROKES); p.add_argument("--out", default="tex"); p.add_argument("--seed", type=int, default=1)
    p = s.add_parser("check"); p.add_argument("dir")
    p = s.add_parser("show"); p.add_argument("dir"); p.add_argument("--out", default="textures.png")
    o = a.parse_args(); globals()["cmd_" + o.c](o)
