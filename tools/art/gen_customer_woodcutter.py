"""Draw the six woodcutter portraits on a 48 x 64 grid. Run with python -B."""
from PIL import Image, ImageDraw, ImageFilter

if __package__:
    from .palette import ROOT, load_palette, validate_palette
else:
    from palette import ROOT, load_palette, validate_palette

OUT = ROOT / "art/candidates/customer_woodcutter"
PAL = load_palette()
INK, WHITE, ICE, SLATE, STEEL, NAVY = 6, 19, 20, 21, 22, 23
SKIN = (2, 30, 3, 4)
TAN = (30, 3, 4, 5)
DARK = (3, 4, 5, 6)
RED = (8, 7, 6)
GREEN = (13, 14, 15)
BLUE = (17, 16, 23)
GOLD = (10, 1, 5)


def rgb(i):
    return (*PAL[i], 255)


def box(i, x, y, r=None, b=None):
    draw.rectangle((x, y, x if r is None else r, y if b is None else b), rgb(i))


def line(i, *xy):
    draw.line(xy, rgb(i))


def poly(i, *xy):
    draw.polygon(xy, rgb(i))


def shape(i, *xy, edge=INK):
    # Add a single dark step around the pixel silhouette.
    mask = Image.new("L", canvas.size)
    ImageDraw.Draw(mask).polygon(xy, 255)
    canvas.paste(rgb(edge), mask=mask.filter(ImageFilter.MaxFilter(3)))
    canvas.paste(rgb(i), mask=mask)
    return mask


def plaid(colors, xy, period=8, offset=0):
    mask = shape(colors[0], *xy)
    highlight = {RED: 8, GREEN: 12, GOLD: 11, BLUE: 18}[colors]
    left, top, right, bottom = mask.getbbox()
    half = (period + 1) // 2
    for y in range(top, bottom):
        for x in range(left, right):
            if mask.getpixel((x, y)):
                a = (x + offset) % period >= half
                b = (y + offset) % period >= half
                box(colors[a + b] if a or b or y >= 46 else highlight, x, y)


def belt(l, r, center):
    box(INK, l, 57, r, 63)
    box(5, l+1, 58, r-1, 61)
    box(4, l+1, 58, center-5, 58)
    for x in (l+3, r-4):
        box(INK, x-1, 57, x+2, 62)
        box(4, x, 57, x+1, 60)
        box(5, x, 61, x+1, 61)
    box(INK, center-4, 56, center+4, 62)
    box(10, center-3, 57, center+3, 61)
    box(11, center-3, 57, center+1, 57)
    box(5, center-2, 58, center+2, 60)
    box(10, center, 59, center+2, 59)


def shirt(c, l, r, y, colors, skin=SKIN, period=8, offset=0, sleeves=True):
    if sleeves:
        for a, b, s in ((l-5, l+2, 0), (r-2, r+5, 1)):
            shape(skin[1], a, 47, b, 47, b, 63, a+1, 63, a, 59)
            poly(skin[2], a, 49, b, 49, b, 63, b-2, 63, b-2, 54, a, 53)
            if not s:
                box(skin[0], a+1, 54, a+1, 59)
            plaid(colors, (a, y+8, a+2, y+5, b-2, y+3, b, y+3,
                           b, 48, a-1, 48, a-1, y+12) if not s else
                  (a, y+3, a+4, y+4, b, y+8, b+1, y+12, b+1, 48, a, 48), period, offset)
            shape(colors[1], a-1+s, 47, b+s, 47, b+s, 50, b-1+s, 51, a+s, 51, a-1+s, 50)
            box(colors[0], a-1+s, 47, b-1+s, 48)
            box(colors[2], b-1+s, 49, b+s, 50)
    plaid(colors, (l, y+5, c-5, y, c+5, y, r, y+5, r, 44, r-1, 56,
                   r, 63, l, 63, l+1, 52, l, 44), period, offset)
    poly(colors[2], r-1, 39, r, 40, r-1, 56, r-3, 56, r-3, 53, r-2, 51, r-2, 44)
    line(INK, l-1, 41, l, 45, l, 55)
    box(colors[2], c, y+6, c+1, 56)
    for yy in range(y+11, 56, 6):
        box(2, c, yy)
    shape(skin[2], c-5, y-4, c+5, y-4, c+5, y+2, c, y+8, c-5, y+2)
    poly(skin[3], c-5, y-3, c+5, y-3, c+4, y+3, c-3, y+3)
    for s in (-1, 1):
        shape(colors[1], c+s*6, y, c+s*10, y+2, c+s*6, y+10, c+s, y+7)
        line(colors[0], c+s*6, y, c+s*9, y+2, c+s*6, y+8)
    belt(l, r, c)


