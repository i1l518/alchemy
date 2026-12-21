"""Garments, belts and arms. The belt meets the crop at row 63 in every pose."""

from .grid import COPPER, DEEP, FAIR, TAN, skin

LINEN = "2h34"
WOOL = "KLMN"
INDIGO = "LMNO"
PINE = "CDEF"


def shirt(g, colors, inset=1):
    """Rounded shoulders and two sleeves. Larger insets fit a slighter build."""
    light, mid, shade, deep = colors
    s = inset
    edge = [12, 8, 6, 5, 4, 3, 2, 2] + [1]*16 + [2]*5 + [3]*6
    g.form(29, [s+i for i in edge], mid)
    # Planes of the left shoulder and the inner shadow below each arm.
    g.poly(light, (s+2, 38), (s+4, 35), (s+7, 32), (s+12, 31), (s+9, 34),
           (s+6, 36), (s+3, 41), (s+2, 42))
    g.poly(shade, (s+11, 34), (s+14, 36), (s+12, 45), (s+11, 55), (s+10, 62),
           (s+6, 62), (s+9, 54), (s+8, 48), (s+11, 42), (s+9, 40))
    g.poly(shade, (40-s, 33), (43-s, 36), (45-s, 39), (45-s, 52), (44-s, 54),
           (43-s, 62), (36-s, 62), (36-s, 54), (38-s, 48), (36-s, 41),
           (35-s, 35), (40-s, 39), (43-s, 40))
    g.poly(deep, (37-s, 40), (39-s, 45), (38-s, 48), (40-s, 55),
           (39-s, 60), (38-s, 62), (35-s, 62), (36-s, 53), (36-s, 46))
    seam = [(9, 40), (10, 44), (10, 48), (9, 52), (9, 62)]
    for flip in (False, True):
        g.line("#", *((47-s-x if flip else s+x, y) for x, y in seam))
    g.put(s+2, 42, light*2, light, "    "+shade*2, "  "+shade*4,
          " "+shade*2+"  "+mid, shade+"  "+light*2)
    g.put(39-s, 43, mid*3, shade + mid*4, shade*2 + mid*3, shade*5, mid*3)
    g.poly(light, (s+2, 49), (s+4, 48), (s+3, 52), (s+4, 56), (s+3, 55))
    g.line(deep, (s+8, 49), (s+6, 52), (s+4, 53))
    g.line(deep, (40-s, 49), (44-s, 51))
    g.line(shade, (s+3, 54), (s+5, 54), (s+8, 53))
    g.line(mid, (42-s, 49), (44-s, 50))
    g.line(mid, (43-s, 54), (40-s, 53))
    g.line(shade, (s+5, 59), (s+6, 57), (s+7, 55))
    g.line(deep, (43-s, 61), (41-s, 57), (41-s, 55))
    g.line(shade, (s+13, 52), (s+16, 54), (s+20, 55))
    g.line(shade, (33-s, 55), (29-s, 56), (28-s, 57))


def neck(g, tone, length=39):
    g.poly(tone[2], (17, 29), (30, 29), (30, 34), (24, length),
           (23, length), (17, 34), edge="#")
    g.poly(tone[3], (18, 30), (29, 30), (29, 33), (25, 35), (22, 35), (18, 33))


def belt(g, inset=1, *, metal="BA", leather="45"):
    x = 9+inset
    glint, gold = metal
    light, mid = leather
    g.box(mid, x, 58, 47-x, 63, "#")
    g.line(light, (x+1, 59), (29, 59))
    g.pair(x+3, 58, "####", "#45#", "#45#", "#45#", "#55#", "####")
    g.put(19, 58,
          "#" + glint*4 + gold*4 + "#",
          "#" + gold + mid*6 + gold + "#",
          "#" + gold + mid*3 + gold*4 + "#",
          "#" + gold + mid*6 + gold + "#",
          "#" + gold*8 + "#",
          "##########")


def rolled_sleeves(g, tone, inset=1):
    """Thick folds at the elbow with forearms running down to the belt."""
    s = inset
    g.pair(s+1, 43, "##########", "#2222222h#", "#hh222hhh#",
           "#333hhh33#", "##########", shade=("2h3", "h34"))
    g.put(s+1, 48, *skin(tone,
          "#hh333344#", "#hh333344#", "#hh333344#", "#h3333344#", "#h3333444#",
          " #3333444#", " #3334444#", " #3344444#", " #3333344#", " #h333334#",
          "  #h33334#", "  #h33344#", "  #333344#", "  #333344#", "  #333344#",
          "  ########"))
    g.put(s+1, 48, *skin(tone,
          "#44433333#", "#44433333#", "#444333h3#", "#444333h3#", "#44443333#",
          " #4443333#", " #4444333#", " #4444433#", " #4443333#", " #4433333#",
          "  #443333#", "  #443333#", "  #443333#", "  #443333#", "  #444333#",
          "  ########"), flip=True)


