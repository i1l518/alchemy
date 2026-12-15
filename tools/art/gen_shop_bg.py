"""Draw six shop interiors or the alternate view for shop 2."""

import argparse
from dataclasses import dataclass, replace
from typing import Callable

from PIL import Image, ImageChops

if __package__:
    from . import gen_workshop_bg as reference
    from .palette import ROOT, RGB, load_palette, validate_palette
    from .pixel_canvas import PixelCanvas
else:
    import gen_workshop_bg as reference
    from palette import ROOT, RGB, load_palette, validate_palette
    from pixel_canvas import PixelCanvas


OUTPUT = ROOT / "art" / "samples" / "workshop_bg"
PALETTE = load_palette()
(
    IVORY, MIST, STONE, GREY, IRON, INDIGO, INK, PLUM, DUSK, BLUE,
    SKY, MINT, SUN, HONEY, RED, MAUVE, COCOA, CEDAR, OAK, CREAM,
    CITRON, LEAF, TEAL, PINE, OLIVE, STRAW, BLUSH, LILAC, HEATHER,
) = PALETTE
WALL_FOOT = 86
COUNTER_BACK = 112

Prop = Callable[[PixelCanvas, reference.Style], None]


@dataclass(frozen=True)
class StreetWindow:
    x: int
    y: int
    width: int
    height: int
    scenery: Callable[[PixelCanvas, int, int, int, int], None] | None = None


@dataclass(frozen=True)
class Interior:
    wall: RGB
    shade: RGB
    timber: RGB
    floor: RGB
    seam: RGB
    door: RGB
    dress: Callable[[PixelCanvas, "Interior"], None]
    windows: tuple[StreetWindow, ...] = ()
    wall_boards: bool = False
    open_door: bool = False
    stone_floor: bool = False
    counter_wood: reference.Wood = reference.WALNUT


def shell(c: PixelCanvas, s: Interior) -> None:
    c.rect(0, WALL_FOOT, 319, COUNTER_BACK, s.floor)
    # The close left return and skirting give the floor a visible front-to-back run.
    c.poly(s.shade, (0, 0), (19, 0), (19, WALL_FOOT), (0, 97))
    c.poly(s.seam, (0, 94), (19, 83), (41, 83), (24, 89), (0, 104))
    c.rect(19, 0, 21, WALL_FOOT - 2, s.timber)
    c.vline(19, 2, WALL_FOOT - 2, s.shade)
    c.rect(0, 0, 319, 3, s.timber)
    c.hline(0, 319, 0, s.shade)
    c.rect(22, 78, 319, WALL_FOOT - 1, s.shade)
    c.hline(22, 319, 77, s.timber)
    c.hline(22, 319, 85, s.timber)
    c.hline(24, 319, 86, s.seam)
    if s.wall_boards:
        c.rect(22, 65, 319, 78, s.shade)
        for x in range(35, 320, 20):
            c.vline(x, 68, 77, s.timber)
            c.vline(x + 1, 68, 75, s.wall)
        c.hline(22, 319, 64, s.timber)
        c.hline(22, 319, 65, s.wall)
        c.hline(22, 319, 66, s.shade)


def floor(c: PixelCanvas, s: Interior) -> None:
    if s.stone_floor:
        for y, bottom, offset in ((87, 91, -12), (92, 98, 2), (99, 106, -19), (107, 112, 10)):
            c.hline(22 if y < 93 else 0, 319, bottom, s.seam)
            for x in range(34 + offset, 319, 33):
                slope = (x - 160) // 36
                c.line(s.seam, (x, y + 1), (x + slope, bottom))
                c.hline(x + 2, x + 10, y + 1, MIST)
        return

    for x, shift in ((37, -39), (64, -28), (94, -21), (125, -11), (154, -2),
                     (184, 8), (213, 18), (240, 27), (266, 36), (292, 41)):
        c.line(s.seam, (x, 87), (x + shift, COUNTER_BACK))
    for x, y, width in ((42, 94, 7), (74, 99, 9), (102, 107, 9), (129, 93, 4),
                        (180, 104, 7), (231, 94, 5), (256, 104, 11), (290, 96, 8)):
        c.hline(x, x + width, y, s.wall)


