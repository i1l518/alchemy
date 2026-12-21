"""Recenter the six v3 portraits on the 48 x 64 grid."""
from PIL import Image

if __package__:
    from .palette import ROOT, load_palette
    from .gen_customer_woodcutter_v3 import validate
else:
    from palette import ROOT, load_palette
    from gen_customer_woodcutter_v3 import validate


SRC = ROOT / "art/candidates/customer_woodcutter_v3"
OUT = ROOT / "art/candidates/customer_woodcutter_v4"
KEYS = "012345#789ABCDEFGHIJKLMNOPQRSThu"
INK = {k: (*rgb, 255) for k, rgb in zip(KEYS, load_palette(), strict=True)}
INK["."] = (0, 0, 0, 0)
KEY = {rgba: k for k, rgba in INK.items()}
NEAREST = Image.Resampling.NEAREST


def read_grid(im):
    small = im.convert("RGBA").resize((48, 64), NEAREST)
    return ["".join(KEY[small.getpixel((x, y))] for x in range(48)) for y in range(64)]


def put(grid, x, y, row):
    for i, k in enumerate(row, x):
        if k != " ":
            grid[y][i] = k


def pair(grid, x, y, left, right=None):
    # Both strings run from the outside in.
    right = left if right is None else right
    put(grid, x, y, left)
    put(grid, 48-x-len(right), y, right[::-1])


def load_frame(grid):
    # Keep the rings and bark muted. The light still comes from screen left
    # on both sets of cut ends and both poles.
    for x, y, cut in [
        (1, 7, ["  555  ", " 5h335 ", "5h44435", "5343345", "5345345",
                "5343345", " 54445 ", "  555  "]),
        (1, 15, ["  5555  ", " 5h3335 ", "5h344335", "53433435", "53435445",
                 "53433435", "53444445", " 543345 ", "  5555  "]),
        (2, 23, ["  5555  ", " 5h3335 ", "5h444435", "53433435", "53453435",
                 "53433435", "53444445", " 543345 ", "  5555  "]),
    ]:
        for j, ring in enumerate(cut):
            put(grid, x+4, y+j, "514445555"[j] * (48-2*(x+4)))
            pair(grid, x, y+j, ring, ring[::-1])
    for j in range(28):
        x = 6 + (j+1)//6
        wood = {0: " 555 ", 1: "5h335", 2: "54445"}.get(
            j, "53445" if j in (6, 7, 9, 10, 12, 16, 19, 20, 21, 22) else "53145")
        pair(grid, x, 4+j, wood, wood[::-1])
    for y, rope in enumerate(["    555", "  55hh5", "55h3355", "5h35535",
                              "5553h35", " 533555", " 5555"], 23):
        pair(grid, 7, y, rope, rope.replace("h", "3"))


def torso(grid, src):
    # Half-width shirt, collar, neck and braces. Spaces leave the logs visible.
    rows = [
        "           #############",  # 29
        "       ####3455##7777#55",
        "     ##88#3455##778#5555",
        "    #8887#4455##888#5444",
        "   #88877#4455##7787#444",
        "   #887777#4455##7788#44",
        "  #8887888#4455##77888#4",
        "  #8877888#4455###78777#",
        " #88877888#4455###88877#",
        " #77788777#4455##7#7###7",
        " #77788777#4455#####888#",
        " #88877778#4455####7777#",
        " #88877778#4455####7777#",
        " #88877778#4455####7777#",
        " #88877778#4455####7777#",
        " ##########4455###78888#",
        " #88888888#44555##78888#",
        " #88888888#########8888#",
        " #77777777##BBAAAA#8888#",
        " #77777777##55555A#7777#",
        " ##7777777##55A55A#7777#",
        "  ##########AAAAAA#7777#",
        "  #77777777########7777#",
        "  #777777777#4555#78888#",
        "  #888877777#4A55#78888#",
        "  #888877777#4555#78888#",
        "  #888877777#5555#78888#",
        "   #77777777#4455##7777#",
        "    #########4455#######",
    ]
    for y, row in enumerate(rows, 29):
        if len(row) != 24:
            raise ValueError((y, row))
        dark = row.replace("3455", "5544").replace("4455", "5544")
        dark = dark.replace("4555", "5554").replace("BBAAAA", "AAAAAA")
        pair(grid, 0, y, row, dark)
    for y in (40, 46, 52):
        put(grid, 23, y, "23")
    buckle = int(center(src[62], "A"))
    for y in range(58, 64):
        edge = "#" if y in (58, 63) else "5"
        put(grid, 8, y, "#" + edge + src[y][buckle-14:buckle+14] + edge + "#")


def arms(grid, src):
    # Trace the original forearm with an intermediate reach on both sides.
    spans = [(7, 12), (6, 12), (6, 11), (5, 11), (4, 11), (4, 10),
             (3, 10), (3, 10), (2, 10), (2, 9), (2, 9), (2, 9),
             (3, 9), (4, 8), (5, 7)]
    pair(grid, 7, 43, "######")
    pair(grid, 5, 59, "###")
    for y, (a, b) in enumerate(spans, 44):
        w = b-a+1
        shade = min(w, 2+max(0, y-55))
        skin = "3"*(w-shade) + "4"*shade
        left = "hh"+skin[2:] if y < 50 else "3h"+skin[2:] if y < 53 else skin
        right = (skin[0]+"h"+skin[2:] if y < 52 else skin)[::-1]
        pair(grid, a-1, y, "#" + left + "#", "#" + right + "#")
    # Both v3 hand silhouettes match. Preserve each hand's lighting and fingers.
    lx, rx = (10, 33) if src[17].index("P") > 18 else (4, 27)
    for y, (a, b) in enumerate([(3, 9), (2, 10), (1, 10), (1, 10), (0, 11),
                               (0, 11), (0, 11), (1, 11), (1, 10), (2, 9)], 36):
        pair(grid, 7+a, y, src[y][lx:lx+11][a:b], src[y][rx:rx+11][::-1][a:b])