def strap(x, y, lean=1):
    u = x + lean*2
    shape(5, x, y, x+3, y, u+3, y+12, u+3, 56, u, 56, u, y+12)
    line(4, x, y, u, y+12, u, 55)
    line(4, x+1, y, u+1, y+12, u+1, y+14)
    box(INK, u-1, y+12, u+4, y+17)
    box(10, u-1, y+13, u+4, y+16)
    box(11, u-1, y+13, u+1, y+13)
    box(5, u, y+14, u+3, y+15)
    box(10, u+1, y+15, u+1, y+16)
    box(10, u+1, y+20)


def head(x, y, skin=SKIN, wide=0):
    # The anchor is the bridge of the nose at eye level.
    hi, base, shade, deep = skin
    a, b = x-10-wide, x+10+wide
    for u in (a-2, b-2):
        shape(shade, u, y, u+4, y, u+4, y+5, u+2, y+5, u, y+3)
        box(deep, u+1, y+2, u+2, y+3)
        box(base, u, y, u+2, y)
    shape(base, a, y-7, a+4, y-11, b-3, y-11, b, y-6, b, y+5, b-4, y+10,
          x+3, y+12, x-4, y+12, a+1, y+7, a, y+4)
    poly(shade, b-3, y-8, b, y-6, b, y+5, b-4, y+10, x+3, y+12,
         x-4, y+12, a+2, y+7, x-3, y+9, x+3, y+9, b-3, y+5)
    box(hi, a+1, y-4, a+2, y+1)
    box(hi, a+2, y+2, a+4, y+3)


def eyes(x, y, brow, skin=SKIN, mood="worried", gap=5):
    for s in (-1, 1):
        u = x+s*gap
        v = y
        box(skin[2], u-2, v-1, u+2, v)
        if s == 1 and mood == "wince":
            line(INK, u-1, v+1, u+1, v+1, u+2, v)
            box(skin[2], u-1, v+2, u+1, v+2)
        else:
            box(2 if skin == DARK else WHITE, u-2, v, u+1, v+1)
            box(25, u-1, v, u, v+2)
            if mood == "bright":
                box(INK, u+1, v)
                box(INK, u-2, v)
                box(WHITE, u-1, v)
        slope = -1 if mood == "stern" else 1
        z = y-3 if slope > 0 else y-2
        line(brow, u-2*s, z, u, z, u+s, z+slope, u+2*s, z+slope)
        line(brow, u-2*s, z-1, u, z-1, u+s, z-1+slope, u+2*s, z-1+slope)
        box(skin[2], u-1, y+4, u+2, y+4)


def nose(x, y, skin=SKIN):
    box(skin[2], x-2, y+2, x+1, y+4)
    box(skin[3], x-1, y+5, x+1, y+5)
    box(skin[0], x-2, y+2, x-1, y+2)


def wrap(l, r, y):
    shape(WHITE, l, y-2, l+4, y-3, r-5, y-3, r, y-1, r, y+4, r-4, y+3,
          l+6, y+1, l, y+2)
    poly(ICE, r-5, y-2, r, y-1, r, y+4, r-4, y+3, r-4, y+1)
    line(SLATE, r-2, y+1, r, y+1)
    line(ICE, l, y, l+6, y-1, l+12, y-1, r-4, y+1)
    line(ICE, l+4, y+1, l+8, y, l+11, y)
    line(SLATE, r-1, y+3, r, y+3)