def grip(g, tone, *, flip=False, sleeve=False):
    """Thumb over the strap, fingers in front of it, then a bent elbow."""
    for y, (a, b) in enumerate(((6, 13), (6, 13), (5, 12), (5, 12), (4, 12),
                               (3, 11), (3, 11), (2, 11), (2, 10), (1, 10),
                               (1, 10), (1, 10), (1, 10), (1, 10), (2, 9),
                               (3, 9), (4, 8)), 43):
        n = b-a-1
        shadow = min(n, 2 + max(0, y-55))
        hi = 2 if y < 50 else 1 if y < 54 else 0
        if flip:
            row = "4"*shadow + "3"*(n-shadow)
        else:
            row = "h"*hi + "3"*(n-shadow-hi) + "4"*shadow
        g.put(a, y, "#" + skin(tone, row)[0] + "#", flip=flip)
    g.put(5, 60, "###", flip=flip)
    hand = skin(tone,
          "   ######", "  #hh3334#", " #h333334#", " #3334555#",
          "#h33h33334#", "#333334555#", "#3333h3334#", "#333334555#",
          " 33334334#", "  33344##")
    if flip:
        hand = [row.replace(tone[0], tone[1]) for row in hand]
    g.put(7, 36, *hand, flip=flip)
    if sleeve:
        g.put(1, 46,
              "     ##", "    #2h##", "   #22hh3##", "  #D#hhh334#",
              "  #DD#3334#", " #DDDE####", " #CDDEEFF#", "#DCDEEEFF#",
              "#DDDEEEFF#", "#DDEEEFFF#", "#DEEEFFFF#", " #EEEFFF#",
              "  #EFFF##", "   #FF##", "    ###", "      ##")


def adventurer(g):
    # Blue cloak falls behind the leather shoulder on the sword side.
    g.poly("G", (9, 34), (3, 36), (1, 42), (1, 54), (0, 59), (0, 63),
           (12, 63), (15, 42), edge="#")
    g.line("N", (1, 62), (3, 51), (4, 46))
    shirt(g, INDIGO)
    belt(g)
    g.form(35, [13, 11] + [10]*7 + [11]*11 + [10]*4, "4")
    g.poly("5", (29, 38), (36, 39), (36, 43), (35, 47), (35, 54),
           (36, 57), (27, 57), (31, 54), (32, 49), (34, 45))
    g.line("3", (12, 46), (16, 48), (23, 49), (26, 49))
    g.line("5", (12, 47), (16, 49), (23, 50), (27, 50), (35, 47))
    g.line("5", (12, 52), (17, 54), (29, 54), (35, 51))
    g.put(14, 52, "A", "      A")
    # Cross-body sword belt.
    for i in range(22):
        g.put(8+i, 36+i, "#3555#" if i < 14 else "#4555#")
    g.put(18, 48, "   ##", "  #BA#", " #A55A#", "#A55AA#", "#A5AA#",
          " #AA#", "  ##")
    # Overlapping moulded leather plates, left pauldron and bracers.
    g.put(1, 31,
          "       ########", "     ##33114445#", "    #33114444555#",
          "   #31144455555#", "  #31444555####", "  #14455###455#",
          " #1445##34455#", " #145#3444555#", " #45#144555##",
          "#45#14455##55#", "#5#1445##455#", "##1445#4455#",
          " #445#4455#", "  #5#4455#", "   #4555#", "    ####")
    g.put(4, 36, "A", "      3", "       A")
    g.pair(2, 49,
           " ########", " #344455#", " #A5555A#", " #455555#", " #455555#",
           " #455555#", " #455555#", " #455555#", "  #45555#", "  #A55A5#",
           "  #44445#", "  #######", "  #55555#", "  #55555#", "  #######",
           shade=("34", "45"))
    g.poly("G", (31, 29), (37, 29), (42, 31), (44, 34), (46, 39), (46, 48),
           (47, 56), (47, 63), (44, 63), (42, 56), (41, 49), (39, 45), (35, 42),
           (31, 39), edge="#")
    g.poly("N", (37, 38), (42, 42), (45, 50), (44, 46), (46, 54),
           (46, 62), (45, 62), (44, 57), (42, 49))
    g.line("H", (38, 31), (42, 35), (44, 39))
    g.put(8, 29,
          "   #########################",
          "  #HHHGGGGGGGGGGGGGGGGGGGGNN##",
          " #HHGGGHHGGGGGGGGGGGGGGGGGGNNN#",
          " #GGHHHGGGNNNNNNNNNNNNNNNNGGNNN#",
          "  #GGGGHHHHHGGGGGGGGGGGGGGGGNNN#",
          "   #GGGGGGGGHHHHGGGGGGGGGGNNNN#",
          "    ##NNNGGGGGGGGGGGGGGNNNNNN#",
          "      ##NNNNGGGGGGGGNNNNN####",
          "        ##GGGGGGGGNNNNN##",
          "          ##NGGGGNNNN##",
          "            ##NNNNN##",
          "              #####")
    g.put(30, 33, "  ####", " #BAAA#", "#BA5511#", "#B5HH51#",
          "#A5GG51#", "#1A5511#", " #1111#", "  ####")


