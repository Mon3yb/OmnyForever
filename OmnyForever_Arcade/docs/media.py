"""Draws Zeppelin Hunt's two pictures: the poster's sprite and the small sign on a side game's tab.
Writes 32-bit TGA files with the same header and footer as the Arcade's other shapes (no library needed).
  python docs/media.py        (from the Module folder)
"""
import math, os, struct

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Media")

# The poster: a zeppelin over three shot marks, two that missed and one that hit.
INK = "#17283f"      # every outline
HULL = {
    "W": "#f2ece0", "L": "#ded5c6", "M": "#bdb2a1", "D": "#908676",
    "R": "#c8453a", "G": "#4a3a28", "Y": "#ffe19a", "F": "#ff5b3d", "S": "#7f98bd", "K": INK,
}


def hexcol(text):
    return tuple(int(text[i:i + 2], 16) for i in (1, 3, 5))


def save(name, width, height, pixels):
    """pixels[(x, y)] = '#rrggbb', y from the top. The rest stays see-through white."""
    rows = []
    for y in range(height - 1, -1, -1):   # a TGA of this kind holds its bottom row first
        for x in range(width):
            col = pixels.get((x, y))
            r, g, b = hexcol(col) if col else (255, 255, 255)
            rows.append(bytes((b, g, r, 255 if col else 0)))
    with open(os.path.join(OUT, name + ".tga"), "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, width, height, 32, 8))
        f.write(b"".join(rows))
        f.write(b"\0" * 8 + b"TRUEVISION-XFILE." + b"\0")


def ellipse(px, cx, cy, rx, ry, at, paint):
    inside = lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if not inside(x, y):
                continue
            edge = not (inside(x - 1, y) and inside(x + 1, y) and inside(x, y - 1) and inside(x, y + 1))
            px[(x + at[0], y + at[1])] = INK if edge else paint(x, y)


def poster():
    px = {}
    cx, cy, rx, ry = 12, 7, 12.4, 5.4

    def skin(x, y):
        # Bands along the hull, lit from above; a red ring near the nose.
        if 18 <= x <= 19:
            return HULL["R"]
        band = math.floor((x + abs(y - cy) * 0.35) / 4) % 2
        if y < cy - 2:
            return HULL["W"] if band else HULL["L"]
        if y > cy + 2:
            return HULL["D"] if band else HULL["M"]
        return HULL["L"] if band else HULL["M"]

    ellipse(px, cx, cy, rx, ry, (1, 2), skin)
    # Tail fins at the back, above and below the hull's end, and the gondola under the middle.
    for i in range(4):
        for x in range(2, 3 + i):
            px[(x, 3 + i)] = INK
            px[(x, 15 - i)] = INK
    for x in range(10, 17):
        for y in range(14, 18):
            px[(x, y)] = INK if y == 17 or x in (10, 16) or y == 14 else (HULL["Y"] if (x - 10) % 3 == 2 and y == 15 else HULL["G"])
    # Three shots below: a miss, a miss, a hit.
    for n, at in enumerate((3, 10, 17)):
        if n < 2:
            for x in range(at, at + 5):
                px[(x, 21)] = HULL["S"]
            px[(at + 2, 20)] = HULL["S"]
        else:
            for d in range(-2, 3):
                px[(at + 2 + d, 21)] = HULL["F"]
                px[(at + 2, 21 + d)] = HULL["F"]
            for x, y in ((at + 1, 20), (at + 3, 20), (at + 1, 22), (at + 3, 22)):
                px[(x, y)] = HULL["F"]
    save("Poster_zeppelins", 32, 32, px)


# The sign on a tab: 8 x 8, white, tinted by whoever draws it. Drawn by hand, every pixel counts at this size.
GLYPH = [
    "..####..",
    ".######.",
    "########",
    ".######.",
    "..####..",
    "...##...",
    "........",
    "........",
]


def glyph():
    px = {}
    for y, line in enumerate(GLYPH):
        for x, c in enumerate(line):
            if c == "#":
                px[(1 + x, 1 + y)] = "#ffffff"
    save("Glyph_zeppelins", 16, 16, px)


poster()
glyph()
print("Poster_zeppelins.tga and Glyph_zeppelins.tga written to " + OUT)