def sling(c, y, skin, right=False):
    # Local coordinates point from the elbow towards the hand.
    s = -1 if right else 1
    def p(*pts):
        return tuple(c+s*x if i%2 == 0 else y+x for i, x in enumerate(pts))
    shape(ICE, *p(10, -13, 13, -12, 2, 3, -2, 4))
    poly(WHITE, *p(10, -13, 11, -13, 0, 2, -1, 2))
    shape(skin[1], *p(5, 1, 8, -3, 10, -3, 10, -2, 13, -2, 14, 0, 14, 3, 12, 5, 6, 6))
    line(skin[0], *p(8, -2, 9, -2, 9, 0, 13, -1))
    line(skin[3], *p(11, 2, 14, 1))
    poly(skin[2], *p(7, 4, 12, 3, 14, 3, 12, 5, 7, 6))
    shape(ICE, *p(-17, 0, -12, 0, 5, -4, 8, 5, 7, 7, -10, 12, -15, 11, -17, 8))
    poly(WHITE, *p(-16, 1, -12, 1, 5, -4, 6, 0, 2, 3, -12, 7, -15, 6))
    for i in range(4):
        a = -12+5*i
        line(ICE, *p(a, -i, a+2, 5-i))
        line(SLATE, *p(a+2, 6-i, a+3, 9-i))
    poly(SLATE, *p(-16, 8, -12, 10, 6, 6, -10, 12, -15, 11))
    shape(ICE, *p(-11, -13, -9, -14, -13, 6, -16, 6))
    poly(WHITE, *p(-11, -13, -10, -13, -14, 5, -16, 5))
    poly(WHITE, *p(-15, 6, -9, 7, 1, 3, -7, 8, -14, 9))


def axe(right=False):
    def p(*pts):
        return tuple(47-x if right and i%2 == 0 else x for i, x in enumerate(pts))
    shape(5, *p(6, 14, 8, 14, 18, 50, 15, 51))
    line(3, *p(6, 15, 15, 50))
    shape(STEEL, *p(1, 17, 10, 15, 11, 20, 8, 21, 7, 25, 2, 28, 1, 25))
    poly(SLATE, *p(1, 17, 10, 15, 10, 17, 4, 19, 5, 24, 2, 26))
    poly(ICE, *p(1, 17, 2, 17, 3, 23, 4, 27, 2, 28, 1, 25))
    line(WHITE, *p(1, 17, 1, 23, 2, 26))
    line(NAVY, *p(6, 18, 7, 21))
    box(10, *p(8, 18))


def red_checks():
    shirt(23, 8, 39, 28, RED, TAN, 8, 5)
    strap(10, 32)
    strap(34, 32, -1)
    head(23, 18, TAN, 1)
    # Swept-back chestnut hair and a square beard.
    shape(5, 10, 17, 9, 12, 10, 7, 14, 7, 12, 5, 17, 5, 20, 2,
          29, 2, 33, 4, 32, 6, 36, 8, 36, 16, 33, 20, 32, 12, 14, 13, 13, 19)
    poly(0, 11, 9, 17, 7, 15, 6, 21, 3, 29, 3, 26, 5, 30, 6, 24, 7, 21, 10)
    line(1, 17, 6, 21, 3, 26, 3)
    line(1, 12, 9, 17, 8, 19, 7)
    shape(5, 12, 20, 15, 23, 18, 24, 22, 23, 27, 24, 31, 23, 34, 20,
          34, 29, 32, 28, 31, 33, 29, 32, 26, 36, 21, 36, 17, 33, 16, 34, 13, 29, 12, 30)
    poly(0, 13, 23, 16, 25, 20, 28, 24, 29, 29, 28, 27, 32, 24, 31,
         22, 34, 20, 31, 18, 32, 15, 28, 15, 29)
    line(1, 14, 25, 15, 27, 17, 28)
    line(1, 20, 30, 22, 31)
    box(INK, 20, 25, 26, 27)
    box(3, 22, 26, 24, 26)
    for d in (-1, 1):
        shape(0, 23, 23, 23+4*d, 23, 23+8*d, 25, 23+8*d, 26, 23+4*d, 26, 23, 24)
    line(1, 16, 25, 19, 23, 21, 23)
    eyes(23, 18, 5, TAN, "wince")
    nose(23, 18, TAN)
    wrap(10, 35, 9)


