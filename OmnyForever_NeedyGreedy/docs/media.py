"""Draws the images and sounds of NeedyGreedy's Roll effects (needs playwright, numpy, pillow, soundfile).
Writes 32-bit TGA files with the same header as Omny Forever's Icon.tga."""
import io, os, struct
import numpy as np
import soundfile
from PIL import Image
from playwright.sync_api import sync_playwright

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Media")
os.makedirs(OUT, exist_ok=True)
INK = "#2a0d0b"
eyes = lambda rx, ry: f'<ellipse cx="37" cy="108" rx="{rx}" ry="{ry}" fill="{INK}"/><ellipse cx="53" cy="108" rx="{rx}" ry="{ry}" fill="{INK}"/>'
line = lambda p: f'<path d="{p}" fill="none" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>'
# name: (viewBox, pixels, svg). The body box is 80x200 with its middle 54 above the foot (y = 200).
PARTS = {
    "body": ("5 46 80 200", (256, 512), '<path d="M45 47V66" stroke="#2a1a14" stroke-width="4"/><rect x="22" y="66" width="46" height="200" fill="#dd3b35" stroke="#5e1512" stroke-width="3"/><rect x="27" y="70" width="6" height="190" fill="#f0655c" opacity=".55"/><path d="M22 66h46v16q-5 12-10 0-5-6-9 4-5 16-11 0-4-8-8 1-5 9-8-2z" fill="#f0655c"/>'),
    "flame": ("17 -2 56 56", (256, 256), '<path d="M45 4 C52 18 61 25 61 38 A16 16 0 0 1 29 38 C29 26 38 20 45 4Z" fill="#ff7a26"/><path d="M45 22 C49 30 53 33 53 40 A8 8 0 0 1 37 40 C37 34 41 31 45 22Z" fill="#ffd36b"/>'),
    "happy": ("29 98 32 32", (128, 128), eyes(3.5, 5) + f'<path d="M36 119Q45 132 54 119Z" fill="{INK}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'),
    "gasp": ("29 98 32 32", (128, 128), eyes(3.5, 5) + f'<ellipse cx="45" cy="122" rx="4" ry="5" fill="{INK}"/>'),
    "sad": ("29 98 32 32", (128, 128), eyes(3.5, 5) + line("M36 126Q45 116 54 126")),
    "squint": ("29 98 32 32", (128, 128), eyes(4, 1.6) + line("M36 126Q45 116 54 126")),
    "flat": ("29 98 32 32", (128, 128), eyes(3.5, 5) + line("M37 123H53")),
    "shock": ("29 98 32 32", (128, 128), eyes(3.6, 7.5) + line("M39 127Q45 120 51 127")),
    "coin": ("0 0 32 32", (64, 64), '<circle cx="16" cy="16" r="13.5" fill="#ffd24a" stroke="#96701a" stroke-width="3"/>'),
}


def box(x, r):
    """Mean over 2r+1 rows."""
    c = np.cumsum(np.pad(x, ((r + 1, r), (0, 0)), mode="edge"), 0)
    return (c[2 * r + 1:] - c[:-2 * r - 1]) / (2 * r + 1)


def save(name, im):
    """im: RGBA. Colours the see-through pixels like their neighbours, so scaling draws no dark rim."""
    a = np.asarray(im.convert("RGBA")).astype(float)
    solid = a[..., 3:] / 255
    rgb, weight = a[..., :3] * solid, solid.copy()
    for r in (2, 4, 8, 16, 32, 64):
        blur = lambda x: box(box(x, r).T, r).T
        w = blur(weight[..., 0])
        fill = np.stack([blur(rgb[..., i]) for i in range(3)], -1) / np.maximum(w, 1e-6)[..., None]
        hole = (weight[..., 0] < 0.02) & (w > 1e-4)
        rgb[hole], weight[hole] = fill[hole], 1
    seen = np.where(solid > 0.02, a[..., :3], rgb / np.maximum(weight, 1e-6))
    px = np.concatenate([np.clip(seen, 0, 255), a[..., 3:]], -1).round().astype("uint8")
    h, w = px.shape[:2]
    with open(os.path.join(OUT, name + ".tga"), "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8))
        f.write(px[::-1][..., [2, 1, 0, 3]].tobytes())


with sync_playwright() as p:
    b = p.chromium.launch(channel="msedge")
    pg = b.new_page()
    for name, (view, (w, h), svg) in PARTS.items():
        pg.set_viewport_size({"width": w, "height": h})
        pg.set_content(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}" width="{w}" height="{h}" preserveAspectRatio="none" style="display:block">{svg}</svg>')
        save(name, Image.open(io.BytesIO(pg.screenshot(omit_background=True))))
    b.close()


def radial(size, stops):
    y, x = np.mgrid[0:size, 0:size] + 0.5 - size / 2
    r = np.clip(np.hypot(x, y) / (size / 2), 0, 1)
    at, cols = [s[0] for s in stops], np.array([s[1] for s in stops], float)
    return Image.fromarray(np.stack([np.interp(r, at, cols[:, i]) for i in range(4)], -1).round().astype("uint8"), "RGBA")


save("glow", radial(256, [(0, (255, 190, 90, 120)), (.35, (255, 165, 60, 52)), (.7, (255, 150, 40, 10)), (1, (255, 150, 40, 0))]))
save("smoke", radial(64, [(0, (154, 163, 173, 255)), (.55, (154, 163, 173, 190)), (1, (154, 163, 173, 0))]))
save("spark", radial(32, [(0, (255, 255, 255, 255)), (.5, (255, 255, 255, 230)), (1, (255, 255, 255, 0))]))

RATE = 44100


def tones(name, notes):
    """notes: (start, frequency, length, volume, shape, end frequency or None)"""
    out = np.zeros(int(RATE * (max(n[0] + n[2] for n in notes) + 0.1)))
    for at, f, length, vol, shape, to in notes:
        t = np.arange(int(RATE * length)) / RATE
        freq = f * ((to or f) / f) ** (t / length)
        phase = np.cumsum(freq) / RATE % 1
        wave = 4 * np.abs(phase - 0.5) - 1 if shape == "tri" else (2 * phase - 1) * 0.5
        env = vol * (0.0001 / vol) ** (t / length) * np.minimum(1, t / 0.004)
        i = int(RATE * at)
        out[i:i + len(t)] += wave * env
    soundfile.write(os.path.join(OUT, name + ".ogg"), out / np.abs(out).max() * 0.5, RATE, format="OGG", subtype="VORBIS")


run = lambda fs, step, length, shape="tri": [(i * step, f, length, 0.2, shape, None) for i, f in enumerate(fs)]
tones("win", run([523, 659, 784, 1047, 1319, 1568], .08, .4))
tones("luck", run([392, 370, 392, 659, 784], .13, .28))
tones("close", run([440, 415, 392, 330], .15, .3, "saw"))
tones("tie", run([494, 494, 370], .17, .28, "saw"))
tones("one", [(0, 330, .7, .2, "tri", 70)])
print(sorted(os.listdir(OUT)), sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, "KB")
