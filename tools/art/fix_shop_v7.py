"""Finish the v7 shop sample on its 320x180 pixel grid.

The grid detector mistakes the full-size raw's horizontal rails for four rows.
To reproduce shop_2_v7_quantized.png, use a temporary 1376x774 NEAREST copy
of shop_2_v7_raw.png as the input to quantize_to_palette.py with
--detect-grid --despeckle --hue-weight 1.35. Keep the original raw intact.
"""

from itertools import groupby

from PIL import Image, ImageChops

if __package__:
    from .palette import ROOT, load_palette, validate_palette
    from .pixel_canvas import PixelCanvas
else:
    from palette import ROOT, load_palette, validate_palette
    from pixel_canvas import PixelCanvas


SAMPLES = ROOT / "art" / "samples" / "workshop_bg"
PALETTE = load_palette()
COPPER, CREAM, HIGHLIGHT, WOOD, EDGE, SHADOW = PALETTE[1:7]
AMBER = PALETTE[9]
GLASS, INK, WALL, PLANK = (PALETTE[i] for i in (22, 25, 30, 31))
FLOOR_Y = 125
COUNTER_Y = 135


def read_cells(name: str) -> Image.Image:
    with Image.open(SAMPLES / name) as image:
        validate_palette(image, PALETTE)
        if image.size != (640, 360):
            raise ValueError(f"{name}: expected 640x360")
        rgb = image.convert("RGB")
    cells = rgb.resize((320, 180), Image.Resampling.NEAREST)
    enlarged = cells.resize(rgb.size, Image.Resampling.NEAREST)
    if ImageChops.difference(rgb, enlarged).getbbox():
        raise ValueError(f"{name}: expected uniform 2x2 pixels")
    return cells


def find_structure(source: Image.Image) -> tuple[int, tuple[int, int], tuple[int, int]]:
    """Above the handle the peach gaps separate the door from the two posts."""
    spans = []
    for solid, group in groupby(range(98, 225), key=lambda x: source.getpixel((x, 78)) != WALL):
        if solid:
            xs = list(group)
            spans.append((xs[0], xs[-1]))
    if len(spans) != 3:
        raise ValueError("Cannot locate the v7 door between the posts")
    left, door, right = spans
    axis = (door[0] + door[1]) // 2
    # Keep the inner edges and use the narrower post to avoid covering the wall.
    gap = min(axis - left[1], right[0] - axis)
    outer = gap + min(left[1] - left[0], right[1] - right[0])
    return axis, (axis - outer, axis - gap), (axis + gap, axis + outer)


def wall_and_posts(c: PixelCanvas, left: tuple[int, int], right: tuple[int, int]) -> None:
    # Exposed plaster only. Retain the generated staircase of the sunbeams.
    for x0, y0, x1, y1 in [(0, 0, 106, 40), (0, 41, 34, 91), (35, 90, 97, 91)]:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if c.image.getpixel((x, y)) not in (CREAM, WALL):
                    c.dot(x, y, WALL)
    c.rect(98, 0, 125, 96, WALL)
    c.rect(118, 0, 198, 18, WALL)
    c.rect(191, 0, 224, 96, WALL)
    c.rect(211, 0, 319, 40, WALL)
    c.rect(288, 41, 319, 96, WALL)
    c.rect(0, 92, 97, 96, WALL)

    # Rail, panel grooves and skirting behind the display cases.
    for x0, x1 in [(0, 31), (100, 125), (191, 221), (290, 319)]:
        c.rect(x0, 97, x1, 124, WOOD)
        c.hline(x0, x1, 97, EDGE)
        c.rect(x0, 101, x1, 102, EDGE)
        c.rect(x0, 123, x1, 124, EDGE)
    for x in (2, 10, 18, 26, 102, 122, 194, 216, 293, 301, 309, 317):
        c.vline(x, 103, 122, EDGE)
    for x0, x1 in (left, right):
        c.rect(x0, 0, x1, 124, EDGE)
        c.rect(x0 + 2, 0, x1 - 2, 122, WOOD)


def door(c: PixelCanvas, axis: int) -> None:
    # Match the midground outline of v6 without changing the arch or plaque shape.
    for y in range(19, 62):
        for x in range(axis - 32, axis + 33):
            color = c.image.getpixel((x, y))
            if color == SHADOW:
                c.dot(x, y, EDGE)
            elif color in (PLANK, HIGHLIGHT):
                c.dot(x, y, WALL)
    for x in (axis - 32, axis - 24, axis + 23, axis + 31):
        c.rect(x, 62, x + 1, 125, EDGE)
    c.rect(axis - 18, 116, axis - 17, 123, EDGE)
    c.rect(axis - 32, 124, axis + 32, 125, EDGE)