def forester():
    shirt(24, 9, 38, 30, BLUE, SKIN, 8, 6)
    head(24, 19, SKIN)
    shape(ICE, 13, 16, 16, 16, 16, 22, 19, 26, 28, 26, 32, 22, 32, 15,
          35, 16, 34, 27, 32, 30, 29, 33, 28, 32, 25, 36, 19, 34, 16, 30, 14, 29, 14, 25, 12, 26)
    poly(SLATE, 33, 17, 35, 17, 34, 27, 30, 32, 28, 31, 25, 35, 22, 34, 25, 31, 25, 29, 32, 26)
    line(WHITE, 14, 18, 14, 23, 17, 27)
    box(30, 16, 18, 30, 21)
    line(INK, 16, 20, 19, 20, 20, 21)
    line(INK, 26, 21, 27, 20, 30, 20)
    line(4, 16, 22, 18, 21)
    line(4, 30, 22, 28, 21)
    for x in (16, 26):
        box(21, x, 17, x+3, 18)
        box(WHITE, x+1, 17, x+2, 17)
    box(INK, 20, 26, 26, 29)
    box(4, 22, 28, 24, 28)
    shape(WHITE, 23, 24, 20, 23, 16, 25, 13, 28, 16, 29, 20, 28, 23, 26,
          26, 29, 32, 29, 29, 25, 26, 23)
    poly(ICE, 24, 25, 28, 26, 32, 29, 27, 29)
    nose(23, 19)
    shape(14, 11, 13, 12, 8, 16, 4, 22, 3, 30, 4, 34, 7, 36, 13, 35, 15, 12, 15)
    poly(13, 12, 11, 13, 8, 17, 5, 23, 4, 29, 5, 26, 6, 28, 11)
    line(12, 14, 8, 17, 5, 22, 4)
    line(14, 19, 6, 17, 10)
    line(14, 23, 6, 23, 10)
    shape(13, 11, 11, 20, 10, 31, 10, 36, 12, 36, 17, 29, 15, 17, 15, 11, 16)
    poly(14, 28, 10, 36, 12, 36, 17, 29, 15)
    line(12, 12, 12, 18, 11, 25, 11)
    for x in (14, 18, 22, 26, 30, 34):
        line(14 if x<28 else 15, x, 13, x, 14+(x>30))
    shape(10, 28, 12, 31, 11, 32, 14, 29, 15)
    box(11, 29, 12)
    sling(24, 45, SKIN)


def ponytail():
    axe()
    shape(0, 29, 9, 32, 4, 37, 2, 41, 3, 44, 6, 42, 6, 44, 12,
          44, 19, 45, 22, 43, 21, 42, 27, 38, 31, 32, 32, 36, 26, 35, 19)
    poly(5, 38, 8, 42, 14, 41, 20, 44, 21, 42, 21, 41, 27, 36, 30, 38, 25, 35, 17)
    poly(1, 33, 6, 37, 3, 41, 4, 39, 4, 43, 9, 40, 8, 42, 12)
    line(9, 36, 4, 40, 4)
    shape(14, 29, 8, 32, 5, 36, 8, 35, 11, 32, 13)
    box(12, 32, 7, 33, 8)
    shirt(24, 12, 36, 29, GREEN, SKIN, 8, 2)
    strap(14, 32)
    strap(31, 32, -1)
    shape(4, 16, 43, 32, 43, 33, 48, 35, 52, 35, 56, 13, 56, 13, 52, 15, 48)
    poly(5, 30, 44, 32, 44, 33, 49, 35, 52, 35, 56, 31, 56)
    box(3, 17, 44, 28, 44)
    for x in (17, 31):
        box(INK, x-1, 43, x+1, 46)
        box(10, x, 44, x+1, 45)
    line(5, 19, 49, 19, 53, 23, 55, 28, 53, 28, 49, 19, 49)
    box(3, 20, 50, 26, 50)
    head(24, 19)
    shape(0, 12, 15, 13, 10, 17, 6, 22, 5, 30, 6, 34, 9, 36, 15,
          34, 23, 36, 28, 33, 27, 32, 24, 32, 18, 27, 13, 22, 11,
          16, 16, 15, 22, 13, 26, 12, 24, 13, 20)
    poly(1, 14, 14, 15, 10, 18, 7, 24, 6, 21, 9, 18, 12)
    line(9, 15, 12, 17, 9, 21, 7)
    poly(5, 29, 8, 34, 11, 36, 15, 34, 23, 35, 27, 33, 25, 33, 17)
    wrap(13, 35, 10)
    eyes(23, 19, 5, SKIN, "bright")
    box(3, 22, 22, 23, 23)
    box(4, 23, 24)
    line(5, 21, 26, 22, 25, 24, 25, 25, 26)
    for x in (16, 19, 26, 29):
        box(4, x, 23)
        box(4, x+1, 24)
    poly(0, 23, 6, 29, 7, 32, 11, 32, 15, 29, 13, 27, 10, 27, 12, 24, 9)
    line(5, 24, 10, 27, 13, 27, 11, 31, 15, 32, 15)
    line(1, 25, 8, 28, 9, 30, 12)
    shape(10, 34, 24, 35, 24, 35, 26, 34, 26)


