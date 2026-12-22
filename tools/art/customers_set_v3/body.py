"""Relaxed standing body: sloping shoulders, arms hanging clear of the waist."""

from math import hypot

ARM = ((11.5, 36), (6, 49.5), (6.5, 67))
RADII = (4.6, 3.9, 3.0)


def torso(g, colors, inset=0):
    """Chest narrowing to the waist, lit from the upper left."""
    light, mid, shade = colors
    edge = [16, 14, 12, 11, 11, 11, 11, 11, 11, 12, 12, 13, 13, 13, 13] + [14]*8 + [13]*12
    g.form(29, [e+inset for e in edge], mid)
    i = inset
    g.poly(light, (15+i, 33), (20, 33), (18, 42), (16+i, 46))
    g.poly(shade, (32-i, 40), (32-i, 50), (33-i, 52), (33-i, 57), (29, 57), (30, 50))
    # One wedge of pulled cloth below each armpit.
    g.poly(shade, (15+i, 44), (15+i, 47), (19+i, 48))
    g.poly(shade, (32-i, 44), (32-i, 48), (27, 48))


def _nearest(x, y, path, radii):
    best, run = None, 0
    for (ax, ay), (bx, by), r0, r1 in zip(path, path[1:], radii, radii[1:]):
        dx, dy = bx-ax, by-ay
        length = hypot(dx, dy)
        t = max(0, min(1, ((x-ax)*dx + (y-ay)*dy)/length**2))
        vx, vy = x-ax-t*dx, y-ay-t*dy
        r = r0 + (r1-r0)*t
        d = hypot(vx, vy) - r
        if best is None or d < best[0]:
            best = d, vx/r, vy/r, run+t*length
        run += length
    return best


def arm(g, colors, *, right=False, inset=0, end=99, start=-99, grow=0, creases=True):
    """One tapered arm. Lengths along the arm cut short sleeves and cuffs."""
    light, mid, shade = colors
    path = [(x+inset, y) for x, y in ARM]
    radii = [r+grow for r in RADII]
    cells = {}
    for y in range(29, 64):
        for i in range(24):
            d, nx, ny, s = _nearest(i, y, path, radii)
            if d > 0.9 or not start <= s <= end:
                continue
            x = 47-i if right else i
            if d > -0.1 or end-s < 1 or y == 63:
                # At the shoulder the sleeve joins the chest without a hard line.
                inner = nx > 0 and y < 42
                cells[x, y] = (shade if y > 34 else mid) if inner else "#"
            elif right:
                cells[x, y] = light if ny < -0.45 else shade if nx < -0.4 else mid
            else:
                cells[x, y] = light if nx < -0.15 or ny < -0.6 else shade if nx > 0.6 else mid
    for (x, y), c in cells.items():
        g.put(x, y, c)
    if creases and end > 20:
        # Two short folds starting at the inner elbow, nothing further down.
        for x, y in ((10, 46), (9, 47), (8, 47), (7, 48), (9, 50), (8, 51)):
            g.put((47-x-inset) if right else x+inset, y, shade)


def arms(g, colors, **options):
    arm(g, colors, **options)
    arm(g, colors, right=True, **options)


def rolled(g, sleeve, skin, band, inset=0):
    """Bare arms with loose sleeves turned up above the elbow."""
    arms(g, skin, inset=inset, creases=False)
    arms(g, band, inset=inset, start=10.2, end=14.4, grow=0.6)
    arms(g, sleeve, inset=inset, end=11.2, grow=0.6)


def belt(g, inset=0):
    x = 13+inset
    g.box("5", x, 58, 47-x, 63, "#")
    g.line("4", (x+1, 59), (46-x, 59))
    g.pair(x+3, 58, "####", "#45#", "#45#", "#45#", "#55#", "####")


def straps(g, x=13, bottom=54):
    """Pack straps over the chest that turn back under the arms.

    Draw them in full before the arms, then again down to the armpit."""
    for y in range(30, bottom):
        out = max(0, y-43)//2
        for flip, row in ((False, "#3445#" if y < 42 else "#4455#"),
                          (True, "#4555#")):
            row = row if not flip else row[::-1]
            left = x-out if not flip else 47-(x-out)-5
            for i, c in enumerate(row, left):
                if g.image.getpixel((i, y)) != ord("."):
                    g.put(i, y, c)
