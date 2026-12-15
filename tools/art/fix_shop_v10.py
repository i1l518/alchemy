"""Restore the v8 counter while keeping the v9 plants and floor."""

from PIL import Image

if __package__:
    from .fix_shop_v7 import COUNTER_Y, PALETTE, SAMPLES, read_cells
    from .palette import validate_palette
else:
    from fix_shop_v7 import COUNTER_Y, PALETTE, SAMPLES, read_cells
    from palette import validate_palette


def main() -> None:
    cells = read_cells("shop_2_v9.png")
    v8 = read_cells("shop_2_v8.png")
    # Rows 135–179 on the dot grid are rows 270–359 in the PNG.
    counter = (0, COUNTER_Y, cells.width, cells.height)
    cells.paste(v8.crop(counter), counter)

    output = cells.resize((640, 360), Image.Resampling.NEAREST)
    validate_palette(output, PALETTE)
    output.save(SAMPLES / "shop_2_v10.png", format="PNG")


if __name__ == "__main__":
    main()