def herbalist(g):
    shirt(g, PINE, 1)
    neck(g, COPPER)
    belt(g, 1, metal="23")
    g.pair(10, 30,
           " ######", " #3455#", "#33455#", "#34455#", "#34455#",
           "#34455#", "#34455#", "#34455#", " #4455#", " #4455#",
           " #4455#", " #4455#", " #4455#", "  #4555#", "  #4555#",
           "  #4555#", "  #4555#", "  #4555#", "  #4555#", "  #4555#",
           "  #4555#", "  #4555#", "  #4555#", "  #4555#", "  #4555#",
           "  #4555#", "  #4555#", "  #4555#", "  ######", shade=("34", "45"))
    # Linen collar with crossed ties over the green dress.
    g.pair(14, 30, "  #####", " #22h3#", " #222h3#", "#2222hh3#", "#2h222hh3#",
           "#hh222hh3#", " #hh222h3#", " #3hh22hh3", "  #3hh22h3",
           "   #333hh#", "    ###3##", "       #", shade=("2h", "h3"))
    g.put(20, 41, "  ####", " #4555#", " #3553#", " #2332#", " #5225#",
          " #2332#", " #3553#", " #5225#", " ##3#3#", "  3  3",
          " 3    3", " 3    3")
    grip(g, COPPER, sleeve=True)
    g.put(2, 57, "     #DE#", " .#F#EDE#", "   #DEEE#", "  #DEEEF#", "  #DEEFF#",
          "  #DEEFF#", "  #######")
    # The braid passes in front of the right basket strap.
    g.put(28, 24, "    ######", "   #KLLLLM#", "  #KKLLLMM#", "  #KLLLMM#",
          "  #LLLMM#", "  #MMMMLM#", "  #KLLLMM#", "   #KLLMM#",
          "   #MLMM#", "   #LLLMM#", "   #KLLLM#", "    #LLMM#",
          "    #MLMM#", "    #KLLM#", "    #LLLM#", "     #MM#",
          "    #DDE#", "    #EEEF#", "    #KLLM#", "   #KLLMM#",
          "   #LLLM#", "   #LMM#", "   ####")
    g.put(29, 50, "  #######", " #3344445#", "#344444455#", "#445555555#",
          "#55#333#55#", " #5#3A3#5#", " #45###55#", " #4455555#",
          " #4455555#", "  #55555#", "   #####")


def porter(g):
    shirt(g, LINEN, 0)
    neck(g, DEEP, 42)
    # Open work shirt and blue waist sash.
    g.pair(14, 30, "  ####", " #22h3#", "#222hh3#", "#22h2hh3#", "#2hh222h3#",
           " #332222h#", " #3332h2h#", " #hh332hh#", "  #h3#32h#", "  ### #3h#",
           "       #3#", "        ##", shade=("2h", "h3"))
    g.put(21, 41, "  ##", "  #5", "  #5", " #A1#", "  #5", "  #5", "  #5",
          "  #5", " #A1#", "  #5", "  #5", "  #5")
    g.pair(8, 30,
           " ######", "#34445#", "#34445#", "#34445#", "#34445#", "#444455#",
           " #44455#", " #44455#", " #44455#", " #44455#", " #44455#",
           " #44455#", " #44455#", " #44455#", " #44455#", " #44455#",
           " #44455#", " #44455#", " #44455#", " #44455#", " #44455#",
           "  #44555#", "  #44555#", "  #44555#", "  #44555#", "  #44555#",
           "  #44555#", "  #44555#", "  #44555#", shade=("34", "45"))
    g.pair(10, 46, "########", "#KKLLLL#", "#L5555L#", "#L55LLL#", "#L5555L#",
           "#LLLLLL#", "########", " #44L5#", " #4455#", shade=("KL", "LM"))
    g.box("G", 8, 56, 39, 63, "#")
    g.line("H", (10, 57), (26, 57), (30, 58))
    g.poly("N", (9, 60), (24, 60), (38, 58), (38, 62), (9, 62))
    g.line("G", (11, 62), (28, 61), (32, 60))
    g.pair(1, 42, "######", "#22222", "#hhhhhh", "#333333", "#33333", "######",
           shade=("2h3", "h34"))
    for right in (False, True):
        grip(g, DEEP, flip=right)
        g.put(1, 58, "  #4445##", "   #45###", "  ..####", "  ....##",
              "  ....##", "  ....##", flip=right)
        g.put(4, 45, "  #hh###", " #222hh3#", " #hh22h3#", "  ##hhh3#",
              "    ##3#", "      #", flip=right)


