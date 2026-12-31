"""Draws the faults tools/leash_watch.gd dumped, one a cell: the rope as drawn
(her end red, your human's blue), the posts at the radius the rope keeps from
them, another leash's points in orange, and the fault ringed.
    python tools/leash_plot.py faults.json sheet.png"""
import json
import sys

from PIL import Image, ImageDraw

CELL, COLS, NEAR = 330, 5, 95.0

rows = [json.loads(line) for line in open(sys.argv[1], encoding="utf-8")][:20]
sheet = Image.new("RGB", (COLS * CELL, ((len(rows) + COLS - 1) // COLS) * CELL), "white")
draw = ImageDraw.Draw(sheet)
for n, r in enumerate(rows):
    cell = Image.new("RGB", (CELL - 4, CELL - 4), "#e9e4d8")
    d = ImageDraw.Draw(cell)
    k = CELL / (2 * NEAR)
    at = r["at"]

    def px(q):
        return ((q[0] - at[0] + NEAR) * k, (q[1] - at[1] + NEAR) * k)

    for x, y, rad in r["posts"]:
        c = px((x, y))
        size = abs(rad) * k
        d.ellipse([c[0] - size, c[1] - size, c[0] + size, c[1] + size],
                  outline="#444", fill="#e89a3c" if rad < 0 else "#b9c4b0")
    pts = [px(q) for q in r["rope"]]
    d.line(pts, fill="#a03030", width=6, joint="curve")
    for q in pts[::2]:
        d.ellipse([q[0] - 4, q[1] - 4, q[0] + 4, q[1] + 4], fill="#401010")
    for q, col in ((pts[0], "red"), (pts[-1], "blue")):
        d.ellipse([q[0] - 9, q[1] - 9, q[0] + 9, q[1] + 9], outline=col, width=4)
    d.text((6, 6), f"{r['walk']} {r['t']}s {r['kind']} x{r['stretch']:.2f} {r['state']}", fill="black")
    sheet.paste(cell, ((n % COLS) * CELL, (n // COLS) * CELL))
sheet.save(sys.argv[2])
