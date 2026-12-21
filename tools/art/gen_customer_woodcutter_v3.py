"""Build the jige portraits directly on the original 48 x 64 dot grid."""
from PIL import Image

if __package__:
    from .palette import ROOT, load_palette
else:
    from palette import ROOT, load_palette

SOURCE = ROOT / "art/candidates/customer_woodcutter_v2"
OUT = ROOT / "art/candidates/customer_woodcutter_v3"
PALETTE = load_palette()
COLORS = {str(n): (*PALETTE[n], 255) for n in range(10)}
COLORS.update({"#": COLORS["6"], "h": (*PALETTE[30], 255), ".": (0, 0, 0, 0)})
NEAREST = Image.Resampling.NEAREST


def stamp(grid, x, y, rows, right=False):
    """Coordinates start at the outside of each shoulder. Spaces preserve v2."""
    for j, row in enumerate(rows, y):
        for i, key in enumerate(row, x):
            if key != " ":
                grid.putpixel((47-i if right else i, j), COLORS[key])


def load_and_frame(wide_right):
    grid = Image.new("RGBA", (48, 64))
    # The round ends face the viewer on the side turned forward.
    for index, (x, y, end) in enumerate(((3, 7, 43), (1, 15, 45), (4, 23, 43))):
        for j, (color, inset) in enumerate(zip("514445555", (2, 1, 0, 0, 0, 0, 0, 1, 2))):
            width = end - inset - x - 3
            stamp(grid, x+3, y+j, [color*width + "5"], wide_right)
        stamp(grid, x+7, y+1, [
            "43311133", "44444444", "54555444", "44444455",
            "55444444", "55555555",
        ], wide_right)
        stamp(grid, end-6, y+1, ["11114", "44444", "55544", "44445"], wide_right)
        # Saw cuts, heartwood and an interrupted growth ring.
        cut = [
            "  5555  ", " 533335 ", "53444435", "53433435", "53453435",
            "53433435", "53444445", " 543345 ", "  5555  ",
        ]
        if index == 0:
            cut = ["  555  ", " 53335 ", "5344435", "5343345", "5345345",
                   "5343345", " 54445 ", "  555  "]
        elif index == 1:
            cut[2:6] = ["53344335", "53433435", "53435445", "53433435"]
        # Light on the upper left, even when the load faces right.
        cut[1] = cut[1].replace("33", "h3", 1)
        cut[2] = "5h" + cut[2][2:]
        if wide_right:
            cut = [line[::-1] for line in cut]
        stamp(grid, x, y, cut, wide_right)

    # Tapered hardwood uprights and straw lashings, behind the shoulders.
    for right in (False, True):
        wide = right == wide_right
        start = 7 if wide else 1
        top = 4 if wide else 5
        for j in range(30):
            x = start + (j+1)//(4 if wide else 6)
            wood = "53145" if not right else "54135"
            if j == 0:
                wood = " 555 "
            elif j == 1:
                wood = "533h5" if right else "5h335"
            elif j == 2:
                wood = "54445"
            elif j in (6, 7, 9, 10, 12, 16, 19, 20, 21, 22):
                wood = "53445" if not right else "54435"
            stamp(grid, x, top+j, [wood], right)
        stamp(grid, start+(4 if wide else 2), 23, [
            "    555", "  55hh5", "55h3355", "5h35535", "5553h35", " 533555",
            " 5555",
        ], right)
    return grid