def guard(g):
    shirt(g, INDIGO, 0)
    belt(g, 0)
    # Blue surcoat with a little gold watchtower.
    g.box("G", 10, 33, 37, 57, "#")
    g.pair(11, 39, *(["N1G"]*17), shade=("1G", "4N"))
    g.poly("N", (15, 36), (32, 36), (31, 44), (28, 43), (23, 40),
           (21, 43), (15, 40))
    g.line("H", (14, 42), (15, 48), (15, 54))
    g.line("N", (29, 53), (26, 55), (22, 55))
    g.line("N", (16, 54), (18, 55))
    g.put(18, 42,
          "#BA##AA##AA#", "#BAAAAAAAA1#", "#B333AA3331#", "#BAAAAAAAA1#",
          " #11111111#", " #AAAAAAA1#", " #AAA##AA1#", " #AA#NN#A1#",
          " #AA#NN#A1#", "#AAA#NN#AA1#", "####    ####")
    # Rows of mail below articulated steel shoulder plates.
    for y in range(42, 53):
        row = ("#MLNMLNM#", "#NNMNNMN#", "#LNMMLNM#", "#NMNNMNN#")[y % 4]
        g.pair(1 if y < 50 else 2, y, row, shade=("L", "M"))
    g.pair(0, 29,
           "         #######", "      ###KKKLLMM#", "    ##KKJKKLLLMM#",
           "   #KJKKLLLLLLMM#", "  #KJKLLLLLLLMMN#", "  #KKLLLLLLMMMN#",
           " #KLLLLLLMMMMMN#", " #LLLMMMMMMNNN#", " #MMMNNNNNN###",
           "  #########LLM#", " #KLLLLLLLLMM#", " #LALMMMMMAN#", " #MMNNNNNNN#",
           "  #########", shade=("JKLM", "KLMN"))
    g.pair(2, 52,
           "#########", "#KKLLLMM#", "#LMMMMMN#", "#MNNNNNN#", "#########",
           "#KKLLLLM#", "#KLLLLMM#", " #LLLLMM#", " #ALLLAM#", " #MMMMMN#",
           " #NNNNNN#", " ########", shade=("JKLM", "KLMN"))
    g.put(13, 31,
          " ####################", "#T8888888888888777777#", "#88888777777777777777#",
          " #888888888888888777#", " #788888888777777777#", "  #7777777777777777#",
          "   ##888888888877##", "     ##77777777##", "       ########")


def blacksmith(g):
    shirt(g, "u455", 0)
    belt(g, 0, metal="KL")
    # Bare upper arms, light over the left deltoid, shadow under both biceps.
    g.put(1, 35, "    huu", "   huu", "  huu", "  hu", " uuu",
          " uuu", " uu", " u", " u")
    g.put(2, 51, "4444445#", "4444455#")
    g.put(37, 39, "  4444", "   4444")
    g.put(37, 50, " 55555", "  44444", "  4444")
    g.put(4, 39, "   5", "  5", " 55 5", " 5")
    g.put(1, 41, "#uu444445#", "#uu444445#", "#u4444455#", "#u4444445#",
          "#4444u445#", "#u44uu445#", "#uuu44455#", "#44444555#", "#44455554#",
          "#45555444#")
    g.put(38, 41, "#5444445#", "#5444445#", "#5444445#", "#5544445#", "#5544445#",
          "#5444445#", "#5444445#", "#5544445#", "#5554445#", "#4455555#")
    # Sleeveless undershirt, bib, and broad buckled apron straps.
    g.poly("7", (10, 30), (37, 30), (36, 39), (35, 44), (12, 44), (11, 39), edge="#")
    g.line("8", (12, 33), (14, 37), (16, 38))
    neck(g, DEEP, 38)
    g.pair(10, 30, " #####", "#34445#", "#34445#", "#34445#",
           "#34445#", "#34445#", "#34445#", " #44445#", " #44555#",
           " #######", " #LKKKL#", " #L555L#", " #LLLLL#", " #######",
           shade=("34KL", "45LM"))
    g.form(40, [14, 12, 12, 11] + [10]*15, "5")
    g.line("4", (12, 43), (13, 41), (32, 41))
    g.poly("4", (11, 44), (13, 43), (16, 44), (14, 50), (13, 52),
           (16, 55), (12, 54), (11, 56))
    g.pair(12, 41, " #KLK#", " #L5L#", " #LLL#", " #455#", " #4A5#", "  ###",
           shade=("KL4", "LM5"))
    g.put(18, 47, "  #####", "  #KLM#     ##", "  #KL#    ##M#", "  #KL#   #ML#",
          "  #LM#  #ML#", " ############", " #4444444445#", " #A5555555A5#",
          " #4555555555#", " #4555555555#", " #4555555555#")
    # Thick leather wrist guards.
    g.pair(1, 53, " #########", " #3444455#", " #A5555A5#", " #5555555#",
           " #5555555#", "  #455555#", "  #455555#", "  #A555A5#", "  #444445#",
           "  ########", "  ########", shade=("34", "45"))


