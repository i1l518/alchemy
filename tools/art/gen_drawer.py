"""Draw one reusable pair of counter drawers and preview them on shop_2_v11."""

import json

from PIL import Image, ImageDraw

if __package__:
    from .fix_shop_v7 import PALETTE, read_cells
    from .fix_shop_v11 import BACKGROUND, FRAMES, FRAME_SIZE
    from .palette import ROOT, validate_palette
    from .pixel_canvas import PixelCanvas
else:
    from fix_shop_v7 import PALETTE, read_cells
    from fix_shop_v11 import BACKGROUND, FRAMES, FRAME_SIZE
    from palette import ROOT, validate_palette
    from pixel_canvas import PixelCanvas


OUTPUT = ROOT / "art" / "samples" / "drawer"
REFLECTION, WOOD, EDGE, OUTLINE = PALETTE[3:7]
ORANGE, BRASS, YELLOW = PALETTE[9:12]
LIGHT = PALETTE[31]
COLORS = {
    "#": OUTLINE, "-": EDGE, "=": WOOD, "+": LIGHT, "t": REFLECTION,
    "o": ORANGE, "g": BRASS, "y": YELLOW,
}

# A brass bail with two mounts. The last column and row are cast shadow.
HANDLE = (
    ".####........####..",
    "#yygg#......#yggg#.",
    "#yggo#-.....#gggo#-",
    "#ogo#-......-#goo#-",
    ".##yg#------#go##--",
    "..#yg########go#--.",
    "...#yygggggggo#--..",
    "....#oooooooo#--...",
    ".....########--....",
    "......--------.....",
)

# Each row steps the rails out toward the player. The back tucks under the lip.
RAIL_INSETS = (4, 3, 3, 3, 2, 2, 2, 1, 1, 1, 0, 0)
DEPTH = len(RAIL_INSETS)
PULL = 10
OFFSETS = {"closed": (0, 0), "open": (0, PULL - DEPTH)}


def stamp(image: Image.Image, x: int, y: int, rows: tuple[str, ...]) -> None:
    for dy, row in enumerate(rows):
        for dx, key in enumerate(row):
            if key != ".":
                image.putpixel((x + dx, y + dy), COLORS[key])


def closed_drawer() -> Image.Image:
    w, h = FRAME_SIZE
    face = Image.new("RGBA", (w, h), (*OUTLINE, 0))
    d = ImageDraw.Draw(face)
    # Square-cut board with one cell clipped off each corner.
    d.rectangle((1, 0, w - 2, h - 1), fill=OUTLINE)
    d.rectangle((0, 1, w - 1, h - 2), fill=OUTLINE)
    d.rectangle((1, 1, w - 2, h - 2), fill=EDGE)
    d.rectangle((1, 1, w - 3, h - 3), fill=LIGHT)
    d.rectangle((2, 2, w - 3, h - 3), fill=WOOD)
    stamp(face, 2, 2, (
        "+++++++++...+++",
        "+++............",
        "+..............",
        "+..............",
    ))
    stamp(face, w - 10, h - 5, (
        ".......-",
        "......--",
        "--------",
    ))
    stamp(face, (w - len(HANDLE[0]) + 1) // 2, (h - len(HANDLE)) // 2, HANDLE)
    return face


def open_drawer(face: Image.Image) -> Image.Image:
    w, h = face.size
    tray = Image.new("RGBA", (w, h + DEPTH), (*OUTLINE, 0))
    d = ImageDraw.Draw(tray)
    d.rectangle((0, 2, w - 1, DEPTH), fill=OUTLINE)
    d.rectangle((4, 0, w - 5, 2), fill=OUTLINE)
    d.rectangle((5, 1, w - 6, 2), fill=EDGE)
    # Each row gives the insets of the amber and yellow bands on both sides.
    for y, (amber, yellow) in enumerate((
        (27, None), (19, 32), (14, 26), (12, 21), (10, 19),
        (10, 19), (12, 22), (15, 26), (21, None),
    ), 3):
        d.line((5, y, w - 6, y), fill=REFLECTION)
        d.line((amber, y, w - 1 - amber, y), fill=BRASS)
        if yellow is not None:
            d.line((yellow, y, w - 1 - yellow, y), fill=YELLOW)

    # Two stepped rails flare out toward the player. The right inner wall
    # catches the sun, while the inside of the left rail remains in shadow.
    for y, inset in enumerate(RAIL_INSETS):
        if y == 0:
            left, right = "#######", "#######"
        elif y < 3:
            left, right = "#tt+#--", "--#tt+#"
        else:
            left, right = "#t++#-=", "=+#t+=#"
        stamp(tray, inset, y, (left,))
        stamp(tray, w - inset - len(right), y, (right,))
    tray.alpha_composite(face, (0, DEPTH))
    return tray


def pixels(pair: tuple[int, int]) -> tuple[int, int]:
    return pair[0] * PixelCanvas.SCALE, pair[1] * PixelCanvas.SCALE


def save_sprite(sprite: Image.Image, name: str) -> None:
    png = sprite.resize(pixels(sprite.size), Image.Resampling.NEAREST)
    # Transparent cells carry the outline RGB too, so even those can be checked.
    if any(png.getchannel("A").histogram()[1:255]):
        raise ValueError(f"Partial alpha in {name}")
    validate_palette(png.convert("RGB"), PALETTE)
    png.save(OUTPUT / name, format="PNG")


def preview(background: Image.Image, sprites: dict[str, Image.Image], middle: str) -> Image.Image:
    scene = background.copy()
    for (x, y), state in zip(FRAMES, ("closed", middle, "closed")):
        dx, dy = OFFSETS[state]
        sprite = sprites[state]
        scene.paste(sprite, (x + dx, y + dy), sprite)
    png = scene.resize(pixels(scene.size), Image.Resampling.NEAREST)
    validate_palette(png, PALETTE)
    return png


def main() -> None:
    background = read_cells(BACKGROUND.name)
    closed = closed_drawer()
    sprites = {"closed": closed, "open": open_drawer(closed)}
    layout = {
        "cell_size_px": PixelCanvas.SCALE,
        "canvas_cells": background.size,
        "canvas_px": pixels(background.size),
        "anchor": "frame_top_left",
        "frame_size_cells": FRAME_SIZE,
        "frame_size_px": pixels(FRAME_SIZE),
        "frames": [
            {"id": side, "position_cells": pos, "position_px": pixels(pos)}
            for side, pos in zip(("left", "center", "right"), FRAMES)
        ],
        "sprites": {},
    }
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for state, sprite in sprites.items():
        name = f"drawer_{state}.png"
        save_sprite(sprite, name)
        offset = OFFSETS[state]
        layout["sprites"][state] = {
            "file": name,
            "size_cells": sprite.size, "size_px": pixels(sprite.size),
            "offset_cells": offset, "offset_px": pixels(offset),
        }
    (OUTPUT / "drawer_layout.json").write_text(json.dumps(layout, indent=2) + "\n", encoding="utf-8")

    for state in sprites:
        scene = preview(background, sprites, state)
        scene.save(BACKGROUND.with_name(f"shop_2_v11_preview_{state}.png"), format="PNG")


if __name__ == "__main__":
    main()
