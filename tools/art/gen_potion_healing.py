"""Draw six 16-dot healing bottles and a comparison strip."""

from PIL import Image

if __package__:
    from .palette import ROOT, Palette, load_palette, validate_palette
else:
    from palette import ROOT, Palette, load_palette, validate_palette


OUTPUT = ROOT / "art" / "candidates" / "potion_healing"
MATERIALS = {
    "#": 25,                         # outline
    "c": 3, "w": 4, "e": 5,         # cork and seams
    "y": 11, "g": 10, "o": 9,       # brass
    "W": 19, "L": 2, "p": 30, "t": 31,  # glass and reflections
}
# Each potion supplies three swatch indices: surface, body, shadow.
HEALING = (29, 8, 7)

BOTTLES = (
    (  # Round flask
        ".....######.....",
        ".....#cccw#.....",
        ".....#cwwe#.....",
        "....#LLpptt#....",
        ".....#Lppt#.....",
        "....#LLpppt#....",
        "..##LLLppppt##..",
        "..#++++++++++#..",
        ".#++WWrrrrrr+s#.",
        ".#+WWrrrrrrrrs#.",
        ".#+Wrrrrrrrrrs#.",
        ".#+rrrrrrrrrss#.",
        "..#+rrrrrrrss#..",
        "...#+rrrrrss#...",
        "....#++++ss#....",
        ".....######.....",
    ),
    (  # Square apothecary bottle
        "....########....",
        "....#ccccww#....",
        "....#cwwwwe#....",
        "...#yygggggo#...",
        "....#eeeeee#....",
        "....#LLpppt#....",
        "..##LLLppppt##..",
        ".#LWLLpppppptt#.",
        ".#W++++++++++t#.",
        ".#+WWrrrrrrrss#.",
        ".#+Wrrrrrrrrss#.",
        ".#+rrrrrrrrrss#.",
        ".#+rrrrrrrrrss#.",
        ".#+rrrrrrrrsss#.",
        ".#t++++++++sst#.",
        "..############..",
    ),
    (  # Long-necked conical flask
        ".....######.....",
        ".....#ccww#.....",
        ".....#ewwe#.....",
        "....#WLpppt#....",
        ".....#yggg#.....",
        ".....#WLpt#.....",
        "....#LLpppt#....",
        "....#Lppppt#....",
        "...#L++++++t#...",
        "...#+WWrrrrs#...",
        "..#+WWrrrrrss#..",
        "..#+Wrrrrrrrs#..",
        ".#+rrrrrrrrrss#.",
        ".#+rrrrrrrrsss#.",
        ".#t+++++++++st#.",
        "..############..",
    ),
    (  # Heart-shaped flask
        ".....######.....",
        ".....#cccw#.....",
        ".....#wwwe#.....",
        "..###yygggo###..",
        ".#LLL#Lppt#ppt#.",
        "#LLWLL#pp#ppppt#",
        "#LWWLLppppppppt#",
        "#LWW++++++++++t#",
        "#++rrrrrrrrrrss#",
        ".#+rrrrrrrrrss#.",
        "..#+rrrrrrrss#..",
        "...#+rrrrrss#...",
        "....#+rrrss#....",
        ".....#+rss#.....",
        "......#+s#......",
        ".......##.......",
    ),
    (  # Faceted vial with a brass foot
        "......####......",
        ".....#yygg#.....",
        ".....#ggoo#.....",
        "....#WLLppt#....",
        ".....#Lppt#.....",
        "....#LLpppt#....",
        "...#LWLppptt#...",
        "...#L++++++t#...",
        "...#+W+rrrss#...",
        "...#+W+rrrss#...",
        "...#+r+rrrss#...",
        "...#+r+rrrss#...",
        "...#+rrrrsss#...",
        "....#+rrrss#....",
        "....#yggggo#....",
        ".....######.....",
    ),
    (  # Wide bottle with a hanging brass seal
        "................",
        "................",
        "...##########...",
        "...#cccccwww#...",
        "..#LLLppppptt#..",
        "..#yyggggggoo#..",
        "...#eeeeeeee#...",
        "..#LLLppp##pt#..",
        ".#L+++++#yg#+t#.",
        "#L+WWrrr#go#rst#",
        "#++Wrrrrr##rrss#",
        "#+rrrrrrrrrrrss#",
        "#+rrrrrrrrrrsss#",
        ".#+rrrrrrrrsss#.",
        "..#++++++++ss#..",
        "...##########...",
    ),
)


def draw_bottle(rows: tuple[str, ...], palette: Palette,
                liquid: tuple[int, int, int]) -> Image.Image:
    if len(rows) != 16 or any(len(row) != 16 for row in rows):
        raise ValueError("Expected a 16x16 bottle")
    inks = MATERIALS | dict(zip("+rs", liquid))
    grid = Image.new("RGBA", (16, 16))
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key != ".":
                grid.putpixel((x, y), (*palette[inks[key]], 255))
    return grid.resize((32, 32), Image.Resampling.NEAREST)


def save_checked(image: Image.Image, name: str, palette: Palette) -> None:
    # validate_palette expects an opaque image. Replace only fully clear
    # pixels on a scratch copy, leaving any invalid partial alpha intact.
    opaque = image.copy()
    clear = image.getchannel("A").point(lambda a: 255 if a == 0 else 0)
    opaque.paste((*palette[0], 255), mask=clear)
    validate_palette(opaque, palette)
    image.save(OUTPUT / name)
    print(f"OK  {name}  {image.width}x{image.height}  palette OK  alpha 0/255")


def main() -> None:
    palette = load_palette()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    strip = Image.new("RGBA", (40 * len(BOTTLES), 40))
    for i, rows in enumerate(BOTTLES):
        icon = draw_bottle(rows, palette, HEALING)
        save_checked(icon, f"candidate_{i + 1}.png", palette)
        strip.paste(icon, (40 * i + 4, 4))
    preview = strip.resize((strip.width * 4, strip.height * 4), Image.Resampling.NEAREST)
    save_checked(preview, "preview.png", palette)


if __name__ == "__main__":
    main()