def hunter(g):
    shirt(g, "DEFF", 1)
    belt(g, 1, metal="2L")
    # Tapered travelling cloak and the slanted quiver belt.
    g.poly("E", (3, 35), (44, 35), (38, 48), (33, 51), (26, 54), (21, 54),
           (14, 51), (9, 48), edge="#")
    g.poly("D", (7, 39), (15, 39), (19, 47), (12, 42), (15, 48), (10, 46))
    g.poly("F", (28, 53), (36, 42), (35, 46), (38, 42), (37, 48), (31, 51))
    for i in range(22):
        g.put(32-i, 36+i, "#4455#")
    g.put(16, 49, "  ##", " #22#", "#255L#", "#2L55L#", " #LL5L#", "  #LL#",
          "   ##")
    # Thick uneven fur collar. The shadow side has a colder, greyer fringe.
    g.pair(1, 27,
           "        #####", "      ##22KKK##", "     #222J22KKK##",
           "   ##2J22222KKKKK###", "  #2J222KK222KKKKKKK###",
           "  #22222KKK222KKK22KKKK", " #2J22KKKLKKKKKKK22KKKK",
           " #22KK22KKLKKKKKKK2KKKK", " #2KKK2KLKKLKKKL2KKKKKL",
           "#22KLKKLLLKKKKLKKKKKLKL", "#2KLLLKL#LKKKKLLKKLLKLL",
           "#KL#LL## ##LKLLLKLKLLLL", "#L# #L#    #LL#LLLKLL#L",
           " #   #      ## #LL#L# #", "                 # #",
           shade=("J2KL", "2KLM"))
    g.put(8, 34, "2K  22", "KK2  KK   2", " KKL", " KL#   LL", "  #    KL", "       L#")
    g.put(26, 36, "   KL    K", "  KKL  KL", " KLNL  LN", "  #L#  N#")
    g.put(20, 35, "  ####", " #4555#", "#4A55A5#", " #4555#", "  ####",
          "  #22#", "  #2K#", "  #2K#", "  #KL#", "   #")
    g.pair(3, 51, "#######", "#34445#", "#455L5#", "#44445#", "#55555#",
           "#44555#", "#45555#", " #4555#", " #45L5#", " #4445#", " #5555#",
           " #5555#", " ######", shade=("3L", "4M"))


def farmer(g):
    shirt(g, "23u4", 1)
    neck(g, COPPER)
    # Checks on the work shirt, with the sleeves turned back.
    g.pair(3, 35, "   41", " 341", "  41", "  41", "  41")
    g.pair(3, 39, "44411444", "33111443", "  41", "  41", shade=("31", "44"))
    rolled_sleeves(g, COPPER)
    g.pair(3, 45, "22122h3", "3313334", shade=("23", "34"))
    g.put(14, 31, " ###              ###", " #888############777#",
          " #888888888887777777#", "  ##88888877777777##", "    ##7777777777##",
          "      ##888877##", "        ##77##", "          ##")
    # Dungarees with stitched bib pocket and brass buttons.
    g.form(41, [14, 13, 12, 11]+[10]*19, "G")
    g.line("H", (14, 42), (31, 42))
    g.poly("N", (36, 45), (36, 60), (35, 60), (31, 54), (33, 51))
    g.pair(9, 30, " #####", "#HGGGN#", "#HGGGN#", "#HGGGN#", " #HGGGN#", " #HGGGN#",
           "  #GGGGN#", "  #GGGGN#", "  #HGGGN#", "  #HGGGN#", "  #HGGGN#",
           "  #HGGGN#", "  #HGGGN#", "  #G##GN#", "  ##BA##", "   #A1#",
           "    ##", shade=("HG", "GN"))
    g.put(17, 47,
          " ############", " #HHGGGGGGGG#", " #AGGGGGGGAN#", " #GGGGGGGGGN#",
          " #GGGGGGGGGN#", " #GGGGGGGGGN#", " #GGGGGGGGGN#", " #GGGGGGGGNN#",
          "  #NGGGGGNN#", "   ##NNNN##", "     ####")
    belt(g, 1)