def shoulder(grid, right, wide):
    def paint(x, y, *rows):
        stamp(grid, x, y, rows, right)

    if wide:
        # Clear the axe up to the original hair and ear contour.
        for y in range(30):
            paint(0, y, "."*15)
        paint(8, 31,
              "8777#4455##",
              "8777#4455##",
              "87777#4455#",
              "77777#4455#",
              "77888#4455#",
              "778888#4455",
              "778888#4455",
              "777777#4455",
              "7777777#4455#",
              "7777777#4455#",
              "7777777#4455#",
              "7777777#4455#",
              "7777777#4455#",
              "7788888#4455#",
              "7788888#4455#")
        paint(1, 38, " #777788", " #777788", " #888877", ".#888877",
              ".#888877", ".#888877", "########", "#8888888", "#8888888",
              "#7777777", "#7777777")
        paint(1, 49, "##7777##77777#", ".#######77777#", ".#######77777#",
              ".#######888877", "########888877", "########888877",
              "########888877", ".#######777777", "..############")
        paint(15, 46, "######")
    else:
        # Clear the hanging arm outside the belt, keeping the belt loops.
        for y in range(53, 64):
            paint(0, y, "......." if y >= 59 else "........")
        paint(7, 59, *["#"]*5)
        paint(8, 53, *["#"]*6)
        paint(1, 46, "########", "#8888888", "#8888888", "#7777777",
              "#7777777", "##777777", ".#######")

    # Forearm silhouettes run from the wrist down to the rolled sleeve.
    if wide:
        spans = [(10, 15), (9, 15), (8, 15), (7, 14), (6, 14), (5, 13), (4, 13),
                 (3, 12), (3, 12), (2, 11), (2, 11), (2, 10), (3, 10), (4, 9), (5, 8)]
    else:
        spans = [(5, 10), (4, 10), (4, 9), (3, 9), (3, 9), (2, 9), (2, 9),
                 (2, 9), (2, 9), (2, 9), (2, 9), (2, 8), (3, 8), (4, 7)]
    for y, (a, b) in enumerate(spans, 44):
        paint(a-1, y-1, "#"*(b-a+3))
        paint(a-1, y+1, "#"*(b-a+3))
    for y, (a, b) in enumerate(spans, 44):
        w = b-a+1
        shade = min(w, 2 + max(0, y-(55 if wide else 54)))
        row = list("3"*(w-shade) + "4"*shade)
        if y < 53:
            row[1] = "h"
            if y < 51 and wide:
                row[0] = "h"
        if right:
            row.reverse()
        paint(a-1, y, "#" + "".join(row) + "#")
    if wide:
        paint(0, 56, "..#", "...#", "....#")

    # Thumbs wrap over the strap. The four fingertips turn toward the chest.
    hand = [
        "   ######  ",
        "  #hh3334# ",
        " #h333334# ",
        " #3334555# ",
        "#h33h33334#",
        "#333334555#",
        "#3333h3334#",
        " 333334555#",
        " 33334334# ",
        "  33344##  ",
    ] if not right else [
        "   ######  ",
        "  #4333hh# ",
        " #4333334# ",
        " #4434555# ",
        "#443333hh3#",
        "#443334555#",
        "#4433333h3#",
        " 443334555#",
        " 44334334# ",
        "  43344##  ",
    ]
    paint(10 if wide else 4, 36, *hand)
    if not wide:
        paint(8, 46, "44#" if not right else "34#")
    if wide:
        paint(13, 31, "345" if not right else "543")


def portrait(i):
    with Image.open(SOURCE/f"candidate_{i}.png") as original:
        person = original.convert("RGBA").resize((48, 64), NEAREST)
    wide_right = i % 2 == 0
    shoulder(person, wide_right, True)
    shoulder(person, not wide_right, False)
    return Image.alpha_composite(load_and_frame(wide_right), person)


def validate(image):
    colors = image.getcolors(256)
    if colors is None or {rgba[3] for _, rgba in colors} != {0, 255}:
        raise ValueError("Invalid alpha or color count")
    opaque = {rgba[:3] for _, rgba in colors if rgba[3]}
    if not opaque.issubset(PALETTE):
        raise ValueError(f"Unexpected RGB: {opaque.difference(PALETTE)}")
    reduced = image.resize((image.width//2, image.height//2), NEAREST)
    if reduced.resize(image.size, NEAREST).tobytes() != image.tobytes():
        raise ValueError("Broken 2x2 dot")
    return len(opaque)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    preview = Image.new("RGBA", (576, 128))
    files = {}
    for i in range(1, 7):
        img = portrait(i).resize((96, 128), NEAREST)
        files[f"candidate_{i}.png"] = img
        preview.paste(img, ((i-1)*96, 0))
    files["preview.png"] = preview
    for name, img in files.items():
        n = validate(img)
        img.save(OUT/name)
        with Image.open(OUT/name) as check:
            if check.size != img.size or check.tobytes() != img.tobytes():
                raise ValueError(f"{name} PNG round trip failed")
        print(f"OK  {name:16} {img.width}x{img.height}  palette {n}/32  "
              "off-palette 0  alpha 0/255  2x2 OK")


if __name__ == "__main__":
    main()
