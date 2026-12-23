"""The eyes. Photographs a frozen effect in Roblox Studio and measures it against a reference.

  python vfx_eyes.py status                              Studio windows, whether the screens are awake, local content folder
  python vfx_eyes.py push A.luau B.luau --tex DIR        make the modules and textures loadable in Studio, prints the Luau line
  python vfx_eyes.py watch --pid N --out shots           wait for VFXEyes and save every frozen frame (start this FIRST)
  python vfx_eyes.py film --pid N --out fx.mp4           record Eyes.film as a real-time video, to judge the MOTION
  python vfx_eyes.py sheet shots --cols 4 --out s.png    contact sheet (add --grey for the value check, --thumb for the 5% size check)
  python vfx_eyes.py measure shots                       brightness, white %, black %, colour strength, coloured size per frame + palette
  python vfx_eyes.py video clip.mp4 --out ref            turn a reference clip into frames, a sheet of its key moments and a timing curve
  python vfx_eyes.py compare ref/curve.json shots/curve.json      side-by-side pass/fail table

Needs Windows, numpy, opencv-python; ffmpeg is not needed. Studio draws NOTHING while the screens are asleep: check status first.
"""
import argparse, ctypes, glob, hashlib, html, json, os, pathlib, shutil, subprocess, sys, time
import numpy as np, cv2

# ------------------------------------------------------------------ Windows capture
def _win():
    from ctypes import wintypes as W
    u, g = ctypes.windll.user32, ctypes.windll.gdi32; u.SetProcessDPIAware(); V = ctypes.c_void_p
    for f in (u.GetWindowDC, g.CreateCompatibleDC, g.CreateCompatibleBitmap, g.SelectObject): f.restype = V
    for f, a in ((u.GetWindowDC, [W.HWND]), (g.CreateCompatibleDC, [V]), (g.CreateCompatibleBitmap, [V, ctypes.c_int, ctypes.c_int]), (g.SelectObject, [V, V]),
                 (u.PrintWindow, [W.HWND, V, ctypes.c_uint]), (g.GetDIBits, [V, V, ctypes.c_uint, ctypes.c_uint, V, V, ctypes.c_uint]),
                 (g.DeleteObject, [V]), (g.DeleteDC, [V]), (u.ReleaseDC, [W.HWND, V])): f.argtypes = a
    return u, g, W

def windows(pid=None):
    u, g, W = _win(); out = []
    def cb(h, _):
        p = W.DWORD(); u.GetWindowThreadProcessId(h, ctypes.byref(p)); b = ctypes.create_unicode_buffer(200); u.GetWindowTextW(h, b, 200)
        if u.IsWindowVisible(h) and (p.value == pid if pid else b.value.endswith("Roblox Studio")):
            r = W.RECT(); u.GetWindowRect(h, ctypes.byref(r)); out.append((h, p.value, b.value, r.right - r.left, r.bottom - r.top, bool(u.IsIconic(h))))
        return True
    u.EnumWindows(ctypes.WINFUNCTYPE(ctypes.c_bool, W.HWND, W.LPARAM)(cb), 0); return out

def grab(h):
    u, g, W = _win(); r = W.RECT(); u.GetWindowRect(h, ctypes.byref(r)); w, hh = r.right - r.left, r.bottom - r.top
    d = u.GetWindowDC(h); m = g.CreateCompatibleDC(d); b = g.CreateCompatibleBitmap(d, w, hh); o = g.SelectObject(m, b); u.PrintWindow(h, m, 2)
    class BI(ctypes.Structure): _fields_ = [("s", W.DWORD), ("w", W.LONG), ("h", W.LONG), ("p", W.WORD), ("c", W.WORD), ("x", W.DWORD * 6)]
    bi = BI(40, w, -hh, 1, 32); buf = np.empty((hh, w, 4), np.uint8); g.GetDIBits(m, b, 0, hh, buf.ctypes.data, ctypes.byref(bi), 0)
    g.SelectObject(m, o); g.DeleteObject(b); g.DeleteDC(m); u.ReleaseDC(h, d); return buf[..., :3].copy()

