"""Draws any body type with the father's light: broad, soft, from the upper left.

A cloth is a four-step string (light, main, shade, dark) or a function of
(x, y, step) for patterned cloth.
"""
from .builds import curve
from .stand import span

FAIR, TAN, COPPER, DEEP = "2hu4", "h345", "huu4", "u455"
TOP, END = 33, 63
# The father's chest: rows from the armpit -> first shaded x, for a half width of 12.
FAR = {-4: 34, -3: 33, -2: 32, -1: 31, 0: 30, 1: 30, 2: 29, 3: 29, 4: 28, 5: 27,
       6: 25, 7: 24, 8: 26, 9: 28}
NEAR = {2: 1, 3: 2, 4: 3, 5: 4, 6: 5, 7: 6}


def ink(cloth, x, y, step):
    return cloth(x, y, step) if callable(cloth) else cloth[step]


def edges(b, y):
    """Outer arm, inner arm and torso x on the left half."""
    outer, inner, ribs = (curve(c, y) for c in (b.outer, b.inner, b.ribs))
    return outer, min(inner, ribs), ribs


def torso_step(b, x, y):
    ribs = edges(b, y)[2]
    row, half = y-b.pit, 23.5-ribs
    if b.belly and row > 3:
        cx, cy, rx, ry = b.belly
        s = -0.6*(x-cx)/rx - 0.45*(y-cy)/ry
        return 0 if s > 0.42 and x > ribs+1 else 1 if s > -0.2 else 2 if s > -0.52 else 3
    far = 24 + (FAR.get(row, 29 if row > 0 else 99)-24)*half/12.5
    dark = 24 + 9*half/12.5 if row > 1 else 99
    if x >= dark:
        return 3
    if x >= far or (row > 1 and x <= ribs+NEAR.get(row, 1)):
        return 2
    if -1 <= row <= 3 and ribs+3 <= x <= ribs+7-abs(row-1):
        return 0
    return 1


def arm_step(b, x, y, far):
    outer, inner, _ = edges(b, y)
    t = ((47-x if far else x)-outer)/max(1, inner-outer)
    if y < 41:
        t *= (47-y+4)/14 if not far else 1
    fold = 0.12 if y in (50, 51) else 0
    if far:
        return 1 if t > 0.72+fold else 2 if t > 0.34 else 3
    return 0 if t < 0.42-fold else 1 if t < 0.72-fold else 2


def draw(g, b, shirt, sleeve=None, cuff=99, bare=None):
    """sleeve defaults to shirt; from row cuff on, the arm uses bare."""
    sleeve = sleeve or shirt
    before = 17
    for y in range(TOP, END+1):
        outer, inner, ribs = edges(b, y)
        split = y >= b.pit
        for x in range(outer, 48-outer):
            m = min(x, 47-x)
            far = x > 23
            if m > inner if split else m > edges(b, b.pit)[1]:
                if split and m < ribs:
                    g.put(x, y, ".")
                    continue
                g.put(x, y, ink(shirt, x, y, torso_step(b, x, y)))
            else:
                g.put(x, y, ink(bare if y > cuff else sleeve, x, y, arm_step(b, x, y, far)))
        # Outlines last: outside, arm, ribs, cuff, bottom.
        for x in range(outer, max(outer, before-1)+1):
            both(g, x, y)
        if split:
            both(g, inner, y)
            both(g, ribs, y)
        if y == cuff or y == END:
            for x in range(outer, inner+1):
                both(g, x, y)
        if y == END:
            for x in range(ribs, 24):
                both(g, x, y)
        before = outer


def both(g, x, y, c="#", d=None):
    g.put(x, y, c)
    g.put(47-x, y, d or c)


def neck(g, half, y0, y1, skin):
    """Neck from under the chin; the chin throws a shadow on it."""
    for y in range(y0, y1+1):
        c = skin[3] if y < y0+2 else skin[2]
        span(g, y, 24-half, 23+half, c)
        both(g, 23-half, y)


def seams(g, b, top=37, sides="lr"):
    """Armhole line for clothes whose sleeve differs from the chest."""
    x = edges(b, b.pit)[1]
    for y in range(top, b.pit):
        if "l" in sides:
            g.put(x, y, "#")
        if "r" in sides:
            g.put(47-x, y, "#")


def panel(g, b, cloth, spans):
    """Outlined garment on the torso. spans: row -> left x (mirrored)."""
    rows = sorted(spans)
    for y in rows:
        x0 = max(spans[y], edges(b, y)[2]+1 if y >= b.pit else 0)
        for x in range(x0, 48-x0):
            g.put(x, y, ink(cloth, x, y, torso_step(b, x, y)))
        if x0 == spans[y]:
            both(g, x0, y)
    span(g, rows[0], spans[rows[0]], 47-spans[rows[0]], "#")


def straps(g, points, end, cloth, start=TOP, width=3):
    """A pair of shoulder straps, darker on the far side."""
    for y in range(start, end+1):
        x = curve(points, y)
        g.put(x, y, "#" + cloth[0] + cloth[1]*(width-1) + "#")
        g.put(47-x-width-1, y, "#" + cloth[1]*(width-1) + cloth[2] + "#")


def keep(g, rows, spans, dy=0):
    """Copy v2 cells: row -> (first x, last x)."""
    for y, (a, b) in spans.items():
        g.put(a, y+dy, rows[y][a:b+1].replace(".", " "))


def collar(g, cloth, skin):
    """The father's open collar in other colours."""
    from .stand import collar as shape
    table = str.maketrans("KLMN45", cloth + skin)

    class Dyed:
        def put(self, x, y, *rows):
            g.put(x, y, *(r.translate(table) for r in rows))

    shape(Dyed())