def student(g):
    shirt(g, INDIGO, 3)
    belt(g, 3, metal="KL")
    # Short school mantle edged with narrow ochre braid.
    g.form(29, [15, 12, 10, 8, 7, 6, 6, 5, 5, 4, 4, 4, 5, 6, 8, 10, 14, 18], "N")
    g.poly("M", (6, 38), (9, 34), (15, 31), (14, 36), (11, 39), (6, 40))
    g.poly("O", (30, 31), (34, 32), (37, 36), (41, 40), (40, 41), (33, 40))
    g.pair(5, 34, "          1#", "         1#", "        1#", "       A#",
           "      A#", "    AA#", "  AA##", "AA##", "##", shade=("A", "1"))
    g.pair(15, 30, " #####", "#2KKKK##", "#22KKKKK#", " #2222KLL",
           "  #222KK#", "  #22KK#", "   #KK#", "   #K#", "    #",
           shade=("2K", "KL"))
    g.put(18, 33, " ##      ##", "#887####777#", "#888#AA#887#", "#887#A1#877#",
          "#77######77#", " ## #88# ##", "    #87#")
    # The pages, spine bands and inset gold star face the counter.
    g.box("7", 11, 39, 36, 60, "#")
    g.put(11, 39, "  #######################", " #h22222222222222222222h#",
          "#h3333333333333333333333#", "##########################")
    g.box("0", 12, 43, 15, 59)
    g.line("5", (16, 43), (16, 59))
    g.line("8", (17, 43), (35, 43))
    g.line("5", (17, 59), (35, 59))
    for y in (44, 56):
        g.put(12, y, "3AA1", "5115")
    g.put(31, 43, "AAAB1", "  A11", "   11", "    1")
    g.put(21, 45, "    A", "   1A1", "   ABA", "  AB2BA",
          "AAB2J2BAA", "  AB2BA", "   ABA", "   1A1", "    A")
    g.put(31, 55, "    1", "   11", "  A11", "AAA11")
    # Hands curve over the two edges, with sleeves supporting the lower corners.
    g.pair(4, 48,
           "   ######", "  #22hhhhu#", " #2hhhhhu4#", " #hhh444##", " #hh2hhhhu#",
           " #hhhhhu44#", " #hhh2hhhu#", " #hhhhh44#", " #uhhhhu#", " #N#uu##",
           " #MN###", "  #MNNN#", "   #MNN#", "    ####", shade=("2", "h"))
    g.pair(5, 55, "  ###", " #AKK##", "#MAKKKL#", "#NMALLL#", " #NMAA#",
           "  #NNN#", "   ###", shade=("KLA", "LM1"))


def merchant(g):
    shirt(g, "2h3u", 0)
    belt(g, 0)
    # Slashed sleeves, standing collar and wine-coloured brocade.
    g.pair(1, 30,
           "      #######", "     #SSRRRR#", "    #STSRR##", "   #SSRR##R#",
           "  #SSR##RSR#", "  #RR#hRSRR#", " #SR#hRSRR#", " #SR#hRSRR#",
           "#SR#2hRSR##", "#SR#2hRSR# ", "#SR#2hRSR#", "#RR#hhRSR#",
           "#RR#hhRRR#", " #R#33RRR#", " #RRRRRRR#", " #########",
           "  #BAAAA#", "  #11111#", "  #######", shade=("2hTS", "h3SR"))
    g.form(30, [13, 10] + [9]*9 + [10]*18, "R")
    g.pair(11, 30,
           " #######", "#BAA111#", "#ASSRRR##", "#ASRRSRRR#", "#1SRRSRRSR#",
           " #ASRSRRSRR#", " #ASRRRRSRRA#", "  #AARSRRRSA#", "   ##AARSSRA#",
           "    #S#AAARA#", "    #SR##AAA#", "   #SRRRR###", "  #SRRRR#",
           " #SRRRR#", " #RRRR#", "  ####", shade=("BAS", "A1R"))
    g.put(20, 34, " #22h3#", "#222hh3#", " #22h3#", "#222hh3#", " #22h3#",
          "  #h3#", "   ##")
    g.put(19, 41, "   ####", "  #BA11#", "   ####", "    #1", "    #1",
          "   #AA#", "    #1", "    #1", "    #1", "   #AA#", "    #1",
          "    #1", "    #1", "   #AA#")
    g.put(10, 46, " #SSARR", " #SARAR", " #ARRRA", " #SARA", " #RSA",
          " #RARA", " #ARRRA", " #SARA", " #RSA", " #RAR", " #SR")
    g.put(2, 54, " ########", " #SSRRSR#", " #RRRRRR#", " #BAAA1A#",
          " #111111#", " ########", " #334444#", " #333344#", " #333344#", " ########")
    # Four groups of beads slide on three rods in a polished wooden frame.
    g.box("5", 24, 41, 43, 57, "#")
    g.line("3", (25, 42), (42, 42))
    g.line("4", (25, 43), (25, 56), (41, 56))
    g.box("#", 27, 44, 40, 54)
    for y, beads in [(44, [0, 3, 9, 12]), (48, [0, 6, 9, 12]), (52, [0, 3, 6, 12])]:
        g.line("L", (27, y+1), (40, y+1))
        for offset in beads:
            bead = ("3A", "AA", "11") if offset < 6 else ("hh", "23", "44")
            g.put(27+offset, y, *bead)
    g.put(34, 49,
          "    #####", "   #h3333#", "  #h333334#", "   #555334#", "  #h333334#",
          "  #5553334#", "  #3333334#", "   #553344#", "   #433344#", "    #4444#",
          "     ####")
    g.put(36, 58, "   #####", "  #RRRRR#", "  #A1111#", "  #11111#", "  #RRRRR#", "  #######")


