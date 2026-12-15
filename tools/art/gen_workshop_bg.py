"""Draw the six fixed-view apothecary backgrounds. Run from any directory."""

from dataclasses import dataclass
from random import Random

if __package__:
    from .palette import ROOT, RGB, load_palette
    from .pixel_canvas import PixelCanvas
else:
    from palette import ROOT, RGB, load_palette
    from pixel_canvas import PixelCanvas


OUTPUT = ROOT / "art" / "samples" / "workshop_bg"
PALETTE = load_palette()
(
    IVORY, MIST, STONE, GREY, IRON, INDIGO, INK, PLUM, DUSK, BLUE,
    SKY, MINT, SUN, HONEY, RED, MAUVE, COCOA, CEDAR, OAK, CREAM,
    CITRON, LEAF, TEAL, PINE, OLIVE, STRAW, BLUSH, LILAC, HEATHER,
) = PALETTE


@dataclass(frozen=True)
class Wood:
    # Recess, shadow, half tone, face, lit edge, glint.
    deep: RGB
    shade: RGB
    mid: RGB
    face: RGB
    light: RGB
    gleam: RGB


@dataclass(frozen=True)
class Style:
    name: str
    wood: Wood
    wall: RGB
    plaster_shadow: RGB
    inlay: RGB
    roof: RGB
    back: RGB
    flowers: tuple[RGB, ...] = (LILAC,)
    sunbeams: bool = False
    simple: bool = False


HONEY_WOOD = Wood(COCOA, CEDAR, OAK, HONEY, SUN, IVORY)
WALNUT = Wood(PLUM, COCOA, CEDAR, OAK, HONEY, CREAM)
CHERRY = Wood(PLUM, COCOA, CEDAR, RED, HONEY, SUN)
WEATHERED = Wood(COCOA, CEDAR, OLIVE, STRAW, CREAM, IVORY)

STYLES = (
    Style("Honey", HONEY_WOOD, CREAM, HONEY, TEAL, RED, MAUVE),
    Style("Walnut", WALNUT, CREAM, OAK, HONEY, OAK, COCOA),
    Style("Cherry", CHERRY, CREAM, HONEY, LEAF, RED, MAUVE, flowers=(LILAC, SUN, RED)),
    Style("Sage", WEATHERED, CREAM, STRAW, LEAF, TEAL, PINE, flowers=(SUN, SUN)),
    Style("Sunrise", HONEY_WOOD, SUN, HONEY, RED, HONEY, CEDAR, sunbeams=True),
    Style("Plain", WALNUT, CREAM, HONEY, OAK, OAK, COCOA, simple=True),
)


def stamp(c, x, y, rows, colors):
    """One character per grid cell. A space leaves the underlying art alone."""
    for j, row in enumerate(rows):
        for i, key in enumerate(row):
            if key != " ":
                c.dot(x + i, y + j, colors[key])


def lozenge(c, x, y, size, color):
    c.poly(color, (x, y - size), (x + size, y), (x, y + size), (x - size, y))


def grain(c, x0, y0, x1, y1, dark, light, count, vertical=False):
    """Broken, tapered streaks. Each board owns its seed, independent of style."""
    rng = Random(x0 * 179 + y0)
    length, width = x1 - x0, y1 - y0
    if vertical:
        length, width = width, length
    for i in range(count):
        n = rng.randint(2, min(19, length))
        u = rng.randint(0, length - n)
        v = rng.randint(0, width)
        color = light if i % 3 == 0 else dark
        if vertical:
            c.vline(x0 + v, y0 + u, y0 + u + n, color)
            if n > 9 and v < width:
                c.vline(x0 + v + 1, y0 + u + n - 3, y0 + u + n, color)
        else:
            c.hline(x0 + u, x0 + u + n, y0 + v, color)
            if n > 9 and v < width:
                c.hline(x0 + u + n - 4, x0 + u + n, y0 + v + 1, color)


# Street, painted from the far hills to the two shops flanking the lane.
def clouds(c, x, y, scale=1):
    for dx, r in ((9, 4), (16, 6), (24, 9), (32, 5), (40, 3)):
        a = x + dx * scale
        c.ellipse(a - r * scale, y - r * scale, a + r * scale, y + 1, IVORY)
    c.rect(x + 3, y, x + 47 * scale, y + 1, IVORY)
    c.hline(x, x + 37 * scale, y + 2, IVORY)