def broad_shoulders():
    # Rolled sleeves, bandaged biceps, open vest and a red knotted scarf.
    for a in (2, 36):
        shape(4, a, 38, a+9, 38, a+9, 63, a+1, 63, a, 60, a, 53, a+1, 50, a, 48)
        poly(5, a+7, 40, a+9, 40, a+9, 63, a+6, 63, a+7, 54, a+5, 51, a+7, 49)
        line(3, a+1, 42, a+1, 47, a+2, 49)
        line(3, a+2, 53, a+1, 55, a+1, 60)
        line(5, a+3, 52, a+6, 51)
    shirt(24, 9, 38, 28, GOLD, DARK, 8, 5, False)
    for a in (2, 35):
        plaid(GOLD, (a, 40, a, 36, a+3, 32, a+8, 31, a+10, 36, a+10, 40), 7, 1)
        shape(5, a, 40, a+10, 39, a+10, 42, a, 43)
        line(1, a, 40, a+9, 39)
    shape(WHITE, 36, 43, 45, 44, 46, 51, 37, 52)
    poly(ICE, 43, 44, 45, 44, 46, 51, 37, 52, 37, 50, 43, 49)
    line(ICE, 36, 45, 44, 47)
    line(ICE, 37, 49, 43, 47)
    line(SLATE, 44, 47, 45, 47)
    line(SLATE, 43, 49, 46, 50)
    for a in (11, 31):
        shape(15, a, 32, a+4, 31, a+5, 45, a+4, 56, a-1, 56, a, 48)
        line(14, a+1, 33, a+1, 48, a, 55)
        box(10, a+2, 51, a+3, 52)
    shape(7, 11, 29, 32, 29, 36, 33, 33, 38, 26, 42, 20, 44, 14, 39)
    poly(8, 13, 32, 20, 35, 32, 36, 20, 40, 16, 38)
    shape(8, 32, 35, 36, 33, 39, 32, 38, 36, 35, 37, 38, 39, 39, 43, 34, 41, 32, 38)
    line(7, 34, 38, 37, 40)
    head(23, 16, DARK, 2)
    shape(4, 11, 15, 11, 11, 13, 7, 17, 4, 26, 4, 31, 6, 34, 10, 35, 15,
          33, 18, 13, 18)
    poly(5, 27, 5, 31, 6, 34, 10, 35, 15, 33, 18, 31, 17, 31, 10)
    box(4, 12, 14, 30, 20)
    poly(3, 12, 11, 14, 7, 17, 5, 23, 5, 20, 6, 17, 7, 14, 11)
    box(30, 16, 7, 18, 7)
    box(3, 12, 12, 13, 16)
    line(5, 19, 10, 24, 10)

    shape(24, 11, 16, 13, 17, 15, 21, 18, 22, 21, 21, 26, 21, 30, 22, 33, 17, 35, 15,
          35, 26, 33, 26, 33, 30, 31, 29, 29, 34, 26, 33, 24, 37,
          20, 37, 16, 33, 15, 34, 13, 29, 11, 30)
    poly(23, 12, 19, 14, 22, 19, 24, 16, 26, 20, 30, 16, 29, 16, 31, 13, 27, 12, 27)
    poly(23, 19, 30, 24, 31, 29, 28, 26, 32, 24, 31, 22, 35)
    line(22, 12, 22, 13, 24, 15, 25)
    box(INK, 18, 23, 26, 28)
    line(2, 19, 25, 20, 24, 24, 24, 25, 25)
    box(2, 20, 25, 24, 25)
    box(4, 21, 27, 23, 27)
    poly(24, 15, 25, 19, 21, 25, 21, 30, 25, 26, 24, 24, 23, 19, 23)
    eyes(22, 16, 25, DARK, "wince", 5)
    nose(22, 16, DARK)
    box(1, 20, 19, 22, 20)
    box(3, 20, 18, 21, 18)
    shape(10, 35, 20, 37, 20, 37, 22, 35, 22)
    box(11, 35, 20)
    box(5, 36, 21)


