#!/usr/bin/env python3
"""Process generated art into game assets: chroma-key green -> transparency,
trim, and draw simple prop icons (barrel, banana, hammer, heart, gears) with PIL.
Original code; generated art credited in NOTICE."""
import math, os
from PIL import Image, ImageDraw

RAW = os.path.expanduser("~/workspace/boba-king-assets-raw")
OUT = os.path.expanduser("~/workspace/boba-king/assets")
os.makedirs(OUT + "/sprites", exist_ok=True)
os.makedirs(OUT + "/icons", exist_ok=True)
os.makedirs(OUT + "/backgrounds", exist_ok=True)

def find(name_part):
    for f in sorted(os.listdir(RAW)):
        if name_part in f and f.endswith(".webp"):
            return os.path.join(RAW, f)
    raise FileNotFoundError(name_part)

def chroma_key(src, dst, thresh=110):
    im = Image.open(src).convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            # distance from pure green screen (0,255,0-ish)
            if g > 150 and g - r > thresh and g - b > thresh:
                px[x, y] = (r, g, b, 0)
            elif g > 120 and g - r > 60 and g - b > 60:
                px[x, y] = (r, min(g, (r + b) // 2 + 40), b, 160)  # soften edge fringe
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    im.save(dst)
    print("keyed", dst, im.size)

chroma_key(find("boba-king-character"), OUT + "/sprites/boba_king.png")
chroma_key(find("pip-character"), OUT + "/sprites/nugget.png")
chroma_key(find("bolt-in-cage"), OUT + "/sprites/madhu_cage.png")
# v0.2.0 new cast (final names): Wajo, Monee, Pacheki
chroma_key(find("wajo-character"), OUT + "/sprites/wajo.png")
chroma_key(find("monee-character"), OUT + "/sprites/monee.png")

def chroma_key_flood(src, dst):
    """Key only green CONNECTED to the image border (flood fill), so a green
    character (Pacheki's shell/skin) enclosed by dark outlines survives."""
    from collections import deque
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    def greenish(x, y):
        r, g, b, a = px[x, y]
        return g > 130 and g - r > 70 and g - b > 70
    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if greenish(x, y) and not seen[y * w + x]:
                seen[y * w + x] = 1; q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if greenish(x, y) and not seen[y * w + x]:
                seen[y * w + x] = 1; q.append((x, y))
    while q:
        x, y = q.popleft()
        for nx, ny in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and greenish(nx, ny):
                seen[ny * w + nx] = 1; q.append((nx, ny))
    for y in range(h):
        for x in range(w):
            if seen[y * w + x]:
                r, g, b, a = px[x, y]
                px[x, y] = (r, g, b, 0)
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    im.save(dst)
    print("flood-keyed", dst, im.size)

chroma_key_flood(find("pacheki-character"), OUT + "/sprites/pacheki.png")

bg = Image.open(find("boba-factory-background")).convert("RGB")
bg = bg.resize((1280, 720))
bg.save(OUT + "/backgrounds/factory_bg.png")
print("bg", bg.size)

# ---------- drawn prop icons ----------
def new(size):
    return Image.new("RGBA", size, (0, 0, 0, 0))

# Barrel: brown cylinder with hoops
im = new((128, 128)); d = ImageDraw.Draw(im)
d.rounded_rectangle([24, 10, 104, 118], 18, fill=(139, 84, 43, 255), outline=(70, 40, 18, 255), width=5)
for yy in (34, 64, 94):
    d.rectangle([24, yy - 6, 104, yy + 6], fill=(90, 90, 100, 255))
    d.line([24, yy - 6, 104, yy - 6], fill=(50, 50, 60, 255), width=2)
for xx in (44, 64, 84):
    d.line([xx, 14, xx, 114], fill=(110, 62, 30, 160), width=3)
im.save(OUT + "/icons/barrel.png")

# Banana: thick crescent arc, tips pointing up
im = new((128, 128)); d = ImageDraw.Draw(im)
d.arc([16, 6, 116, 106], start=25, end=155, fill=(205, 145, 0, 255), width=27)
d.arc([16, 6, 116, 106], start=25, end=155, fill=(255, 214, 45, 255), width=20)
d.arc([24, 14, 108, 98], start=40, end=140, fill=(255, 232, 120, 255), width=6)
# stem at the right tip
d.rectangle([102, 16, 112, 32], fill=(110, 70, 20, 255))
im.save(OUT + "/icons/banana.png")

# Hammer
im = new((128, 128)); d = ImageDraw.Draw(im)
d.line([38, 118, 84, 66], fill=(150, 95, 45, 255), width=13)
d.polygon([(62, 22), (116, 40), (104, 74), (52, 58)], fill=(170, 175, 185, 255), outline=(90, 95, 105, 255))
d.polygon([(52, 58), (34, 44), (44, 26), (62, 22)], fill=(150, 155, 165, 255), outline=(90, 95, 105, 255))
im.save(OUT + "/icons/hammer.png")

# Heart
im = new((128, 128)); d = ImageDraw.Draw(im)
d.polygon([(64, 116), (14, 62), (22, 26), (46, 14), (64, 32), (82, 14), (106, 26), (114, 62)], fill=(240, 50, 80, 255), outline=(150, 20, 45, 255), width=4)
d.ellipse([30, 30, 54, 52], fill=(255, 140, 160, 200))
im.save(OUT + "/icons/heart.png")

# Heart (empty)
im = new((128, 128)); d = ImageDraw.Draw(im)
d.polygon([(64, 116), (14, 62), (22, 26), (46, 14), (64, 32), (82, 14), (106, 26), (114, 62)], fill=(70, 45, 60, 255), outline=(120, 90, 105, 255), width=4)
im.save(OUT + "/icons/heart_empty.png")

# Gear maker: proper trapezoid teeth + spokes + hub ring
def gear(size, teeth, fill, outline, fname):
    im = new((size, size)); d = ImageDraw.Draw(im)
    cx = cy = size / 2.0; r = size * 0.30; tooth_h = size * 0.13
    for i in range(teeth):
        a = 2 * math.pi * i / teeth
        half_w_root = math.pi / teeth * 0.95
        half_w_tip = math.pi / teeth * 0.55
        pts = []
        for ang, rad in ((a - half_w_root, r - 2), (a - half_w_tip, r + tooth_h), (a + half_w_tip, r + tooth_h), (a + half_w_root, r - 2)):
            pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
        d.polygon(pts, fill=fill, outline=outline)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill, outline=outline, width=max(3, size // 42))
    for i in range(5):  # spokes
        a = 2 * math.pi * i / 5 + 0.3
        d.line([cx, cy, cx + (r - 6) * math.cos(a), cy + (r - 6) * math.sin(a)], fill=outline, width=max(3, size // 30))
    hr = size * 0.14
    d.ellipse([cx - hr, cy - hr, cx + hr, cy + hr], fill=fill, outline=outline, width=max(3, size // 42))
    d.ellipse([cx - hr * 0.55, cy - hr * 0.55, cx + hr * 0.55, cy + hr * 0.55], fill=(0, 0, 0, 0), outline=outline, width=max(2, size // 60))
    im.save(OUT + "/icons/" + fname)

gear(256, 12, (255, 180, 40, 255), (170, 110, 10, 255), "golden_gear.png")
gear(256, 10, (60, 170, 180, 255), (25, 90, 100, 255), "gear_teal.png")
gear(128, 9, (170, 175, 185, 255), (90, 95, 105, 255), "toy_cog.png")
print("icons done")

# v0.2.1: NEW Nugget design (approved v3 sheet) — hood UP, golden
# gear emblem on the chest, chunky wooden gear mallet, PLAIN teal backpack
# with rope, clean freckled face (no bandage), NO banana on the character.
# This supersedes the "pip-character" keying above (kept for history); the
# plain colour key is safe here because the teal backpack's green channel
# is close to its blue channel, so the g-b threshold never triggers on it.
chroma_key(find("nugget-hero-v3-character"), OUT + "/sprites/nugget.png")
print("nugget v0.2.1 design applied")

# v0.3.0: Sprocket the Squirrel (Stage 2 enemy) — orange fur, aviator cap,
# tool belt, holding a bolt. Plain colour key is safe: his fur has no green.
chroma_key(find("sprocket-character"), OUT + "/sprites/sprocket.png")

# v0.3.0: Bolt icon (the hex bolt Sprocket drops) — drawn with PIL.
im = new((128, 128)); d = ImageDraw.Draw(im)
d.polygon([(44, 8), (84, 8), (100, 28), (100, 52), (84, 68), (44, 68), (28, 52), (28, 28)], fill=(175, 182, 192, 255), outline=(95, 102, 112, 255))
d.ellipse([52, 26, 76, 50], fill=(140, 148, 160, 255), outline=(95, 102, 112, 255), width=3)
d.rectangle([52, 68, 76, 112], fill=(160, 167, 178, 255), outline=(95, 102, 112, 255), width=3)
for yy in range(76, 110, 10):
    d.line([52, yy, 76, yy + 5], fill=(95, 102, 112, 255), width=3)
im.save(OUT + "/icons/bolt.png")
print("sprocket + bolt done")

# v0.4.0: Wrench Monkey (Stage 3 enemy) — Boba crew monkey in blue work
# overalls + orange cap, holding a big wrench. Plain colour key is safe:
# brown fur and blue overalls have no strong green channel.
chroma_key(find("wrench-monkey-character"), OUT + "/sprites/wrench_monkey.png")

# v0.4.0: thrown Wrench icon (the monkey's projectile) — drawn with PIL.
im = new((128, 128)); d = ImageDraw.Draw(im)
steel = (175, 182, 192, 255); edge = (95, 102, 112, 255)
# handle first (tapers down to a ring end)
d.polygon([(54, 44), (74, 44), (71, 106), (57, 106)], fill=steel, outline=edge)
d.ellipse([53, 98, 75, 122], fill=steel, outline=edge, width=4)
d.ellipse([60, 105, 68, 113], fill=(0, 0, 0, 0), outline=edge, width=2)
# open-end head: filled disc with a wedge notch cleared out of the top
d.ellipse([36, 6, 92, 62], fill=steel, outline=edge, width=4)
d.polygon([(64, 34), (84, 0), (48, 0)], fill=(0, 0, 0, 0))
d.line([48, 2, 64, 32], fill=edge, width=3)
d.line([84, 2, 64, 32], fill=edge, width=3)
im.save(OUT + "/icons/wrench.png")

# v0.4.0: Saw prop (Monee drops it in the Stage 3 story beat) — PIL drawn.
im = new((192, 96)); d = ImageDraw.Draw(im)
# blade: long steel trapezoid with jagged teeth along the bottom edge
d.polygon([(8, 18), (140, 10), (146, 40), (8, 48)], fill=(185, 192, 202, 255), outline=(100, 107, 117, 255))
x = 12
while x < 138:
    d.polygon([(x, 46), (x + 7, 46), (x + 3, 56)], fill=(185, 192, 202, 255), outline=(100, 107, 117, 255))
    x += 9
d.line([14, 26, 138, 19], fill=(140, 148, 160, 255), width=3)
# wooden handle at the right end
d.rounded_rectangle([140, 6, 186, 62], 10, fill=(150, 95, 45, 255), outline=(90, 55, 22, 255), width=4)
d.ellipse([152, 20, 176, 44], fill=(0, 0, 0, 0), outline=(90, 55, 22, 255), width=4)
im.save(OUT + "/icons/saw.png")
print("wrench monkey + wrench + saw done")

# v0.5.0: Nugget WALK-CYCLE frames. The generated sheet (6 figures in a row
# on green) has figures that overlap/touch, so plain column slicing fails:
# each figure is extracted from a hand-tuned crop by keeping the figure's
# own connected components (labelled on hard alpha so semi-transparent
# fringe can't bridge two figures), with two hand-placed divider cuts
# where hammers physically touch the neighbour. Frames are normalised to
# one canvas (max bbox w/h), feet on a common baseline, centred. The 6th
# figure is clipped by the sheet's right edge, so 5 frames are shipped.
def walk_frames():
    import numpy as np
    from scipy import ndimage
    src = None
    for f in sorted(os.listdir(RAW)):
        if "nugget-walk-sheet-0" in f and f.endswith(".webp"):
            src = os.path.join(RAW, f)
    if src is None:
        print("walk sheet not found, skipping")
        return
    imw = Image.open(src).convert("RGBA")
    arr = np.asarray(imw).copy()
    r = arr[:, :, 0].astype(int); g = arr[:, :, 1].astype(int); b = arr[:, :, 2].astype(int)
    hard = (g > 150) & (g - r > 110) & (g - b > 110)
    soft = (g > 120) & (g - r > 60) & (g - b > 60) & ~hard
    arr[hard] = (0, 0, 0, 0)
    arr[soft, 1] = np.minimum(g[soft], (r[soft] + b[soft]) // 2 + 40)
    arr[soft, 3] = 160
    keyed = Image.fromarray(arr)
    # (left, right, head_cx, divider) — divider: ("le"/"ge", source_x)
    figs = [(0, 545, 256, None), (545, 1015, 666, None), (1015, 1405, 1086, None),
            (1405, 1990, 1584, ("le", 1915)), (1990, 2736, 2221, ("ge", 2260))]
    frames = []
    for (x0, x1, cx, div) in figs:
        crop = keyed.crop((x0, 0, x1, keyed.size[1]))
        a = np.asarray(crop).copy()
        core = a[:, :, 3] > 200
        lab, n = ndimage.label(core)
        sizes = ndimage.sum(core, lab, range(1, n + 1))
        biggest = int(np.argmax(sizes)) + 1
        keep = np.zeros(n + 1, bool); keep[biggest] = True
        for i, sl in enumerate(ndimage.find_objects(lab)):
            if sl is None:
                continue
            bx0, bx1 = sl[1].start + x0, sl[1].stop + x0
            if sizes[i] > 0.02 * sizes[biggest - 1] and bx0 < cx + 150 and bx1 > cx - 150:
                keep[i + 1] = True
        region = ndimage.binary_dilation(keep[lab], iterations=2) & (a[:, :, 3] > 0)
        a[~region] = (0, 0, 0, 0)
        if div:
            mode, vx = div; lx = vx - x0
            if mode == "le":
                a[:, lx:] = (0, 0, 0, 0)
            else:
                a[:, :lx] = (0, 0, 0, 0)
        core2 = a[:, :, 3] > 10
        lab2, n2 = ndimage.label(core2)
        if n2 > 1:
            s2 = ndimage.sum(core2, lab2, range(1, n2 + 1))
            big2 = int(np.argmax(s2)) + 1
            keep2 = np.zeros(n2 + 1, bool); keep2[big2] = True
            fcx = cx - x0
            for i, sl in enumerate(ndimage.find_objects(lab2)):
                if sl is not None and s2[i] > 0.025 * s2[big2 - 1] \
                        and sl[1].start < fcx + 150 and sl[1].stop > fcx - 150:
                    keep2[i + 1] = True
            a[~keep2[lab2]] = (0, 0, 0, 0)
        f = Image.fromarray(a)
        f = f.crop(f.getbbox())
        frames.append(f)
    H = max(f.size[1] for f in frames); Wd = max(f.size[0] for f in frames)
    for i, f in enumerate(frames):
        cell = Image.new("RGBA", (Wd, H), (0, 0, 0, 0))
        cell.paste(f, ((Wd - f.size[0]) // 2, H - f.size[1]), f)
        # drop stray specks (<3% of the main component)
        ca = np.asarray(cell).copy()
        alpha = ca[:, :, 3] > 10
        lab, n = ndimage.label(alpha)
        if n > 1:
            s = ndimage.sum(alpha, lab, range(1, n + 1))
            big = int(np.argmax(s)) + 1
            keepm = np.zeros(n + 1, bool); keepm[big] = True
            for j in range(1, n + 1):
                if s[j - 1] > 0.03 * s[big - 1]:
                    keepm[j] = True
            ca[~keepm[lab]] = (0, 0, 0, 0)
            cell = Image.fromarray(ca)
        cell.save(OUT + "/sprites/nugget_walk_%d.png" % i)
    print("walk frames done", Wd, H)

walk_frames()

# v0.5.0: soft elliptical drop shadow (drawn, radial falloff)
import numpy as np
yy, xx = np.mgrid[0:64, 0:128]
d = np.sqrt(((xx - 64) / 60.0) ** 2 + ((yy - 32) / 27.0) ** 2)
alpha = (np.clip(1.0 - d, 0, 1) ** 1.6 * 255).astype(np.uint8)
sh = np.zeros((64, 128, 4), dtype=np.uint8); sh[:, :, 3] = alpha
Image.fromarray(sh).save(OUT + "/icons/shadow.png")
print("shadow icon done")
# v0.5.1: Nugget IDLE pose — playtest note: "when not moving the character both
# feet should be grounded". None of the 5 walk frames qualifies (every one
# is mid-stride, one foot raised), so a dedicated standing pose was
# generated in the same v3 design (hood up, gear emblem, mallet on
# shoulder, teal backpack, both feet flat on one baseline) and keyed with
# the same plain colour key as nugget.png.
chroma_key(find("nugget-idle-standing"), OUT + "/sprites/nugget_idle.png")
print("nugget idle pose applied")
# v0.6.0: Boba King RUN-CYCLE frames. The generated sheet (4 knuckle-run
# poses in a row on green) has its figures fully separated by green gaps,
# so each figure is extracted as the connected components of the keyed
# alpha (same labelling approach as walk_frames, no hand-tuned crops),
# sorted left-to-right, and normalised onto one canvas with a common
# feet baseline. NOTE: the matching CHEST-BEAT sheet could not be
# generated, so v0.6.0's chest-beat is PROCEDURAL in the stage scripts
# (scale/rock pounding on the standing sprite, BOBA_BEAT_PROCEDURAL) —
# only the run cycle is sheet art.
def boba_run_frames():
    import numpy as np
    from scipy import ndimage
    src = find("boba-run-sheet")
    imw = Image.open(src).convert("RGBA")
    arr = np.asarray(imw).copy()
    r = arr[:, :, 0].astype(int); g = arr[:, :, 1].astype(int); b = arr[:, :, 2].astype(int)
    hard = (g > 150) & (g - r > 110) & (g - b > 110)
    soft = (g > 120) & (g - r > 60) & (g - b > 60) & ~hard
    arr[hard] = (0, 0, 0, 0)
    arr[soft, 1] = np.minimum(g[soft], (r[soft] + b[soft]) // 2 + 40)
    arr[soft, 3] = 160
    keyed = np.asarray(Image.fromarray(arr))
    alpha = keyed[:, :, 3] > 10
    lab, n = ndimage.label(alpha)
    sizes = ndimage.sum(alpha, lab, range(1, n + 1))
    objs = ndimage.find_objects(lab)
    figs = []
    for i, sl in enumerate(objs):
        if sl is not None and sizes[i] > 0.04 * sizes.max():
            figs.append((sl[1].start, i + 1))
    figs.sort()
    assert len(figs) == 4, "expected 4 run figures, got %d" % len(figs)
    frames = []
    for _, lid in figs:
        mask = ndimage.binary_dilation(lab == lid, iterations=2) & alpha
        ys, xs = np.where(mask)
        crop = keyed[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
        crop[~mask[ys.min():ys.max() + 1, xs.min():xs.max() + 1]] = (0, 0, 0, 0)
        frames.append(Image.fromarray(crop))
    H = max(f.size[1] for f in frames); Wd = max(f.size[0] for f in frames)
    for i, f in enumerate(frames):
        cell = Image.new("RGBA", (Wd, H), (0, 0, 0, 0))
        cell.paste(f, ((Wd - f.size[0]) // 2, H - f.size[1]), f)
        cell.save(OUT + "/sprites/boba_run_%d.png" % i)
    print("boba run frames done", Wd, H)

boba_run_frames()

# v0.5.0 music: "Tropical Loop" by wipics (OpenGameArt, CC0) — downloaded
# as WAV and converted with:
#   ffmpeg -i Tropical.wav -codec:a libvorbis -q:a 5 assets/audio/music_main.ogg
# (stereo 44.1 kHz, 17.83 s, loops in full). See NOTICE for the credit.

# v0.6.2: Boba King frame NORMALISATION. Playtest verdict on v0.6.1: Boba
# STILL floated visually and his size shrank/expanded in the animation.
# Root cause: the stand sprite, the run sheet and (now) the beat poses
# come from different generations at different native scales, and the
# stage code scaled each frame to its own display height (stand 193.75,
# run 172) on top of a procedural scale-based chest-beat — the v0.6.1
# anchor only re-planted the feet from code math after each resize.
# The fix: the chest-beat is now four REAL single-pose generations
# (raised / pound-right / pound-left / roar, keyed below), and EVERY
# stage Boba texture is re-exported onto ONE shared canvas:
#   - each frame is uniformly scaled ONCE, aspect preserved, to bring
#     the CHARACTER to the standing sprite's scale — stand is the
#     reference (factor 1.0); the run sheet (one sheet = one character
#     scale) gets the single factor that aligns its v0.6.0 display
#     scale (172/777) with the stand's (193.75/1541); each beat pose is
#     scaled by its CROWN LANDMARK ratio: feet-to-crown-top distance
#     (the crown is gold, easy to find) is the character's standing
#     height in every upright pose, raised fists and thrown-back head
#     notwithstanding. (An opaque-area ratio was tried first and
#     rejected: the front-facing poses are narrower, so equal ink
#     meant up to 23% taller bodies.) Frames are NEVER stretched and
#     NEVER scaled to fill the canvas — they are padded.
#   - every frame's foot baseline (lowest opaque row) lands on the
#     SAME canvas row, and its feet midpoint on the canvas centre
#     column, so the stage scripts can use ONE constant scale (derived
#     from the stand frame: 193.75 / stand body height) and never touch
#     Boba's scale or y again.
def _key_rgba(src):
    """In-memory twin of chroma_key (same thresholds), returns the
    keyed, bbox-cropped image instead of saving it."""
    im = Image.open(src).convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if g > 150 and g - r > 110 and g - b > 110:
                px[x, y] = (r, g, b, 0)
            elif g > 120 and g - r > 60 and g - b > 60:
                px[x, y] = (r, min(g, (r + b) // 2 + 40), b, 160)
    bbox = im.getbbox()
    return im.crop(bbox) if bbox else im

def _frame_metrics(im):
    """(bbox, foot_row, feet_mid_x) of a keyed frame, alpha > 10.
    feet_mid_x = alpha-weighted mean x of the bottom 10% band."""
    import numpy as np
    a = np.asarray(im)[:, :, 3]
    mask = a > 10
    ys, xs = np.where(mask)
    x0, x1, y0, y1 = int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())
    band_top = y1 - int(0.10 * (y1 - y0 + 1))
    band = a[band_top:y1 + 1, :].astype(float) * mask[band_top:y1 + 1, :]
    mid = float((band.sum(axis=0) * np.arange(a.shape[1])).sum() / band.sum())
    return (x0, y0, x1, y1), y1, mid

def _crown_landmark(im):
    """Feet-to-crown distance of an upright Boba frame: lowest opaque
    row minus the topmost row holding >= 4 crown-gold pixels."""
    import numpy as np
    arr = np.asarray(im)
    a = arr[:, :, 3]
    foot = int(np.where((a > 10).any(axis=1))[0].max())
    gold = (arr[:, :, 0] > 200) & (arr[:, :, 1] > 140) & (arr[:, :, 2] < 120) & (a > 100)
    grows = np.where(gold.sum(axis=1) >= 4)[0]
    return foot - int(grows.min()) + 1

def boba_normalize():
    import numpy as np
    from PIL import ImageDraw
    # v0.8.0: the shipped STAND frame is a NEW pose — Boba holding
    # Madhu's cage in one fist, angry scowl, both feet flat (playtest
    # note: "kong should be holding madu's cage"; the old stand art also
    # had one foot visibly raised, which is why he still read as floating).
    # The OLD art (boba_king.png) remains the scale REFERENCE so the
    # run/beat calibrations below are untouched: the new pose is scaled
    # by the same crown-landmark rule as the beat poses (feet-to-crown
    # distance = the character's standing height). The cage hangs at
    # his side, its bottom well above his feet, so the foot baseline
    # still comes from his feet alone.
    stand_ref = Image.open(OUT + "/sprites/boba_king.png").convert("RGBA")
    sb, _sfoot, _smid = _frame_metrics(stand_ref)
    ref_h = sb[3] - sb[1] + 1
    ref_landmark = _crown_landmark(stand_ref)
    # one factor for the whole run sheet: aligns its v0.6.0 display
    # scale (BOBA_RUN_H 172 over the 777 px canvas) with the stand's
    # (193.75 over the 1541 px texture)
    run_cal = (172.0 / 777.0) / (193.75 / 1541.0)
    new_stand = _key_rgba(find("boba-stand-cage"))
    stand_fac = ref_landmark / float(_crown_landmark(new_stand))
    frames = [("stand", new_stand, stand_fac, OUT + "/sprites/boba_stand.png")]
    for i in range(4):
        rim = Image.open(OUT + "/sprites/boba_run_%d.png" % i).convert("RGBA")
        frames.append(("run%d" % i, rim, run_cal, OUT + "/sprites/boba_run_%d.png" % i))
    for i, part in enumerate(("boba-beat-raised", "boba-beat-pound-right",
                              "boba-beat-pound-left", "boba-beat-roar")):
        bim = _key_rgba(find(part))
        fac = ref_landmark / float(_crown_landmark(bim))
        frames.append(("beat%d" % i, bim, fac, OUT + "/sprites/boba_beat_%d.png" % i))
    placed = []
    need_half = 0
    H = 0
    for name, im, fac, outp in frames:
        if abs(fac - 1.0) > 1e-9:
            im = im.resize((max(1, round(im.size[0] * fac)),
                            max(1, round(im.size[1] * fac))), Image.LANCZOS)
        (x0, y0, x1, y1), _foot, mid = _frame_metrics(im)
        body = im.crop((x0, y0, x1 + 1, y1 + 1))
        mid_rel = mid - x0
        need_half = max(need_half, math.ceil(max(mid_rel, body.size[0] - 1 - mid_rel)))
        H = max(H, body.size[1])
        placed.append((name, body, mid_rel, outp))
        print("boba frame %-6s factor %.4f body %dx%d feet-mid %.1f" % (name, fac, body.size[0], body.size[1], mid_rel))
    W = 2 * need_half
    FOOT = H - 1
    for name, body, mid_rel, outp in placed:
        cell = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        cell.paste(body, (int(round(W / 2.0 - mid_rel)), FOOT - (body.size[1] - 1)), body)
        cell.save(outp)
    # verify the exported set: identical size, identical foot row
    rows = []
    for _name, _body, _mid, outp in placed:
        chk = Image.open(outp).convert("RGBA")
        assert chk.size == (W, H), (outp, chk.size)
        ys = np.where((np.asarray(chk)[:, :, 3] > 10).any(axis=1))[0]
        rows.append(int(ys.max()))
    k = 193.75 / float(ref_h)
    print("boba normalize: canvas %dx%d, foot row %d, uniform game scale K=%.5f "
          "(193.75/%d), foot rows %s, variance %d px"
          % (W, H, FOOT, k, ref_h, rows, max(rows) - min(rows)))
    # contact sheet: every frame in a row on a contrasting background,
    # red line on the shared foot baseline (docs/screenshots/boba-frames.png)
    th = 340
    tw = round(W * th / H)
    pad = 16
    sheet = Image.new("RGBA", (tw * len(placed), th + pad), (64, 74, 92, 255))
    d = ImageDraw.Draw(sheet)
    for i, (_name, _body, _mid, outp) in enumerate(placed):
        thumb = Image.open(outp).convert("RGBA").resize((tw, th), Image.LANCZOS)
        sheet.paste(thumb, (i * tw, 0), thumb)
        d.text((i * tw + tw // 2 - 10, th + 3), _name, fill=(255, 255, 255, 255))
    line_y = int(round((FOOT + 1) * th / H)) - 1
    d.line([(0, line_y), (sheet.size[0], line_y)], fill=(255, 40, 40, 255), width=2)
    sheet.convert("RGB").save(os.path.expanduser(
        "~/workspace/boba-king/docs/screenshots/boba-frames.png"))
    print("boba contact sheet saved, foot line at y=%d of %d" % (line_y, th))

boba_normalize()

# v0.7.0: START-SCREEN KEY ART. "Art A" (the poster) was picked from
# three generated options and asked for a STATIC start screen. The full
# 1920x1280 composition is saved losslessly as-is; the 16:9 cover-fit
# crop lives in scripts/start_screen.gd so this file keeps every pixel
# of the approved art (title and Boba included).
sa = Image.open(find("start-art-a-poster")).convert("RGB")
sa.save(OUT + "/sprites/start_art.png")
print("start art", sa.size)

# v0.7.0: Nugget JUMP POSES. playtest note: "the character jump is also
# unconvincing" — the run/idle picture used to just slide up. Two
# single-pose generations in the approved v3 design (hood up, gear
# emblem, mallet, teal backpack + rope, navy shorts, red sneakers),
# keyed with the same plain colour key as nugget.png / nugget_idle.png.
# In the stage scripts they get the same treatment as every other hero
# frame: scale = 70.62 / texture height, no scale animation.
chroma_key(find("nugget-jump-rise"), OUT + "/sprites/nugget_jump_rise.png")
print("nugget jump rise pose applied")
chroma_key(find("nugget-jump-fall"), OUT + "/sprites/nugget_jump_fall.png")
print("nugget jump fall pose applied")

# v0.7.0: CHEESEBURGER pickup. The design brief asked for perfectly
# drawn cheeseburgers instead of banana pickups. One generated sprite
# (sesame bun, melted cheese, beef patty, lettuce, tomato), keyed with
# the FLOOD key — the lettuce is green, so the plain colour key would
# eat it; the flood only removes green connected to the border (the
# Pacheki treatment). Attempt 1 of 1 shipped: the stack was clean.
chroma_key_flood(find("cheeseburger-pickup"), OUT + "/icons/burger.png")
print("cheeseburger pickup applied")

# v0.8.0: SOFTENED stage backdrop. playtest note: the in-game graphics look
# too sharp — a little blur reads better. The stages load this gently
# blurred copy of the factory backdrop (gaussian radius 0.9 px at the
# 1280x720 source); the story and hint panels keep the original
# factory_bg.png, and no character/HUD art is blurred. On top of this,
# the project now filters textures with linear mipmaps (see the
# .import files: mipmaps/generate=true, and project.godot's
# use_nearest_mipmap_filter=false), so minified sprites stop shimmering.
from PIL import ImageFilter
_bg_soft = Image.open(OUT + "/backgrounds/factory_bg.png").convert("RGB")
_bg_soft = _bg_soft.filter(ImageFilter.GaussianBlur(0.9))
_bg_soft.save(OUT + "/backgrounds/factory_bg_soft.png")
print("soft background", _bg_soft.size)
