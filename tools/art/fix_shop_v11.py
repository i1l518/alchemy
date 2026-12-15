"""Build the v11 shop with three empty drawer bays. Run gen_drawer.py next."""

from PIL import Image, ImageDraw

if __package__:
    from .fix_shop_v7 import (
        COUNTER_Y, EDGE, INK, PALETTE, PLANK, SHADOW, SAMPLES, WOOD, PixelCanvas, read_cells,
    )
else:
    from fix_shop_v7 import (
        COUNTER_Y, EDGE, INK, PALETTE, PLANK, SHADOW, SAMPLES, WOOD, PixelCanvas, read_cells,
    )


FRAME_SIZE = (76, 22)
GAP = (PixelCanvas.WIDTH - 3 * FRAME_SIZE[0]) // 4
FRAMES = tuple((GAP + i * (FRAME_SIZE[0] + GAP), 155) for i in range(3))
BACKGROUND = SAMPLES / "shop_2_v11.png"

# The v10 wall, floorboards and case foot behind the old silhouettes.
# Each non-dot doubles as a cutout cell, even the wood-colored cork pixels.
# Use # for seams, + for light planks, = for wood and . for untouched cells.
BEHIND_BALANCE = (9, 122, (
    "..............===#=..............",
    "..............#####..............",
    "............#########............",
    "............+++++++++............",
    "............+++++++++............",
    "............+++++++++............",
    "..======#+++++++++++++########=..",
    "=======#++++++++++++++########==.",
    "======#++++++++++++++#===========",
    "=====#++++++++++++++#============",
    "====#++++++++++++++#=============",
    ".==#+........+++++#........====..",
    ".=#++........++++#=........====..",
))
BEHIND_FLASK = (54, 131, (
    "..+++#===..",
    "+++++#=====",
    "++++#======",
    "+++#=======",
))

# Inclusive v10 row bands and x runs. Keep the holes between the chains open
# and copy the brown writing, bell trim, pan inlay and contact shadows verbatim.
BALANCE = (
    (135, 136, (9, 10), (13, 14), (22, 27), (35, 36), (39, 40)),
    (137, 138, (8, 9), (14, 16), (22, 27), (34, 35), (40, 41)),
    (139, 140, (7, 8), (16, 17), (22, 27), (33, 34), (42, 43)),
    (141, 144, (5, 18), (22, 27), (31, 45)),
    (145, 145, (6, 17), (22, 27), (33, 43)),
    (146, 146, (7, 17), (22, 27), (33, 43)),
    (147, 148, (8, 15), (20, 30), (35, 41)),
    (149, 149, (18, 32)),
    (150, 151, (15, 34)),
    (152, 156, (14, 36)),
)
FLASK = (
    (135, 135, (54, 64)),
    (136, 138, (56, 62)),
    (139, 139, (54, 64)),
    (140, 140, (53, 66)),
    (141, 141, (51, 67)),
    (142, 152, (50, 69)),
    (153, 154, (51, 67)),
    (155, 155, (53, 65)),
    (156, 156, (54, 65)),
)
LEDGER = (
    (139, 139, (238, 254), (261, 277)),
    (140, 140, (235, 256), (259, 279)),
    (141, 141, (233, 280)),
    (142, 142, (233, 281)),
    (143, 143, (232, 283)),
    (144, 145, (232, 284)),
    (146, 146, (231, 284)),
    (147, 148, (230, 284)),
    (149, 151, (229, 283)),
    (152, 152, (228, 283)),
    (153, 155, (228, 282)),
    (156, 156, (226, 282)),
    (157, 157, (226, 281)),
    (158, 159, (226, 280)),
    (160, 160, (227, 280)),
    (161, 161, (249, 258), (271, 280)),
)
BELL = (
    (138, 141, (296, 304)),
    (142, 142, (298, 304)),
    (143, 143, (298, 303)),
    (144, 144, (294, 306)),
    (145, 145, (292, 308)),
    (146, 146, (291, 309)),
    (147, 147, (290, 309)),
    (148, 148, (290, 310)),
    (149, 152, (289, 311)),
    (153, 158, (287, 313)),
)


def lift_prop(c: PixelCanvas, source: Image.Image, lift: int, bands: tuple, behind=None) -> None:
    mask = Image.new("1", source.size)
    if behind is not None:
        colors = {"#": EDGE, "+": PLANK, "=": WOOD}
        x0, y0, rows = behind
        for y, row in enumerate(rows, y0):
            for x, key in enumerate(row, x0):
                if key != ".":
                    c.dot(x, y, colors[key])
                    mask.putpixel((x, y), 1)
    draw = ImageDraw.Draw(mask)
    for top, bottom, *runs in bands:
        for left, right in runs:
            draw.rectangle((left, top, right, bottom), fill=1)
    c.image.paste(source, (0, -lift), mask)


def empty_frame(c: PixelCanvas, x: int, y: int) -> None:
    right, bottom = x + FRAME_SIZE[0] - 1, y + FRAME_SIZE[1] - 1
    c.rect(x, y, right, bottom, EDGE)
    c.rect(x + 1, y + 1, right - 1, bottom - 1, INK)
    # The upper and left rails cast shadows into the opening.
    c.rect(x + 3, y + 4, right - 1, bottom - 1, SHADOW)
    c.hline(x + 5, right - 1, y + 3, SHADOW)
    c.vline(x + 2, y + 6, bottom - 1, SHADOW)
    c.hline(x + 1, right - 1, bottom + 1, PLANK)


def counter(c: PixelCanvas) -> None:
    # The two dark back rows and the uninterrupted glint match v10.
    c.rect(0, COUNTER_Y, 319, 136, INK)
    c.hline(0, 319, 137, PLANK)
    c.rect(0, 138, 319, 149, WOOD)
    c.rect(0, 150, 319, 151, EDGE)
    c.hline(0, 319, 152, INK)
    c.rect(0, 153, 319, 179, WOOD)
    # Center a narrow upright in each gap, including the two end margins.
    for x in range(GAP // 2, c.WIDTH, GAP + FRAME_SIZE[0]):
        c.rect(x - 3, 153, x - 2, 179, EDGE)
        c.vline(x - 1, 153, 179, PLANK)
        c.rect(x + 2, 153, x + 3, 179, EDGE)
    for x, y in FRAMES:
        empty_frame(c, x, y)


def main() -> None:
    source = read_cells("shop_2_v10.png")
    canvas = PixelCanvas(PALETTE, WOOD)
    canvas.image.paste(source)
    counter(canvas)
    lift_prop(canvas, source, 10, BALANCE, BEHIND_BALANCE)
    lift_prop(canvas, source, 10, FLASK, BEHIND_FLASK)
    lift_prop(canvas, source, 13, LEDGER)
    lift_prop(canvas, source, 13, BELL)
    canvas.save(BACKGROUND)


if __name__ == "__main__":
    main()
