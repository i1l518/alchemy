"""Slim and small bodies: hunter, herbalist, student, apprentice."""
from . import figure as f, packs
from .builds import SLIM, SMALL


def hunter(g, rows):
    b = SLIM
    packs.bow(g)
    f.draw(g, b, "DEFF", sleeve="DEEF")
    # Fur mantle, trimmed to the narrow shoulders, with a ragged hem.
    left = {31: 15, 32: 13, 33: 11, 34: 9, 35: 7, 36: 6, 37: 5}
    hem = [38, 39, 40, 40, 39, 40, 41, 41, 40, 41, 42, 42, 41, 42, 43, 43, 42, 43, 43]
    fur = str.maketrans("DEFO45ABN#", "LMMMLMLLML")
    for y in range(31, 44):
        for x in range(left.get(y, 5), 24):
            low = hem[x-5]
            if y > low+1:
                continue
            edge = y == low+1 or x < left.get(y-1, 17 if y == 31 else 5) or x == 5
            for u in (x, 47-x):
                c = rows[y-1 if y < 38 else y-6][u]
                c = c.translate(fur).replace(".", "L")
                if y >= low:
                    c = "L" if u < 24 else "M"
                g.put(u, y, "#" if edge else c)


def herbalist(g, rows):
    b = SLIM
    packs.herb_basket(g)
    f.draw(g, b, "D"*2+"EF", sleeve="CDEF")
    # Brown vest edges around the green bodice.
    for y in range(36, 63):
        x = max(f.edges(b, y)[2]+1 if y >= b.pit else 13, 13)
        g.put(x, y, "45#")
        g.put(45-x, y, "#55")
    f.neck(g, 5, 31, 34, f.COPPER)
    f.collar(g, "2h34", "44")


def student(g, rows):
    b = SMALL
    f.draw(g, b, "MNNO")
    # Short cape to the elbows with a gold hem.
    left = {32: 16, 33: 14, 34: 12, 35: 10, 36: 9, 37: 8, 38: 7, 40: 6, 47: 5}
    for y in range(32, 48):
        x0 = f.curve(left, y)
        last = max(x0, f.curve(left, y-1)-1)
        for x in range(x0, 24):
            t = (x-x0)/(24-x0)
            f.both(g, x, y, "#" if x <= last else "M" if t < .3 else "N",
                   "#" if x <= last else "O" if t < .45 else "N")
    for x in range(5, 24):
        y = 48 - max(0, (x-14)*3//4)
        for far in (0, 1):
            u = 47-x if far else x
            for yy in range(y, 50):
                if yy > y and x > 14:
                    g.put(u, yy, f.ink("MNNO", u, yy, f.torso_step(b, u, yy)))
            g.put(u, y-1, "1" if far else "A")
            g.put(u, y, "#")
    f.keep(g, rows, {y: (15, 32) if y < 33 else (17, 31) for y in range(31, 39)})


def request_apprentice(g, rows):
    b = SMALL
    f.draw(g, b, "KLMN", cuff=49, bare=f.FAIR)
    f.panel(g, b, "3455", {y: 18-min(4, max(0, y-47)) for y in range(43, 63)})
    f.straps(g, {33: 15, 43: 17}, 43, "445", start=34, width=2)
    f.neck(g, 5, 29, 32, f.FAIR)
    f.keep(g, rows, {30: (16, 31), 31: (16, 31), 32: (17, 30), 33: (17, 30),
                     34: (18, 29), 35: (19, 28), 36: (21, 26), 37: (23, 24)}, 1)
    f.span(g, 31, 19, 28, "4")
