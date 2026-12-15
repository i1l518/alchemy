"""Read the project's swatch strip and check PNGs against it."""

import argparse
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[2]
PALETTE_PATH = ROOT / "endesga-32-1x.png"
RGB = tuple[int, int, int]
Palette = tuple[RGB, ...]


def load_palette(path: Path = PALETTE_PATH) -> Palette:
    """Keep the swatches in their original left-to-right order."""
    with Image.open(path) as strip:
        if strip.size != (32, 1):
            raise ValueError(f"{path}: expected a 32x1 palette strip")
        rgba = strip.convert("RGBA")
        swatches = [rgba.getpixel((x, 0)) for x in range(strip.width)]
    if len(set(swatches)) != 32 or any(a != 255 for _, _, _, a in swatches):
        raise ValueError(f"{path}: expected 32 distinct opaque swatches")
    return tuple(pixel[:3] for pixel in swatches)


def validate_palette(image: Image.Image, palette: Palette) -> None:
    """Reject even one off-palette or non-opaque pixel, including indexed PNGs."""
    allowed = set(palette)
    colors = image.convert("RGBA").getcolors(maxcolors=len(allowed))
    if colors is None:
        raise ValueError(f"more than {len(allowed)} distinct RGBA colors")
    for count, (r, g, b, a) in colors:
        if a != 255 or (r, g, b) not in allowed:
            raise ValueError(
                f"{count} invalid pixel(s) with RGBA {(r, g, b, a)}"
            )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("png", nargs="+", type=Path)
    args = parser.parse_args()
    palette = load_palette()
    for path in args.png:
        try:
            with Image.open(path) as image:
                validate_palette(image, palette)
                print(f"OK  {path}  {image.width}x{image.height}")
        except (OSError, ValueError) as exc:
            parser.error(f"{path}: {exc}")


if __name__ == "__main__":
    main()