def apprentice():
    axe(True)
    shirt(23, 11, 35, 30, GREEN, TAN, 8, 3)
    shape(5, 12, 53, 30, 32, 34, 34, 15, 56, 12, 56)
    line(4, 12, 54, 31, 33)
    shape(10, 20, 44, 23, 41, 27, 44, 24, 48)
    poly(5, 22, 44, 23, 43, 25, 44, 24, 46)
    line(11, 20, 44, 23, 41)
    head(22, 19, TAN)
    shape(1, 10, 19, 9, 15, 11, 11, 8, 12, 12, 7, 16, 6, 15, 3,
          20, 5, 25, 2, 24, 5, 31, 5, 30, 7, 35, 10, 33, 11, 36, 17,
          34, 17, 34, 21, 36, 26, 33, 25, 34, 30, 29, 27, 30, 17,
          24, 13, 14, 15, 13, 21)
    poly(10, 9, 11, 13, 7, 17, 7, 16, 4, 20, 6, 24, 3, 23, 6, 30, 5,
         28, 7, 33, 10, 29, 11, 31, 14, 14, 14, 11, 17, 12, 11)
    line(11, 12, 9, 16, 8, 19, 8, 22, 6)
    line(11, 25, 7, 28, 6)
    eyes(21, 19, 5, TAN, "worried")
    box(4, 19, 22, 21, 23)
    box(2, 19, 22)
    line(5, 18, 27, 20, 26, 23, 26)
    # A diagonal dressing over the far eye.
    shape(WHITE, 16, 11, 24, 10, 32, 18, 32, 21, 29, 24, 25, 24, 23, 21, 22, 17)
    poly(ICE, 19, 11, 22, 11, 30, 19, 32, 19, 32, 21, 29, 24,
         25, 24, 24, 22, 28, 22, 30, 20)
    line(SLATE, 28, 23, 31, 20)
    line(ICE, 24, 20, 27, 17)
    shape(10, 12, 12, 18, 9, 27, 8, 28, 11, 24, 10, 21, 14, 20, 12, 16, 13, 17, 12, 13, 15, 12, 18, 11, 16, edge=5)
    poly(10, 12, 11, 17, 9, 26, 7, 28, 9, 21, 11, 14, 13)
    line(11, 13, 12, 17, 10, 20, 10)
    line(1, 23, 10, 21, 13)
    line(5, 14, 16, 16, 16, 18, 15)
    box(25, 14, 19, 16, 19)
    shape(16, 11, 27, 16, 30, 25, 31, 33, 27, 35, 30, 34, 35, 31, 38,
          29, 50, 25, 48, 24, 40, 19, 39, 12, 35)
    poly(17, 12, 28, 17, 31, 26, 32, 32, 30, 28, 34, 22, 35, 15, 33, 12, 31)
    line(20, 13, 29, 16, 31, 20, 32)
    poly(23, 15, 35, 22, 37, 31, 34, 33, 32, 33, 35, 28, 39, 23, 39)
    line(17, 26, 40, 27, 47)
    line(10, 25, 45, 29, 46)


