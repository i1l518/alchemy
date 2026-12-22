"""Things carried on the back. Drawn first, so head and shoulders cover them."""
from .stand import span


def logs(g):
    """Four round logs lying across the back: bark sides only, two ropes."""
    ends = ((13, 4, 43), (19, 1, 45), (25, 3, 46), (31, 1, 44))
    for y0, a, b in ends:
        for i, c in enumerate("#44555#"):
            inset = (2, 1, 0, 0, 0, 1, 2)[i]  # Rounded ends.
            span(g, y0+i, a+inset, b-inset, c)
            g.put(a+inset, y0+i, "#")
            g.put(b-inset, y0+i, "#")
        # Light catches the top; bark grain runs along the log.
        span(g, y0+1, a+3, a+6, "3")
        span(g, y0+1, b-8, b-6, "3")
        span(g, y0+2, a+1, a+2, "3")
        span(g, y0+3, a+3, a+5, "4")
        span(g, y0+4, a+7, a+10, "#")
        span(g, y0+3, b-4, b-2, "#")
        span(g, y0+2, b-3, b-1, "5")
    for x, rope in ((8, "h3"), (38, "34")):
        for y in range(14, 38):
            g.put(x, y, rope if (y-13) % 6 else "55")


def spear(g):
    """Slung across the back: leans outward and vanishes behind the shoulder."""
    for y in range(13, 40):
        g.put(42-(y-13)*7//22, y, "5345")
    g.put(38, 2,
          "       NN", "      NKN", "      NKMN", "     NKLMN", "    NKLLMN",
          "    NKLLMN", "   NKLLMMN", "   NKLLMN", "   NLLMMN", "    NLMN",
          "    NLMN")
    g.put(41, 13, "58775", "57775")


LEAVES = (
    "    EE    ", "   ECDE   ", "   ECDE   ", "  ECCDE   ", "  ECDDE EE",
    "  ECDDEECE", "EE EDDECDE", "ECEEDEECDE", "ECCEDEEDDE", "ECDDEECDDE",
    "EEDDDEDDE ", " EEDDEDDE ", "  EEDDEE  ", "SS EDDE EE", "STSEDDEEDE",
    "SS EDDEDDE", " EEEDDDDE ")


def herb_basket(g):
    """One wide basket behind the back; its rim passes behind the neck."""
    dark = str.maketrans("CDE", "DEF")
    g.put(1, 8, *LEAVES)
    g.put(1, 9, *(r.translate(dark) for r in LEAVES[:16]), flip=True)
    for y in range(28, 41):
        x0 = 3 if y < 33 else 4 if y < 38 else 5
        for x in range(x0, 48-x0):
            # Reeds pass over and under the stakes, one row after the other.
            k = (x + y % 2 * 2) % 4
            c = ("h335" if x < 24 else "3445")[k]
            g.put(x, y, "#" if x in (x0, 47-x0) or y == 40 else c)
    for y, c in ((24, "#"), (25, "h"), (26, "3"), (27, "#")):
        span(g, y, 2, 45, c)
        if c != "#":
            span(g, y, 24, 45, "3" if y == 25 else "4")
            g.put(1, y, "#")
            g.put(46, y, "#")


def bow(g):
    """Strung bow behind the near shoulder: curved limb outside, string inside."""
    limb = (5, 4, 4, 4, 4, 4, 3, 3, 2, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0,
            1, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5)
    for y in range(9, 34):
        g.put(7, y, "K")
    for i, x in enumerate(limb):
        g.put(x, i+4, "#354#" if 14 <= i <= 20 else "#334#")
    for y in range(18, 25):  # Leather grip.
        g.put(1, y, "757" if y % 2 else "575")
    g.put(4, 2, " ####", "#h34#", "#34##")