def idle_seconds():
    class L(ctypes.Structure): _fields_ = [("s", ctypes.c_uint), ("t", ctypes.c_uint)]
    l = L(8, 0); ctypes.windll.user32.GetLastInputInfo(ctypes.byref(l)); return ((ctypes.windll.kernel32.GetTickCount() - l.t) & 0xFFFFFFFF) / 1000

def content_dir():
    """The content folder of the Studio that is running (it changes with every Studio update)."""
    r = subprocess.run(["powershell", "-NoProfile", "-Command", "(Get-Process RobloxStudioBeta -EA SilentlyContinue | select -First 1).Path"], capture_output=True, text=True).stdout.strip()
    if not r: sys.exit("Roblox Studio is not running.")
    d = pathlib.Path(r).parent / "content" / "vfxeyes"; d.mkdir(exist_ok=True); return d

# ------------------------------------------------------------------ the marker strip drawn by VFXEyes.luau
def find_view(im):
    """viewport rectangle and marker cell size, from the magenta cell and the cyan corner cell"""
    b, g, r = im[..., 0].astype(int), im[..., 1].astype(int), im[..., 2].astype(int)
    mag = (r > 235) & (b > 235) & (g < 20); cy = (g > 235) & (b > 235) & (r < 20)
    n, _, st, _ = cv2.connectedComponentsWithStats(mag.astype(np.uint8)); best = [s for s in st[1:] if s[4] > 60 and .7 < s[2] / max(s[3], 1) < 1.4]
    if not best: return None
    x, y, c = best[0][0], best[0][1], best[0][2]
    n, _, st, _ = cv2.connectedComponentsWithStats(cy.astype(np.uint8)); far = [s for s in st[1:] if s[4] > 60 and s[1] > y + 100]
    if not far: return None
    f = max(far, key=lambda s: s[0] + s[1]); return x, y, f[0] + f[2] - x, f[1] + f[3] - y, c

def read_mark(im, v):
    x, y, w, h, c = v; y0 = y + c // 2; px = lambda i: im[y0, min(int(x + c * (i + .5)), im.shape[1] - 1)].astype(int)
    a, z = px(0), px(9)
    if not (a[2] > 200 and a[1] < 60 and z[1] > 200 and z[2] < 60): return None
    return sum(1 << i for i in range(8) if px(i + 1).min() > 128)

def cmd_watch(o):
    w = [x for x in windows(o.pid) if x[3] > 700]
    if not w: sys.exit("No Studio window found. Run: vfx_eyes.py status")
    h = max(w, key=lambda x: x[3] * x[4])[0]; d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True)
    for f in d.glob("shot_*.png"): f.unlink()
    end, view, last, seen, n, fresh = time.time() + o.timeout, None, None, set(), 0, False
    while time.time() < end:
        im = grab(h); view = find_view(im) if view is None else view
        if view is None: time.sleep(.05); continue
        k = read_mark(im, view)
        if k is None: view = None; continue
        fresh = fresh or k < 255  # ignore the "done" mark still on screen from an earlier run
        if k == 255 and fresh: print(f"done: {n} photos in {d}"); return
        if k and k not in seen and k == last and k <= max(seen, default=0) + 6:  # same mark on two grabs in a row = the frame has settled
            x, y, W, H, c = view; cv2.imwrite(str(d / f"shot_{k:03d}.png"), im[y:y + H, x:x + W]); seen.add(k); n += 1
        last = k; time.sleep(.015)
    print(f"stopped after {o.timeout}s with {n} photos in {d}" + ("" if n else ". Is the Studio window visible and are the screens awake?"))

