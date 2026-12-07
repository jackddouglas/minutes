"""Ink top and baseline of named regions in a 2x render, reported in points.

Regions are (x0, x1, y0, y1) in points. The baseline is the lowest row whose
ink is at least 35% of the region's heaviest row, which skips descenders.
"""
import json, sys
from PIL import Image

def measure(path, regions, threshold=70):
    im = Image.open(path).convert("L"); px = im.load()
    out = {}
    for name, (x0, x1, y0, y1) in regions.items():
        rows = []
        for y in range(int(y0 * 2), int(y1 * 2)):
            rows.append((y, sum(1 for x in range(int(x0 * 2), int(x1 * 2)) if px[x, y] > threshold)))
        heavy = max(c for _, c in rows)
        if heavy == 0:
            out[name] = None; continue
        inked = [y for y, c in rows if c > 0]
        solid = [y for y, c in rows if c >= heavy * 0.35]
        out[name] = {"top": inked[0] / 2, "bottom": (inked[-1] + 1) / 2,
                     "baseline": (solid[-1] + 1) / 2,
                     "left": min(x for x in range(int(x0*2), int(x1*2)) if any(px[x, y] > threshold for y, _ in rows)) / 2,
                     "right": (max(x for x in range(int(x0*2), int(x1*2)) if any(px[x, y] > threshold for y, _ in rows)) + 1) / 2}
    return out

if __name__ == "__main__":
    regions = json.loads(sys.argv[2])
    for name, m in measure(sys.argv[1], regions, int(sys.argv[3]) if len(sys.argv) > 3 else 70).items():
        print(f"{name:16s}", m)
