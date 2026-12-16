"""Hand-drawn, unprocessed red herbs for the inventory slot."""

from PIL import Image

if __package__:
    from .palette import ROOT, load_palette, validate_palette
else:
    from palette import ROOT, load_palette, validate_palette


OUTPUT = ROOT / "art" / "candidates" / "ingredient_red_herb"
PALETTE = load_palette()
INK = {
    "#": 25, "k": 6,             # silhouette and inner folds
    "p": 29, "r": 8, "s": 7,    # petals and red foliage
    "L": 12, "g": 13, "d": 14,  # leaves and stems
    "h": 2, "y": 11, "a": 10,   # glints and pollen
}
CLEAR = (*PALETTE[INK["#"]], 0)

HERBS = (
    (  # 1. Three scarlet leaves
        "..........#####.",
        ".###.....#pprr#.",
        ".#pp##..#prrrs#.",
        ".#pprr#.#rrpss#.",
        ".#rrprr#krpss#..",
        "..#rrprskpss#...",
        "..#ssrrkgkk####.",
        "...##ssLkppprrs#",
        ".....#Lgkrrrss#.",
        "....#Lg#ksrrs#..",
        ".###Lg#.#sss#...",
        ".#LLgg#..###....",
        "..#ggg#.........",
        "..#Lg#..........",
        ".#Lg#...........",
        "..##............",
    ),
    (  # 2. Five-petal star
        "......####......",
        ".....#pprr#.....",
        "..###kprrsk###..",
        ".#pprrsrrsrppr#.",
        ".#prrrsyysrrrs#.",
        ".#rrrsyyaasrss#.",
        "..##srraasrs##..",
        "...#prrsprrs#...",
        "...#prskkrrs#...",
        "...#ss#Lg#ss#...",
        "###.###Lg###.###",
        "#LL####Lg####LL#",
        ".#gLLg#Lg#LLgg#.",
        "..#gggdgggggd#..",
        "...####Lg####...",
        ".......##.......",
    ),
    (  # 3. Hanging bell
        "......#####.....",
        "....##LLggg#....",
        "...#Lgdd##Lg#...",
        "..#gLLg#..#Lg#..",
        "..#pppks#..#g#..",
        "..#prrrs#..#g#..",
        ".#prrprs#..#g##.",
        ".#prrrrss#.#gL#.",
        "#prrssrrs#.#gL#.",
        "#rs#ss#rs##LLg#.",
        ".##ya#ya##LLgg#.",
        "..#a##a#.#Lggd#.",
        "...#..#..#ggd#..",
        ".........#Lg#...",
        "........#Lg#....",
        ".........##.....",
    ),
    (  # 4. Flame rosette
        ".......#........",
        "......#p#.......",
        ".....#pr#...##..",
        "..#..#prr#.#p#..",
        ".#p#.#rrs##pr#..",
        ".#pr##rrs#prs#..",
        ".#prrkrrs#rrs#..",
        "..#rrsrrskrs#...",
        "##krrsrsrrss###.",
        "#pprssksrsskpr#.",
        ".#rrrskgksrrs#..",
        "..#sskLLgkss#...",
        "...##ggggd##....",
        ".....#Lgd#......",
        "......#g#.......",
        ".......#........",
    ),
    (  # 5. Ruby buds
        "..........###...",
        ".........#phr#..",
        ".........#prs#..",
        ".....####kgd#...",
        ".....#ppr#g####.",
        ".....#rrsg#phr#.",
        "......#Lgg#rrs#.",
        "..####.#gLLgd#..",
        "..#phr#gL####...",
        "..#rrskg#.#####.",
        "..#dggLg##LLgg#.",
        "...##Lg#LLggd#..",
        "...#Lggggd###...",
        "..#Lg#####......",
        "..#g#...........",
        "...#............",
    ),
    (  # 6. Spiral bloom
        ".......#####....",
        ".....##pprrr##..",
        "....#prrsssrpr#.",
        "...#prskpprssr#.",
        "...#prsrrsrkrs#.",
        "...#rrskssrrrs#.",
        "...#srrrkrrrs#..",
        "....#ssrrsss#...",
        ".###.#ssssk####.",
        ".#Lg##dgg#LLgg#.",
        ".#LLg#LgLLggd#..",
        "..#ggLg#ddd##...",
        "...##Lg####.....",
        "...#Lg#.........",
        "..#gg#..........",
        "...##...........",
    ),
)


def draw(rows: tuple[str, ...]) -> Image.Image:
    if len(rows) != 16 or any(len(row) != 16 for row in rows):
        raise ValueError("Expected a 16x16 grid")
    grid = Image.new("RGBA", (16, 16), CLEAR)
    for y, row in enumerate(rows):
        for x, symbol in enumerate(row):
            if symbol != ".":
                grid.putpixel((x, y), (*PALETTE[INK[symbol]], 255))
    return grid.resize((32, 32), Image.Resampling.NEAREST)


def save_checked(image: Image.Image, name: str) -> None:
    if any(image.getchannel("A").histogram()[1:255]):
        raise ValueError(f"Partial alpha in {name}")
    # Transparent cells also carry palette RGB. Check all RGB without blending.
    validate_palette(image.convert("RGB"), PALETTE)
    image.save(OUTPUT / name)
    print(f"OK  {name}  {image.width}x{image.height}  palette OK  alpha 0/255")


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    strip = Image.new("RGBA", (32 * len(HERBS), 32), CLEAR)
    for index, rows in enumerate(HERBS):
        icon = draw(rows)
        save_checked(icon, f"candidate_{index + 1}.png")
        strip.paste(icon, (index * 32, 0))
    preview = strip.resize((strip.width * 4, strip.height * 4), Image.Resampling.NEAREST)
    save_checked(preview, "preview.png")


if __name__ == "__main__":
    main()
