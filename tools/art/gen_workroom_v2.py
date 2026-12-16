"""Draw six cellar variations. The first panel is workroom_v2.png.

All coordinates below are inclusive, on the 320 x 180 cell grid. Run with
    python -B tools/art/gen_workroom_v2.py
from a Python installation with Pillow.
"""

from math import cos, pi, sin

from PIL import Image, ImageDraw

if __package__:
    from .palette import ROOT, load_palette, validate_palette
    from .pixel_canvas import PixelCanvas
else:
    from palette import ROOT, load_palette, validate_palette
    from pixel_canvas import PixelCanvas


OUT = ROOT / "art/sets/workroom"
PALETTE = load_palette()
(BRICK, COPPER, CREAM, SUN, WOOD, EDGE, DARK, WINE, RED, ORANGE, GOLD,
 LEMON, LIME, LEAF, PINE, FIR, LAKE, SKY, AQUA, WHITE, MIST, STEEL,
 SLATE, IRON, NIGHT, INK, RUBY, PLUM, PINK, ROSE, WALL, OAK) = PALETTE
NEAREST = Image.Resampling.NEAREST
SHADE = {
    CREAM: WALL, WALL: OAK, OAK: WOOD, WOOD: EDGE, EDGE: DARK,
    STEEL: SLATE, SLATE: IRON, IRON: NIGHT,
}
FLOOR_SHADE = {**SHADE, OAK: EDGE, STEEL: IRON}


