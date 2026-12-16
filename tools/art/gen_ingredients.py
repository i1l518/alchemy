"""Six hand-pixelled choices for each raw ingredient, in inventory order.

Run with Python and Pillow. To use specific columns for the individual PNGs,
run a command such as
    python -B tools/art/gen_ingredients.py --pick forest_honey=4 boar_tusk=2
"""

import argparse
from shutil import copyfile

from PIL import Image, ImageDraw

if __package__:
    from .palette import ROOT, load_palette, validate_palette
else:
    from palette import ROOT, load_palette, validate_palette


OUTPUT = ROOT / "art" / "sets" / "ingredients"
REFERENCE = ROOT / "art" / "samples" / "ingredient" / "red_herb.png"
PALETTE = load_palette()
INK = {
    "#": 25, "k": 6,                           # contour, warm creases
    "L": 12, "g": 13, "d": 14, "t": 15,       # leaves and deep teal
    "y": 11, "a": 10, "o": 9, "B": 0, "O": 1,  # pollen, honey, embers
    "P": 29, "r": 8, "R": 7,                   # hot rock
    "m": 28, "u": 27, "z": 24,                 # mushroom caps
    "W": 19, "h": 2, "q": 3, "w": 4, "e": 5,   # ivory, ochre, clay
    "c": 18, "b": 17, "n": 16,                 # frost
    "s": 20, "f": 21, "i": 22, "v": 23,        # silver and slate
}
CLEAR = (*PALETTE[INK["#"]], 0)
NEAREST = Image.Resampling.NEAREST


def variants(*panels: str) -> tuple[tuple[str, ...], ...]:
    """Read the six grids left to right, one three-column panel at a time."""
    grids = []
    for panel in panels:
        rows = [line.split() for line in panel.strip().splitlines()]
        grids.extend(zip(*rows, strict=True))
    if len(grids) != 6 or any(len(grid) != 16 for grid in grids):
        raise ValueError("Expected six 16-row designs per ingredient")
    return tuple(grids)