def cmd_film(o):
    """records what Eyes.film plays and writes a real-time mp4"""
    w = [x for x in windows(o.pid) if x[3] > 700]
    if not w: sys.exit("No Studio window found.")
    h = max(w, key=lambda x: x[3] * x[4])[0]; end, view, fr, t0 = time.time() + o.timeout, None, [], None
    while time.time() < end:
        im = grab(h); view = find_view(im) if view is None else view
        if view is None: time.sleep(.05); continue
        k = read_mark(im, view)
        if k == 2:
            t0 = t0 or time.time(); x, y, W, H, c = view; fr.append((time.time() - t0, cv2.resize(im[y + c:y + H - c, x:x + W], (1280, int(1280 * (H - 2 * c) / W) // 2 * 2), interpolation=cv2.INTER_AREA)))
        elif fr and (k is None or k == 255): break
        elif k is None: view = None
    if len(fr) < 5: sys.exit("nothing recorded: start this BEFORE Eyes.film")
    n = int(fr[-1][0] / o.slow * 30); ts = np.array([t for t, _ in fr]); hh, ww = fr[0][1].shape[:2]; tmp = str(pathlib.Path(o.out).with_suffix(".raw.mp4"))
    v = cv2.VideoWriter(tmp, cv2.VideoWriter_fourcc(*"mp4v"), 30, (ww, hh))
    for r in range(o.loop):
        for i in range(n): v.write(fr[int(np.abs(ts - i / 30 * o.slow).argmin())][1])
    v.release(); ff = shutil.which("ffmpeg")  # phones need h264; without ffmpeg the plain mp4 is kept
    if ff and subprocess.run([ff, "-y", "-loglevel", "error", "-i", tmp, "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", o.out]).returncode == 0: os.unlink(tmp)
    else: os.replace(tmp, o.out)
    print(f"{o.out}: {len(fr)} grabs, {n / 30:.1f} s at 30 fps ({len(fr) / max(n, 1):.1f} real pictures per frame, below 1 means some repeat)")

# ------------------------------------------------------------------ sheets and measuring
def load(d):
    fs = sorted(glob.glob(str(pathlib.Path(d) / "shot_*.png")))
    if not fs: sys.exit(f"no shot_*.png in {d}")
    return fs, [cv2.imread(f) for f in fs]

def body(im):  # the picture without the marker strip and the label
    h = im.shape[0]; return im[int(h * .026):int(h * .945)]

def cmd_sheet(o):
    fs, ims = load(o.dir); ims = [im for i, im in enumerate(ims, 1) if (i in o.pick if o.pick else i > 1)]; tiles = []  # photo 1 is the empty stage
    for im in ims:
        h, w = im.shape[:2]; pic, lab = body(im), im[int(h * .948):]
        if o.crop: x, y, W, H = o.crop; ph, pw = pic.shape[:2]; pic = pic[int(y * ph):int((y + H) * ph), int(x * pw):int((x + W) * pw)]
        if o.grey: pic = cv2.cvtColor(cv2.cvtColor(pic, cv2.COLOR_BGR2GRAY), cv2.COLOR_GRAY2BGR)
        tw = o.width; th = int(tw * pic.shape[0] / pic.shape[1])
        if o.thumb: pic = cv2.resize(cv2.resize(pic, (tw // 6, th // 6), interpolation=cv2.INTER_AREA), (tw, th), interpolation=cv2.INTER_NEAREST)
        lw = int(lab.shape[1] * 26 / lab.shape[0]); lab = cv2.resize(lab, (lw, 26), interpolation=cv2.INTER_AREA)[:, :tw]
        lab = cv2.copyMakeBorder(lab, 0, 0, 0, tw - lab.shape[1], cv2.BORDER_CONSTANT); tiles.append(np.vstack([cv2.resize(pic, (tw, th), interpolation=cv2.INTER_AREA), lab]))
    save_grid(tiles, o.cols, o.out)

def save_grid(tiles, cols, out):
    while len(tiles) % cols: tiles.append(np.zeros_like(tiles[0]))
    tiles = [cv2.copyMakeBorder(t, 0, 4, 0, 4, cv2.BORDER_CONSTANT, value=(40, 40, 40)) for t in tiles]
    s = np.vstack([np.hstack(tiles[i:i + cols]) for i in range(0, len(tiles), cols)]); cv2.imwrite(out, s); print(out, f"{s.shape[1]}x{s.shape[0]}")

def stats(im, base=None):
    im = cv2.resize(im, (640, int(640 * im.shape[0] / im.shape[1])), interpolation=cv2.INTER_AREA).astype(np.float32); lum = im @ np.array([.114, .587, .299], np.float32)
    hi, lo = im.max(2), im.min(2); s = (hi - lo) / np.maximum(hi, 1)
    fx = np.abs(im - base).max(2) > 26 if base is not None else lum > 60
    px = max(int(fx.sum()), 1)
    return dict(lum=round(float(lum.mean()), 1), cover=round(float(fx.mean()) * 100, 2), white=round(float((fx & (lo > 215)).sum()) / px * 100, 1), black=round(float((fx & (hi < 45)).sum()) / px * 100, 1),
                vivid=round(float((fx & (s > .45) & (hi > 90)).sum()) / px * 100, 1), washed=round(float((fx & (s < .25) & (hi > 150) & (lo <= 215)).sum()) / px * 100, 1)), im, fx

HEAD = "lum = mean brightness 0-255 | cover = % of screen the effect touches | of the effect's own pixels: white core %, black ink %, vivid colour %, washed-out %"
def report(rows, pix, out):
    print(HEAD); print(f"{'frame':>16} {'lum':>6} {'cover':>6} {'white':>6} {'black':>6} {'vivid':>6} {'washed':>6}")
    for n, r in rows: print(f"{n:>16} {r['lum']:6} {r['cover']:6} {r['white']:6} {r['black']:6} {r['vivid']:6} {r['washed']:6}  " + "#" * int(min(r["cover"], 60) / 1.5))
    pal = []
    if pix:
        P = np.concatenate(pix); lum = P @ np.array([.114, .587, .299], np.float32); sat = P.max(1) - P.min(1)
        for a, b in ((225, 256), (180, 225), (130, 180), (80, 130), (35, 80), (0, 35)):
            m = (lum >= a) & (lum < b) & ((sat > 35) | (a >= 225) | (b <= 35))
            if m.sum() > 40: c = np.median(P[m], 0)[::-1].astype(int); pal.append(["#%02X%02X%02X" % tuple(c), round(float(m.mean()) * 100, 1)])
        print("palette, light to dark (share of effect): " + "  ".join(f"{h} {p}%" for h, p in pal))
    for n, r in rows: r["frame"] = bool(r["cover"] > 70 and r["vivid"] < 8)  # the whole screen changed: an impact frame, judged separately
    ifr = [n for n, r in rows if r["frame"]]; print(f"impact frames: {', '.join(ifr) or 'none'}")
    pk = max(rows, key=lambda r: r[1]["cover"])[1]; js = dict(rows=rows, palette=pal, peak=pk)
    pathlib.Path(out).write_text(json.dumps(js, indent=1), encoding="utf-8"); print("saved", out)

def cmd_measure(o):
    fs, ims = load(o.dir); ims = [body(i) for i in ims]; base = None
    if o.base: base = cv2.resize(ims[o.base - 1], (640, int(640 * ims[0].shape[0] / ims[0].shape[1])), interpolation=cv2.INTER_AREA).astype(np.float32)
    rows, pix = [], []
    for i, (f, im) in enumerate(zip(fs, ims), 1):
        if i == o.base: continue
        r, small, fx = stats(im, base); rows.append((pathlib.Path(f).stem, r)); pix.append(small[fx][::7])
    report(rows, pix, str(pathlib.Path(o.dir) / "curve.json"))

def cmd_video(o):
    cap = cv2.VideoCapture(o.clip); fps = cap.get(cv2.CAP_PROP_FPS) or 30; d = pathlib.Path(o.out); d.mkdir(parents=True, exist_ok=True)
    small, i, a, b = [], 0, int(o.start * fps), int(o.end * fps) if o.end else 10 ** 9
    while True:
        ok, f = cap.read()
        if not ok or i > b: break
        if i >= a:
            if o.crop: x, y, W, H = o.crop; h, w = f.shape[:2]; f = f[int(y * h):int((y + H) * h), int(x * w):int((x + W) * w)]
            small.append((i, cv2.resize(f, (480, int(480 * f.shape[0] / f.shape[1])), interpolation=cv2.INTER_AREA)))
        i += 1
    if len(small) < 3: sys.exit("too few frames read")
    diff = np.array([0] + [float(np.abs(small[k][1].astype(int) - small[k - 1][1].astype(int)).mean()) for k in range(1, len(small))])
    # key moments: the biggest frame-to-frame jumps, kept apart, plus an even spread so quiet parts show too
    pick = {0, len(small) - 1}
    for k in np.argsort(diff)[::-1]:
        if len(pick) >= o.n * 2 // 3: break
        if all(abs(k - p) >= 2 for p in pick): pick.add(int(k))
    for k in np.linspace(0, len(small) - 1, o.n):
        if len(pick) < o.n: pick.add(int(k))
    tiles = []
    for k in sorted(pick):
        n, f = small[k]; t = cv2.copyMakeBorder(f, 0, 26, 0, 0, cv2.BORDER_CONSTANT); cv2.putText(t, f"f{n}  {n / fps:.3f}s  jump {diff[k]:.0f}", (6, t.shape[0] - 8), 0, .5, (255, 255, 255), 1, cv2.LINE_AA); tiles.append(t)
    save_grid(tiles, o.cols, str(d / "sheet.png"))
    base = small[min(o.base, len(small) - 1)][1].astype(np.float32) if o.base >= 0 else np.median(np.stack([f for _, f in small[::max(1, len(small) // 40)]]), 0); base = cv2.resize(base, (640, int(640 * base.shape[0] / base.shape[1]))).astype(np.float32)
    step = max(1, len(small) // 60); rows, pix = [], []
    for k in range(0, len(small), step): r, s, fx = stats(small[k][1], base); rows.append((f"{small[k][0] / fps:.2f}s", r)); pix.append(s[fx][::11])
    print(f"{fps:.2f} fps, {len(small)} frames. Biggest jumps (cuts, flashes, hits): " + ", ".join(f"{small[k][0] / fps:.2f}s" for k in sorted(np.argsort(diff)[::-1][:14])))
    report(rows, pix, str(d / "curve.json"))

def cmd_compare(o):
    a, b = (json.loads(pathlib.Path(p).read_text(encoding="utf-8")) for p in (o.ref, o.mine)); bad = 0
    def best(j, k, f=max):  # normal frames only, and ignore frames where the effect is a speck
        rs = [r[1] for r in j["rows"] if not r[1].get("frame")]; big = max(r["cover"] for r in rs)
        if k == "cover": return f(r[k] for r in rs)
        v = [r[k] for r in rs if r["cover"] > big * .15]; return round(float(np.percentile(v, 90 if k in ("white", "black") else 50)), 1)
    print(f"{'check':34}{'reference':>10}{'mine':>8}  verdict")
    for name, k, f, test, fix in (
        ("peak size on screen %", "cover", max, lambda r, m: m >= r * .6, "bigger payoff, or a closer camera"),
        ("quiet moments exist (min size %)", "cover", min, lambda r, m: m <= max(r * 2.5, 2), "too much happening all the time: stagger, add a gap"),
        ("white core on strong frames %", "white", max, lambda r, m: min(r * .5, 6) <= m <= max(r * 1.8, 18), "white should be a small core: too little = no heat, too much = colour lost"),
        ("black ink on strong frames %", "black", max, lambda r, m: m >= min(r * .4, 6), "add a Brightness 0 layer behind or inside the bright one"),
        ("vivid colour, typical frame %", "vivid", max, lambda r, m: m >= r * .7, "use a more saturated body colour, lower its Brightness, shrink the white layer, add a coloured halo"),
        ("washed-out pixels, typical %", "washed", max, lambda r, m: m <= max(r * 1.6, 25), "too many additive layers on top of each other")):
        r, m = best(a, k, f), best(b, k, f); ok = test(r, m); bad += not ok
        print(f"{name:34}{r:10}{m:8}  {'ok' if ok else 'FIX: ' + fix}")
    print("Only fair when both cameras stand still and both maps are about as bright: vivid and black score lower on a daylight map.")
    print("Numbers only catch faults. Now look at the sheet next to the reference sheet." if not bad else f"{bad} to fix, then photograph again.")

# ------------------------------------------------------------------ getting code and textures into Studio without uploading
def cmd_push(o):
    d = content_dir(); body_ = []
    for i, f in enumerate(o.files):
        p = pathlib.Path(f); src = p.read_text(encoding="utf-8-sig")
        body_.append(f'<Item class="ModuleScript" referent="R{i}"><Properties><string name="Name">{p.stem}</string><ProtectedString name="Source"><![CDATA[{src.replace("]]>", "]] >")}]]></ProtectedString></Properties></Item>')
    pics = {t.stem: f"{t.stem}_{hashlib.md5(t.read_bytes()).hexdigest()[:6]}.png" for t in sorted(pathlib.Path(o.tex).glob("*.png"))} if o.tex else {}  # Studio caches by address, so a changed picture needs a new name
    src = "return {" + ", ".join(f'["{n}"] = "rbxasset://vfxeyes/{p}"' for n, p in pics.items()) + "}"  # local preview addresses, one table for every effect
    body_.append(f'<Item class="ModuleScript" referent="T"><Properties><string name="Name">VFXTex</string><ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString></Properties></Item>')
    x = '<roblox version="4"><Item class="Folder" referent="F"><Properties><string name="Name">VFXPush</string></Properties>' + "".join(body_) + "</Item></roblox>"
    for old in d.glob("push_*.rbxmx"): old.unlink()
    name = "push_" + hashlib.md5(x.encode()).hexdigest()[:8] + ".rbxmx"; (d / name).write_text(x, encoding="utf-8")
    if o.tex:
        for old in d.glob("*.png"):
            if old.name not in pics.values(): old.unlink()
        for n, p in pics.items(): shutil.copy2(pathlib.Path(o.tex) / f"{n}.png", d / p)
        print(f"{len(pics)} textures copied: " + " ".join(pics))
    print(f'load     local F = game:GetObjects("rbxasset://vfxeyes/{name}")[1]; F.Parent = game:GetService("ServerStorage")')

def cmd_status(o):
    for h, p, t, w, hh, mini in windows(): print(f"pid {p}  {w}x{hh}  {'MINIMISED ' if mini else ''}{t}")
    s = idle_seconds(); print(f"last keyboard or mouse input {s:.0f} s ago"); print("content folder", content_dir())
    print("If Luau reports CurrentCamera.ViewportSize = 1,1 or 0 render frames, the screens are asleep: ask the user, or nudge the mouse if they allow it.")

if __name__ == "__main__":
    sys.stdout.reconfigure(errors="replace")  # a Studio title may hold an emoji the console cannot print
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); s = a.add_subparsers(dest="c", required=True)
    fl = lambda t: [float(v) for v in t.split(",")]
    s.add_parser("status")
    p = s.add_parser("push"); p.add_argument("files", nargs="+"); p.add_argument("--tex")
    p = s.add_parser("watch"); p.add_argument("--pid", type=int); p.add_argument("--out", default="shots"); p.add_argument("--timeout", type=float, default=55)
    p = s.add_parser("film"); p.add_argument("--pid", type=int); p.add_argument("--out", default="film.mp4"); p.add_argument("--slow", type=float, default=4, help="1 / the film speed used in Eyes.film"); p.add_argument("--timeout", type=float, default=60); p.add_argument("--loop", type=int, default=1)
    p = s.add_parser("sheet"); p.add_argument("dir"); p.add_argument("--cols", type=int, default=4); p.add_argument("--width", type=int, default=460); p.add_argument("--out", default="sheet.png")
    p.add_argument("--grey", action="store_true"); p.add_argument("--thumb", action="store_true"); p.add_argument("--crop", type=fl, help="x,y,w,h as 0..1"); p.add_argument("--pick", type=lambda t: [int(v) for v in t.split(",")])
    p = s.add_parser("measure"); p.add_argument("dir"); p.add_argument("--base", type=int, default=1, help="photo number that shows the empty stage (default 1, 0 for none)")
    p = s.add_parser("video"); p.add_argument("clip"); p.add_argument("--out", default="ref"); p.add_argument("--start", type=float, default=0); p.add_argument("--end", type=float); p.add_argument("--base", type=int, default=-1, help="frame (counted from --start) that shows the empty scene; default = the median picture"); p.add_argument("--n", type=int, default=20); p.add_argument("--cols", type=int, default=4); p.add_argument("--crop", type=fl)
    p = s.add_parser("compare"); p.add_argument("ref"); p.add_argument("mine")
    o = a.parse_args(); globals()["cmd_" + o.c](o)