def trapper():
    shirt(24, 8, 39, 31, RED, SKIN, 8, 6)
    for x in (10, 33):
        shape(5, x, 35, x+3, 33, x+4, 56, x, 56)
        line(4, x, 36, x+1, 55)
    head(23, 21, SKIN, 1)
    shape(0, 11, 20, 15, 22, 17, 26, 26, 26, 33, 21, 35, 21, 35, 30,
          32, 29, 32, 33, 29, 32, 27, 36, 23, 37, 17, 36, 14, 32, 12, 33)
    poly(1, 12, 22, 15, 25, 18, 28, 24, 29, 29, 27, 26, 33, 23, 32,
         22, 35, 18, 34, 15, 30, 14, 31, 12, 28)
    shape(1, 20, 33, 25, 33, 26, 36, 24, 39, 25, 42, 23, 43, 20, 42, 19, 39, 21, 37, 19, 35, edge=5)
    line(0, 20, 35, 23, 37, 24, 36)
    line(10, 20, 37, 21, 38)
    box(INK, 19, 39, 25, 42)
    box(10, 20, 40, 24, 41)
    box(11, 20, 40, 21, 40)
    eyes(22, 21, 0, SKIN, "stern")
    box(INK, 18, 27, 25, 30)
    box(4, 20, 29, 23, 29)
    shape(1, 21, 25, 26, 25, 31, 27, 33, 25, 33, 28, 30, 30, 26, 29,
          22, 27, 18, 29, 14, 30, 11, 28, 11, 26, 14, 27, 18, 25)
    line(10, 13, 28, 18, 26, 20, 26)
    box(5, 21, 28, 22, 28)
    line(0, 26, 28, 30, 29, 32, 28)
    nose(22, 21)
    shape(23, 8, 14, 10, 8, 14, 4, 21, 2, 29, 3, 35, 6, 38, 12, 38, 24, 35, 25,
          33, 21, 32, 15, 13, 15, 12, 22, 10, 25, 8, 24)
    poly(22, 10, 12, 11, 8, 15, 5, 21, 3, 28, 4, 23, 5, 21, 10)
    line(21, 12, 8, 16, 5, 21, 4)
    line(24, 29, 5, 33, 8, 34, 12)
    for a in (8, 34):
        shape(5, a, 14, a+4, 14, a+4, 25, a+2, 28, a-1, 26, a-1, 21)
        box(4, a, 15, a+1, 25)
        box(10, a+1, 24, a+2, 25)
    shape(31, 8, 12, 11, 10, 15, 10, 17, 9, 25, 9, 27, 10, 33, 10, 37, 12,
          37, 17, 35, 18, 31, 16, 28, 17, 24, 15, 18, 15, 15, 16, 12, 16, 8, 17)
    poly(2, 9, 12, 12, 11, 16, 11, 18, 10, 25, 10, 29, 11, 27, 13, 24, 12,
         21, 15, 19, 14, 15, 15, 15, 13, 12, 15, 9, 15)
    poly(4, 29, 15, 32, 12, 34, 14, 36, 13, 37, 17, 34, 17, 32, 15)
    box(WHITE, 12, 11, 14, 11)
    box(WHITE, 18, 10, 21, 10)
    sling(24, 46, SKIN, True)


PORTRAITS = (red_checks, forester, ponytail, broad_shoulders, apprentice, trapper)


def render(painter):
    global canvas, draw
    canvas = Image.new("RGBA", (48, 64))
    draw = ImageDraw.Draw(canvas)
    painter()
    return canvas


def check(image):
    if image.mode != "RGBA" or {value for count, value in image.getchannel("A").getcolors()} != {0, 255}:
        raise ValueError("Expected transparent background and fully opaque dots")
    # palette.validate_palette expects opaque pixels only. Replace the clear
    # background on a disposable copy with a swatch already used by the art.
    opaque = Image.new("RGB", image.size, PAL[INK])
    opaque.paste(image, mask=image.getchannel("A"))
    validate_palette(opaque, PAL)
    return len(opaque.getcolors())


def save(name, grid):
    size = (grid.width * 2, grid.height * 2)
    output = grid.resize(size, Image.Resampling.NEAREST)
    colors = check(output)
    path = OUT / name
    output.save(path)
    with Image.open(path) as png:
        if png.size != size or check(png) != colors:
            raise ValueError(f"{name} failed PNG verification")
        for y in range(png.height):
            for x in range(png.width):
                if png.getpixel((x, y)) != grid.getpixel((x // 2, y // 2)):
                    raise ValueError(f"{name} has an invalid 2x2 block at {x}, {y}")
    print(f"OK  {name:16} {size[0]}x{size[1]}  palette {colors}/32  "
          "off-palette 0  alpha 0/255  2x2 OK")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    preview = Image.new("RGBA", (48 * len(PORTRAITS), 64))
    for i, painter in enumerate(PORTRAITS):
        sprite = render(painter)
        save(f"candidate_{i+1}.png", sprite)
        preview.paste(sprite, (i * 48, 0))
    save("preview.png", preview)


if __name__ == "__main__":
    main()