def original_scenery(c: PixelCanvas, a: int, top: int, b: int, base: int) -> None:
    y = top - 3
    c.hline(a + 3, min(a + 12, b), y + 6, IVORY)
    c.hline(a + 7, min(a + 17, b), y + 7, IVORY)
    c.poly(MINT, (a, y + 13), (a + 6, y + 12), (b, y + 16),
           (b, base), (a, base))
    c.poly(CREAM, (a + 3, base - 1), (a + 3, y + 12), (a + 12, y + 12),
           (a + 12, base - 1))
    c.poly(OAK, (a + 1, y + 12), (a + 7, y + 7), (a + 14, y + 12))
    c.rect(a + 5, y + 14, a + 7, y + 17, TEAL)
    c.poly(SUN, (a + 12, base), (a + 19, y + 16), (b - 2, y + 16), (b, base))
    c.poly(LEAF, (a, base), (a, y + 18), (a + 5, y + 16), (a + 10, y + 18), (a + 13, base))


def street_ground(c: PixelCanvas, left: int, right: int, bottom: int) -> None:
    # The verge and lane meet both windows at the same height.
    c.rect(left, 45, right, 46, MINT)
    c.rect(left, 47, right, 50, STRAW)
    c.hline(left, right, 51, SUN)
    c.rect(left, 52, right, bottom, CREAM)


def house_scenery(c: PixelCanvas, left: int, top: int, right: int, bottom: int) -> None:
    street_ground(c, left, right, bottom)
    c.poly(LEAF, (left + 4, 49), (left + 23, 49), (left + 27, 51), (left + 8, 51))
    c.rect(left + 4, 43, left + 14, 49, CREAM)
    c.rect(left + 15, 43, left + 22, 49, HONEY)
    c.poly(HONEY, (left + 1, 44), (left + 9, top + 3), (left + 16, 44))
    c.poly(OAK, (left + 9, top + 3), (left + 19, top + 3), (left + 24, 44),
           (left + 16, 44))
    c.line(CREAM, (left + 2, 43), (left + 8, top + 4))
    c.rect(left + 7, 46, left + 10, 48, TEAL)
    c.hline(left + 7, left + 10, 46, MINT)
    c.rect(left + 18, 46, left + 20, 48, OAK)


def tree_scenery(c: PixelCanvas, left: int, top: int, right: int, bottom: int) -> None:
    street_ground(c, left, right, bottom)
    c.hline(left + 1, left + 12, 48, CREAM)
    for post in (left + 2, left + 7, left + 12):
        c.vline(post, 47, 50, HONEY)
    c.poly(LEAF, (left + 18, 49), (left + 20, 48), (right, 51), (left + 24, 51))
    c.rect(left + 19, 44, left + 20, 49, OAK)
    c.vline(left + 19, 46, 49, HONEY)
    c.poly(LEAF, (left + 13, 43), (left + 14, 40), (left + 18, top + 1),
           (left + 22, top + 1), (left + 25, 41), (left + 25, 44),
           (left + 22, 46), (left + 16, 46))
    c.poly(CITRON, (left + 14, 42), (left + 15, 40), (left + 18, top + 1),
           (left + 21, top + 1), (left + 22, 40), (left + 19, 43), (left + 15, 43))


