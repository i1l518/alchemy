"""Seven outfits on the relaxed body. The hands stay below the crop."""

from .body import arms, belt, rolled, straps, torso

if __package__.count("."):
    from ..customers_set_v1.clothes import neck
    from ..customers_set_v1.grid import COPPER, DEEP, FAIR, TAN
else:
    from customers_set_v1.clothes import neck
    from customers_set_v1.grid import COPPER, DEEP, FAIR, TAN


def plaid(g, x0, x1, y0, y1):
    """Recolour red cloth in 4-dot checks, leaving outlines alone."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            if chr(g.image.getpixel((x, y))) in "78":
                g.put(x, y, "8" if (x//3 + y//4) % 2 else "7")


def woodcutter(g):
    torso(g, "777")
    plaid(g, 11, 37, 30, 58)
    g.pair(16, 32, " ###", "#88##", " #88##", "  #88##", "   ####", shade=("8", "7"))
    g.box("#", 23, 37, 24, 57)
    for y in (41, 47, 53):
        g.put(23, y, "23")
    straps(g)
    rolled(g, "777", "h34", "877")
    plaid(g, 1, 16, 30, 50)
    plaid(g, 32, 47, 30, 50)
    straps(g, bottom=43)
    belt(g)


def porter(g):
    torso(g, "2h3")
    straps(g, 12)
    rolled(g, "2h3", "u45", "2h3")
    neck(g, DEEP, 42)
    g.pair(14, 30, "  ####", " #22h3#", "#222hh3#", "#22h2hh3#", "#2hh222h3#",
           " #332222h#", " #3332h2h#", " #hh332hh#", "  #h3#32h#", "  ### #3h#",
           "       #3#", "        ##", shade=("2h", "h3"))
    g.put(21, 41, "  ##", "  #5", "  #5", " #A1#", "  #5", "  #5", "  #5",
          "  #5", " #A1#", "  #5", "  #5", "  #5")
    straps(g, 12, bottom=43)
    g.box("G", 12, 56, 35, 63, "#")
    g.line("H", (13, 57), (25, 57), (28, 58))
    g.poly("N", (13, 60), (24, 60), (34, 58), (34, 62), (13, 62))
    g.line("G", (15, 62), (26, 61), (30, 60))


def herbalist(g):
    torso(g, "DDE")
    straps(g, 12)
    arms(g, "CDE")
    neck(g, COPPER)
    g.pair(14, 30, "  #####", " #22h3#", " #222h3#", "#2222hh3#", "#2h222hh3#",
           "#hh222hh3#", " #hh222h3#", " #3hh22hh3", "  #3hh22h3",
           "   #333hh#", "    ###3##", "       #", shade=("2h", "h3"))
    g.put(20, 41, "  ####", " #4555#", " #3553#", " #2332#", " #5225#",
          " #2332#", " #3553#", " #5225#", " ##3#3#", "  3  3",
          " 3    3", " 3    3")
    straps(g, 12, bottom=43)
    # The braid lies over the strap and tapers to a tied end on the chest.
    g.put(28, 24, "    ######", "   #KLLLLM#", "  #KKLLLMM#", "  #KLLLMM#",
          "  #LLLMM#", "  #MMMMLM#", "  #KLLLMM#", "   #KLLMM#",
          "   #MLMM#", "   #LLLMM#", "   #KLLLM#", "   #KLLMM#",
          "   #MLMM#", "   #KLLM#", "   #LLLM#", "   #MLMM#",
          "   #KLLM#", "   #LLMM#", "    #MM#", "   #DDEE#",
          "    #EE#", "   #KLLM#", "   #KLMM#", "   #LLM#", "    #M#", "     #")
    belt(g)


def merchant(g):
    torso(g, "RRR")
    # Puffed upper sleeves with pale slashes, narrow below a gold band.
    arms(g, "SRR")
    arms(g, "BA1", start=11, end=14.4, grow=0.5, creases=False)
    arms(g, "SRR", end=12, grow=0.8)
    g.pair(6, 35, "    h", "   hh", "   h", "  hh", "  h", "  h", shade=("h", "3"))
    g.pair(12, 30, " ######", "#BAA11#", "#ASRRR##", "#ASSRSRR#", " #ASRSRSR#",
           " #ASRRRSRR#", "  #ASRRRRSA#"[:11], "  #AASRRRA#", "    #AASRA#",
           "      #AAA#", "       ###", shade=("BAS", "A1R"))
    g.put(20, 34, " #22h3#", "#222hh3#", " #22h3#", "#222hh3#", " #22h3#",
          "  #h3#", "   ##")
    g.put(15, 46, "  A", " A A", "A   A", " A A", "  A", " A A", "A   A", " A A", "  A")
    g.box("5", 21, 43, 33, 59, "#")
    g.line("3", (22, 44), (32, 44))
    g.line("4", (22, 45), (22, 58))
    g.box("#", 24, 46, 31, 58)
    for y, beads in ((47, (0, 2, 6)), (51, (0, 4, 6)), (55, (0, 2, 6))):
        g.line("L", (24, y), (31, y))
        for x in beads:
            g.put(24+x, y, *(("AA", "11") if x < 4 else ("hh", "44")))
        g.line("5", (24, y+2), (31, y+2))
    belt(g)
    arms(g, "BA1", start=27, end=31, grow=0.2, creases=False)


def student(g):
    torso(g, "MNO", 2)
    for i in range(18):
        g.put(15+i*2//3, 40+i, "#445#")
    # Book standing in the satchel: pages on top, cover and star to the front.
    g.box("7", 21, 41, 31, 56, "#")
    g.put(21, 41, "###########", "#22222222h#", "###########")
    g.line("0", (22, 44), (22, 54))
    g.line("8", (23, 44), (30, 44))
    g.put(24, 45, "  B", "  B", "BBJBB", "  B", "  B")
    belt(g, 2)
    g.box("4", 19, 51, 33, 63, "#")
    g.box("5", 20, 57, 32, 62)
    g.line("3", (20, 52), (31, 52))
    g.put(19, 56, "###############")
    g.put(24, 55, "####", "#BA#", "#A1#", "####")
    arms(g, "MNO", inset=2)
    # Short mantle draped over both shoulders, its hem falling in a curve.
    g.form(29, [15, 13, 11, 9, 8, 7, 7, 6, 6, 5, 5, 6, 10], "N")
    g.poly("M", (8, 37), (11, 33), (16, 31), (13, 36), (9, 38))
    g.poly("O", (31, 32), (35, 33), (39, 37), (40, 39), (34, 40))
    g.pair(6, 34, "         1#", "        1#", "       A#", "     AA#",
           "   AA#", "AAA#", "###", shade=("A", "1"))
    g.pair(15, 30, " #####", "#2KKKK##", "#22KKKKK#", " #2222KLL",
           "  #222KK#", "  #22KK#", "   #KK#", "   #K#", "    #",
           shade=("2K", "KL"))
    g.put(18, 33, " ##      ##", "#887####777#", "#888#88#887#", "#887#87#877#",
          "#77######77#", " ## #88# ##", "    #87#")


def request_father(g):
    torso(g, "LLM")
    neck(g, TAN, 40)
    arms(g, "KLM")
    g.pair(14, 30, " ######", "#KKKLL#", "#KKLLLM#", " #KLLMLM#", " #KLMMLLM#",
           "  #LMMLLL#", "  #MM##ML#", "   ##  #M#", "        ##", shade=("KL", "LM"))
    g.put(20, 38, " #3##3#", "  4334", " #3443#", "  #33#", "  3  4", " 4    4")
    g.put(38, 38, "NNNN", "NMMN", "NMMN", "NNNN")
    belt(g)


def request_cat_owner(g):
    # Plain red dress with a linen collar.
    torso(g, "875")
    arms(g, "875")
    neck(g, FAIR, 38)
    g.pair(15, 30, " ####", "#222#", "#222h#", " #22hh#", "  #22hh#", "   #22hh#",
           "    #22h#", "     #hh#", "      ##", shade=("2h", "h3"))
    g.put(21, 38, " ####", "#BAA1#", "#A771#", " #11#", "  ##")
    belt(g)
