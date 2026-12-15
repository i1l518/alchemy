"""Finish the v9 shop from the original v7 cells and v8 beam and worktop."""

from itertools import groupby

from PIL import Image

if __package__:
    from . import fix_shop_v7 as v7, fix_shop_v8 as v8
    from .palette import validate_palette
else:
    import fix_shop_v7 as v7
    import fix_shop_v8 as v8
    from palette import validate_palette


AXIS = 158
SEAMS = (48, 88, 141, 174, 218, 267)

# v8's stamp key: # t + for twine, h g d D for leaves, w s for bells,
# r for ribbon, and . to let the underlying cell show through.
LEFT_HERBS = (
    ".............##",
    "............#tt",
    "...........#t##",
    "..........#t#..",
    "..........#+#..",
    "......d...#t#..",
    "......dg.d#t#..",
    "......dgdgdgD..",
    ".......dghdgD..",
    ".....###dgD##..",
    "....#tt#tttt#..",
    "....#ttt#+++#..",
    "...#t##dgDD#...",
    "...+#.dhggdgd..",
    ".....dhhggDhgd.",
    "....dhhgdghhggD",
    "..ddhggDdgghggD",
    ".dhggDddhggDggD",
    "dhggDdghhgdDdgD",
    "dggD.dhhgdgd.dD",
    "dgD.dhgDdhggd.D",
    "dD.dhggDdgggd..",
    "D..dggD.dgDggd.",
    "..dhgD.dhgDggD.",
    "..dgD.dhggDdgD.",
    "..dD..dhggD.dD.",
    "..D...dhgdD.D..",
    "......dggD.....",
    "......dgD......",
    "......D........",
)

RIGHT_HERBS = (
    "##.............",
    "tt#............",
    "##t#...........",
    "..#t#..........",
    "..#+#..........",
    "..#t#.d........",
    "..#tDgd.d......",
    "...dghdgd......",
    "...Dgggd.......",
    "..##Dgd##......",
    "..#tttt#t#.....",
    "..#+++#tt#.....",
    "...#Dgd##t#....",
    "...dhggd.#+....",
    "..dhhgdgd......",
    ".dhhgDdhggdd...",
    ".dhggdghgDggd..",
    "dhggdghhgdgggd.",
    "dggDghhggDdhggd",
    "dgDdhggDggdDdgD",
    "dD.dggDdhggd.dD",
    "D.dhgD.dhhggd.D",
    "..dggD.ddhggd..",
    "..dgD.dhgDdggD.",
    "..dD.dhggD.dgD.",
    "..D..dhggd..dD.",
    ".....dhggD...D.",
    ".....dggD......",
    "......dgD......",
    "......D........",
)

LILY_OF_THE_VALLEY = (
    "........rr..rr..........",
    "........rgrrgrgggdd.....",
    ".......dgrrrrg..g.gd....",
    "......dhgrggrd..d..gd...",
    ".....dhgrggdrd.wws..d...",
    "....dhhggdhdgd.wws.ggd..",
    "...dhhggddhdgdwwwswg.d..",
    "..dhhggdghwwsdw.w.wg.gd.",
    ".dhhggdgdhwwsd.....d..d.",
    ".dhggddgdwwwsw.....w..g.",
    "dhggddwdhwgwdw....wws.g.",
    "dggd.wwshgggd.....wws.g.",
    "dgd..wwshggd.....wwwswd.",
    "dd..wwwswgd......w.w.wd.",
    "d...wdwgwgd..........gd.",
    ".....dgggd...........w..",
    ".....dggd...........wws.",
    ".....dgd............wws.",
    ".....dd............wwwsw",
    ".....d.............w.w.w",
)


def hanging_plants(cells: Image.Image) -> None:
    v8.stamp(cells, 105, 5, v8.BEAM)
    for x in (138, 170):
        v8.stamp(cells, x, 9, v8.HANGER)
    # The cords hook over the ends of the beam. Both fans clear the posts.
    for center, rows in ((AXIS - 60, LEFT_HERBS), (AXIS + 60, RIGHT_HERBS)):
        v8.stamp(cells, center - len(rows[0]) // 2, 8, rows)
    v8.stamp(cells, AXIS - len(LILY_OF_THE_VALLEY[0]) // 2, 6, LILY_OF_THE_VALLEY)


def alternate_floor(cells: Image.Image) -> None:
    # Recover seams hidden by the threshold, feet, balance and bottle.
    bare = v7.PixelCanvas(v7.PALETTE, v7.WALL)
    v7.floor(bare, AXIS)
    floor, pixels = bare.image.load(), cells.load()
    for y in range(v7.FLOOR_Y, v7.COUNTER_Y):
        runs = groupby(range(cells.width), key=lambda x: floor[x, y] == v8.EDGE)
        boards = [list(xs) for seam, xs in runs if not seam]
        # The leftmost board leaves the frame midway down the floor.
        center = next(i for i, xs in enumerate(boards) if AXIS in xs)
        for i, xs in enumerate(boards):
            tone = (v8.WOOD, v8.LIGHT)[(i - center) % 2]
            for x in xs:
                # The wooden foot insets and cork share a color with the floor.
                if y in (126, 127) and any(a <= x < a + 4 for a in (33, 93, 225, 285)):
                    continue
                if y in (133, 134) and 60 <= x <= 62:
                    continue
                if pixels[x, y] == floor[x, y]:
                    pixels[x, y] = tone


def worktop(cells: Image.Image) -> None:
    v8.worktop(cells)
    pixels = cells.load()
    # Keep the back glint at y=137 and the front lip beginning at y=163.
    for x in SEAMS:
        for y in range(138, 163):
            # The last joint passes behind the book, including its brown ink.
            if x == 267 and 139 <= y <= 160:
                continue
            if pixels[x - 1, y] != v8.WOOD or pixels[x, y] != v8.WOOD:
                raise ValueError(f"Obstructed counter joint at {(x, y)}")
            pixels[x - 1, y] = v8.LIGHT
            pixels[x, y] = v8.EDGE

    # Let a little more light spill over the backs of just two boards.
    for y, start, end in (
        (138, 89, 139), (139, 89, 101), (139, 134, 139),
        (140, 138, 139), (141, 139, 139),
        (138, 175, 216), (139, 175, 194), (140, 175, 178), (141, 175, 176),
    ):
        for x in range(start, end + 1):
            pixels[x, y] = v8.LIGHT


def main() -> None:
    cells = v7.read_cells("shop_2_v7.png")
    hanging_plants(cells)
    alternate_floor(cells)
    worktop(cells)
    output = cells.resize((640, 360), Image.Resampling.NEAREST)
    validate_palette(output, v7.PALETTE)
    output.save(v7.SAMPLES / "shop_2_v9.png", format="PNG")


if __name__ == "__main__":
    main()