def window(c: PixelCanvas, x: int, mullion: int) -> None:
    """Only touch the stiles, rails and sill, leaving the four views in place."""
    c.rect(x, 41, x + 62, 47, EDGE)
    c.rect(x + 1, 41, x + 61, 45, WOOD)
    for start in (x + 2, x + 55):
        c.rect(start, 48, start + 5, 84, EDGE)
    c.rect(x + 3, 48, x + 5, 84, WOOD)
    c.rect(x + 57, 48, x + 59, 84, WOOD)
    c.rect(x + 8, 65, x + 54, 66, WOOD)
    c.hline(x + 8, x + 54, 67, EDGE)
    c.rect(mullion, 48, mullion + 3, 84, EDGE)
    c.rect(mullion, 49, mullion + 2, 83, WOOD)
    c.rect(x, 85, x + 62, 89, EDGE)
    c.hline(x + 8, x + 54, 85, HIGHLIGHT)
    c.rect(x + 2, 86, x + 60, 88, WOOD)


def case_frame(c: PixelCanvas, x: int, depth: int) -> None:
    """The glass fronts are parallel. Only their inner sides recede toward the door."""
    end = x + 69
    side = end if depth > 0 else x + depth
    c.rect(side, 94, side + 3, 124, EDGE)
    c.rect(side + 1, 99, side + 2, 116, GLASS)
    c.rect(x + depth, 92, end + depth, 96, EDGE)
    c.hline(x + depth + 2, end + depth - 2, 93, HIGHLIGHT)
    c.rect(x, 94, end, 98, EDGE)
    c.hline(x + 1, end - 1, 94, HIGHLIGHT)
    c.rect(x + 1, 95, end - 1, 96, WOOD)
    for start in (x + 1, end - 6):
        c.rect(start, 99, start + 5, 119, EDGE)
        c.rect(start + 2, 100, start + 3, 118, WOOD)
    c.rect(x, 119, end, 125, EDGE)
    c.hline(x + 1, end - 1, 120, HIGHLIGHT)
    c.rect(x + 1, 121, end - 1, 123, WOOD)
    for foot in (x + 1, end - 8):
        c.rect(foot, 126, foot + 7, 129, EDGE)
        c.rect(foot + 2, 126, foot + 5, 127, WOOD)


def display_cases(c: PixelCanvas) -> None:
    case_frame(c, 30, 3)
    case_frame(c, 222, -3)
    # Quantization turned the yellow potion orange. Restore the selected left
    # display from v6, whose glass pane is aligned to the very same cells.
    original = read_cells("shop_2_v6.png")
    c.image.paste(original.crop((37, 99, 93, 119)), (37, 99))
    # The square flask lost its left glass edge in quantization.
    c.vline(247, 108, 117, CREAM)


def floor(c: PixelCanvas, axis: int) -> None:
    """Widen boards slightly toward the viewer. Keep each board a single color."""
    tones = (PLANK, WOOD, PLANK, PLANK, WOOD, PLANK, WOOD)
    seams = []
    for n in range(-11, 13):
        back = round(axis + (n - 0.5) * 14.5)
        front = round(axis + (n - 0.5) * 15.5)
        seams.append(((back, FLOOR_Y), (front, COUNTER_Y - 1)))
    for n, (left, right) in enumerate(zip(seams, seams[1:]), start=-11):
        c.poly(tones[n % len(tones)], left[0], right[0], right[1], left[1])
    # Stroke after filling so even the shallowest diagonals remain connected.
    for back, front in seams:
        c.line(EDGE, back, front)


def left_props(c: PixelCanvas, source: Image.Image) -> None:
    """Move the balance and flask together so the cork clears the new rim."""
    lift = 4
    for start, stop, top, shade in ((5, 46, 126, AMBER), (50, 70, 135, WOOD)):
        for y in range(top, 161):
            xs = range(start, stop)
            if y <= 136:
                # Above the worktop the closed outlines exclude the old floor.
                outline = [x for x in xs if source.getpixel((x, y)) == INK]
                if not outline:
                    raise ValueError(f"Missing v7 foreground outline at row {y}")
                xs = range(outline[0], outline[-1] + 1)
            for x in xs:
                color = source.getpixel((x, y))
                if color == WOOD:
                    continue
                if color == COPPER and y - lift < COUNTER_Y:
                    color = shade
                c.dot(x, y - lift, color)


def counter(c: PixelCanvas, source: Image.Image) -> None:
    # Preserve the generated wood, ledger and bell. Clear the old left props.
    c.rect(5, COUNTER_Y, 69, 160, WOOD)
    c.rect(0, COUNTER_Y, 319, COUNTER_Y + 1, INK)
    left_props(c, source)
    c.vline(164, 157, 160, COPPER)
    c.hline(0, 319, 168, INK)
    c.vline(174, 169, 179, EDGE)


def main() -> None:
    source = read_cells("shop_2_v7_quantized.png")
    axis, left, right = find_structure(source)
    canvas = PixelCanvas(PALETTE, WALL)
    canvas.image.paste(source)
    # Paint the floor behind the threshold, feet and foreground silhouettes.
    floor(canvas, axis)
    wall_and_posts(canvas, left, right)
    door(canvas, axis)
    window(canvas, 35, 66)
    window(canvas, 225, 254)
    display_cases(canvas)
    counter(canvas, source)
    # PixelCanvas.save enlarges with NEAREST and validates before writing.
    canvas.save(SAMPLES / "shop_2_v7.png")
    print(f"Door x={axis}, posts x={left} / {right}, counter y={COUNTER_Y}..179")


if __name__ == "__main__":
    main()
