"""Average bodies next to the father: guard, adventurer."""
from . import figure as f, packs
from .builds import AVERAGE


def mail(x, y, step):
    return ("LMNO" if (x+y//2) % 2 else "MNNO")[step]


def pauldron(g, b, cloth="JKLMN"):
    """Round shoulder plates over the sleeves, one dot wider than the arm."""
    left = {34: 10, 35: 7, 36: 5, 37: 4, 38: 3, 39: 2, 40: 2, 41: 2, 42: 2, 43: 3}
    for y, x0 in left.items():
        last = max(x0, left.get(y-1, 13)-1)
        for x in range(x0, 13):
            t = (x-x0)/(13-x0)
            c = cloth[0] if 36 <= y < 39 and .25 < t < .5 else cloth[1] if t < .6 and y < 41 else cloth[2]
            d = cloth[3] if t > .45 and y < 41 else cloth[4]
            edge = x <= last or x == 12 and y > 35 or y == 43
            f.both(g, x, y, "#" if edge else c, "#" if edge else d)


def guard(g, rows):
    b = AVERAGE
    packs.spear(g)
    f.draw(g, b, "HGNO", sleeve=mail)
    for y in range(40, 47):  # Plain chest behind the badge.
        f.span(g, y, 13, 22, "G")
    pauldron(g, b)
    # Leather strap that carries the spear, round the shoulder on its side.
    for y in range(37, 53):
        g.put(30 + (y > 40) + (y > 45) + (y > 49), y, "#34#")
    f.keep(g, rows, {y: (18, 29) for y in range(42, 53)}, 1)
    f.keep(g, rows, {31: (14, 33), 32: (13, 34), 33: (13, 34), 34: (14, 33),
                     35: (14, 33), 36: (15, 32), 37: (17, 30), 38: (18, 29)}, 1)


def adventurer(g, rows):
    b = AVERAGE
    f.draw(g, b, "3455", sleeve="3145")
    f.seams(g, b, 40, "l")
    # Baldric.
    for y in range(41, 63):
        x = 13 + (y-41)*20//21
        g.put(x, y, "#345#" if x < 31 else "#345#"[:35-x])
    # Cape over the far shoulder and arm.
    for y in range(33, 64):
        x0 = 31 + min(4, max(0, (y-38)//3)) + (y > 56)
        x1 = 47-f.curve(b.outer, y) + (y > 40) + (y > 54)
        for x in range(x0, x1+1):
            t = (x-x0)/(x1-x0)
            c = "N" if t < .3 else "G" if t < .8 else "N"
            if y in range(36, 48) and .55 < t < .7:
                c = "H"
            if y > 50 and .5 < t < .62:
                c = "N"
            g.put(x, y, "#" if x in (x0, x1) or y == 63 else c)
        prev = 47-f.curve(b.outer, y-1)
        if y > 33:
            f.span(g, y, min(prev+1, x1), x1, "#")
        else:
            f.span(g, y, 30, x1, "#")
    f.keep(g, rows, {29: (10, 34), 30: (10, 35), 31: (10, 36), 32: (10, 37), 33: (11, 37)}, 1)
    for x, y in ((9, 31), (9, 32), (10, 33), (36, 31), (37, 32), (38, 33), (38, 34)):
        g.put(x, y, "#")
    f.keep(g, rows, {34: (11, 36), 35: (12, 36), 36: (14, 36), 37: (16, 36),
                     38: (18, 36), 39: (20, 28)}, 1)