def skyline(c, s):
    c.rect(42, 0, 238, 73, MINT)
    c.poly(SKY, (60, 0), (232, 0), (232, 33), (177, 30), (166, 26),
           (132, 26), (112, 24), (86, 24), (60, 26))
    clouds(c, 65, 43, 2)
    clouds(c, 150, 35)
    clouds(c, 141, 49)
    c.hline(137, 149, 40, IVORY)
    c.hline(145, 151, 30, IVORY)
    c.rect(75, 51, 211, 70, IVORY)
    c.poly(MINT, (86, 64), (101, 46), (112, 49), (127, 60), (134, 60),
           (144, 63), (158, 56), (167, 55), (181, 46), (211, 65),
           (211, 75), (86, 75))
    # A small, distant bell tower stays outside the portrait area.
    c.rect(104, 41, 113, 64, IVORY)
    c.rect(111, 41, 113, 63, CREAM)
    c.poly(TEAL, (102, 41), (106, 36), (108, 26), (111, 36), (115, 41))
    c.poly(LEAF, (103, 40), (108, 27), (108, 38))
    c.hline(102, 114, 42, STRAW)
    c.vline(108, 21, 28, OAK)
    c.line(s.roof, (109, 22), (114, 23), (109, 24))
    c.rect(106, 45, 108, 49, STRAW)
    c.dot(107, 44, STRAW)
    c.vline(110, 45, 49, STRAW)
    c.hline(104, 113, 51, STRAW)
    for x, y, width in ((95, 56, 9), (105, 58, 12), (116, 59, 10),
                        (153, 61, 10), (161, 56, 12), (171, 53, 9)):
        c.rect(x, y, x + width, 68, CREAM)
        c.rect(x, y, x + width // 2, 67, IVORY)
        c.poly(STRAW, (x - 1, y), (x + 3, y - 5), (x + width - 3, y - 5),
               (x + width + 1, y))
        c.vline(x + 2, y + 2, y + 4, STRAW)
        c.hline(x + width - 3, x + width - 2, y + 3, STRAW)
    c.rect(92, 66, 178, 70, STRAW)
    c.rect(109, 68, 170, 71, CREAM)
    c.hline(113, 165, 67, IVORY)
    c.poly(CITRON, (114, 71), (118, 65), (126, 64), (131, 67), (136, 69),
           (138, 71))
    c.poly(STRAW, (144, 72), (151, 68), (155, 64), (163, 66), (163, 72))
    c.poly(SUN, (142, 67), (145, 67), (144, 69), (139, 71), (147, 73), (133, 73))
    c.hline(125, 130, 68, SUN)


def foliage(c, x, y, radius, colors, seed, simple=False):
    """Overlapping stepped leaf clumps with a light rim on the upper left."""
    shade, base, lit = colors
    rng = Random(seed)
    clumps = [(0, 0, radius)]
    for _ in range(9):
        dx = rng.randint(-radius, radius)
        reach = radius - abs(dx) // 2
        clumps.append((dx, rng.randint(-reach, reach), rng.randint(2, max(2, radius // 2))))
    for dx, dy, r in clumps:
        c.ellipse(x + dx - r, y + dy - r, x + dx + r, y + dy + r, shade)
    for dx, dy, r in sorted(clumps, key=lambda item: -item[1]):
        if dy > radius * 0.6:
            continue
        a, b = x + dx - 1, y + dy - 1
        c.ellipse(a - r, b - r, a + r, b + r - 1, base)
        c.hline(a - r // 2, a, b - r, lit)
        c.hline(a - r + 1, a - 1, b - r + 1, lit)
        if not simple:
            for _ in range(3):
                u, v = rng.randint(-r, r - 1), rng.randint(-r, 0)
                c.hline(a + u, a + u + rng.randint(0, 2), b + v, lit)


def lane(c, s):
    c.rect(45, 72, 231, 106, CREAM)
    c.poly(SUN, (127, 71), (155, 71), (204, 103), (85, 105), (118, 85),
           (115, 82), (130, 76))
    c.poly(CREAM, (155, 72), (179, 75), (226, 100), (189, 94),
           (184, 91), (162, 88), (150, 83), (167, 84), (164, 81))
    c.poly(STRAW, (58, 74), (101, 74), (115, 77), (92, 88),
           (88, 96), (69, 103), (55, 103))
    c.poly(STRAW, (158, 73), (224, 76), (224, 102), (210, 100),
           (193, 93), (202, 91), (173, 83), (177, 81))
    c.line(IVORY, (121, 73), (90, 88), (64, 103), width=2)
    c.line(IVORY, (159, 74), (173, 82), (222, 101), width=2)
    # Foreshortened stones grow towards the sill. Leave the middle quiet.
    for x, y, n in ((96, 97, 9), (102, 91, 6), (112, 88, 5), (109, 96, 6),
                    (87, 100, 6), (122, 80, 3), (131, 74, 2), (160, 87, 4),
                    (147, 97, 9), (155, 93, 5), (165, 99, 8), (176, 100, 5),
                    (139, 78, 4), (164, 90, 8), (128, 94, 6), (117, 101, 7)):
        c.hline(x, x + n, y, CREAM)
        if n > 4:
            c.hline(x + 1, x + n - 1, y - 1, IVORY)
    if not s.simple:
        for x, y in ((80, 100), (92, 95), (102, 86), (114, 80), (164, 79),
                     (176, 86), (187, 92), (197, 97), (204, 100)):
            c.hline(x, x + 4, y, HONEY)
            c.hline(x - 2, x, y + 1, HONEY)
            c.hline(x + 5, x + 8, y + 2, IVORY)
    for x, y, r in ((118, 70, 3), (108, 66, 6), (159, 70, 3),
                    (165, 67, 6), (171, 62, 7)):
        foliage(c, x, y, r, (LEAF, CITRON, SUN), x, s.simple)


def casement(c, x, y, trim, glass):
    c.rect(x, y + 2, x + 7, y + 11, trim)
    c.rect(x + 1, y + 1, x + 6, y + 10, trim)
    c.hline(x + 2, x + 5, y, trim)
    c.rect(x + 1, y + 3, x + 6, y + 9, glass)
    c.rect(x + 2, y + 2, x + 5, y + 3, glass)
    c.vline(x + 3, y + 2, y + 10, CREAM)
    c.hline(x + 1, x + 6, y + 5, CREAM)
    c.hline(x - 1, x + 8, y + 11, HONEY)


def shops(c, s):
    # The shaded, left-hand house recedes down the road.
    c.poly(STRAW, (43, 26), (97, 44), (97, 77), (43, 95))
    c.poly(CREAM, (50, 32), (96, 47), (96, 57), (50, 54))
    c.poly(TEAL, (46, 6), (83, 25), (101, 46), (96, 45), (46, 30))
    c.poly(LEAF, (79, 23), (85, 25), (101, 45), (97, 44))
    c.rect(74, 16, 79, 28, STRAW)
    c.vline(74, 16, 26, CREAM)
    c.rect(73, 15, 80, 17, OAK)
    for x, t, b in ((58, 33, 87), (78, 39, 82), (94, 45, 77)):
        c.rect(x, t, x + 2, b, OAK)
    c.line(OAK, (53, 33), (99, 46), width=3)
    c.line(OAK, (50, 54), (95, 57), width=2)
    c.line(OLIVE, (52, 88), (97, 76), width=3)
    casement(c, 66, 39, OLIVE, TEAL)
    c.rect(84, 46, 89, 54, TEAL)
    c.vline(86, 46, 54, CREAM)
    c.hline(83, 90, 50, CREAM)
    c.rect(66, 62, 90, 76, OLIVE)
    c.rect(69, 64, 87, 74, TEAL)
    for x in (69, 76, 83):
        c.vline(x, 64, 75, OAK)
    c.hline(66, 89, 72, HONEY)
    # A scalloped linen awning.
    for i in range(6):
        x = 61 + i * 5
        y = 56 + i // 2
        color, shadow = (IVORY, CREAM) if i % 2 else (s.roof, OAK)
        c.poly(color, (x, y), (x + 5, y), (x + 8, 63), (x + 3, 63))
        c.rect(x + 3, 63, x + 7, 64, shadow)
        c.hline(x + 4, x + 6, 65, shadow)

    # The sunward side of the gabled shop across the road.
    c.rect(173, 48, 195, 77, CREAM)
    c.poly(s.roof, (169, 50), (178, 38), (198, 36), (200, 50))
    c.hline(171, 190, 51, OAK)
    c.rect(176, 55, 181, 64, TEAL)
    c.vline(178, 55, 64, CREAM)
    c.hline(175, 182, 59, CREAM)
    c.rect(184, 41, 237, 83, IVORY)
    c.poly(CREAM, (180, 43), (185, 43), (194, 46), (194, 84), (180, 78))
    c.poly(IVORY, (184, 44), (203, 24), (229, 46))
    c.poly(CREAM, (185, 43), (203, 24), (225, 44), (220, 44), (202, 31))
    c.rect(182, 58, 235, 62, CREAM)
    c.rect(182, 58, 235, 59, OAK)
    c.rect(182, 43, 235, 44, OAK)
    for x in (184, 202, 220):
        c.rect(x, 43, x + 2, 83, OAK)
        c.vline(x, 44, 80, HONEY)
    c.line(OAK, (186, 57), (196, 44), width=2)
    c.line(OAK, (204, 44), (218, 57), width=2)
    c.rect(201, 27, 203, 43, OAK)
    for x in (194, 210):
        c.vline(x, 36, 43, HONEY)
    # Tile cap, asymmetric eaves and one chimney.
    c.rect(212, 21, 217, 34, CREAM)
    c.rect(215, 21, 217, 34, OAK)
    c.rect(211, 20, 218, 22, s.roof)
    c.poly(OAK, (177, 45), (202, 20), (224, 37), (233, 42), (230, 48),
           (217, 42), (202, 28), (188, 42))
    c.poly(s.roof, (174, 44), (183, 37), (193, 23), (202, 18), (228, 38),
           (235, 42), (231, 45), (219, 39), (202, 25), (186, 40))
    c.line(HONEY, (175, 43), (184, 35), (193, 24), (201, 19), width=2)
    c.line(CREAM, (181, 42), (191, 33), (202, 23))
    c.line(HONEY, (202, 23), (220, 37), (230, 42))
    if not s.simple:
        c.ellipse(198, 31, 206, 39, OAK)
        c.ellipse(199, 32, 205, 38, TEAL)
        c.vline(202, 32, 38, HONEY)
        c.hline(199, 205, 35, HONEY)
    casement(c, 191, 46, OAK, TEAL)
    casement(c, 207, 46, OAK, TEAL)
    c.rect(184, 80, 230, 84, STRAW)
    c.rect(190, 68, 200, 82, OAK)
    c.rect(191, 66, 199, 80, OAK)
    c.hline(193, 197, 65, OAK)
    c.rect(192, 68, 198, 81, TEAL)
    c.hline(194, 196, 67, TEAL)
    c.vline(193, 71, 81, LEAF)
    c.dot(197, 75, SUN)
    c.hline(188, 201, 82, CREAM)
    c.hline(187, 202, 83, OAK)
    c.hline(186, 203, 84, CREAM)
    casement(c, 208, 65, OAK, TEAL)
    if not s.simple:
        for x, y in ((87, 33), (90, 38), (78, 31), (81, 34), (67, 30),
                     (184, 36), (194, 24), (190, 30), (176, 45), (181, 44)):
            c.hline(x, x + 3, y, STRAW)
        for x, y in ((187, 64), (199, 63), (204, 76), (206, 78), (215, 63)):
            c.hline(x, x + 2, y, CREAM)
        for x in (191, 207):
            c.rect(x - 2, 56, x + 8, 57, LEAF)
            c.hline(x - 1, x + 7, 58, HONEY)
            for offset in (0, 4, 6):
                c.dot(x + offset, 55, RED)
                c.dot(x + offset + 1, 56, SUN)


def street(c, s):
    skyline(c, s)
    lane(c, s)
    greens = (TEAL, LEAF, CITRON)
    c.line(OLIVE, (100, 76), (103, 61), (98, 48), width=2)
    c.line(OLIVE, (104, 60), (110, 54))
    foliage(c, 98, 52, 7, (LEAF, CITRON, SUN), 460, s.simple)
    foliage(c, 98, 56, 7, greens, 413, s.simple)
    foliage(c, 171, 48, 8, greens, 378, s.simple)
    shops(c, s)
    if not s.simple:
        # Broken curb and little stones on the shaded side of the lane.
        for x, y, n in ((65, 91, 6), (85, 86, 3), (83, 91, 3), (194, 86, 4),
                        (210, 91, 5), (218, 94, 4), (73, 89, 3), (102, 78, 2)):
            c.hline(x, x + n, y, OLIVE)
            c.hline(x + 1, x + n + 1, y - 1, CREAM)
        for x, y in ((64, 102), (76, 95), (88, 88), (98, 83), (109, 78),
                     (168, 79), (185, 87), (202, 93), (218, 99)):
            c.hline(x - 1, x + 1, y, STRAW)
            c.dot(x + 1, y + 1, HONEY)
    # Nearer trees frame the opening. Their shadows never reach the portrait.
    c.line(OAK, (60, 87), (58, 59), (65, 28), width=5)
    c.line(OLIVE, (61, 52), (74, 36), (82, 31), width=3)
    c.line(OLIVE, (228, 89), (225, 69), (222, 44), width=4)
    for x, y, r in ((54, 46, 11), (66, 32, 12), (78, 22, 11),
                    (89, 15, 7), (222, 39, 8), (230, 49, 8)):
        foliage(c, x, y, r, greens, x * 7, s.simple)
    if not s.simple:
        for x, y, r in ((56, 41, 4), (63, 32, 5), (70, 23, 5), (80, 19, 4),
                        (69, 29, 3), (59, 47, 3), (220, 38, 4), (225, 45, 4)):
            foliage(c, x, y, r, greens, x + y, False)
    for i, (x, y, r) in enumerate(((99, 73, 4), (91, 77, 3), (79, 79, 5),
                                   (61, 81, 9), (177, 75, 5), (185, 80, 3),
                                   (214, 82, 7), (225, 82, 8))):
        foliage(c, x, y, r, greens, x * 4, s.simple)
        if not s.simple:
            for j in range(3):
                dx, dy = x - r + j * 3, y + (j + i) % 3
                c.hline(dx, dx + 1, dy, (SUN, BLUSH, IVORY)[j])
                c.dot(dx, dy - 1, (IVORY, RED, SUN)[j])


# The room. The wall above the cabinet (240..316, 4..30) is reserved for UI.
def herbs(c, x, top, length, flower, shadow, simple):
    tie = top + 11
    # A loop of twine on a round peg, then the cut ends of the stems.
    c.line(shadow, (x + 2, top + 2), (x + 2, tie + 2), width=2)
    c.line(OAK, (x - 1, tie), (x, top), (x + 2, tie))
    c.ellipse(x - 2, top - 1, x + 2, top + 3, CEDAR)
    c.ellipse(x - 2, top - 2, x + 1, top + 1, OAK)
    c.hline(x - 1, x, top - 1, SUN)
    for offset in (-3, -1, 1, 2):
        c.line(OLIVE, (x + offset, tie - 4 + offset % 3), (x, tie + 1))
    span = length // 3 if length > 20 else 3
    ends = ((x + span, tie + length - 3), (x, tie + length),
            (x - span, tie + length - 6))
    for a, b in ends:
        c.line(shadow, (x + 3, tie + 4), (a + 4, b + 4), width=5)
    for a, b in ends:
        c.line(PINE, (x, tie), (a, b), width=2)
        for j in range(3, b - tie - 3, 5):
            u = x + (a - x) * j // (b - tie)
            for sign in (1, -1):
                t = tie + j + (sign == 1)
                c.poly(PINE, (u, t), (u + 4 * sign, t + 3),
                       (u + 5 * sign, t + 8), (u + sign, t + 5))
                c.line(LEAF if sign == -1 else TEAL, (u, t),
                       (u + 3 * sign, t + 3), (u + 4 * sign, t + 6), width=2)
                if not simple and sign < 0:
                    c.line(CITRON, (u - 1, t), (u - 3, t + 2), (u - 4, t + 5))
        if not simple:
            stamp(c, a - 2, b - 3, (
                "  d  ", " dfd ", " dfwd", "fwfdd", " dfd ",
                "  ffd", " dfwd", "  dd ", "  f  ",
            ), {"d": MAUVE if flower == LILAC else OLIVE,
                "f": flower, "w": IVORY if flower != RED else HONEY})
    c.rect(x - 2, tie - 1, x + 2, tie + 2, CEDAR)
    c.hline(x - 2, x + 2, tie, HONEY)
    c.hline(x - 1, x, tie + 1, SUN)


def room(c, s):
    w = s.wood
    c.rect(0, 0, 42, 112, s.wall)
    c.rect(237, 0, 319, 112, s.wall)
    c.rect(0, 0, 319, 2, w.mid)
    c.rect(0, 3, 319, 3, s.plaster_shadow)
    c.rect(0, 4, 5, 112, w.mid)
    c.vline(0, 4, 112, w.face)
    c.vline(5, 4, 112, w.shade)
    c.rect(6, 4, 7, 80, s.plaster_shadow)
    c.poly(s.plaster_shadow, (8, 4), (40, 4), (40, 14), (28, 12),
           (28, 9), (18, 9), (18, 7), (8, 7))
    if not s.simple:
        for x, y, n in ((8, 17, 5), (33, 20, 6), (9, 55, 6), (12, 58, 4),
                        (32, 62, 8), (10, 65, 4)):
            c.hline(x, x + n, y, s.plaster_shadow)
            c.hline(x + 1, x + n - 1, y + 1, IVORY if s.wall == CREAM else CREAM)
    c.rect(6, 75, 43, 109, w.mid)
    for x in (7, 19, 31):
        c.vline(x, 75, 109, w.shade)
        c.vline(x + 1, 75, 109, w.face)
    c.rect(4, 70, 43, 77, w.shade)
    c.rect(4, 70, 43, 73, w.face)
    c.hline(4, 43, 70, w.light)
    c.hline(6, 43, 75, w.mid)
    hooks = ((22, 11, 27), (33, 29, 17), (12, 25, 19))
    for i in reversed(range(len(s.flowers))):
        herbs(c, *hooks[i], s.flowers[i], s.plaster_shadow, s.simple)


def window(c, s):
    w = s.wood
    # Carved curved shoulders, with a darker inner reveal on the left.
    for sign, x in ((1, 54), (-1, 226)):
        def curve(offset):
            return [(x + sign * (u + offset), 11 + v + offset)
                    for u, v in ((0, 25), (2, 18), (5, 12), (11, 6),
                                 (18, 3), (27, 1), (36, 0))]

        c.poly(w.shade, (x, 8), (x, 39), *curve(3), (x + sign * 40, 8))
        c.line(w.deep, (x, 39), *curve(3), width=2)
        c.poly(w.mid, (x, 8), *curve(1), (x + sign * 38, 8))
        c.line(w.face, *curve(1), width=2)
        c.line(w.light if sign < 0 else w.face, *curve(0))
        c.line(w.shade, *curve(-2))
        if not s.simple:
            # Little three-leaf chisel marks in the corner brackets.
            for dx, dy in ((9, 1), (7, 6), (2, 9)):
                a, b = x + sign * 2, 14
                c.line(w.shade, (a, b), (a + dx * sign, b + dy), width=3)
                c.line(w.light, (a, b), (a + dx * sign, b + dy))
            c.dot(x + sign * 2, 14, w.gleam)
    c.rect(48, 0, 231, 11, w.deep)
    c.rect(52, 10, 228, 13, w.shade)
    c.hline(78, 201, 14, w.deep)

    # Uprights have caps and shoes, like the turned columns of a shopfront.
    for x in (42, 226):
        c.rect(x, 0, x + 12, 105, w.deep)
        c.rect(x + 1, 4, x + 10, 104, w.mid)
        c.rect(x + 1, 5, x + 4, 103, w.face)
        c.vline(x + 1, 10, 96, w.light)
        c.vline(x + 5, 10, 95, w.shade)
        c.vline(x + 6, 10, 95, w.face)
        c.vline(x + 11, 10, 95, w.shade)
        if x == 226:
            c.vline(x, 36, 101, w.light)
            c.vline(x + 8, 40, 89, w.face)
        if not s.simple:
            grain(c, x + 2, 39, x + 4, 86, w.mid, w.light, 4, True)
            grain(c, x + 7, 36, x + 10, 88, w.shade, w.face, 5, True)
            for y in (21, 78):
                lozenge(c, x + 5, y, 3, w.shade)
                lozenge(c, x + 5, y - 1, 2, w.light)
                c.dot(x + 5, y - 1, s.inlay)
        for y in (9, 31, 89, 98):
            c.rect(x - 2, y, x + 13, y + 5, w.deep)
            c.rect(x - 1, y, x + 12, y + 3, w.mid)
            c.hline(x - 1, x + 12, y, w.light)
            c.rect(x - 1, y + 1, x + 5, y + 3, w.face)
            c.hline(x, x + 11, y + 4, w.shade)
            c.vline(x, y + 1, y + 2, w.light)
    c.rect(39, 0, 239, 9, w.deep)
    c.rect(40, 0, 238, 7, w.mid)
    c.rect(40, 1, 238, 4, w.face)
    c.hline(40, 237, 0, w.light)
    c.hline(41, 237, 6, w.shade)
    c.hline(54, 225, 8, w.face)
    if not s.simple:
        grain(c, 56, 1, 221, 4, w.mid, w.light, 11)
        for x in (48, 232):
            c.rect(x - 2, 0, x + 2, 8, w.shade)
            c.rect(x - 1, 0, x + 1, 7, w.mid)
            c.rect(x - 1, 2, x + 1, 4, w.deep)
            c.hline(x - 1, x, 2, w.light)
        for x in (130, 140, 150):
            lozenge(c, x, 4, 4 if x == 140 else 2, w.shade)
            lozenge(c, x, 4, 3 if x == 140 else 1, w.light)
        lozenge(c, 140, 4, 2, s.inlay)
        c.dot(139, 3, IVORY)
    # Sill.
    c.rect(37, 103, 242, 112, w.deep)
    c.rect(38, 103, 241, 109, w.mid)
    c.rect(38, 103, 241, 105, w.face)
    c.hline(39, 240, 103, w.light)
    c.hline(56, 224, 104, w.light)
    c.hline(55, 226, 106, w.shade)
    c.hline(40, 241, 109, w.shade)


# Ten clear 32x21 interiors. The outline and boards are outside these bounds.
SLOTS = tuple((x, y, x + 31, y + 20)
              for y in (42, 68, 94, 120, 146) for x in (244, 281))


def cabinet(c, s):
    w = s.wood
    c.rect(237, 36, 319, 174, INK)
    c.rect(238, 37, 317, 173, w.mid)
    for x in (238, 277, 314):
        c.vline(x, 39, 169, w.light)
        c.vline(x + 1, 39, 169, w.face)
        c.vline(x + 2, 39, 169, w.shade)
    c.vline(242, 39, 169, w.shade)
    c.vline(317, 39, 169, w.deep)
    # Boards, then the shadow box behind every front edge.
    for y in range(38, 169, 26):
        c.rect(238, y, 317, y + 2, w.mid)
        c.hline(238, 316, y, w.light)
        c.hline(238, 312, y + 1, w.face)
        c.hline(238, 316, y + 2, w.shade)
        if not s.simple:
            for x in (240, 278, 315):
                c.rect(x - 1, y, x + 1, y + 2, w.shade)
                c.dot(x, y + 1, w.light)
                c.dot(x, y, w.face)
    for x0, y0, x1, y1 in SLOTS:
        # Below eye level the shelf tops become a little more visible.
        depth = 1 + max(0, (y1 - 53) // 36)
        floor = y1 - depth + 1
        c.rect(x0 - 1, y0 - 1, x1 + 1, y1 + 1, INK)
        c.rect(x0, y0, x1, y1, PLUM)
        c.rect(x0 + 1, y0 + 2, x1 - 2, floor - 1, COCOA)
        c.poly(s.back, (x0 + 4, y0 + 4), (x1 - 2, y0 + 4), (x1 - 2, floor - 1),
               (x0 + 3, floor - 1), (x0 + 3, y0 + 6))
        c.rect(x1 - 1, y0 + 2, x1, floor, w.shade)
        c.vline(x1, y0 + 2, y1, w.mid)
        c.rect(x0, floor, x1, y1, w.shade)
        c.poly(w.mid, (x0 + 4, floor), (x1 - 2, floor), (x1, y1), (x0 + 2, y1))
        if not s.simple:
            edge = (x0 + y0) % 7
            c.hline(x0 + 3 + edge, x0 + 17 + edge, y1, w.face)
            if depth > 2:
                c.hline(x0 + 7, x0 + 14 + edge, floor + 1, w.face)
            c.hline(x0 + 4, x0 + 8 + edge, y1 + 2, w.gleam)
            c.vline(x0 - 3, y0 + 2 + edge, y0 + 8 + edge, w.mid)
            c.vline(x0 - 3, y0 + 9 + edge, y0 + 11 + edge, w.light)
    # Broad cornice and plinth.
    for y in (33, 170):
        c.rect(235, y, 319, y + 6, INK)
        c.rect(234, y + 1, 318, y + 4, INK)
        c.rect(235, y + 1, 318, y + 3, w.face)
        c.hline(235, 317, y + 1, w.light)
        c.hline(236, 318, y + 4, w.mid)
        c.hline(237, 317, y + 5, w.shade)
        if not s.simple:
            for x in (240, 315):
                c.rect(x - 1, y + 1, x + 1, y + 5, w.shade)
                c.hline(x - 1, x, y + 2, w.light)
                c.dot(x, y + 3, w.face)
            for x in (270, 286):
                lozenge(c, x, y + 3, 1, w.shade)
            lozenge(c, 278, y + 3, 3, w.shade)
            lozenge(c, 278, y + 3, 2, w.light)
            lozenge(c, 278, y + 3, 1, s.inlay)
    c.rect(238, 177, 319, 179, INK)
    c.hline(239, 316, 177, w.shade)
    c.hline(239, 317, 178, w.deep)


def lily(c, x, y, w, inlay):
    """A carved lily of the valley on the vertical apron of the counter."""
    for direction in (-1, 1):
        # Veined, lanceolate leaves curling away from the stem.
        def pt(dx, dy):
            return x + dx * direction, y + dy

        c.poly(w.shade, pt(0, 7), pt(7, 5), pt(14, 2), pt(22, 0),
               pt(18, 3), pt(13, 6), pt(8, 7))
        c.poly(inlay, pt(4, 6), pt(14, 2), pt(20, 1), pt(14, 4), pt(10, 5))
        c.line(w.face, pt(6, 5), pt(14, 2), pt(18, 1))
        c.line(w.light, pt(0, 6), pt(2, -1), pt(5, -5), pt(8, -6),
               pt(13, -5), pt(15, -3))
        c.vline(x + 8 * direction, y - 5, y - 3, w.light)
        for u, v in (pt(8, -2), pt(15, -3)):
            c.rect(u - 1, v, u + 1, v + 1, w.light)
            c.hline(u - 2, u + 2, v + 2, w.light)
            c.dot(u - 1, v, IVORY)
            c.vline(u + 1, v + 1, v + 2, w.face)
            c.dot(u, v + 2, w.mid)
    lozenge(c, x, y - 6, 2, w.light)
    c.dot(x, y - 7, IVORY)


def counter(c, s):
    w = s.wood
    # Top, thick front edge and inset apron.
    c.rect(0, 110, 244, 179, w.shade)
    c.poly(INK, (0, 122), (8, 107), (241, 107), (248, 152), (0, 152))
    c.poly(w.face, (0, 125), (9, 108), (238, 108), (243, 143), (0, 143))
    c.line(w.light, (0, 126), (10, 108), (234, 108))
    c.hline(10, 236, 109, w.light)
    for y in (118, 130):
        c.hline(5 if y == 118 else 0, 238, y, w.mid)
        c.hline(5 if y == 118 else 0, 237, y + 1, w.light)
        c.hline(90, 169, y + 1, w.face)
    if not s.simple:
        for y, h in ((110, 7), (120, 9), (132, 10)):
            grain(c, 9, y, 85, y + h, w.mid, w.light, 9)
            grain(c, 170, y, 235, y + h, w.mid, w.light, 7)
            grain(c, 93, y, 167, y + h, w.mid, w.light, 3)
        for x, y in ((17, 130), (52, 137), (161, 114), (210, 141)):
            c.line(w.mid, (x - 9, y), (x - 4, y), (x - 1, y - 2),
                   (x + 5, y - 2), (x + 9, y), (x + 14, y))
            c.hline(x, x + 4, y, w.mid)
            c.hline(x + 1, x + 3, y + 1, w.light)
    c.rect(0, 143, 238, 150, w.mid)
    c.hline(0, 237, 143, w.light)
    c.hline(0, 237, 144, w.face)
    c.hline(0, 237, 150, w.shade)
    c.hline(0, 237, 151, w.deep)
    c.rect(0, 153, 237, 156, w.deep)
    c.rect(0, 157, 237, 179, w.mid)
    c.rect(30, 157, 209, 178, w.shade)
    c.rect(32, 159, 207, 176, w.mid)
    c.hline(31, 208, 178, w.face)
    c.hline(37, 202, 159, w.deep)
    c.vline(32, 160, 176, w.deep)
    c.vline(207, 160, 175, w.face)
    if not s.simple:
        # Chamfered panel and hand-cut stops on the molding.
        c.hline(27, 210, 155, w.shade)
        c.hline(31, 208, 157, w.face)
        c.hline(33, 206, 176, w.face)
        c.hline(33, 207, 177, w.light)
        c.line(w.deep, (33, 165), (39, 159), (202, 159), (207, 164))
        c.line(w.shade, (33, 166), (39, 160), (202, 160), (207, 165))
        for x, sign in ((32, 1), (207, -1)):
            c.line(w.face, (x + sign, 171), (x + sign * 6, 176))
            c.line(w.light, (x + sign, 172), (x + sign * 5, 176))
            c.line(w.shade, (x + sign * 7, 164), (x + sign * 4, 167),
                   (x + sign * 7, 171))
            lozenge(c, x + sign * 8, 167, 2, w.shade)
            c.dot(x + sign * 8, 167, w.face)
        grain(c, 0, 146, 233, 149, w.shade, w.face, 13)
        for x in (36, 150):
            grain(c, x + 8, 163, x + 45, 173, w.shade, w.face, 5)
        lily(c, 120, 168, w, s.inlay)
        for x in (84, 156):
            c.hline(x - 6, x + 6, 168, w.shade)
            lozenge(c, x, 168, 3, w.shade)
            lozenge(c, x, 168, 1, w.light)
    for x in (7, 211):
        c.rect(x, 151, x + 20, 179, INK)
        c.rect(x + 1, 152, x + 19, 179, w.shade)
        c.rect(x + 2, 155, x + 16, 179, w.mid)
        c.rect(x + 2, 155, x + 5, 179, w.face)
        c.vline(x + 6, 157, 179, w.shade)
        c.vline(x + 15, 157, 179, w.face)
        c.rect(x - 1, 151, x + 21, 157, INK)
        c.rect(x, 152, x + 20, 155, w.mid)
        c.hline(x, x + 19, 152, w.light)
        c.hline(x + 1, x + 20, 156, w.shade)
        if not s.simple:
            c.rect(x + 7, 143, x + 13, 151, w.deep)
            c.rect(x + 8, 144, x + 12, 150, w.shade)
            c.hline(x + 8, x + 11, 144, w.light)
            c.rect(x + 9, 146, x + 11, 148, w.face)
            c.hline(x + 9, x + 10, 146, w.light)
            c.rect(x + 1, 158, x + 18, 160, w.shade)
            c.hline(x + 2, x + 16, 161, w.face)
            c.hline(x + 2, x + 16, 174, w.shade)
            c.hline(x + 2, x + 16, 175, w.face)
            c.vline(x + 3, 164, 169, w.light)
            lozenge(c, x + 10, 166, 3, w.shade)
            lozenge(c, x + 10, 165, 1, w.light)


def balance(c, s):
    # Pans, pedestal and the arm cast to the right on the shop side.
    w = s.wood
    for x in (18, 54):
        c.ellipse(x - 5, 114, x + 12, 117, w.mid)
    c.poly(w.mid, (31, 120), (44, 118), (62, 122), (60, 126),
           (45, 128), (34, 125))
    c.ellipse(25, 118, 51, 125, w.shade)
    c.ellipse(23, 115, 49, 124, INK)
    c.ellipse(24, 115, 48, 122, CEDAR)
    c.ellipse(25, 115, 46, 120, HONEY)
    c.hline(26, 39, 119, SUN)
    c.hline(28, 44, 122, OAK)
    c.rect(29, 114, 43, 118, PLUM)
    c.rect(30, 115, 42, 117, OAK)
    c.poly(INK, (30, 115), (33, 109), (33, 88), (39, 88), (39, 109), (42, 115))
    c.poly(OAK, (31, 115), (34, 109), (34, 88), (38, 88), (38, 109), (41, 115))
    c.rect(34, 94, 36, 113, HONEY)
    c.vline(34, 93, 111, SUN)
    c.vline(38, 94, 113, CEDAR)
    c.line(SUN, (31, 116), (35, 111), (36, 108))
    for y in (94, 107):
        c.rect(32, y, 40, y + 2, PLUM)
        c.hline(33, 39, y + 1, HONEY)
        c.hline(33, 35, y + 1, SUN)
    # Gold balance beam with a turquoise pivot.
    for sign in (-1, 1):
        x = 36 + sign * 18
        for dx in (-8, 0, 8):
            c.line(COCOA, (x, 90), (x + dx, 105))
            if dx < 0:
                c.line(HONEY, (x - 1, 90), (x + dx - 1, 104))
        c.poly(INK, (x - 10, 104), (x + 10, 104), (x + 6, 109),
               (x + 2, 111), (x - 3, 111), (x - 7, 109))
        c.poly(OAK, (x - 8, 105), (x + 8, 105), (x + 4, 109),
               (x, 110), (x - 4, 109))
        c.hline(x - 8, x + 8, 105, HONEY)
        c.hline(x - 7, x + 1, 105, IVORY)
        c.hline(x - 6, x + 4, 106, HONEY)
        c.hline(x - 5, x, 107, SUN)
        c.hline(x - 3, x + 1, 108, HONEY)
        curve = ((36, 87), (36 + sign * 7, 87), (x - sign * 4, 90),
                 (x, 89), (x + sign, 87))
        c.line(PLUM, *curve, width=4)
        c.line(HONEY, *curve, width=2)
        c.line(SUN, (36, 86), (36 + sign * 7, 86), (x - sign * 4, 89), (x, 88))
        c.rect(x - 1, 86, x + 1, 88, HONEY)
        c.dot(x - 1, 86, IVORY)
        c.dot(x, 87, SUN)
    lozenge(c, 36, 81, 5, PLUM)
    lozenge(c, 36, 81, 4, HONEY)
    lozenge(c, 36, 81, 2, SUN)
    c.dot(35, 80, IVORY)
    c.ellipse(31, 83, 41, 93, INK)
    c.ellipse(32, 84, 40, 92, HONEY)
    c.ellipse(33, 85, 39, 91, SUN)
    lozenge(c, 36, 88, 3, PINE)
    lozenge(c, 36, 88, 2, TEAL)
    c.dot(35, 87, IVORY)


def flask(c, s):
    # Corked, round flask. The glass and liquid are solid swatches.
    c.ellipse(69, 126, 92, 131, s.wood.mid)
    c.ellipse(67, 125, 85, 130, s.wood.shade)
    stamp(c, 66, 104, (
        "     #####     ",
        "     #hho#     ",
        "     #ooc#     ",
        "    #######    ",
        "    #wmmmt#    ",
        "    #######    ",
        "     #wmt#     ",
        "     #wmt#     ",
        "     #wmt#     ",
        "    #wmmmt#    ",
        "   #wmmmmbt#   ",
        "  #wmmmbbbtt#  ",
        " #wmmbbbbbbtt# ",
        " #mbbmmmmmbtt# ",
        "#mbmmmmmmbbbbt#",
        "#mwwbbbbbbbbbT#",
        "#mwbbbbbbbbbtT#",
        "#mbbbbbbbbbbtt#",
        "#tbbbbbbbbtttT#",
        "#tbbbbbbtttttT#",
        " #tbbbbbttttT# ",
        " #ttbbbtttttT# ",
        "  #tttttttTT#  ",
        "   #TmmmmTT#   ",
        "    #######    ",
    ), {"#": INK, "w": IVORY, "m": MINT, "b": SKY, "t": TEAL,
        "T": PINE, "h": HONEY, "o": OAK, "c": CEDAR})
    c.line(CEDAR, (70, 111), (75, 112), (78, 110))
    c.line(SUN, (70, 110), (75, 111), (77, 110))
    if not s.simple:
        c.line(CEDAR, (75, 111), (78, 116))
        lozenge(c, 78, 118, 4, COCOA)
        lozenge(c, 78, 118, 3, CREAM)
        c.hline(77, 79, 118, RED)
        c.vline(78, 117, 119, RED)


def bell(c, s):
    c.ellipse(208, 114, 234, 120, s.wood.mid)
    c.ellipse(207, 115, 230, 119, s.wood.shade)
    c.ellipse(205, 110, 229, 118, INK)
    c.ellipse(206, 110, 228, 116, CEDAR)
    c.hline(208, 224, 115, OAK)
    c.hline(209, 215, 116, HONEY)
    c.ellipse(207, 100, 227, 117, INK)
    c.ellipse(208, 101, 226, 116, OAK)
    c.ellipse(208, 101, 223, 115, HONEY)
    c.ellipse(209, 102, 218, 111, SUN)
    c.ellipse(211, 103, 214, 106, IVORY)
    c.hline(211, 213, 108, HONEY)
    c.hline(214, 220, 105, SUN)
    c.rect(206, 111, 228, 114, INK)
    c.hline(207, 227, 112, OAK)
    c.hline(208, 223, 112, HONEY)
    c.hline(209, 216, 112, SUN)
    c.hline(209, 225, 113, CEDAR)
    c.rect(215, 97, 219, 101, INK)
    c.rect(216, 98, 218, 100, OAK)
    c.vline(216, 98, 100, SUN)
    c.rect(213, 95, 221, 98, INK)
    c.rect(214, 96, 220, 97, HONEY)
    c.hline(214, 218, 96, SUN)


def ledger(c, s):
    w = s.wood
    c.poly(w.mid, (185, 123), (217, 123), (227, 138), (223, 140),
           (199, 139), (185, 137))
    c.poly(w.shade, (177, 122), (217, 124), (222, 137), (218, 139),
           (197, 138), (179, 136))
    c.poly(INK, (171, 118), (192, 119), (211, 117), (219, 135),
           (219, 137), (199, 139), (177, 136))
    c.poly(CEDAR, (173, 119), (193, 120), (210, 118), (218, 136),
           (198, 138), (178, 135))
    c.poly(OAK, (174, 119), (191, 119), (208, 118), (216, 134),
           (198, 137), (179, 134))
    c.poly(CREAM, (174, 117), (183, 116), (191, 118), (199, 116),
           (208, 116), (215, 132), (205, 133), (197, 136), (190, 134),
           (179, 133))
    c.poly(IVORY, (174, 117), (182, 116), (190, 118), (195, 132),
           (188, 130), (179, 130))
    c.poly(IVORY, (192, 118), (198, 116), (207, 116), (213, 129),
           (203, 130), (198, 132))
    c.line(HONEY, (191, 119), (196, 133), (197, 135))
    c.line(HONEY, (178, 131), (188, 132), (195, 134))
    c.line(HONEY, (200, 133), (207, 131), (214, 131))
    c.line(RED, (179, 119), (187, 120))
    c.line(RED, (196, 119), (204, 118))
    for i, length in enumerate((8, 6, 9, 4)):
        x, y = 178 + i, 122 + 2 * i
        c.hline(x, x + length, y, STONE if i % 2 else OAK)
        c.hline(x + 19, x + 24 - i % 3, y, STONE)
        c.hline(x + 27, x + 28, y - 1, OAK)
    c.poly(RED, (201, 131), (204, 130), (208, 140), (205, 139), (204, 141))
    c.line(BLUSH, (201, 131), (204, 138))


def table_shadow(c, s):
    # The left jamb casts a stepped shadow across the first few boards.
    w = s.wood
    cast = {w.light: w.face, w.face: w.mid, w.mid: w.shade}
    pixels = c.image.load()
    for y in range(108, 143):
        edge = 54 + (y - 108) * 4 // 5
        for x in range(edge):
            pixels[x, y] = cast.get(pixels[x, y], pixels[x, y])
    if not s.simple:
        for x, y, n in ((46, 115, 13), (53, 116, 9), (59, 119, 4),
                        (55, 124, 11), (65, 125, 4), (63, 133, 9),
                        (74, 133, 2), (64, 135, 11), (72, 137, 4)):
            c.hline(x, x + n, y, w.face)
        for x, y, n in ((62, 113, 4), (65, 114, 5), (76, 131, 6), (82, 133, 6)):
            c.hline(x, x + n, y, w.mid)


def sunlight(c):
    # Each step of light substitutes a whole swatch, without blending.
    lit = {
        SKY: MINT, MINT: IVORY, TEAL: LEAF, LEAF: CITRON, CITRON: SUN,
        STRAW: SUN, OLIVE: STRAW, OAK: HONEY, HONEY: SUN, SUN: IVORY,
        CEDAR: OAK, CREAM: SUN, COCOA: CEDAR, RED: HONEY,
    }
    pixels = c.image.load()
    edges = (0, 1, 1, -1, -2, -2, 0, 0, 2, 2, 2, 1, 0, 0, -1)
    for y in range(15, 144):
        shift = (2 * y) // 3 + max(0, y - 108) // 2
        for start, end in ((12, 19), (31, 58), (63, 67)):
            a, b = start + shift, end + shift
            if y > 106:
                a += edges[(start + y) % len(edges)]
                b += edges[(end + y) % len(edges)]
            for x in range(max(55, a - 1), b + 2):
                if (x + y) % 2 and (x < a + 1 or x >= b):
                    continue
                pixels[x, y] = lit.get(pixels[x, y], pixels[x, y])
    for x, y in ((74, 46), (83, 61), (92, 69), (108, 93),
                 (118, 113), (133, 124), (153, 137)):
        c.dot(x, y, IVORY)
        if y in (46, 93, 124):
            c.hline(x - 1, x + 1, y, IVORY)
            c.vline(x, y - 2, y + 2, IVORY)


def draw_scene(style: Style) -> PixelCanvas:
    c = PixelCanvas(PALETTE, style.wall)
    street(c, style)
    room(c, style)
    window(c, style)
    counter(c, style)
    table_shadow(c, style)
    if style.sunbeams:
        sunlight(c)
    balance(c, style)
    flask(c, style)
    bell(c, style)
    ledger(c, style)
    cabinet(c, style)
    return c


def main() -> None:
    for i, style in enumerate(STYLES, start=1):
        path = OUTPUT / f"candidate_{i}.png"
        draw_scene(style).save(path)
        print(f"{style.name:8s}  {path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
