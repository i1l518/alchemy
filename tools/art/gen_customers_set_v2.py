"""Retouch the 13 reference portraits on their original 48 x 64 grids.

Run python -B tools/art/gen_customers_set_v2.py with Pillow installed.
Only art/candidates/customers_set_v2 is written.
"""

from PIL import Image

if __package__:
    from . import gen_customers_set_v1 as v1
else:
    import gen_customers_set_v1 as v1


OUT = v1.OUT.with_name("customers_set_v2")
SOURCES = {"woodcutter": v1.SAMPLE, **{n: v1.OUT / f"{n}.png" for n in v1.CUSTOMERS}}


def swatch_rows(im, palette):
    keys = {(*rgb, 255): k for k, rgb in zip(v1.SWATCHES, palette, strict=True)}
    keys[0, 0, 0, 0] = "."
    dots = im.resize((48, 64), v1.NEAREST)
    return ["".join(keys[dots.getpixel((x, y))] for x in range(48)) for y in range(64)]


def waist(g, name):
    # Continue the existing band under the foreground book or arm.
    if name == "student":
        g.put(19, 61, "5"*10, "5"*10)
    elif name == "request_cat_owner":
        g.put(27, 61, "55")
        g.put(19, 62, "5"*10)
    elif name != "porter":  # The blue sash is already plain.
        g.put(19, 58, "#"*10, "4"*10, "5"*10, "5"*10, "5"*10)


def straps(g, name):
    if name == "woodcutter":
        # Shadow directly under each fist, then light on the left of both straps.
        g.put(12, 46, "#5555#8", "#4555#8", "#4555#7", "#4455#7", "#4455#7", "#4455#7")
        g.put(29, 46, "8#5555#", "8#4555#", "7#4555#", "7#4555#", "7#4555#", "7#4555#")
        g.put(13, 53, "4555")
        g.put(31, 53, "4555")
    elif name == "adventurer":
        # Restore the diagonal sword strap and the two seams behind it.
        g.put(18, 48, "33#3555", "553#355", "4455#45", "44444#4",
              "444444#", "4444444", "5555555")
    elif name == "herbalist":
        g.put(32, 54, "55555", "55555", "45555")  # Pouch flap
    elif name == "porter":
        g.pair(10, 46, "  #55#hh", "  #55#hh", "  #55#hh", "  455#hh", "  455#hh",
               "#44555#h", "#44555#h", "#44555#h", "#44555#", shade=("4", "5"))
    elif name == "blacksmith":
        g.pair(11, 39, "#44555#", "#44555#", " #4455#", "5#4455#",
               "  #455#", "  #455#", "  #455#", shade=("4", "5"))
    elif name == "hunter":
        g.put(16, 49, "EEE#445", "EE#4455", "E#4455#", "#4455#E",
              "4455#EE", "455####", "55#FFFE")
    elif name == "farmer":
        g.pair(12, 43, "GGGGN", "#GGN#", "G###", shade=("G", "N"))
        g.pair(13, 46, "GG")
    elif name == "student":
        g.put(23, 35, "88", "87")  # Red fabric at the bow's square clasp
    elif name == "request_apprentice":
        g.pair(13, 39, "#4455#", "#4455#", " #45#", shade=("4", "5"))


def portrait(name, path, palette):
    with Image.open(path) as original:
        v1.validate(original, palette)
        grid = v1.Grid()
        grid.put(0, 0, *swatch_rows(original, palette))
        waist(grid, name)
        straps(grid, name)
        if name == "request_father":
            # Raise the inner brows, keeping the original eyelids and pupils.
            grid.pair(16, 11, "      #", "    ##5", " 3##553", "3#55333", "3533333")
            grid.put(24, 13, "4")
            grid.put(20, 26, "34####43", "4#3333#4")
        result = grid.rgba(palette).resize(v1.SIZE, v1.NEAREST)
        if result.getchannel("A").tobytes() != original.getchannel("A").tobytes():
            raise ValueError(f"{name}: changed silhouette")
        return result


# Former fasteners on straps, in grid coordinates. Limit each area to its
# fabric, leather, outline and visible background colors. Keep unrelated gold.
# Each entry gives x, y, width, height, swatches and whether to check both sides.
FITTINGS = {
    "woodcutter": (12, 46, 7, 8, "#4578", True),
    "adventurer": (18, 48, 7, 7, "#345", False),
    "herbalist": (32, 54, 5, 3, "45", False),
    "porter": (10, 46, 8, 9, "#345h", True),
    "blacksmith": (11, 39, 7, 7, "#45", True),
    "hunter": (16, 49, 7, 7, "#45EF", False),
    "farmer": (12, 43, 5, 4, "#GN", True),
    "student": (23, 35, 2, 2, "78", False),
    "request_apprentice": (13, 39, 6, 3, "#45", True),
}


def check_buckles(name, im, palette):
    rows = swatch_rows(im, palette)
    # Check the actual visible belt including its outline and any occlusion.
    if name == "porter":
        if set("".join(r[19:29] for r in rows[58:63])) - set("GHN"):
            raise ValueError("porter: interrupted sash")
    else:
        expected = ["#"*10, "4"*10, "5"*10, "5"*10, "5"*10]
        if name == "student":
            expected = expected[3:]
        elif name == "request_cat_owner":
            expected = ["#######555", "5"*10]
        if [r[19:29] for r in rows[63-len(expected):63]] != expected:
            raise ValueError(f"{name}: interrupted belt")
    if name in FITTINGS:
        x, y, w, h, allowed, paired = FITTINGS[name]
        for left in (x, 48-x-w) if paired else (x,):
            patch = "".join(r[left:left+w] for r in rows[y:y+h])
            if set(patch) - set(allowed):
                raise ValueError(f"{name}: unexpected detail at {left}, {y}")


def main():
    palette = v1.load_palette()
    images = {name: portrait(name, path, palette) for name, path in SOURCES.items()}
    frames = list(images.values())
    preview = Image.new("RGBA", v1.SHEET_SIZE)
    for i, im in enumerate(frames):
        preview.paste(im, v1.sheet_position(i))
    images["preview"] = preview

    def check(name, im):
        # v1 checks palette, alpha, exact 2x2 blocks, gaze and every preview tile.
        report = v1.check(f"{name}.png", im, palette, frames)
        if name != "preview":
            check_buckles(name, im, palette)
        return report + "  belt/strap checks OK"

    for name, im in images.items():
        check(name, im)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, im in images.items():
        path = OUT / f"{name}.png"
        im.save(path)
        with Image.open(path) as saved:
            if saved.tobytes() != im.tobytes():
                raise ValueError(f"PNG mismatch: {name}")
            print(check(name, saved))


if __name__ == "__main__":
    main()
