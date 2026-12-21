"""Drawing primitives on the same 48 x 64 grid and swatch keys as woodcutter v4."""

from PIL import Image, ImageDraw

SWATCHES = "012345#789ABCDEFGHIJKLMNOPQRSThu"
WIDTH, HEIGHT = 48, 64

# Highlight, midtone, shade, and crease. Skin patterns are drawn in tan first.
TAN = "h345"
FAIR = "2hu4"
COPPER = "hu45"
DEEP = "u45#"


def skin(tone, *rows):
    table = str.maketrans(TAN, tone)
    return [row.translate(table) for row in rows]


class Grid:
    """Keep one ASCII swatch code per cell until the final RGBA conversion."""

    def __init__(self):
        self.image = Image.new("L", (WIDTH, HEIGHT), ord("."))
        self.draw = ImageDraw.Draw(self.image)

    def put(self, x, y, *rows, flip=False):
        """A space leaves the layer below visible. A dot clears a cell."""
        for j, row in enumerate(rows, y):
            for i, c in enumerate(row, x):
                if c != " ":
                    if not (0 <= i < WIDTH and 0 <= j < HEIGHT):
                        raise ValueError((x, y, row, i, j))
                    self.image.putpixel((WIDTH-1-i if flip else i, j), ord(c))

    def pair(self, x, y, *rows, shade=None):
        """Mirror the shape around x=24, optionally changing its right-side light."""
        self.put(x, y, *rows)
        if shade:
            table = str.maketrans(*shade)
            rows = [row.translate(table) for row in rows]
        self.put(x, y, *rows, flip=True)

    def line(self, color, *points):
        self.draw.line(points, ord(color))

    def box(self, color, x0, y0, x1, y1, edge=None):
        self.draw.rectangle((x0, y0, x1, y1), ord(color), ord(edge) if edge else None)

    def poly(self, color, *points, edge=None):
        self.draw.polygon(points, ord(color), ord(edge) if edge else None)

    def form(self, y, spans, color, edge="#"):
        """Inclusive spans. A single x denotes symmetric limits, x through 47-x."""
        spans = [(s, WIDTH-1-s) if isinstance(s, int) else s for s in spans]
        for i, (a, b) in enumerate(spans):
            self.line(edge, (a, y+i), (b, y+i))
            if 0 < i < len(spans)-1:
                left = max(a+1, spans[i-1][0], spans[i+1][0])
                right = min(b-1, spans[i-1][1], spans[i+1][1])
                if left <= right:
                    self.line(color, (left, y+i), (right, y+i))

    def rgba(self, palette):
        inks = {ord(c): (*rgb, 255) for c, rgb in zip(SWATCHES, palette, strict=True)}
        inks[ord(".")] = (0, 0, 0, 0)
        result = Image.new("RGBA", self.image.size)
        result.putdata([inks[k] for k in self.image.tobytes()])
        return result