class Room(PixelCanvas):
    h = PixelCanvas.hline
    v = PixelCanvas.vline

    def __init__(self, background=WALL):
        super().__init__(PALETTE, background)
        self.cast = EDGE

    def bevel(self, l, t, r, b, k, color):
        self.poly(color, (l+k, t), (r-k, t), (r, t+k), (r, b-k),
                  (r-k, b), (l+k, b), (l, b-k), (l, t+k))

    def oval(self, x, y, a, b, color):
        self.ellipse(x-a, y-b, x+a, y+b, color)

    def facet(self, points, color, border=INK):
        self._draw.polygon(points, color, outline=border)

    def shadow(self, left, top, right, bottom, floor=False):
        # Shift the existing material one step darker, keeping every joint.
        colors = FLOOR_SHADE if floor else SHADE
        pixels = self.image.load()
        for y in range(top, bottom+1):
            end = right + (3*(y-top)//4 if floor else 0)
            for x in range(left, end+1):
                pixels[x, y] = colors.get(pixels[x, y], pixels[x, y])

    def stamp(self, x, y, rows, colors):
        for j, row in enumerate(rows):
            for i, symbol in enumerate(row):
                if symbol != ".":
                    self.dot(x+i, y+j, colors[symbol])


def plank(d, l, y, r, height=6):
    """Edge-lit sawn timber, also used for the small wall shelves."""
    b = y + height - 1
    if r-l > 40:
        d.shadow(l+3, y+2, r+3, b+3)
    d.rect(l, y, r, b, EDGE)
    d.rect(l+1, y+1, r-2, b-1, WOOD)
    d.h(l+1, r-2, y+1, SUN)
    d.h(l+2, l+8, y+1, WALL)
    d.h(l+3, l+6, y+2, OAK)
    if r-l > 42:
        d.h(r-19, r-9, b-2, OAK)
        d.h(r-7, r-6, b-2, OAK)


def shelf(d, l, y, r):
    for x in (l+8, r-8):
        d.poly(EDGE, (x-3, y+5), (x+5, y+5), (x, y+11), (x-3, y+11))
        d.v(x-2, y+5, y+9, WOOD)
        d.h(x-1, x+1, y+6, WOOD)
    plank(d, l, y, r)


def peg(d, x, y):
    d.rect(x-1, y-1, x+1, y+1, EDGE)
    d.h(x-1, x, y-1, SUN)
    d.dot(x, y, OAK)


def timbers(d, y, brace=0, posts=True):
    """One overhead beam, resting only at the edges of the room."""
    d.rect(0, 0, 319, y-2, EDGE)
    for x in range(-7, 320, 21):
        d.rect(x, 0, x+19, y-13, WOOD)
        d.v(x, 0, y-13, OAK)
    d.shadow(0, y+1, 319, y+3)
    if brace:
        for x, sign in ((3, 1), (316, -1)):
            a, b = (x, y+brace*2//3), (x+sign*brace, y-4)
            d.line(EDGE, a, b, width=11)
            d.line(WOOD, a, b, width=8)
            d.line(OAK, (x, a[1]-4), (b[0], b[1]-4))
    d.rect(0, y-11, 319, y, EDGE)
    d.rect(0, y-10, 319, y-2, WOOD)
    d.h(0, 319, y-10, OAK)
    for x in (12, 92, 185, 263):
        d.h(x, x+14, y-6, OAK)
        d.h(x+17, x+19, y-6, OAK)
    if posts:
        for x in (-4, 310):
            d.rect(x, 0, x+13, 94, EDGE)
            d.rect(x+2, 0, x+11, 90, WOOD)
            d.v(x+2, 0, 90, OAK)
            for t in (y-3, 82):
                plank(d, x-1, t, x+14)
            peg(d, x+6, y+10)


# Mortar, bottom / right face, main face, top / left bevel.
LIMESTONE = EDGE, WOOD, OAK, WALL
SANDSTONE = EDGE, OAK, WALL, CREAM
SHALE = IRON, SLATE, STEEL, MIST
BASALT = NIGHT, IRON, SLATE, STEEL
UMBER = DARK, EDGE, WOOD, OAK


def ashlar(d, t, b, ramp, height=12, salt=0):
    """Staggered foundation courses with a few chipped or worn edges."""
    joint, shade, face, light = ramp
    d.rect(0, t, 319, b, joint)
    widths = (25, 34, 27, 31, 24, 30, 35, 28, 33, 26, 29)
    for row, y in enumerate(range(t+1, b, height)):
        x = -12 - ((row*14+salt*3) % 26)
        i = row*7 + salt
        bottom = min(y+height-2, b)
        while x < 320:
            w = widths[i % len(widths)]
            r = x+w-2
            k = 2 if i % 5 == 2 else 1
            d.bevel(x, y, r, bottom, k, shade)
            d.bevel(x, y, r-1, bottom-2, k, face)
            d.h(x+k, r-2-i%7, y, light)
            if i % 3:
                d.v(x, y+k, y+k+2, light)
            if i % 4 == 1:
                d.h(r-6, r-4, bottom-2, shade)
                d.dot(r-8, bottom-2, shade)
            elif i % 5 == 2:
                d.h(x+4, x+7, y+2, light)
                d.dot(x+9, y+2, light)
            x += w
            i += 1


def lit_wall(d, base, light, bounds, salt=0):
    # Keeping the joint pattern identical lets the lamp light fall across a
    # course without changing the shape of any stone.
    ashlar(d, 0, 95, base, salt=salt)
    bright = Room()
    ashlar(bright, 0, 95, light, salt=salt)
    mask = Image.new("1", d.image.size)
    ImageDraw.Draw(mask).ellipse(bounds, 1)
    d.image.paste(bright.image, mask=mask)


def floorboards(d, y=93):
    # A shallow perspective, with the joints converging behind the bench.
    d.rect(0, y, 319, 179, EDGE)
    d.rect(0, y+3, 319, 179, WOOD)
    for x in range(4, 360, 26):
        end = x + (x-145)*2//3
        d.line(EDGE, (x, y+3), (end, 179))
        d.line(OAK, (x+1, y+3), (end+1, 179))
    for x, h in ((202, 133), (249, 154), (313, 157), (212, 172), (183, 153)):
        d.line(OAK, (x, h), (x+2, h+7))
    d.h(0, 319, y, DARK)


def flags(d, y=95):
    """Large staggered paving slabs running away from the hearth."""
    d.cast = IRON
    d.rect(0, y, 319, 179, IRON)
    for n, (a, b) in enumerate(((3, 15), (16, 34), (35, 58), (59, 87))):
        for x in range(-28 + 22*(n % 2), 340, 44):
            l = x+(x-140)*a//148
            r = x+42+(x+42-140)*a//148
            u = x+(x-140)*b//148
            v = x+42+(x+42-140)*b//148
            d.poly(SLATE, (l+1, y+a), (r-1, y+a), (v, y+b-2),
                   (v-1, y+b-1), (u+1, y+b-1), (u, y+b-2))
            d.h(l+2, r-5, y+a, STEEL)
            if (x+3*n) % 5 == 2:
                d.h(l+6, l+11, y+a+3, STEEL)
    d.h(0, 319, y, NIGHT)


def bench(d, seams=(86, 100)):
    # The apron is a single solid plank. Its joinery and legs are below the UI.
    d.shadow(0, 131, 168, 179, floor=True)
    d.rect(0, 121, 174, 140, DARK)
    d.rect(0, 124, 173, 137, EDGE)
    d.h(4, 169, 137, WOOD)
    for x in (6, 149):
        d.rect(x, 128, x+19, 179, INK)
        d.rect(x+2, 130, x+17, 179, EDGE)
        d.rect(x+2, 134, x+13, 179, WOOD)
        d.v(x+2, 134, 179, OAK)
        d.v(x+4, 138, 153, OAK)
        d.v(x+7, 160, 170, OAK)
        d.v(x+7, 173, 175, OAK)
        peg(d, x+8, 142)

    # One thick lip, with a cut corner and a long grain along the front.
    d.bevel(-3, 112, 179, 129, 2, INK)
    d.rect(0, 115, 177, 127, EDGE)
    d.rect(0, 116, 174, 125, WOOD)
    d.h(0, 173, 116, SUN)
    d.h(2, 37, 117, OAK)
    d.h(53, 87, 122, OAK)
    d.h(91, 95, 122, OAK)
    d.h(120, 134, 119, OAK)
    d.h(6, 21, 123, OAK)
    d.h(24, 29, 123, OAK)
    d.h(100, 122, 125, EDGE)
    d.h(150, 171, 125, EDGE)
    d.h(166, 174, 124, EDGE)

    # Keep the whole tool rectangle clear. The sloping ends fall outside it.
    d.poly(INK, (6, 72), (171, 72), (179, 114), (179, 115), (-3, 115))
    d.poly(WOOD, (7, 74), (170, 74), (177, 114), (-1, 114))
    d.line(SUN, (0, 111), (7, 74), (170, 74))
    d.h(8, 72, 74, WALL)
    d.line(EDGE, (170, 75), (176, 113))
    for y in seams:
        a, b = 8-(y-74)//5, 169+(y-74)//6
        d.h(a, b, y, EDGE)
        d.h(a, b, y+1, OAK)
        d.h(a, a+29, y+1, SUN)
    for x, y, w in ((13, 78, 20), (82, 82, 16), (143, 77, 9),
                    (55, 91, 9), (118, 96, 22), (9, 97, 12),
                    (28, 108, 23), (99, 105, 10), (153, 110, 14)):
        if min(abs(y-s) for s in seams) > 1:
            d.h(x, x+w, y, OAK)
            d.h(x+w+3, x+w+5, y, OAK)
    d.h(0, 176, 114, SUN)
    d.h(0, 42, 114, WALL)
    d.h(46, 51, 114, WALL)


def lantern(d, x, y, hook):
    d.v(x, hook, y, EDGE)
    d.rect(x-2, hook-2, x+2, hook+1, EDGE)
    d.h(x-1, x+1, hook-1, SUN)
    d.stamp(x-9, y-5, (
        "........bbb........",
        ".......b...b.......",
        ".......b...b.......",
        "........bbb........",
        "......bbgggbb......",
        ".....bsscccccbb....",
        "...bbsgccccccebb...",
        ".bbbccccccceeebbbb.",
        "bssgggccccccccceebb",
        ".bbbbbbbbbbbbbbbbb.",
        "..bgyyyyyyyyygggb..",
        "..bywwyyyyyyyyggb..",
        ".bgywwyyyyyyyygggb.",
        ".byywwyyyyyyyyyggb.",
        ".byywwyyyyyyyyyggb.",
        ".byywwyyyyyyyyyggb.",
        ".byywyyyyyyyyyyggb.",
        ".bgyyyyyyyyyyygggb.",
        "..bgyyyyyyyyygggb..",
        "..bggyyyyyyyggggb..",
        ".bbbbbbbbbbbbbbbbb.",
        ".bsscccccccccceebb.",
        "..bbcccccccceeebb..",
        "....bbbbbbbbbbb....",
        "........bgb........",
        ".........b.........",
    ), dict(b=EDGE, e=BRICK, c=COPPER, s=SUN, g=GOLD, y=LEMON, w=WHITE))


# Glass has a narrow highlight on the upper left and a dark, flat cork top.
LIQUIDS = {
    LEAF: (PINE, LIME), SKY: (LAKE, AQUA), RED: (WINE, ROSE),
    PINK: (PLUM, ROSE), GOLD: (COPPER, LEMON), AQUA: (SKY, WHITE)
}


def bottle(d, x, y, r, color, shape="round", label=False):
    shade, glint = LIQUIDS[color]
    t = y-2*r-1 + {"round": 0, "square": 1, "jar": 2}[shape]
    b = y-1
    for inset, glass in enumerate((IRON, MIST, shade)):
        a = r - inset
        if shape == "round":
            d.oval(x, b-r, a, a, glass)
        else:
            d.bevel(x-a, t+inset, x+a, b-inset, 3-inset, glass)
    # The meniscus stays level, even in the round flasks.
    line = t+max(4, r-2)
    for j in range(t+2, b-2):
        for i in range(x-r+2, x+r-1):
            if d.image.getpixel((i, j)) == shade:
                d.dot(i, j, MIST if j < line else glint if j == line else color)
    if label:
        d.rect(x-r+3, b-8, x+r-3, b-5, CREAM)
        d.h(x-2, x+1, b-7, WOOD)
    else:
        d.h(x+1, x+2, b-4, glint)
    d.h(x-r+3, x-r+4, t+4, WHITE)
    d.v(x-r+3, t+4, min(b-4, t+6), WHITE)
    neck = 4 if shape == "jar" else 2
    d.rect(x-neck, t-3, x+neck, t, IRON)
    d.rect(x-neck+1, t-2, x+neck-1, t+1, MIST)
    d.h(x-neck-1, x+neck+1, t-2, STEEL)
    d.h(x-neck, x, t-2, WHITE)
    d.rect(x-neck-1, t-6, x+neck+1, t-3, DARK)
    d.h(x-neck-1, x+neck+1, t-6, INK)
    d.rect(x-neck, t-5, x+neck, t-4, WOOD)
    d.h(x-neck, x+neck-1, t-5, SUN)
    d.dot(x-neck, t-4, OAK)


def books(d, x, y, count=4):
    for i, (w, height, color) in enumerate((
        (5, 17, PINE), (7, 21, BRICK), (5, 19, WOOD),
        (6, 15, SLATE), (5, 18, WINE), (6, 20, LEAF)
    )[:count]):
        t = y-height
        d.rect(x, t, x+w, y-1, DARK)
        d.rect(x+1, t+1, x+w-1, y-2, color)
        d.h(x+1, x+w-2, t+3, SUN)
        d.h(x+1, x+w-2, y-5, SUN)
        if i == 1:
            d.h(x+2, x+w-2, y-6, COPPER)
            d.stamp(x+2, t+7, (".g.", "gsg", ".g."), dict(g=GOLD, s=SUN))
        x += w


def stack(d, x, y, count=2):
    for offset, width, color in ((0, 22, PINE), (2, 19, BRICK), (1, 16, SLATE))[:count]:
        l, r = x+offset, x+offset+width
        d.bevel(l, y-6, r, y-1, 1, DARK)
        d.rect(l+1, y-5, r-1, y-2, color)
        d.rect(l+4, y-4, r-1, y-3, CREAM)
        d.h(l+6, r-4, y-3, WALL)
        d.h(l+1, l+2, y-5, SUN)
        y -= 6


def candles(d, x, y):
    for a, t in ((x+2, y-15), (x-4, y-10), (x+5, y-8)):
        d.v(a, t-2, t, DARK)
        d.bevel(a-3, t, a+3, y-1, 1, EDGE)
        d.rect(a-2, t+1, a+2, y-2, WALL)
        d.rect(a-2, t+1, a+1, y-2, CREAM)
        d.v(a-2, t+1, t+3, WHITE)
        d.v(a+2, t+1, t+3, CREAM)


def herbs(d, x, hook, drop, flowers=None, narrow=False):
    y = hook + drop
    d.v(x, hook, y, EDGE)
    peg(d, x, hook)
    # Cut stems at the top, folded sage leaves below the binding.
    sprig = (
        ".......p.....g.......",
        ".......vg.p.gp.......",
        "........vpp.pp.......",
        "........pggpp........",
        ".......bbbbbbb.......",
        ".......byggggb.......",
        "......pbbbbbbbp......",
        ".....pvggppggpgp.....",
        "....pvgpgpggpgpgp....",
        "...pvgpgpgvgppgpgp...",
        "..pvgpvgpgvgppggpgp..",
        "..vgpvgpgvgppvpgppgp.",
        ".vgpgvggpvgpgvpgppgp.",
        ".gp.gvgpgvgpgpggpp.gp",
        "gp.pvgppgvgpppgpgp..p",
        "p..vgp.pgpgpppggpgp..",
        "...gp.pvgpgp.gpg.pg..",
        "..gp..vgppgp.ppgp.p..",
        "......gp.gp..p.gp....",
        ".....gp..gp....p.....",
        ".....p...p...........",
    )
    if narrow:
        sprig = (
            "........p..g.........",
            ".........pgp.g.......",
            ".......vgpgpp........",
            "........ggpp.........",
            ".......bbbbbbb.......",
            ".......byggggb.......",
            ".......bbbbbbb.......",
            "......pvggppgp.......",
            ".....pvgpvgpgpp......",
            "....pvgpgvgpggpp.....",
            "....vgppgvgpggpgp....",
            "...vgpvgpgpgpggpgp...",
            "...gpgvgpgpgppgppp...",
            "..pgpgvpgpgpgpgg.p...",
            "..p.pvgpgpgpgppgp....",
            "....vgpgpgpgpp.gp....",
            "....gp.gpgvggp..p....",
            "...gp..pgpgpgp.......",
            "...p...gpggp.p.......",
            ".......p.pgp.........",
            ".........pgp.........",
            "..........p..........",
        )
    d.stamp(x-10, y-4, sprig, dict(v=LIME, g=LEAF, p=PINE, b=EDGE, y=LEMON))
    d.h(x-1, x+2, y+1, GOLD)
    if flowers:
        for dx, dy in ((-6, 10), (0, 14), (6, 11)):
            d.stamp(x+dx-2, y+dy, (
                ".p.p.", "pccp.", ".pcwp", ".ccp.", "..p.."
            ), dict(p=PLUM if flowers == PINK else LEAF,
                    c=flowers, w=ROSE if flowers == PINK else WHITE))


# The fire lives low inside the stonework so a separate cauldron can cover it.
def embers(d, x, y, flames=True):
    d.oval(x, y, 34, 5, EDGE)
    for dx, dy, length in ((-32, 0, 9), (-26, -2, 8), (-23, 2, 14),
                           (-17, -3, 13), (-8, 1, 22), (6, -2, 16),
                           (17, 1, 10), (25, -1, 7)):
        a, b = x+dx, y+dy
        d.bevel(a, b-2, a+length, b+2, 1, DARK)
        d.h(a+1, a+length-2, b-1, BRICK)
        d.h(a+2, a+length//2, b-1, ORANGE)
        d.h(a+3, a+4, b, GOLD)
    if flames:
        colors = dict(r=BRICK, o=ORANGE, g=GOLD, y=LEMON, w=WHITE)
        for dx, dy in ((-21, -2), (13, -2)):
            d.stamp(x+dx, y+dy-6, (
                ".....o..", "....og..", "..o.ogr.", "..ogggor",
                ".oggyygo", "rogyyygo", ".ogyygor", "..roorr."
            ), colors)
        d.stamp(x-7, y-12, (
            "........o.....", ".......oo.....", "......ogor....",
            "...r..oggo....", "...o.ogggo..o.", "..roogyygo.oo.",
            ".rogogyygoggr.", ".ogggyyyygggo.", "roggyywyyyggo.",
            "rogyywwwyyygor", ".ogyywwyyyggor", "..ogyyyyyggor.",
            "...roggggorr.."
        ), colors)
        for a, b in ((-27, -5), (-11, -9), (7, -7), (24, -6)):
            d.v(x+a, y+b-1, y+b, ORANGE)
            d.dot(x+a, y+b, GOLD)


def ring(d, ramp=SHALE, angled=False, flames=True):
    x, y = 252, 97
    shadow, cheek, top, glint = ramp
    # Each joint connects the outside of the ring and the smaller inner oval.
    if angled:
        joints = ((-52, 0, -37, 0), (-48, 6, -34, 3), (-31, 11, -23, 6),
                  (-11, 11, -8, 6), (11, 11, 8, 6), (31, 11, 23, 6),
                  (48, 6, 34, 3), (52, 0, 37, 0))
    else:
        joints = ((-52, 0, -37, 0), (-47, 5, -34, 2), (-36, 8, -26, 4),
                  (-23, 10, -16, 5), (-8, 11, -6, 6), (8, 11, 6, 6),
                  (23, 10, 16, 5), (36, 8, 26, 4), (47, 5, 34, 2), (52, 0, 37, 0))
    d.oval(x+4, y+11, 53, 12, d.cast)
    d.oval(x+1, y+9, 51, 11, DARK)
    d.oval(x, y+3, 50, 10, INK)
    for side in (-1, 1):
        if side == 1:
            embers(d, x, y+2, flames)
        outer = [(x+a, y+u*side) for a, u, _, _ in joints]
        inner = [(x+b, y+v*side) for _, _, b, v in joints]
        far, near = (outer, inner) if side < 0 else (inner, outer)
        for i, ((l, t), (r, b)) in enumerate(zip(near, near[1:])):
            d.facet(((l, t), (r, b), (r, b+6), (r-1, b+7),
                     (l+1, t+7), (l, t+6)), shadow)
            if side > 0:
                d.poly(cheek, (l+1, t+1), (r-1, b+1), (r-1, b+4), (l+1, t+5))
                if 1 < i < len(joints)-3:
                    d.h(l+2, l+5, t+2, top)
        for i, ((l, t), (r, b)) in enumerate(zip(far, far[1:])):
            d.facet((far[i], far[i+1], near[i+1], near[i]), top)
            d.line(glint, (l+1, t+1), (r-2, b+1))


def arch(d, back, x, y, w, h, depth, ramp, blocks, bottom):
    """An opaque barrel vault or blind niche, with a radial course of stones."""
    mask = Image.new("1", d.image.size)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((x-w, y-h, x+w, y+h), 1)
    draw.rectangle((x-w, y, x+w, bottom), 1)
    draw.rectangle((0, bottom+1, 319, 179), 0)
    d.image.paste(back.image, mask=mask)
    joint, shadow, face, light = ramp

    def curve(start, end, extra):
        return [(x-round((w+extra)*cos(a*pi/(blocks*12))),
                 y-round((h+extra)*sin(a*pi/(blocks*12))))
                for a in range(start, end+1)]

    for i in range(blocks):
        a = i*12
        b = a+12
        outer = curve(a, b, depth)
        inner = curve(a, b, 0)
        d.facet(outer + inner[::-1], shadow, joint)
        d.poly(face, *curve(a+1, b-1, depth-1), *curve(a+1, b-1, 3)[::-1])
        if i < blocks*2//3:
            d.line(light, *curve(a+1, b-2, depth-1))
    for left in (x-w-depth, x+w):
        for top in range(y, bottom-2, 12):
            end = bottom if top+15 >= bottom else top+11
            d.rect(left, top, left+depth, end, joint)
            d.rect(left+1, top+1, left+depth-1, end-1, shadow)
            d.rect(left+1, top+1, left+depth-3, end-2, face)
            d.h(left+1, left+depth-4, top+1, light)


def fieldstone_hearth(d, ramp=SHALE, flames=True):
    """A shallow fire bed edged with individually rounded fieldstones."""
    shadow, cheek, top, glint = ramp
    d.oval(257, 108, 53, 12, d.cast)
    d.oval(253, 105, 50, 12, DARK)
    d.oval(252, 100, 52, 12, INK)

    def stone(x, y, w, h):
        d.bevel(x, y, x+w, y+h, 3, INK)
        d.bevel(x+1, y+1, x+w-1, y+h-1, 2, shadow)
        d.bevel(x+1, y+1, x+w-2, y+h-3, 2, cheek)
        d.bevel(x+1, y+1, x+w-2, y+4, 1, top)
        d.h(x+3, x+w//2+1, y+1, glint)
        d.h(x+2, x+3, y+2, glint)

    for item in ((204, 92, 15, 10), (214, 89, 15, 10), (228, 86, 18, 10),
                 (245, 87, 14, 8), (258, 86, 17, 10), (274, 88, 15, 10),
                 (287, 92, 14, 10)):
        stone(*item)
    embers(d, 252, 100, flames)
    for item in ((200, 96, 14, 11), (291, 96, 13, 11), (208, 101, 17, 10),
                 (280, 100, 17, 10), (221, 103, 14, 10), (265, 103, 17, 10),
                 (234, 104, 17, 11), (250, 105, 16, 10)):
        stone(*item)


def plant(d, x, y, bloom=True):
    for dx, dy in ((-9, -17), (5, -21), (11, -13), (-4, -22),
                   (2, -17), (-11, -12), (-6, -14), (7, -16)):
        u, v = x+dx, y+dy
        a, b = x+dx*2//3, y+dy//2-6
        d.poly(PINE, (x, y-6), (a-2, b), (u, v), (a+2, b))
        d.line(LEAF, (x, y-7), (a, b), (u, v))
        d.line(LIME, (a-1, b), (u, v))
    if bloom:
        for a, b in ((-6, -19), (2, -22), (8, -18)):
            d.stamp(x+a-2, y+b-2, (".ww.", "wygw", ".ww."), dict(w=WHITE, g=GOLD, y=LEMON))
    d.poly(EDGE, (x-8, y-8), (x+8, y-8), (x+5, y-1), (x-5, y-1))
    d.poly(COPPER, (x-6, y-7), (x+5, y-7), (x+3, y-2), (x-4, y-2))
    d.rect(x-9, y-10, x+9, y-7, EDGE)
    d.rect(x-8, y-9, x+7, y-8, WOOD)
    d.h(x-8, x-2, y-9, SUN)
    d.v(x-4, y-6, y-4, SUN)


def ivy(d, x, y, length, direction=1):
    # Heart-shaped leaves alternate on the hanging ends.
    for j in range(length):
        a = x + direction*(j*6)
        b = y + (0, 1, 3, 4, 4, 3, 2, 1)[j % 8]
        d.line(PINE, (a-6*direction, b-2), (a, b), width=2)
        count = (2, 1, 3, 1, 1, 4, 2, 1)[j % 8]
        for n in range(count):
            dx = 2 if (j+n) % 2 else -2
            d.line(PINE, (a, b), (a+dx, b+4), (a, b+7))
            d.stamp(a+dx-4, b, (
                ".pp..pp.", "pvgppggp", "vvgggpgp", "pgggggp.",
                ".pgggp..", "..pgp...", "...p...."
            ), dict(p=PINE, g=LEAF, v=LIME))
            b += 5
        if j % 5 == 3:
            d.stamp(a-1, b-3, (".w.", "wgw", ".w."), dict(w=CREAM, g=GOLD))


def banner(d, x, y, fabric=WINE, fold=BRICK):
    """Woven version of the four-pointed jewel on the old window frame."""
    plank(d, x-24, y, x+24, 5)
    for a in (x-22, x+22):
        peg(d, a, y+2)
    for half, top, base, color in ((19, 3, 45, DARK), (18, 4, 43, fabric),
                                   (16, 4, 41, SUN), (15, 4, 40, fabric)):
        d.poly(color, (x-half, y+top), (x+half, y+top),
               (x+half, y+base-10), (x, y+base), (x-half, y+base-10))
    for dx in (-15, -5, 5, 15):
        d.rect(x+dx-2, y-1, x+dx+2, y+6, DARK)
        d.rect(x+dx-1, y, x+dx+1, y+5, fold)
        d.v(x+dx-1, y, y+4, SUN)
    d.v(x-14, y+7, y+28, fold)
    d.v(x-13, y+9, y+22, fold)
    for dx, dy, w, h, color in (
        (0, 22, 10, 13, GOLD), (0, 22, 8, 11, fabric),
        (0, 22, 5, 8, SUN), (0, 22, 3, 6, GOLD),
        (-11, 22, 2, 2, SUN), (11, 22, 2, 2, SUN),
        (-1, 21, 1, 3, LEMON), (0, 36, 1, 1, GOLD)
    ):
        a, b = x+dx, y+dy
        d.poly(color, (a, b-h), (a+w, b), (a, b+h), (a-w, b))


def herbalist():
    """Warm limewash and the three hanging bundles from the selected room."""
    d = Room(WALL)
    d.oval(27, 42, 36, 32, CREAM)
    ashlar(d, 55, 94, BASALT, 13)
    timbers(d, 16, 28)
    floorboards(d, 94)
    lantern(d, 26, 34, 19)
    shelf(d, 43, 55, 103)
    candles(d, 56, 55)
    stack(d, 72, 55, 3)
    plank(d, 114, 21, 199)
    herbs(d, 128, 25, 11, CREAM)
    herbs(d, 156, 25, 16, narrow=True)
    herbs(d, 183, 25, 8, PINK)
    plank(d, 205, 50, 300, 5)
    books(d, 212, 50)
    bottle(d, 249, 50, 9, LEAF, "square")
    bottle(d, 270, 50, 7, SKY)
    bottle(d, 287, 50, 5, RED, "square")
    bench(d)
    ring(d)
    return d.image


def vaulted():
    d = Room()
    ashlar(d, 0, 95, BASALT, 12)
    back = Room(WALL)
    back.oval(43, 43, 36, 30, CREAM)
    ashlar(back, 59, 95, BASALT, 12)
    arch(d, back, 104, 70, 96, 51, 10, SHALE, 13, 95)
    timbers(d, 14, posts=False)
    flags(d)
    lantern(d, 42, 36, 27)
    shelf(d, 57, 56, 179)
    books(d, 64, 56)
    bottle(d, 102, 56, 8, SKY, "jar", True)
    bottle(d, 123, 56, 9, PINK)
    bottle(d, 142, 56, 6, LEAF, "square")
    stack(d, 152, 56)
    plank(d, 222, 21, 302)
    herbs(d, 236, 24, 10, CREAM)
    herbs(d, 262, 24, 10, narrow=True)
    herbs(d, 289, 24, 9, PINK)
    bench(d, (94,))
    ring(d, LIMESTONE, angled=True)
    return d.image


def library():
    d = Room()
    ashlar(d, 0, 95, BASALT)
    d.rect(0, 10, 72, 60, WOOD)
    d.oval(23, 40, 39, 32, OAK)
    d.oval(25, 42, 24, 22, WALL)
    ashlar(d, 55, 94, BASALT, 13)
    d.rect(69, 12, 252, 54, DARK)
    for x in range(74, 247, 14):
        d.rect(x, 22, x+12, 48, EDGE)
    timbers(d, 19, 22)
    floorboards(d, 94)
    lantern(d, 24, 34, 16)
    for x in (70, 247):
        d.rect(x, 20, x+5, 53, EDGE)
        d.rect(x+1, 20, x+3, 52, WOOD)
        d.v(x+1, 21, 48, OAK)
        peg(d, x+2, 26)
    plank(d, 67, 49, 255)
    books(d, 79, 49, 6)
    stack(d, 118, 49, 3)
    bottle(d, 155, 49, 8, RED, "square")
    bottle(d, 175, 49, 8, LEAF, "jar", True)
    bottle(d, 193, 49, 6, SKY)
    candles(d, 210, 49)
    plant(d, 233, 49)
    herbs(d, 51, 16, 19, CREAM)
    herbs(d, 280, 16, 17, PINK, True)
    bench(d, (85, 96, 106))
    fieldstone_hearth(d, flames=False)
    return d.image


def garden():
    d = Room()
    lit_wall(d, LIMESTONE, SANDSTONE, (-40, -12, 109, 92))
    ashlar(d, 60, 96, UMBER)
    timbers(d, 17, 22)
    flags(d)
    lantern(d, 29, 37, 14)
    shelf(d, 46, 58, 122)
    plant(d, 62, 58)
    bottle(d, 86, 58, 8, SKY)
    bottle(d, 105, 58, 6, LEAF, "square")
    shelf(d, 143, 51, 213)
    bottle(d, 155, 51, 6, PINK, "square")
    stack(d, 165, 51)
    plant(d, 200, 51, False)
    ivy(d, 5, 16, 3)
    ivy(d, 42, 12, 4)
    ivy(d, 101, 13, 9)
    ivy(d, 315, 16, 7, -1)
    herbs(d, 238, 16, 14, CREAM)
    herbs(d, 263, 16, 16, PINK, True)
    bench(d, (92, 103))
    fieldstone_hearth(d)
    return d.image


def niches():
    d = Room()
    lit_wall(d, BASALT, (IRON, SLATE, STEEL, CREAM), (5, 25, 43, 63), salt=5)
    back = Room()
    ashlar(back, 18, 69, (EDGE, WOOD, WOOD, OAK), 13)
    for x, y, w, h, sill in ((80, 47, 32, 21, 59), (166, 47, 32, 21, 59),
                              (257, 39, 35, 18, 50)):
        back._draw.arc((x-w, y-h, x+w, y+h), 180, 360, EDGE, width=3)
        arch(d, back, x, y, w, h, 7, SHALE, 9, sill)
        plank(d, x-w-7, sill, x+w+7, 5)
    timbers(d, 14)
    floorboards(d, 95)
    lantern(d, 24, 36, 12)
    books(d, 56, 59)
    candles(d, 96, 59)
    bottle(d, 147, 59, 7, LEAF, "square")
    bottle(d, 166, 59, 9, SKY)
    bottle(d, 184, 59, 6, PINK, "square")
    stack(d, 232, 50)
    plant(d, 273, 50)
    bench(d, (91, 103))
    fieldstone_hearth(d, SANDSTONE)
    return d.image


def guild():
    d = Room(OAK)
    d.oval(62, 39, 91, 62, WALL)
    d.oval(27, 38, 40, 36, CREAM)
    ashlar(d, 57, 96, BASALT, 13)
    timbers(d, 15, 32)
    floorboards(d, 95)
    lantern(d, 27, 35, 19)
    banner(d, 151, 19)
    shelf(d, 47, 56, 116)
    books(d, 54, 56)
    bottle(d, 91, 56, 8, LEAF, "jar", True)
    bottle(d, 107, 56, 5, RED)
    herbs(d, 193, 14, 18, PINK)
    herbs(d, 219, 14, 21, CREAM, True)
    plank(d, 237, 48, 302)
    bottle(d, 249, 48, 6, GOLD, "square")
    bottle(d, 265, 48, 7, SKY)
    candles(d, 285, 48)
    bench(d, (88, 102))
    ring(d, angled=True)
    return d.image


SCENES = (herbalist, vaulted, library, garden, niches, guild)


def check_layout(cells):
    if cells.size != (320, 180):
        raise ValueError(f"Unexpected room size {cells.size}")
    # Pillow crops have exclusive right and bottom coordinates. The first area
    # includes all three tools. The second stops at the first hearth stone.
    for area, allowed in (
        ((8, 75, 171, 115), {WOOD, OAK, EDGE, SUN, WALL}),
        ((215, 55, 296, 86), set(BASALT + UMBER)),
    ):
        colors = {c for _, c in cells.crop(area).getcolors()}
        if colors - allowed:
            raise ValueError(f"Unexpected color in sprite area {area}: {colors - allowed}")


def save(cells, name):
    validate_palette(cells, PALETTE)
    png = cells.resize((cells.width*2, cells.height*2), NEAREST)
    validate_palette(png, PALETTE)
    path = OUT / name
    png.save(path, format="PNG")
    with Image.open(path) as saved:
        validate_palette(saved, PALETTE)
        if saved.mode != "RGB" or saved.size != png.size or saved.tobytes() != png.tobytes():
            raise ValueError(f"PNG round trip changed pixels in {path}")
        smaller = saved.resize(cells.size, NEAREST)
        if smaller.resize(saved.size, NEAREST).tobytes() != saved.tobytes():
            raise ValueError(f"Broken 2x2 cell in {path}")
        print(f"PASS  {name:22} {saved.width}x{saved.height}  "
              f"{len(saved.getcolors())}/32 colors  off-palette=0  alpha=255  2x2 OK")


def main():
    panels = [scene() for scene in SCENES]
    for cells in panels:
        validate_palette(cells, PALETTE)
        check_layout(cells)
    if len({im.tobytes() for im in panels}) != 6:
        raise ValueError("Expected six distinct rooms")

    OUT.mkdir(parents=True, exist_ok=True)
    preview = Image.new("RGB", (320*len(panels), 180))
    names = []
    for i, cells in enumerate(panels, 1):
        name = "workroom_v2.png" if i == 1 else f"workroom_v2_{i}.png"
        save(cells, name)
        names.append(name)
        preview.paste(cells, (320*(i-1), 0))
    save(preview, "preview.png")

    with Image.open(OUT / "preview.png") as strip:
        for i, name in enumerate(names):
            panel = strip.crop((640*i, 0, 640*(i+1), 360))
            with Image.open(OUT / name) as saved:
                if panel.tobytes() != saved.tobytes():
                    raise ValueError(f"Preview mismatch for {name}")
    print("PASS  six rooms, preview order 1-6, sprite areas clear")


if __name__ == "__main__":
    main()
