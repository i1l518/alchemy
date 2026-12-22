"""Redraw seven portraits so that no hands are visible.

Run py -3.14 -B tools/art/gen_customers_set_v3.py with Pillow installed.
Heads come unchanged from v2. Only art/candidates/customers_set_v3 is written.
"""

from PIL import Image

if __package__:
    from . import gen_customers_set_v1 as v1, gen_customers_set_v2 as v2
    from .customers_set_v3 import outfits
else:
    import gen_customers_set_v1 as v1
    import gen_customers_set_v2 as v2
    from customers_set_v3 import outfits


OUT = v2.OUT.with_name("customers_set_v3")
NAMES = ("woodcutter", "porter", "herbalist", "merchant", "student", "request_father",
         "request_cat_owner")


def old_rows(name, palette):
    with Image.open(v2.OUT / f"{name}.png") as im:
        v1.validate(im, palette)
        return v2.swatch_rows(im, palette)


def head_cells(name):
    """Cells of the v1 face layer. The woodcutter has no layers, so use rows."""
    if name == "woodcutter":
        beard = {30: (14, 33), 31: (14, 33), 32: (17, 30), 33: (18, 29),
                 34: (20, 26), 35: (20, 26)}
        return {(x, y) for y in range(30) for x in range(48)} | {
            (x, y) for y, (a, b) in beard.items() for x in range(a, b+1)}
    mask = v1.Grid()
    getattr(v1.faces, name)(mask)
    return {(i % 48, i // 48) for i, c in enumerate(mask.image.tobytes()) if c != ord(".")}


def compose(name, draw, rows):
    grid = v1.Grid()
    if name == "woodcutter":
        grid.put(0, 0, *rows[:30])
    elif hasattr(v1.backs, name):
        getattr(v1.backs, name)(grid)
    draw(grid)
    cells = head_cells(name)
    for x, y in cells:
        if rows[y][x] != ".":
            grid.put(x, y, rows[y][x])
    return grid


def sheet(frames, columns):
    w, h = v1.SIZE
    result = Image.new("RGBA", (columns*w, -(-len(frames)//columns)*h))
    for i, im in enumerate(frames):
        result.paste(im, (i % columns * w, i // columns * h))
    return result


def main():
    palette = v1.load_palette()

    def render(grid):
        return grid.rgba(palette).resize(v1.SIZE, v1.NEAREST)

    images = {n: render(compose(n, getattr(outfits, n), old_rows(n, palette)))
              for n in NAMES}
    for im in images.values():
        v1.validate(im, palette)
        v1.face_x(im, palette)
    before = []
    for name in NAMES:
        with Image.open(v2.OUT / f"{name}.png") as im:
            before.append(im.copy())
    images["preview"] = sheet(before + list(images.values()), len(NAMES))
    OUT.mkdir(parents=True, exist_ok=True)
    for name, im in images.items():
        path = OUT / f"{name}.png"
        im.save(path)
        print(path.relative_to(OUT.parent), im.size)


if __name__ == "__main__":
    main()
