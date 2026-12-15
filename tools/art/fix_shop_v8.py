"""Add the hanging plants and tidy the worktop on the approved v7 grid."""

from PIL import Image

if __package__:
    from .fix_shop_v7 import PALETTE, SAMPLES, read_cells
    from .palette import validate_palette
else:
    from fix_shop_v7 import PALETTE, SAMPLES, read_cells
    from palette import validate_palette


# Swatch positions in endesga-32-1x.png. A dot leaves the cell below intact.
COPPER, WOOD, EDGE, LIGHT = (PALETTE[i] for i in (1, 4, 5, 31))
COLORS = {
    "#": EDGE, "=": WOOD, "+": LIGHT, "t": PALETTE[3],  # wood and twine
    "h": PALETTE[12], "g": PALETTE[13],                  # sunlit leaves
    "d": PALETTE[14], "D": PALETTE[15],                  # foliage shadows
    "w": PALETTE[19], "s": PALETTE[20], "r": PALETTE[28],  # bells and bow
}

BEAM = (
    "#" * 107,
    "#" + "+" * 104 + "##",
    "#+" + "=" * 103 + "##",
    "#+" + "=" * 103 + "##",
    "#+" + "=" * 103 + "##",
    "#+" + "=" * 103 + "##",
    "#" * 107,
)

# The ropes end at y=18, just above the plaque's original top at y=19.
HANGER = (
    ".##.",
    "#t+#",
    "#t+#",
    ".+#.",
    ".+#.",
    ".+#.",
    ".+#.",
    ".+#.",
    ".+#.",
    ".+#.",
)

LEFT_HERBS = (
    "....#....",
    "...#t#...",
    "....t#...",
    "...gtd...",
    "...ggd...",
    "..tttt+..",
    "..++tttt.",
    "..hggd.t.",
    ".hggdgg..",
    ".ggdhggd.",
    "ggdhggdgd",
    "gd.ggd.gd",
    "d.ggdD.gd",
    "..gd.gg.d",
    ".gg..ggd.",
    ".gd..ggd.",
    ".d...gd..",
    ".....d...",
)

RIGHT_HERBS = (
    "....#....",
    "...#t#...",
    "....t#...",
    "...gtg...",
    "...dgg...",
    "..tttt+..",
    ".ttt+++..",
    ".t.dhgg..",
    "..hggggd.",
    ".hggdgggd",
    ".ggDhgdgd",
    "gg.ggg.gd",
    "gd.ggdd.d",
    "g.ghdgg..",
    "d.ggdggd.",
    "..ggd.gd.",
    "..gd...d.",
    "..d......",
)

LILY_OF_THE_VALLEY = (
    ".....rr.rr....",
    "....grrrrrg...",
    "..ggggrgrggg..",
    ".ggdgg..d...g.",
    ".gd.gd..w...g.",
    "gg.gg..wws..d.",
    "gd..d..wws..w.",
    "gd..w..w.w.wws",
    "d..wws.....wws",
    "...wws.....w.w",
    "...w.w........",
)


def stamp(cells: Image.Image, x: int, y: int, rows: tuple[str, ...]) -> None:
    for dy, row in enumerate(rows):
        if len(row) != len(rows[0]):
            raise ValueError(f"Uneven row {dy} in the sprite at {(x, y)}")
        for dx, key in enumerate(row):
            if key != ".":
                cells.putpixel((x + dx, y + dy), COLORS[key])


def worktop(cells: Image.Image) -> None:
    pixels = cells.load()
    # Only the five streaks use copper here. Stop at the ledger's sloped edge.
    for y in range(150, 161):
        for x in range(74, 229):
            if pixels[x, y] == COPPER:
                pixels[x, y] = WOOD
    # The balance and the neck of the flask interrupt the sunlit back edge.
    for start, end in ((0, 7), (42, 55), (63, 319)):
        for x in range(start, end + 1):
            if pixels[x, 137] == WOOD:
                pixels[x, 137] = LIGHT


def main() -> None:
    # read_cells checks opacity, palette and a lossless 2x2 round trip.
    cells = read_cells("shop_2_v7.png")
    stamp(cells, 105, 5, BEAM)
    for x in (138, 170):
        stamp(cells, x, 9, HANGER)
    # The post centers are 46 cells either side of the door axis at x=158.
    for center, bundle in ((112, LEFT_HERBS), (204, RIGHT_HERBS)):
        stamp(cells, center - len(bundle[0]) // 2, 9, bundle)
    stamp(cells, 151, 7, LILY_OF_THE_VALLEY)
    worktop(cells)

    output = cells.resize((640, 360), Image.Resampling.NEAREST)
    validate_palette(output, PALETTE)
    output.save(SAMPLES / "shop_2_v8.png", format="PNG")


if __name__ == "__main__":
    main()
