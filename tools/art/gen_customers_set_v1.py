"""Draw twelve 48x64 customer portraits and a two-row contact sheet.

Run python -B tools/art/gen_customers_set_v1.py with Pillow installed.
Only the PNGs in art/candidates/customers_set_v1 are written.
"""

from PIL import Image

if __package__:
    from .customers_set_v1 import backs, clothes, faces
    from .customers_set_v1.grid import Grid, SWATCHES
    from .palette import ROOT, load_palette
else:
    from customers_set_v1 import backs, clothes, faces
    from customers_set_v1.grid import Grid, SWATCHES
    from palette import ROOT, load_palette

SAMPLE = ROOT / "art/samples/customer/woodcutter.png"
OUT = ROOT / "art/candidates/customers_set_v1"
SIZE = (96, 128)
SHEET_SIZE = (7*96, 2*128)
NEAREST = Image.Resampling.NEAREST
CUSTOMERS = (
    "adventurer", "herbalist", "porter", "guard", "blacksmith", "hunter",
    "farmer", "student", "merchant", "request_father", "request_cat_owner",
    "request_apprentice",
)


def portrait(name, palette):
    grid = Grid()
    behind = getattr(backs, name, None)
    if behind:
        behind(grid)
    getattr(clothes, name)(grid)
    getattr(faces, name)(grid)
    return grid.rgba(palette).resize(SIZE, NEAREST)


def validate(im, palette, size=SIZE):
    if im.mode != "RGBA" or im.size != size:
        raise ValueError(f"Expected RGBA {size}, got {im.mode} {im.size}")
    colors = set()
    for _, (r, g, b, a) in im.getcolors(maxcolors=im.width*im.height):
        if a not in (0, 255):
            raise ValueError(f"Partial alpha: {a}")
        if a:
            colors.add((r, g, b))
    outside = colors.difference(palette)
    if outside or not colors or im.getchannel("A").getextrema() != (0, 255):
        raise ValueError(f"Expected opaque palette colors and transparency: {outside}")
    dots = im.resize((im.width//2, im.height//2), NEAREST)
    if dots.resize(im.size, NEAREST).tobytes() != im.tobytes():
        raise ValueError("Broken 2x2 block")
    return len(colors)


def face_x(im, palette):
    """Measure the pupil midpoint from rendered pixels, in grid coordinates."""
    ink = (*palette[SWATCHES.index("P")], 255)
    mids = []
    for y in (17, 18, 19):
        pupils = [x for x in range(48) if im.getpixel((2*x, 2*y)) == ink]
        if len(pupils) != 4 or pupils[1]-pupils[0] != 1 or pupils[3]-pupils[2] != 1:
            raise ValueError(f"Broken pupils at row {y}: {pupils}")
        mids.append((pupils[0] + pupils[-1] + 1)/2)
    if set(mids) != {24}:
        raise ValueError(f"Off-center face: {mids}")
    return mids[0]


def sheet_position(i):
    # Seven portraits above six, with half a frame of margin on each lower side.
    return (i*96, 0) if i < 7 else ((i-7)*96 + 48, 128)


def check(name, im, palette, frames):
    sheet = name == "preview.png"
    count = validate(im, palette, SHEET_SIZE if sheet else SIZE)
    if sheet:
        for i, original in enumerate(frames):
            x, y = sheet_position(i)
            tile = im.crop((x, y, x+96, y+128))
            if tile.tobytes() != original.tobytes():
                raise ValueError(f"Changed frame {i} in preview")
            face_x(tile, palette)
        coords = f"{len(frames)} faces, local x=24"
    else:
        coords = f"face x={face_x(im, palette):g}"
    return (f"{name:25} {im.width}x{im.height}  {count}/32 colors  "
            f"off-palette 0  alpha 0/255  2x2 OK  {coords}")


def main():
    palette = load_palette()
    with Image.open(SAMPLE) as src:
        sample = src.convert("RGBA")
    print(check(SAMPLE.name, sample, palette, []))
    images = {f"{name}.png": portrait(name, palette) for name in CUSTOMERS}
    frames = [sample, *images.values()]
    preview = Image.new("RGBA", SHEET_SIZE)
    for i, im in enumerate(frames):
        preview.paste(im, sheet_position(i))
    images["preview.png"] = preview

    # Check the entire set before writing any PNG, then check the saved bytes.
    for name, im in images.items():
        check(name, im, palette, frames)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, im in images.items():
        im.save(OUT / name)
        with Image.open(OUT / name) as saved:
            if saved.tobytes() != im.tobytes():
                raise ValueError(f"PNG mismatch: {name}")
            print(check(name, saved, palette, frames))


if __name__ == "__main__":
    main()