ART = {
    "antidote_herb": variants(
        # 1. Mint leaves   2. Sawtooth leaf   3. Spear rosette
        """
        ........####....    ............###.    .......##.......
        .......#LLgg#...    .........###LL#.    ......#Lg#......
        ......#LLgggg#..    .......##LLLgg#.    ..#...#Lg#...#..
        ..###.#LggLgd#..    .....#.#gLLggd#.    .#L#.#LLgd#.#L#.
        .#LLg##ggLgd#...    ....#L#LLggLd#..    .#Lg##LLgd##Lg#.
        #LLggg#dLg##....    ....#LgLggLgd##.    ..#Lg#Lggd#Lgg#.
        #ggLLgkLg#.###..    ..##gLLggLgggd#.    ..#LLgLggkLgd#..
        .#gggLLg###LLg#.    ..#LLggLLgddd#..    ..#gLgLgdgLgd#..
        ..###LLgkLLggg#.    ...#ggLLgggd##..    ...#gLLdgLgd#...
        ....#LggLggggd#.    .##LgLgggdd#....    ###kggLgLgd#k###
        .###Lgd#gddd##..    .#ggLggdd##.....    #LLggLLgggggLLg#
        .#LLgg#.####....    ..#Lg####.......    .#ggLLggggggdd#.
        .#ggLg#.........    ..#Lg#..........    ..##ddLggddd##..
        ..#Lg#..........    .#Lg#...........    ....##Lgd###....
        ..#Lg#..........    .#g#............    ......#g#.......
        ...##...........    ..#.............    .......#........
        """,
        # 4. Clover   5. Feather fern   6. Fiddlehead
        """
        ....###.###.....    ..........####..    ......######....
        ...#LLL#LLg#....    .........#LLgg#.    ....##LLLggg#...
        ...#LLggggg#....    ......##.#ggd#..    ...#LLggggggd#..
        .####gLgLgd####.    .....#Lg#Lg##...    ..#LLgddLLggd#..
        #LLg#ggLgd#LLLg#    .....#LgLg####..    ..#LgdkLg#Lgd#..
        #LLggkgLdkggLgg#    ...###gLgkLLgg#.    ..#Lgdkggggd#...
        .#gLLLgggLLggd#.    ..#LLgggkgggd#..    ..#Lgg#dddd#....
        #LgggdLLgdggggg#    ...#gLLg#####...    ...#ggg####.###.
        #gggd#gggkggggd#    ....#LgkLLLg#...    ....#Lg#..##LL#.
        .####Lgggg#####.    .###Lggggdd#....    .####Lg###LLgg#.
        ...#LLgLLg#.....    .#LLgg#####.....    .#LLggg#Lgggd#..
        ...#ggd#gg#.....    ..#LgkLLg#......    ..#gLLgLggdd#...
        ....###.#Lg#....    ..#Lgggd#.......    ...##gLgd###....
        ........#Lg#....    ..#Lg###........    .....#Lg#.......
        .........#g#....    .#Lg#...........    .....#gg#.......
        ..........#.....    ..##............    ......##........
        """,
    ),
    "forest_honey": variants(
        # 1. Dripping comb   2. Clay pot   3. Wild honey slab
        """
        .......#####....    ................    ..........###...
        ......#Wyyya#...    .....#######....    .......###Wya#..
        .....#WyeBay#...    ...##yWyyyay##..    ....###yyyeBa#..
        ..###yyBeBoaa#..    ..#hqyyyyyaaq#..    ...#WyyoyyBoaa#.
        .#WyyyyaBoayao#.    ..#ewyyaoaawe#..    ..#yyeBaayyyao#.
        .#yeBByyyyyaao#.    ...#eyaoeaoe#...    .#yyaBBoyyeBao#.
        #yeeeBoyBBoyoB#.    ..#qqyaowaoee#..    .#yyooayyoBBao#.
        #yaBoayeBeBaaB#.    .#hqwyawwaowee#.    .#yeBoyaaaoao#..
        .#yyyyaoBBaaB#..    .#qwyyaowowwee#.    .#yooayeBoayo#..
        .#oyaaoyyyyao#..    .#qwaaoeeeeekk#.    ..#aayaBoa#ao#..
        ..#yao#ooBao#...    .#qwwoqqqqwwwe#.    ..#yoaaao#.#o#..
        ..#yo#.##B#o#...    ..#wwwwwwwwee#..    ..#ao##ao#..#...
        .#Wya#...###....    ..#ewwwwweeee#..    ..#o#.#yao#.....
        .#yao#....#a#...    ...##eeeeeek#...    ...#..#yao#.....
        ..#o#.....#o#...    ....########....    .......#ao#.....
        ...#.......#....    ................    ........##......
        """,
        # 4. Leaf-sealed jar   5. Single wax cell   6. Honey dipper
        """
        ....########....    .....######.....    ..........##....
        ....#qqqqww#....    ....#yyyyya#....    .........#hq#...
        ...#WWhhhhhh##..    ...#yWyaaaaa#...    ........#hww#...
        ...#hyyyaaa#LL#.    ..#yyBBBBBBaa#..    .......#hqaw#...
        ....#oyyao#Lgg#.    .#yyBeeeeBBoyo#.    ....###q#wa#....
        ...#Whya#Lggd#..    .#yBBoWyaaBayo#.    ..##yyqay###....
        ..#Whaaa####s#..    .#yaoyyaaaaaoo#.    .#hyyyaayyyy##..
        ..#hyyyyyaaas#..    ..#yaaaaaaaBo#..    .#iiyaoaaonvfi#.
        ..#hWyaaaaaos#..    ...#yaayaaBo#...    ..#syaoiiaav#i#.
        ..#hyaaaaaaos#..    ....#ayoaBo#....    .#sfaoiiiiiv#i#.
        ..#haaaaaaoos#..    .....#yao##.....    .#ffaoihhhiv##..
        ..#haaaaoooos#..    .....#yao#..#...    .#fiishqwhiv#...
        ..#soooooooBs#..    ....#yWya#.#a#..    ..#iishhhivv#...
        ...#hhhhssss#...    ....#yaao#.#o#..    ...#iiivvvv#....
        ....########....    .....#ao#...#...    ....#######.....
        ................    ......##........    ................
        """,
    ),
    "boar_tusk": variants(
        # 1. Swept tip   2. Deep hook   3. Hanging fang
        """
        ...........##...    ...###..........    ...######.......
        ..........#Wh#..    ..#hhq##........    ..#hqqwwq##.....
        ..........#Wh#..    .#qwwwwq#....#..    ..#qweeeewq#....
        ..........#Whq#.    .#Whqqqq#...#h#.    ..#wqqqwwqqq#...
        .........#WWhq#.    .#Whhhq#....#h#.    ..#WWWhhhhhq#...
        .........#Whhq#.    .#Whhhq#...#Wh#.    ...#hhWqqhhqq#..
        .......##Whhhq#.    .#Whqhq#..#Whq#.    ....##WWhhhhq#..
        ....###WWhhhqq#.    .#Whhhq###Whhq#.    ......#Whhhqq#..
        ..##hhWWhhhqq#..    ..#Whhhhhhhhq#..    ......#Whhhhq#..
        .#qqqqhhhhhqw#..    ..#qWhhhqhhhq#..    ......#Whhhq#...
        #qqwqwqhhqqw#...    ...#Whhhhhqq#...    .....#Whhhqq#...
        #qeeewqqqqw#....    ...#qhhhqqqw#...    ....#Whhhqq#....
        #weewqqqw##.....    ....##qqqww#....    ...#Whhhqw#.....
        .#ewww###.......    ......#####.....    ..#hhqqw##......
        ..####..........    ................    ..#qqw##........
        ................    ................    ...###..........
        """,
        # 4. Broad root   5. Crescent   6. Low arc
        """
        ..#.............    .......#######..    ................
        .#W#............    .....##WWWhhh#..    ................
        .#Wh#...........    ....#WWhhqq##...    ....###.........
        .#Wh#...........    ...#WWhhq##.....    ..##hhq#........
        #WWhh#..........    ..#WWhhq#.......    .#qewhhq#.....#.
        #Whhh#..........    ..#Whhhq#.......    .#weqwqhh#...#h#
        #Whhhh#.........    .#Whhhhq#.......    #qewhhqWhh###Wh#
        #Whqhhh##.......    .#Whhhhqq#......    #wwehWWhhhhhhhq#
        .#Whhhhhh###....    .#Whhhhhhq##....    .#wwhWhhhqhhhhq#
        .#hhhhhqhqww##..    ..#hhhhhqhqq#...    .#qhhqhhhhhhqq#.
        ..#qhhhhqwhqqe#.    ..#qhhhhqhwq#...    ..#qhqhhhhhqq#..
        ...#qhqqqweeeq#.    ...#qhhqqweew#..    ...#qqhhhqqw#...
        ....#qqqwwqeew#.    ....#qqqwwew#...    ....##qqww##....
        .....##qwwwww#..    .....#qqqew#....    ......####......
        .......######...    ......##qw#.....    ................
        ................    ........##......    ................
        """,
    ),
    "evening_primrose": variants(
        # 1. Four lobes   2. Side bloom   3. Nodding bloom
        """
        ....###..###....    ................    .......#####....
        ...#Wyy##yyy#...    ..####..........    .....##LLggg#...
        ..#Wyyyaayyya#..    .#Wyyy#.####....    ....#LLgdd#Lg#..
        ..#yyyyaayyya#..    .#Wyyyy#yyya#...    ...#gLLg##.#Lg#.
        ...#yaaoayya#...    ..#yoyyayyyya#..    ..#yyaay#..#Lg#.
        ...#yyaBoay#....    ..#aaoayaaaya#..    ..#Wyyyyy#.#gg#.
        ..#Wyyyoayyy#...    .#Wyaaoayaaao#..    .#Wyyyaaay##g#..
        ..#yyyyaayya#...    .#yyyaaaaoog#...    .#yyayaaya##g#..
        ...#aaa#aaa#....    .#yyyyaooggL#...    #yyayaayay#Lg#..
        ....###gg##.....    ..#aaao##gLg#...    #ya#ya#ya#LLg#..
        .###..#Lg#..###.    ...####.#gLg#.#.    .##oa#oo#gggd#..
        .#Lg###Lg###LL#.    .......#LLgg##L#    ..#a##a#.#Lgd#..
        .#gLLggLgLLgg#..    ....###Lgd#LLgg#    ...#..#..#Lg#...
        ..##dgLgggd##...    ....#ggd##.#gd#.    ........#Lg#....
        ....##Lg###.....    .....###....#g#.    ........#Lg#....
        ......##........    .............#..    .........##.....
        """,
        # 4. Twins   5. Pollen eye   6. Cup and bud
        """
        .........##.##..    ......####......    ...##...##......
        ........#yy#yy#.    .....#Wyyy#.....    ..#Wy#.#yy#.##..
        ........#yyaya#.    ...##Wyyyya##...    ..#Wyy#yyya#ya#.
        ...##.##.#oBo#..    ..#Wyyyaayyyy#..    ..#Wyyayyayyya#.
        ..#yy#yy#yyaya#.    .#Wyyyaooyyyya#.    ..#yyyaoayyya#..
        ..#yyayya#aaa#..    .#yyyaoBBoyyya#.    ...#yyyoaayaa#..
        ...#aBoa###g#...    .#yyyaaBoaayaa#.    ...#ayyyaaaoa#..
        ..#Wyayya#Lg#...    ..#aaaaoyyaa##..    ....#aaaooag#...
        ..#yyaaa#Lg#....    ...##yyyyya#....    ..#..#gLLgg#....
        ...##d##Lg#..##.    .....#yyaa#.....    .#y#..#dLg#..##.
        .##.#Lggg####L#.    .####.#gg#......    .#a#..#Lg####L#.
        #Lg##LgLg#LLgg#.    .#LLg##Lg#......    .#g###Lg##LLgg#.
        .#LLgLgggggd##..    ..#LLgLg##......    ..#LLgLggggd##..
        ..##dgLd####....    ...#ggLg#.......    ...##Lg#####....
        ....#Lg#........    ....##Lg#.......    ....#g#.........
        .....##.........    ......##........    .....#..........
        """,
    ),
    "moon_moss": variants(
        # 1. Spore cushions   2. Star puff   3. Creeping shoots
        """
        .........##.....    ................    ................
        ....##..#sc#....    ......####......    .........##.....
        ...#Wc#.#d#.....    ....##sccb##....    .....##.#sc#....
        ....#b##d#......    ...#cccbccnb#...    ....#sc#bc#..##.
        ....#d#scc###...    ..#sWcbbbbbbb#..    .##.#bb#d#..#cb#
        ..##gcccbgbbb#..    ..#cbbnbbWcbn#..    #cb#.#bd#..#bn#.
        .#Wccbbbgccbgn#.    .#bbnnbcWWWbn#..    .#d###bd###cd#..
        .#cbgbddcbgbdcb#    .#cbbcbnbWbnd#..    ..#dccsccbcbd#..
        #bbbdsbbnndgbbn#    .#bbcbbbngbnn#..    .#cccbccbdgccb#.
        #gdgccbddtddgdt#    .#nnbbndnnndt#..    #Wcbbdgbdcbgdd#.
        .#gdbbdtdgbdt##.    ..#dbntdgdnt#...    #gbndddbbndgtt#.
        .#ddtdt##ddt##..    ...#nddtntdt#...    .#dtdvgndttii#..
        ..#dt#t#.#t#....    ....##dtt###....    ..##ivvtviivv#..
        ...##.#...#.....    ......###.......    ....##vvvv###...
        ................    ................    ......####......
        ................    ................    ................
        """,
        # 4. Trailing locks   5. Forking fronds   6. Moonlit hummock
        """
        ................    .......##.......    ...........#....
        ....###..####...    ..#...#Wc#..##..    ..........#W#...
        ...#Wcc##cccb#..    .#c#..#cb#.#sc#.    .........#WcW#..
        ..#ccbbcbbnbb#..    ..#b##cbg##cb#..    ....#####.#W#...
        .#ccbbcdccbbbd#.    ..#cgdbd#dgb#...    ...#scccb###....
        #bcbbnccbbdbbbn#    ...#cbdt#gbd###.    .##ccbbnbn##....
        #bbdnbbbdgddgdn#    .##.#gddbdd##cb#    #Wccbbnbcbgn#...
        #ndbgddndttdgdn#    #cc##gbcbbg#bg#.    #cbbdbccbgdbb##.
        .#gbtdbdt##t#dn#    .#bccbcccbgddb#.    #bbgdcbgdgbcbb#.
        .#db##bg#..#.#d#    .#ccbbbdggbbgd#.    .#gdtggdngbbnd#.
        .#g#.#dt#....#b#    #bbgddbbbdggtd#.    ..#ttdnttndgdt#.
        .#d#.#dt#....#t#    .#ndtddnndtt##..    ..#v#dt#idtnt#..
        ..#...#n#....##.    ..##tt#dt####...    ..#iv##vvv##v#..
        ......#t#.......    ....##.##.......    ...##iivvvvv#...
        .......#........    ................    .....#######....
        ................    ................    ................
        """,
    ),
    "fire_stone": variants(
        # 1. Forked fissure   2. Basalt spire   3. Lava shelf
        """
        ................    .......###......    ................
        .....######.....    ......#wOe#.....    ................
        ....#qqOOBo#....    .....#wOBBe#....    ........####....
        ...#qOOBeoaB#...    ....#qOBoee#....    .....###qOBB##..
        ..#OOOBeoyBee#..    ....#OOOake#....    ...##qOOOBBBe#..
        ..#OBBeoaBeee#..    ...#OBeaeev#....    ..#qOOeBeekko#..
        .#BOeeayayoBB#..    ...#BBayokev#...    .#OOBekoookoa##.
        .#BeoyykeeaaBe#.    ..#wBeoyyoBvk#..    #BeoooayyyyeoB#.
        #oayoBBeekkaoe#.    ..#OBeBBayBvk#..    #oayyyakBBBeeoB#
        #BBkOBBekaBeko#.    ..#OBeeoyaBek#..    #BBooBBkeekkkeB#
        .#OOOBekoyBekk#.    ..#BBekaakeok#..    .#OBBBeekooBkk#.
        .#wBBekoaBeek#..    ..#ekkaoeooBk#..    .#eBBeooBeekk#..
        ..#eeekaeekk#...    ...#eoyekkek#...    ..#keeekkk###...
        ...##kookkk##...    ...#oaeekk##....    ...#######......
        .....######.....    ....######......    ................
        ................    ................    ................
        """,
        # 4. Ember cluster   5. Slanted flint   6. Vented cinder
        """
        ......###.......    ................    ................
        .....#qOO#......    ..........####..    ....#####.......
        ....#OOBBe#..##.    .......###qOB#..    ...#wOOOB##.....
        ..##BOoBeo###Oe#    .....##OOBBoB#..    ..#wOoyaBeB##...
        .#qOBeoyyoBOBe#.    ....#OOBOoyBe#..    .#OBoaaoBevoB#..
        .#OBeaooyoBeeo#.    ...#qBBoyaeBe#..    .#OBokkekoyaB#..
        ..#Baoyyaooyoe#.    ..#qBeoykeBo#...    #OBeovkeoayeek#.
        .#OBeoyyyyoBBe#.    ..#OoayBeoyB#...    #Beayoooaoevek#.
        .#oeyooayokee#..    .#OoaBBkeyBe#...    #eoyyeekBBBeek#.
        #Oaooekkaoekko#.    .#aOBBkoaBek#...    .#oaoeekoBoBek#.
        #BBeekkaoookee#.    .#oBBeeyoBe#....    .#BBevoBeayokk#.
        .#eekekoOOBee#..    .#eBekaeBek#....    ..#evakBkoovvk#.
        ..####eBOBek#...    ..#eeaBekk#.....    ...#kokekkvek#..
        ......#eeekk#...    ...#oeekk#......    ....####kkkk#...
        .......#####....    ....#####.......    ........####....
        ................    ................    ................
        """,
    ),
    "poison_mushroom": variants(
        # 1. Woodland cap   2. Witch hat   3. Twinned caps
        """
        ......#####.....    ....####........    ....####........
        ....##mmmmu##...    ...#mmuu##......    ...#mWWm#.......
        ...#mWWmmuhhu#..    ..#myymuuu#.....    ..#mmhumu#......
        ..#mmWhuuuhuu#..    ..#uummuyyu#....    .#uhhuuWhu#.....
        ..#mmuuuuuuuu#..    ...##umuuuu#....    .#uhhuzuhz#.....
        .#muhhuuuuhhuz#.    ....#uuyyuuu#...    #uuuzzzzzzz#....
        .#uuhhuuzuuhuz#.    ..##mmuyyuuy#...    .#wqhhhwee####..
        #uuzuuuuzzuuzzu#    .#myyuuuuzuuy##.    ..##Whq###mWhu#.
        #zzzzzzzzzzzzzz#    #uuzzzuzzzzzuzz#    ..#Whhq#mmuuuu#.
        .#eqwqhhqwqwwe#.    #zzkqqwwweweez#.    ..#hhq#uhhuuhhz#
        ..####hhq#####..    .###hhqhhq####..    ..#Whq#uzzuuzzz#
        .....#Whhq#.....    ...##Whq##......    .#Whqqk#wwqww##.
        ....#Whhhq#.....    ....#Whhq#......    .#hhqq#.#hhq#...
        ....#hhqqw#.....    .....#hhqq##....    ..#qqw##hhqq#...
        .....#qqw#......    ......##qww#....    ...###..#qw#....
        ......###.......    ........###.....    .........##.....
        """,
        # 4. Inky veil   5. Tilted parasol   6. Lime spots
        """
        ......####......    ................    ................
        .....#mmmu#.....    .........####...    ......#####.....
        ....#mWWmu#.....    ......###mmmu#..    ....##mmmuu#....
        ...#mmWmusu#....    ....##mWWmmhhu#.    ...#myLmuLuu#...
        ...#muuuusu#....    ...#mmmhhuuuhu#.    ..#mmLmuugzuu#..
        ..#muuuuuuuu#...    ..#mhhmuuuuuzw#.    ..#muuuuuuyLu#..
        ..#mssuuzssu#...    .#mmhhuuzzzew#..    ..#uyLuuzuLLz#..
        ..#ussuzzuuz#...    #umuzzzewwqw#...    ..#uzLuzzuuuz#..
        .#uuzzuuuzuuz#..    #zzewwqqqq##....    ...#uuzzzzzz#...
        .#u#uzhhqzu#u#..    #weqqhqqh#......    ....##zzzz##....
        .#z#z#Whq#z#z#..    .####hhqhw#.....    ..##.#Whhq#.##..
        ..#.#Whhq##.#...    ....#Wqq##......    .#Lg##Whhq##Lg#.
        ....#hhqq#......    .....#Whq#......    ..#gLWhhhhwLg#..
        ....#hhqq#......    ......#hhq#.....    ...#ggqqwwgd#...
        .....#qqw#......    .......#qq#.....    ....########....
        ......###.......    ........##......    ................
        """,
    ),
    "frost_crystal": variants(
        # 1. Three spires   2. Slanted prism   3. Frost garden
        """
        ........#.......    .........####...    ................
        .......#W#......    .......##WWWc#..    ..........#.....
        ......#WWc#.....    ......#WWcccb#..    ...#.....#W#....
        .....#Wcccb#....    .....#Wscccbn#..    ..#W#..#.#Wc#...
        .##..#sscbb#....    .....#Wsbbbbb#..    ..#Wc##W##ccb#..
        .#W###Wccbb#.##.    ....#Wscccbbn#..    ..#cc#Wcc#cbb#..
        .#WWc#Wccbn##Wc#    ....#Wscccbnn#..    ###bc#Wcb#bbn###
        .#sccnWccbn#Wcb#    ...#Wscccbbn#...    #W##b#scb#bn#Wc#
        ..#ccbsccbnscbn#    ...#Wsccbbnn#...    #Wccnscbnnn#Wcb#
        ..#scbscbnWccbn#    ..#ssccbbbnn#...    .#ccbncbnnbWcb#.
        ...#ccnbbbscbn#.    ..#scccbbnn#....    .#scbnbbnbscbn#.
        ...#sbWccbnbbn#.    ..#ccbbbbnn#....    ..#cbbnWccbnn#..
        ....#scbbbnbn#..    ..#Wccbnbn#.....    ..#bbcWcbnbnn#..
        .....#cbbnnn#...    ..#sccbb##......    ...#nbcbbnnn#...
        ......######....    ..#sbb##........    ....########....
        ................    ...###..........    ................
        """,
        # 4. Ice diamond   5. Twin lances   6. Hexagonal flake
        """
        .......##.......    ..##............    .......##.......
        ......#Wc#......    .#WW#......###..    ......#WW#......
        .....#WWcc#.....    .#WWc#....#WW#..    .....#sccn#.....
        ....#Wssccc#....    .#ssc#...#Wcc#..    .###..#cb#..###.
        ...#Wsscccbb#...    .#sccb#.#Wccb#..    #WWc###cb###Wcc#
        ..#WssWccbbbb#..    ..#scb#.#sbbn#..    #scccsWssWccbbn#
        .#WssWWcccbbbn#.    ..#scbn#Wsccbn#.    .##bcWcccbWbn##.
        #scccWssssbbbbn#    ..#ccbn#Wccbbn#.    ...#sWcbbcWb#...
        #cbnnbWcccbnnnb#    ...#cbnscbbnn#..    ...#sWcbbcWb#...
        .#cbnbWccbbnbn#.    ...#cbnsccbn#...    .##csWcccbWcb##.
        ..#cbbsccbnbn#..    ....#bnsccbn#...    #sccbbWssWbbcbn#
        ...#cbsccnbn#...    ....#bsccbn#....    #scb###cb###cbn#
        ....#bsbbnn#....    .....#cbbn#.....    .###..#cb#..###.
        .....#bbnn#.....    .....#bbnn#.....    .....#sccb#.....
        ......#bn#......    ......#nn#......    ......#bn#......
        .......##.......    .......##.......    .......##.......
        """,
    ),
    "golem_core": variants(
        # 1. Molten heart   2. Split obsidian   3. Ring of runes
        """
        ................    ......####......    ................
        .....######.....    ....##rRrr##....    ......####......
        ...##rrReke##...    ...#rrRkorRR#...    ...###roor###...
        ..#rPRRekkRre#..    ..#rPRkkarkRR#..    ..#rPrRkkkRre#..
        ..#rRekRRrrRe#..    ..#rRekoyokee#..    .#rRkroooorkRe#.
        .#RReRooaorkek#.    .#RRvkrayRkkeR#.    .#RkrokkkkoRkR#.
        .#eRroyyyyoRke#.    .#rekkrayarkkR#.    .#kkokryyrkokk#.
        .#kRoayWyyaRkk#.    .#eRkkoWWyokke#.    .#arkryWWyrora#.
        .#RRroayyyorke#.    .#ekkRoWyaRkke#.    .#orkkryyrkoro#.
        .#kerRoaaoRrrk#.    .#RkkrayyoRkvk#.    .#ekRokkkoRkke#.
        .#RrekkRRRkkvk#.    .#kRkkoyoRkkvk#.    .#Rkkroooorkek#.
        ..#RRekkrkkvk#..    ..#kRkkerRkek#..    ..#RRkkkkkRkk#..
        ..#eeekRRekkk#..    ..#kRrkorvkkk#..    ...###raor###...
        ...##kkRkkk##...    ...##RkrRkk##...    ......####......
        .....######.....    .....##Rr##.....    ................
        ................    .......##.......    ................
        """,
        # 4. Spiral plates   5. Star seam   6. Four seals
        """
        ................    ................    ................
        .....#####......    .....#######....    ......####......
        ...##rroor##....    ...##rrReeR##...    ...###rRRe###...
        ..#PrRkkeeor#...    ..#rPRekoeeeR#..    ..#rokRekekoR#..
        .#rReRRRrkeoa#..    ..#rRekkrRkeR#..    ..#raoRkkeorR#..
        .#ReRraaaorkoR#.    .#RRkkeroRkkeR#.    .#RraorrrroaRe#.
        .#keroWWyaRkoe#.    .#ekrRroaoRrrR#.    .#RekroaaorkRe#.
        .#rkroyyaoRkoe#.    .#roaayWWyaaoo#.    .#ekRrWWyaRkke#.
        .#aRekrooRkkoR#.    .#RRkroyWaoRkk#.    .#ekroayyorkkk#.
        .#aoekkkkkrroR#.    .#ekkRroaRkkek#.    .#eRrRroorRkek#.
        ..#ooorrrooRkk#.    .#RRekkrorkkkR#.    .#erorRkkRrokk#.
        ..#errooRkkek#..    ..#RRekrRkkRk#..    ..#oaRkeekRao#..
        ...#keRRkkkvk#..    ..#eekkrkkekk#..    ..#r#RReekR#r#..
        ....##Reekkk#...    ...##kkRkke##...    ...##kkRkke##...
        ......######....    .....######.....    .....######.....
        ................    ................    ................
        """,
    ),
}


