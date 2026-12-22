"""Big bodies: woodcutter, porter, blacksmith."""
from . import figure as f, packs
from .builds import BURLY, MUSCULAR


def check(x, y, step):
    return ("8877" if (x//4+y//4) % 2 else "7755")[step]


def woodcutter(g, rows):
    packs.logs(g)
    f.draw(g, BURLY, check)
    f.neck(g, 7, 33, 36, "3455")
    f.collar(g, "8775", "55")
    f.straps(g, {33: 11, 39: 12, 46: 13, 51: 12}, 51, "345")


def porter(g, rows):
    f.draw(g, BURLY, "2h34", cuff=50, bare=f.DEEP)
    f.neck(g, 7, 31, 35, f.DEEP)
    f.collar(g, "2h34", "55")


def blacksmith(g, rows):
    b = MUSCULAR
    f.draw(g, b, f.DEEP)
    f.seams(g, b, 40)
    f.neck(g, 8, 32, 36, f.DEEP)
    # Red shirt between the apron straps.
    for y in range(35, 43):
        f.span(g, y, 17, 30, "8" if y < 41 else "7")
        f.span(g, y, 26, 30, "7")
    for y, x in ((35, 18), (36, 18), (37, 19), (38, 21)):
        f.span(g, y, x, 47-x, "5")
        f.both(g, x-1, y)
    f.span(g, 39, 21, 26, "#")
    f.panel(g, b, "LMNO", {y: 16 if y < 49 else 16-min(3, y-48) for y in range(42, 63)})
    f.span(g, 43, 17, 30, "L")
    f.straps(g, {33: 13, 42: 14}, 42, "LMN", start=34, width=2)