# Below the ears the original dark outline merges with the shoulders.
# Left/right distances from the eye midpoint delimit each chin from row 29.
CHINS = {
    1: [(11, 11), (10, 10), (9, 8), (8, 7), (6, 6), (4, 3), (3, 2)],
    2: [(9, 9), (8, 8), (7, 6), (4, 4)],
    3: [(11, 11), (10, 11), (9, 10), (8, 9), (8, 7), (7, 6), (5, 4), (3, 3)],
    4: [(7, 7), (6, 6), (5, 5)],
    5: [(9, 9), (8, 8), (7, 7), (5, 6), (5, 5)],
    6: [(12, 11), (11, 10), (10, 9), (9, 8), (8, 7), (7, 6), (6, 4), (3, 3)],
}


def center(row, key):
    return (row.index(key) + row.rindex(key) + 1) / 2


def head(grid, src, i):
    axis = int(center(src[17], "P"))
    for y, row in enumerate(src[:29]):
        if "#" in row:
            a, b = row.index("#"), row.rindex("#")+1
            put(grid, 24-axis+a, y, row[a:b])
    for y, (l, r) in enumerate(CHINS[i], 29):
        put(grid, 24-l, y, src[y][axis-l:axis+r])

    # Level brows sit one dot above the eyelids. Retain the hair swatches.
    brows = {
        1: ["3333333333333344", "3#####3333#####4", "#50005333355555#"],
        2: ["4433333333333344", "3#####3333#####4", "5555553333555555"],
        3: ["3333333333333334", "3#####3333#####4", "LKKKLL3333KLLLMM"],
        4: ["3333333333333334", "3#####3333#####4", "1AA1053333011110"],
        5: ["5444333333334445", "######3333######", "#NNOOO4334OOOOO#"],
        6: ["#44333333333344#", "######3333######", "#55005433455555#"],
    }
    for y, row in enumerate(brows[i], 13):
        put(grid, 16, y, row)
    if i in (1, 2, 3, 4):
        put(grid, 17, 16, "45554333345554")

    # Closed lips, or just the shadow of the moustache on the beard.
    mouths = {
        1: (25, ["000055##550000", "55554433445555", "##055####550##"]),
        2: (25, ["5###443344###5", "55543333334555", "5555######5555",
                 "55555444455555", "55555555555555"]),
        3: (25, ["KKLLLL#LLLLLML", "LLMMM4433MMMLL", "LLLML####LMLLM",
                 "##LLLLKKLLLL##"]),
        4: (24, ["33333333333334", "33333333333334", "3334######4334",
                 "33333333333344", "43333444433444"]),
        5: (26, ["OOOOOO##OOOOOO", "OOOO##44##OOOO", "##4333333344##",
                 "33334####43344", "43333344333444"]),
        6: (25, ["005555##555500", "55555433455555", "####4####4####",
                 "MLLMMLLLMMM555"]),
    }
    start, rows = mouths[i]
    for y, row in enumerate(rows, start):
        put(grid, 17, y, row)


def portrait(i):
    with Image.open(SRC / f"candidate_{i}.png") as im:
        src = read_grid(im)
    grid = [list("."*48) for _ in range(64)]
    load_frame(grid)
    torso(grid, src)
    arms(grid, src)
    head(grid, src, i)
    small = Image.new("RGBA", (48, 64))
    small.putdata([INK[k] for row in grid for k in row])
    return small.resize((96, 128), NEAREST)


def axes(im):
    rows = read_grid(im)
    face = [center(rows[y], "P") for y in (17, 18)]
    buttons = [rows[y].index("23")+1 for y in (40, 46, 52)]
    buckle = center(rows[62], "A")
    placket = rows[54].index("##", 20)+1
    if set(face + buttons + [buckle, placket]) != {24}:
        raise ValueError((face, buttons, buckle, placket))
    return face[0], buckle


def main():
    images = {f"candidate_{i}.png": portrait(i) for i in range(1, 7)}
    preview = Image.new("RGBA", (576, 128))
    for i, im in enumerate(images.values()):
        axes(im)
        preview.paste(im, (96*i, 0))
    images["preview.png"] = preview
    for im in images.values():
        validate(im)
    OUT.mkdir(exist_ok=True)
    for name, im in images.items():
        im.save(OUT / name)
        with Image.open(OUT / name) as saved:
            if saved.size != im.size or saved.tobytes() != im.tobytes():
                raise ValueError(f"PNG mismatch: {name}")
            colors = validate(saved)
            coords = "" if name == "preview.png" else " face x=%g torso x=%g" % axes(saved)
            print(f"{name} {saved.width}x{saved.height} {colors}/32 colors "
                  f"off-palette 0 alpha 0/255 2x2 OK{coords}")


if __name__ == "__main__":
    main()