def render(grid: tuple[str, ...]) -> Image.Image:
    if len(grid) != 16 or any(len(line) != 16 for line in grid):
        raise ValueError(f"Expected 16x16 grid, got {grid}")
    dots = Image.new("RGBA", (16, 16), CLEAR)
    for y, line in enumerate(grid):
        for x, mark in enumerate(line):
            if mark != ".":
                dots.putpixel((x, y), (*PALETTE[INK[mark]], 255))
    return dots.resize((32, 32), NEAREST)


def check(image: Image.Image, block: int = 2) -> None:
    if any(image.getchannel("A").histogram()[1:255]):
        raise ValueError("Partial transparency")
    # validate_palette requires opaque RGB. Clear dots also carry a palette RGB.
    validate_palette(image.convert("RGB"), PALETTE)
    small = image.resize((image.width // block, image.height // block), NEAREST)
    if image.tobytes() != small.resize(image.size, NEAREST).tobytes():
        raise ValueError(f"Pixels do not align on {block}x{block} blocks")


DIGITS = (
    ("010", "110", "010", "010", "111"),
    ("110", "001", "010", "100", "111"),
    ("110", "001", "010", "001", "110"),
    ("101", "101", "111", "001", "001"),
    ("111", "100", "110", "001", "110"),
    ("011", "100", "111", "101", "111"),
)


def preview(icons: dict[str, Image.Image], choices: dict[str, list[Image.Image]]) -> Image.Image:
    """The ten exported icons, then one numbered strip per new ingredient."""
    width, height = 124, 53 + 20 * len(choices)
    board = Image.new("RGBA", (width, height), PALETTE[6])
    draw = ImageDraw.Draw(board)
    draw.rectangle((1, 1, width - 2, height - 2), fill=PALETTE[5])
    draw.rectangle((2, 2, width - 3, 41), fill=PALETTE[31])
    draw.rectangle((2, 51, width - 3, height - 3), fill=PALETTE[30])
    for y in (2, 51):
        draw.line((2, y, width - 3, y), fill=PALETTE[2])
    for col, digit in enumerate(DIGITS):
        x = 11 + 20 * col
        for row, bits in enumerate(digit):
            for dx, bit in enumerate(bits):
                if bit == "1":
                    draw.point((x + dx, 44 + row), fill=PALETTE[11])

    # Work in 16-dot coordinates through the lettering. Place the final 32px
    # sprites on the 2x board before the 4x zoom, without resampling the herb.
    board = board.resize((width * 2, height * 2), NEAREST)
    for i, icon in enumerate(icons.values()):
        board.alpha_composite(icon, (12 + 48 * (i % 5), 8 + 40 * (i // 5)))
    for row, strip in enumerate(choices.values()):
        for col, icon in enumerate(strip):
            board.alpha_composite(icon, (8 + 40 * col, 106 + 40 * row))
    return board.resize((board.width * 4, board.height * 4), NEAREST)


def parse_picks() -> dict[str, int]:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pick", metavar="ID=NUMBER", nargs="+", default=[],
                        help="Use a different column for an ID. Default is 1.")
    args = parser.parse_args()
    picks = dict.fromkeys(ART, 1)
    for option in args.pick:
        name, _, column = option.partition("=")
        if name not in ART or column not in ("1", "2", "3", "4", "5", "6"):
            parser.error(f"Expected a new ingredient ID and a column 1-6, got {option!r}")
        picks[name] = int(column)
    return picks


def main() -> None:
    picks = parse_picks()
    with Image.open(REFERENCE) as original:
        if original.size != (32, 32):
            raise ValueError("Expected a 32x32 reference herb")
        herb = original.convert("RGBA")
    check(herb)
    icons = {"red_herb": herb}
    choices = {}
    for name, grids in ART.items():
        strip = [render(grid) for grid in grids]
        for icon in strip:
            check(icon)
        if len({icon.tobytes() for icon in strip}) != 6:
            raise ValueError(f"{name} has duplicate candidates")
        choices[name] = strip
        icons[name] = strip[picks[name] - 1]
        print(f"OK  {name:<18}  6/6  palette OK  alpha 0/255  2x2  pick {picks[name]}")

    sheet = preview(icons, choices)
    check(sheet, block=8)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    copyfile(REFERENCE, OUTPUT / REFERENCE.name)
    print(f"OK  {REFERENCE.name:<18}  palette OK  alpha 0/255  2x2  original copied")
    for name in ART:
        icons[name].save(OUTPUT / f"{name}.png")
    sheet.save(OUTPUT / "preview.png")
    print(f"OK  preview.png  {sheet.width}x{sheet.height}  palette OK  alpha 0/255  4x")
    print(f"Saved {len(icons)} icons and preview.png in {OUTPUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