def window(c: PixelCanvas, s: Interior, w: StreetWindow) -> None:
    x, y = w.x, w.y
    right, bottom = x + w.width, y + w.height
    c.rect(x + 2, y + 2, right + 3, bottom + 3, s.shade)
    c.rect(x, y, right, bottom, s.timber)
    c.hline(x + 1, right - 1, y + 1, HONEY)
    a, b = x + 3, right - 3
    c.rect(a, y + 3, b, bottom - 3, SKY)
    scenery = w.scenery or original_scenery
    scenery(c, a, y + 3, b, bottom - 3)
    c.vline((x + right) // 2, y + 2, bottom - 1, s.timber)
    c.hline(x + 1, right - 1, y + w.height // 2, s.timber)
    c.rect(x - 2, bottom - 2, right + 2, bottom, s.timber)
    c.hline(x - 2, right + 1, bottom - 2, HONEY)


def entrance(c: PixelCanvas, s: Interior) -> None:
    # Keep the surfaces behind the standing customer broad and quiet.
    c.poly(s.shade, (135, 28), (180, 28), (186, 35), (186, 86), (135, 86))
    c.poly(s.timber, (133, 85), (133, 33), (137, 27), (182, 27),
           (186, 32), (186, 85))
    c.line(HONEY, (134, 84), (134, 34), (138, 28), (181, 28))
    c.rect(138, 33, 181, 84, s.door)
    if s.open_door:
        c.rect(139, 34, 180, 83, MINT)
        c.rect(139, 60, 180, 83, SUN)
        c.poly(LEAF, (140, 64), (140, 53), (146, 49), (151, 52), (156, 63))
        c.hline(139, 180, 78, CREAM)
        c.poly(CEDAR, (162, 37), (181, 33), (181, 84), (162, 92))
        c.poly(s.door, (164, 39), (179, 36), (179, 83), (164, 89))
        c.line(HONEY, (164, 87), (164, 39), (177, 36))
        c.line(s.timber, (166, 63), (177, 60))
        c.hline(166, 168, 67, SUN)
        c.hline(138, 160, 84, IVORY)
    else:
        trim = CEDAR if s.door == s.timber else s.timber
        c.vline(139, 35, 82, HONEY)
        for x in (150, 166):
            c.vline(x, 35, 82, trim)
        c.rect(141, 58, 179, 60, trim)
        c.hline(142, 178, 58, HONEY)
        c.rect(173, 64, 177, 67, trim)
        c.hline(173, 175, 64, SUN)
        c.hline(136, 183, 84, HONEY)
    c.hline(131, 188, 86, s.seam)


def plain(c: PixelCanvas, s: Interior) -> None:
    c.poly(SUN, (50, 90), (69, 90), (101, 105), (74, 105))
    c.line(CREAM, (60, 91), (86, 104))


def display_case(c: PixelCanvas, s: Interior, x: int, y: int,
                 bottles: tuple[tuple[int, int, RGB], ...]) -> None:
    c.poly(s.seam, (x + 4, y + 26), (x + 51, y + 26),
           (x + 61, y + 34), (x + 11, y + 34))
    c.rect(x + 3, y + 22, x + 7, y + 30, s.timber)
    c.rect(x + 43, y + 22, x + 47, y + 30, s.timber)
    c.poly(s.shade, (x, y + 4), (x + 5, y), (x + 47, y), (x + 51, y + 4))
    c.rect(x, y + 4, x + 51, y + 25, s.timber)
    c.rect(x + 3, y + 7, x + 48, y + 19, STRAW)
    for dx, height, liquid in bottles:
        a, b = x + dx, y + 18 - height
        c.hline(a + 1, a + 3, b, s.timber)
        c.rect(a + 1, b + 1, a + 3, b + 3, CREAM)
        c.rect(a, b + 3, a + 4, y + 18, liquid)
        c.vline(a, b + 3, y + 17, CREAM)
    c.line(CREAM, (x + 34, y + 7), (x + 28, y + 13))
    c.line(s.shade, (x + 38, y + 7), (x + 29, y + 16))
    c.hline(x + 1, x + 49, y + 4, HONEY)
    c.hline(x + 1, x + 49, y + 21, HONEY)
    c.hline(x + 5, x + 45, y + 24, s.shade)


def displays(c: PixelCanvas, s: Interior) -> None:
    display_case(c, s, 38, 64, ((8, 8, TEAL), (17, 10, RED), (25, 7, OLIVE)))
    display_case(c, s, 231, 63, ((9, 9, OLIVE), (19, 7, TEAL), (38, 10, RED)))
    c.line(s.timber, (149, 16), (159, 10), (170, 16))
    c.poly(s.timber, (139, 15), (180, 15), (183, 18), (180, 23),
           (139, 23), (136, 19))
    c.rect(140, 16, 179, 21, s.shade)
    c.line(s.timber, (156, 21), (160, 17), (163, 17))
    c.hline(144, 151, 19, s.timber)
    c.hline(167, 175, 19, s.timber)


def herb_bundle(c: PixelCanvas, x: int, y: int, shift: int) -> None:
    c.vline(x, y, y + 6, OAK)
    c.line(OLIVE, (x - 2, y + 7), (x + shift, y + 15), (x + shift + 1, y + 23))
    c.line(LEAF, (x + 2, y + 7), (x + shift, y + 19))
    for dx, dy, color in ((-4, 13, STRAW), (3, 14, LEAF),
                          (-4, 18, LEAF), (3, 20, OLIVE)):
        a, b = x + shift + dx, y + dy
        c.poly(color, (a - 2, b - 2), (a + 1, b - 1),
               (x + shift, b + 3), (a - 1, b + 2))
    c.hline(x - 2, x + 2, y + 7, HONEY)


def flowerpot(c: PixelCanvas, s: Interior, x: int, y: int, size: int) -> None:
    c.ellipse(x - size + 3, y - 2, x + size + 8, y + 4, s.seam)
    c.line(OLIVE, (x, y - 6), (x - 1, y - 2 * size - 4))
    for dx, dy, color in ((-6, -6, LEAF), (5, -9, STRAW), (-5, -13, OLIVE),
                          (3, -17, LEAF), (-2, -20, STRAW)):
        a, b = x + dx, y - size + dy + 4
        c.line(OLIVE, (x, y - size), (a, b))
        c.ellipse(a - 3, b - 2, a + 2, b, color)
    c.poly(OAK, (x - size, y - size), (x + size, y - size),
           (x + size - 3, y), (x - size + 3, y))
    c.poly(HONEY, (x - size + 1, y - size + 1), (x, y - size + 1),
           (x + 1, y - 1), (x - size + 3, y - 1))
    c.rect(x - size - 1, y - size - 1, x + size + 1, y - size + 1, OAK)
    c.hline(x - size, x + size, y - size - 1, HONEY)


def herbs(c: PixelCanvas, s: Interior) -> None:
    c.rect(0, 2, 226, 7, s.timber)
    c.hline(0, 226, 3, HONEY)
    c.hline(22, 228, 8, s.shade)
    for x, y, shift in ((53, 7, -2), (73, 7, 2), (92, 7, -1), (214, 7, 2)):
        herb_bundle(c, x, y, shift)
    for x, y, size in ((74, 92, 8), (227, 89, 9), (252, 98, 11)):
        flowerpot(c, s, x, y, size)


def sunlight(c: PixelCanvas, s: Interior) -> None:
    c.poly(HONEY, (59, 56), (83, 56), (149, 86), (117, 86))
    c.poly(SUN, (46, 49), (50, 49), (127, 86), (116, 86))
    c.poly(SUN, (55, 49), (77, 49), (154, 86), (132, 86))
    c.poly(SUN, (116, 86), (154, 86), (194, 110), (141, 110))
    c.poly(IVORY, (128, 88), (151, 88), (184, 106), (149, 106))
    c.line(CREAM, (132, 87), (164, 110), width=2)
    c.poly(SUN, (138, 86), (160, 86), (200, 101), (172, 101))
    c.poly(IVORY, (141, 86), (157, 86), (186, 97), (167, 97))


def sconces(c: PixelCanvas, s: Interior) -> None:
    for x, y in ((104, 51), (234, 52)):
        c.poly(s.shade, (x + 3, y - 6), (x + 7, y - 3), (x + 7, y + 13),
               (x + 5, y + 17), (x + 2, y + 14), (x + 2, y - 3))
        c.rect(x - 1, y - 3, x + 2, y + 4, CREAM)
        c.vline(x - 1, y - 3, y + 4, IVORY)
        c.poly(SUN, (x - 2, y - 5), (x, y - 10), (x + 2, y - 6),
               (x + 1, y - 4), (x - 1, y - 4))
        c.rect(x - 5, y + 4, x + 6, y + 5, s.timber)
        c.line(s.timber, (x - 3, y + 5), (x - 1, y + 8), (x + 4, y + 9),
               (x + 4, y + 14), width=2)
        c.hline(x - 4, x + 4, y + 4, HONEY)


def bench(c: PixelCanvas, s: Interior) -> None:
    c.poly(s.seam, (211, 89), (269, 89), (282, 96), (222, 96))
    for x in (214, 259):
        c.rect(x, 64, x + 3, 89, s.timber)
        c.rect(x + 4, 83, x + 7, 94, s.timber)
        c.vline(x + 4, 86, 93, HONEY)
    c.rect(211, 67, 264, 74, OAK)
    c.hline(212, 263, 67, HONEY)
    c.poly(HONEY, (211, 79), (262, 79), (269, 83), (217, 83))
    c.rect(217, 83, 269, 86, s.timber)
    c.hline(218, 268, 83, OAK)


def plaster(c: PixelCanvas, s: Interior) -> None:
    for x in (118, 198):
        c.rect(x + 5, 32, x + 7, 77, s.shade)
        c.rect(x, 32, x + 5, 84, s.timber)
        c.vline(x + 1, 32, 81, HONEY)
    c.hline(113, 204, 31, s.timber)
    c.rect(317, 4, 319, 84, s.timber)
    # The rug's width grows towards the camera.
    c.poly(s.seam, (127, 94), (188, 94), (208, 109), (113, 109))
    c.poly(OAK, (127, 93), (187, 93), (205, 107), (113, 107))
    c.poly(HONEY, (129, 95), (186, 95), (199, 105), (119, 105))
    c.poly(OAK, (131, 96), (185, 96), (195, 104), (123, 104))
    c.hline(123, 196, 105, STRAW)
    for x in range(114, 205, 5):
        c.vline(x, 107, 109, OAK)
    bench(c, s)


INTERIORS = (
    Interior(CREAM, HONEY, OAK, HONEY, OAK, STRAW, plain,
             (StreetWindow(47, 31, 34, 24), StreetWindow(244, 34, 34, 24)),
             wall_boards=True),
    Interior(CREAM, HONEY, OAK, HONEY, OAK, OAK, displays,
             (StreetWindow(47, 32, 36, 24), StreetWindow(241, 34, 32, 23))),
    Interior(CREAM, HONEY, OLIVE, HONEY, OAK, STRAW, herbs,
             (StreetWindow(44, 36, 36, 24),), wall_boards=True),
    Interior(CREAM, HONEY, OAK, HONEY, OAK, OAK, sunlight,
             (StreetWindow(34, 24, 56, 35),), open_door=True),
    Interior(HONEY, OAK, CEDAR, STONE, GREY, OAK, sconces,
             (StreetWindow(36, 31, 36, 25),), wall_boards=True, stone_floor=True,
             counter_wood=reference.Wood(PLUM, CEDAR, CEDAR, OAK, HONEY, CREAM)),
    Interior(CREAM, HONEY, OAK, STRAW, OAK, OAK, plaster,
             (StreetWindow(49, 33, 38, 25),)),
)


def counter(c: PixelCanvas, w: reference.Wood) -> None:
    c.rect(0, COUNTER_BACK, 319, 179, INK)
    c.rect(0, COUNTER_BACK + 1, 319, 147, w.face)
    c.hline(0, 319, COUNTER_BACK + 1, w.light)
    c.poly(w.mid, (0, 114), (48, 114), (79, 147), (0, 147))
    for y in (123, 135):
        c.hline(0, 319, y, w.shade)
        c.hline(0, 319, y + 1, w.mid)
    c.hline(0, 319, 147, w.light)
    c.rect(0, 148, 319, 152, w.mid)
    c.hline(0, 319, 148, w.face)
    c.hline(0, 319, 152, w.deep)
    c.rect(0, 155, 319, 179, w.mid)
    c.rect(28, 158, 291, 179, w.shade)
    c.rect(31, 160, 288, 177, w.mid)
    c.hline(31, 288, 160, w.deep)
    c.hline(32, 288, 178, w.face)
    c.vline(31, 161, 177, w.deep)
    c.vline(289, 161, 178, w.face)
    for x in (7, 300):
        c.rect(x, 154, x + 12, 179, INK)
        c.rect(x + 1, 158, x + 11, 179, w.mid)
        c.vline(x + 2, 158, 179, w.face)
        c.rect(x - 1, 154, x + 13, 158, w.shade)
        c.hline(x, x + 12, 155, w.face)


def counter_props(c: PixelCanvas, w: reference.Wood) -> None:
    style = reference.Style("Shop props", w, CREAM, HONEY, OAK, OAK, COCOA, simple=True)
    props: tuple[tuple[Prop, int, int], ...] = (
        (reference.balance, 0, 10),
        (reference.flask, 0, 10),
        (reference.bell, 70, 10),
        (reference.ledger, 51, 6),
    )
    blank = Image.new("RGB", c.image.size, LILAC)
    for draw, dx, dy in props:
        # The reference props don't use lilac. The binary mask leaves the boards visible.
        sprite = PixelCanvas(PALETTE, LILAC)
        draw(sprite, style)
        red, green, blue = ImageChops.difference(sprite.image, blank).split()
        alpha = ImageChops.lighter(ImageChops.lighter(red, green), blue)
        alpha = alpha.point(lambda value: 255 if value else 0)
        bounds = alpha.getbbox()
        if bounds is None:
            raise ValueError(f"Empty reference prop: {draw.__name__}")
        c.image.paste(sprite.image.crop(bounds), (bounds[0] + dx, bounds[1] + dy),
                      alpha.crop(bounds))


def draw_scene(s: Interior) -> PixelCanvas:
    c = PixelCanvas(PALETTE, s.wall)
    shell(c, s)
    floor(c, s)
    s.dress(c, s)
    for w in s.windows:
        window(c, s, w)
    entrance(c, s)
    counter(c, s.counter_wood)
    counter_props(c, s.counter_wood)
    return c


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--shop-2-v2", action="store_true", help="draw only shop_2_v2.png")
    if parser.parse_args().shop_2_v2:
        shop = INTERIORS[1]
        left, right = shop.windows
        alternate = replace(shop, windows=(replace(left, scenery=house_scenery),
                                           replace(right, scenery=tree_scenery)))
        path = OUTPUT / "shop_2_v2.png"
        draw_scene(alternate).save(path)
        print(path.relative_to(ROOT))
        return

    scenes = [draw_scene(interior) for interior in INTERIORS]
    for scene in scenes:
        validate_palette(scene.image, PALETTE)
    for index, scene in enumerate(scenes, start=1):
        path = OUTPUT / f"shop_{index}.png"
        scene.save(path)
        print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