def request_father(g):
    shirt(g, WOOL, 1)
    belt(g, 1, metal="L4")
    neck(g, TAN, 40)
    # Plain laced tunic and a darned shoulder.
    g.pair(13, 30, "  ######", " #KKKLL#", " #KKLLLM#", "#KKLLMLLM#", "#KLLMMLLLM#",
           " #LLMMMLLL#", " #LMM##MLL#", "  #M#  #ML#", "   #   #ML#", "        #M#",
           "         ##", shade=("KL", "LM"))
    g.put(20, 38, " #3##3#", "  4334", " #3443#", "  #33#", "  3  4", " 4    4")
    g.put(36, 36, " #   #", "#MNNNN#", " NMMMLN", " NMMMNN#", "#NMMMNN", " NNNNN#",
          "  #  #")
    g.line("M", (14, 54), (19, 56), (27, 56), (33, 53))
    # Bent sleeves meet two linen cuffs.
    g.pair(2, 46, "      ######", "     #KKKKLL#", "    #KKKLMMML#", "   #KLKLMMLLL#",
           "  #KLLLMLLLLM#", " #KLLLMLLLMM#", "#KLLLMMLLMM#", "#KLLMLLLLMM#",
           "#KLLMLLLMM#", "#LLLLLMMM#", "#MLLLMMM#", "#MMMMMM#", " #MMMMM#",
           "  #MMN#", "   ###", shade=("KLM", "LMN"))
    g.pair(8, 47, "    ###", "   #KKL#", "  #KKLLL#", " #KMLLMLL#",
           "  #LMMLLM#", "   #LLLM#", "    #MM#", "     ##", shade=("KL", "LM"))
    g.pair(4, 58, "MMMM#M#", "#MM#MM#", ".###MM#", "....#M#", "....#M#", "....###",
           shade=("M", "N"))
    g.put(12, 41,
          "          #####", "       ###h3334##", "     ##hh33443334##",
          "    #h33333354h3334#", "   #h3333445#h333334#", "  #h3333333h34#333334#",
          " #h33333344444#333334#", " #333333333h334#33334#", " #333333444444#333344#",
          "  #43333333334#33344#", "   #443344444#33444#", "    ##433334#4444##",
          "      ###########")


