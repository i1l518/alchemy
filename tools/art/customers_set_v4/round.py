"""Round bodies: merchant, barn owner, farmer."""
from . import figure as f
from .builds import FAT, PLUMP, PORTLY

JOWLS = {
    26: (12, "#3##OOO#4######4#OOO##4#"),
    27: (11, "#3333###3333333333###4444#"),
    28: (11, "#333333333444433444444444#"),
    29: (11, "#433333333######444444445#"),
    30: (12, "#4333333#MNNOOO#4444445#"),
    31: (13, "#544333#NNNOOO#444455#"),
    32: (14, "##5555#NNNONO#5555##"),
}


def merchant(g, rows):
    b = FAT
    f.draw(g, b, "SRNO")
    # Second chin.
    for y, x in ((32, 13), (33, 13), (34, 14), (35, 16), (36, 18)):
        f.span(g, y, x, 47-x, "3" if y < 35 else "4")
        f.span(g, y, 27, 47-x, "4" if y < 35 else "5")
        f.both(g, x, y)
    f.span(g, 37, 18, 29, "#")
    for y, (x, row) in JOWLS.items():
        g.put(x, y, row)
    # Coat front bulging over the belly.
    for y in range(41, 63):
        x = 24 + (y > 45) + (y > 49) - (y > 58) - (y > 61)
        g.put(x, y, "#")
        g.put(x-1, y, "1" if y > 52 else "A")
    # Shawl collar with a gold edge.
    for i, y in enumerate(range(34, 44)):
        x = (12, 12, 13, 14, 15, 16, 18, 19, 21, 22)[i]
        w = (2, 4, 5, 5, 5, 5, 4, 4, 2, 1)[i]
        g.put(x-1, y, "A" + "S"*(w//2) + "R"*(w-w//2) + "#")
        g.put(47-x-w, y, "#" + "R"*w + "1")
    for y, x in ((38, 21), (39, 22), (40, 22), (41, 23)):
        f.span(g, y, x, 47-x, "2" if y < 40 else "h")


def merchant_head(rows):
    rows = list(rows)
    for y, (x, row) in JOWLS.items():
        rows[y] = "."*x + row + "."*(48-x-len(row))
    return rows


CHEEKS = {
    25: (10, "#0##hhhhhhhhhhhhhhhhhhuu##5#"),
    26: (10, "#00#hhhhhhu######uhhhhuu#55#"),
    27: (11, "#5#hhhhhhhhhhhhhhhhhhuu#5#"),
    28: (12, "##uhhhhhhhhuuuuhhhhuuu##"),
    29: (13, "##uhhhhhhhhhhhhhuuuu##"),
    30: (15, "##uuhhhhhhhhuuuu##"),
    31: (17, "##uuuuuuuuuu##"),
    32: (19, "##########"),
}


def request_cat_owner(g, rows):
    b = PLUMP
    f.draw(g, b, "8755", cuff=48, bare=f.FAIR)
    f.neck(g, 7, 31, 33, f.FAIR)
    for y, x in ((34, 16), (35, 15), (36, 16), (37, 17), (38, 19)):
        f.span(g, y, x, 47-x, "h")
        f.span(g, y, 28, 47-x, "u")
        f.both(g, x-1, y)
    f.span(g, 34, 19, 28, "u")  # Soft fold under the chin.
    f.span(g, 39, 19, 28, "#")
    f.span(g, 40, 20, 28, "5")
    for y, (x, row) in CHEEKS.items():
        g.put(x, y, row)


def cat_owner_head(rows):
    rows = list(rows)
    for y, x, new in (
            (14, 17, "55555hhhh55555"), (15, 17, "uuuuhhhhhhuuuu"),
            (20, 15, "hhhuuhhh22hhhuuhuu"), (21, 16, "hhhhhhhhhhhhhhuu"),
            (22, 16, "uhhhhhhuuhhhhhuu"), (23, 16, "huhhhhhhhhhhhuuu"),
            (24, 16, "hhhhhhhhhhhhhhuu")):
        rows[y] = rows[y][:x] + new + rows[y][x+len(new):]
    for y, (x, row) in CHEEKS.items():
        rows[y] = "."*x + row + "."*(48-x-len(row))
    return rows


def plaid(x, y, step):
    return ("2314" if x % 5 and y % 5 else "3144")[step]


def farmer(g, rows):
    b = PORTLY
    f.draw(g, b, plaid)
    f.neck(g, 7, 32, 34, f.COPPER)
    f.panel(g, b, "GGNO", {y: 15-min(9, max(0, y-47)*2) for y in range(44, 63)})
    f.span(g, 45, 16, 30, "H")
    f.straps(g, {33: 12, 44: 14}, 45, "HGN", start=34)
    f.keep(g, rows, {32: (15, 32), 33: (15, 32), 34: (16, 32), 35: (18, 29),
                     36: (19, 28), 37: (21, 26), 38: (23, 24)}, 1)
