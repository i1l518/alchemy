"""Opaque 320x180 pixel art with integer coordinates and inclusive endpoints."""

from pathlib import Path

from PIL import Image, ImageDraw

if __package__:
    from .palette import Palette, RGB, validate_palette
else:
    from palette import Palette, RGB, validate_palette


class PixelCanvas:
    WIDTH, HEIGHT = 320, 180
    SCALE = 2

    def __init__(self, palette: Palette, background: RGB):
        self.palette = palette
        self.image = Image.new("RGB", (self.WIDTH, self.HEIGHT), background)
        self._draw = ImageDraw.Draw(self.image)

    def dot(self, x: int, y: int, color: RGB) -> None:
        self._draw.point((x, y), fill=color)

    def rect(self, x0: int, y0: int, x1: int, y1: int, color: RGB) -> None:
        self._draw.rectangle((x0, y0, x1, y1), fill=color)

    def hline(self, x0: int, x1: int, y: int, color: RGB) -> None:
        self._draw.line((x0, y, x1, y), fill=color)

    def vline(self, x: int, y0: int, y1: int, color: RGB) -> None:
        self._draw.line((x, y0, x, y1), fill=color)

    def line(self, color: RGB, *points: tuple[int, int], width: int = 1) -> None:
        self._draw.line(points, fill=color, width=width)

    def poly(self, color: RGB, *points: tuple[int, int]) -> None:
        self._draw.polygon(points, fill=color)

    def ellipse(self, x0: int, y0: int, x1: int, y1: int, color: RGB) -> None:
        self._draw.ellipse((x0, y0, x1, y1), fill=color)

    def save(self, path: Path) -> None:
        size = (self.WIDTH * self.SCALE, self.HEIGHT * self.SCALE)
        output = self.image.resize(size, Image.Resampling.NEAREST)
        validate_palette(output, self.palette)
        path.parent.mkdir(parents=True, exist_ok=True)
        output.save(path, format="PNG")