def request_cat_owner(g):
    shirt(g, LINEN)
    belt(g)
    g.form(31, [13, 11, 10, 10, 9, 9, 9, 9, 9, 9, 10] + [10]*17, "7")
    g.pair(12, 30, "  ####", " #22hh##", "#222hhh3###", "#h2222hhh3##",
           "#hh2222hhh33", " #hhhhh22hh3", "  #333hhh22h", "   ###333hh3",
           "      ###33#", "         ##", shade=("2h", "h3"))
    g.put(21, 35, " ####", "#BAA1#", "#A771#", " #11#", "  ##")
    # A curled tail rises above the far forearm.
    g.put(32, 36,
          "      ####", "     #KKLL#", "     #LLLM#", "      ##NN#", "       #ON#",
          "       #ON#", "      #NMN#", "    ##MNN#", "  ##NONNO#", " #NOONOO#",
          "#NNOOO##", "#OO###")
    g.form(43, [(20, 32), (18, 34), (17, 36), (16, 37), (15, 38), (14, 39),
           (14, 39), (14, 39), (14, 38), (14, 37), (15, 36), (16, 34),
           (17, 32), (18, 31), (19, 29)], "N")
    g.poly("O", (20, 51), (34, 49), (37, 51), (33, 54), (28, 56), (18, 55))
    g.put(25, 44, "  MMMMMM", "  MMNMMMMNN", "   MONMMNON", "    ONNNNO",
          "        O")
    # Both hands support the cat, with the nearer sleeve crossing the waist.
    g.put(3, 47, "      ######", "     #2hhhhhu#", "    #2hhhuuuu#", "   #2hhhhhhhu#",
          "   #hhhuuuu4#", "  #3hhhhhhhu#", " #h3hhhhhuu#", "#2hh3hhuu##",
          "#22hh3###", "#h22hhh3#", " #hhhh33#", "  #h333#", "   ####")
    g.put(16, 51,
          "   #######", "  #2hhhhhhu###", " #2hhhhhhhhhhu##", " #huuuhhhhhhhhhu##",
          "#2hhhhhhhhhhhhhhu#", "#huuuuuuhhhhhhhuu#", " #hhhhhhhhhhhuuu#",
          " #uuuuuuhhhuuuu#", "  #hhhhhuuuuu##", "   #uuuuuu###", "    ######")
    g.put(29, 48,
          "           ####", "         ##hhh3#", "       ##hhh33h#", "     ##h333hhh3#",
          "    #2233hhhh33#", "   #22hh3hh3333#", "   #2hhhh3hhh33#", "  #22hhh333333#",
          "  #hhhh3hh3333#", " #hhh33hhh3333#", " #h333hh33333#", "  #hh3333333#",
          "   #3333333#", "    #######")
    g.pair(4, 59, " ######", "..#777#", "..#777#", "..#777#", "..#####")
    # Tuxedo cat with white mittens, clear green eyes and a pink nose.
    g.put(14, 46,
          "   ############", "  #KKKKKKNMNNNO#", "  #KJKKKKLNMMNO#", "  #KKKKKLLONNNO#",
          "  #KKKLLLMMNNO#", "  #KKLL#KLLMN#", " #JKKKL#KKKLM#", " #KKKKL#KKKKL#",
          " #KLKLL#KLKLL#", "  ##### #####")
    g.put(9, 33,
          "  ##            ##", "  #M#          #N#", "  #NM##      ##MN#",
          "  #NSNM######NNRN#", "  #NTSONMNNMNONRN#", "  #MNNNMONNOMNNNO#",
          " #MNNNNOOOOOONNNNO#", " #MNN##NNLLNN##NNO#", "#MNNCPPCOKKOCPPCNNO#",
          "#MNNCPPDKJJKDPPCNNO#", "#MNNNEENKJJKNEENNO#", " #MMNOKKKTTKKKONNO#",
          " #KKKKKKK##KKKKKK#", "  #LNKKK#KK#KKKNL#", "   ##LLKKKKKLL##", "     ##########")
    g.put(7, 44, " LLLL", "K    K", "  KKL")
    g.put(25, 44, "  LLLL", " K    K", "  LKK")


def request_apprentice(g):
    shirt(g, WOOL, 3)
    rolled_sleeves(g, FAIR, 3)
    belt(g, 3, metal="KL")
    # Singed neckerchief, a narrow leather bib and a pocket for the small tongs.
    g.put(14, 29, "   ##############", "  #T8888888888777#", " #8888888777777777#",
          " #7888888888877777#", "  #77788888887777#", "   ##7777777777##", "     ##888887##",
          "       ##77##", "         ##")
    g.pair(12, 31, " ####", "#3445#", "#3455#", "#3455#", "#3455#", "#3455#",
           " #4455#", " #4455#", " #4455#", " #4455#", " #4455#", shade=("34", "45"))
    g.form(39, [16, 14, 14, 14, 13, 13]+[12]*14, "4")
    g.line("3", (16, 40), (27, 40))
    g.poly("5", (29, 41), (32, 42), (33, 45), (34, 52), (34, 57), (21, 57),
           (27, 55), (31, 50))
    g.pair(14, 39, "####", "#34#", "#A5#", "#55#", " ##", shade=("34", "45"))
    g.put(18, 43,
          "  ##    ##", " #KL#  #LM#", " #KM#  #LM#", "  #KL##LM#", "   #LKKM#",
          "    #AM#", "   #L##M#", " ##########", " #34444445#", " #A45555A5#",
          " #45555555#", " #45555555#", "  #555555#", "   ######")
    # One oversized work glove and soot on the exposed arm.
    g.put(4, 51, " ##########", " #34444445#", " #45555555#", " #A55555A5#",
          "  #455555#", "  ########", "  #455555#", "  #455555#", "  #455555#",
          "  #444555#", "  #555555#", "  #555555#", "  ########")
    g.put(36, 49, " u4", "  54", " 4 u", "  u", "    4", "   5u", "  4")
    g.put(9, 39, "M", " NN", "N M")
