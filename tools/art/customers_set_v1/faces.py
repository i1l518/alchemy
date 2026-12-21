"""Eyes share the woodcutter's pupil columns. Each head has its own finish."""

from .grid import COPPER, DEEP, FAIR, TAN, skin


# Left edge from the cheekbones at row 20 to the chin. The right edge mirrors it.
JAWS = {
    "oval":   [13, 13, 13, 13, 14, 14, 14, 15, 16, 17, 18, 20],
    "round":  [13, 13, 13, 13, 13, 13, 14, 14, 15, 16, 17, 19, 21],
    "broad":  [12, 12, 12, 12, 12, 12, 13, 13, 13, 14, 15, 16, 19],
    "long":   [13, 13, 13, 13, 13, 13, 14, 14, 14, 15, 16, 17, 18, 20],
    "young":  [13, 13, 13, 13, 13, 14, 14, 15, 16, 18, 20],
}


def face(g, tone, jaw, brow, *, eyes="level", lips=6):
    shine, base, shadow, crease = tone
    # Ears, lower rim and the reflected light on the left cheek.
    g.put(10, 17, *skin(tone, " ### ", "#h33#", "#3443", "#3544",
                         "#3344", " #344", "  ##4", "    #"))
    g.put(33, 17, *skin(tone, " ### ", "#334#", "3454#", "4454#",
                         "4444#", "444# ", "44#  ", "#    "))
    edges = [19, 16, 14, 13, 13, 12] + [12]*8 + JAWS[jaw]
    g.form(6, edges, base)
    for y, x in enumerate(edges[3:-1], 9):
        r = 46-x
        g.put(r-2, y, shadow*3)
        if y > 24:
            g.put(x+1, y, shadow)
        if y > 27:
            g.put(r-4, y, shadow*2)
    last = 5 + len(edges)
    x = edges[-1]
    g.put(edges[-2], last-1, "#"*(x-edges[-2]) + shadow*(48-2*x) + "#"*(x-edges[-2]))
    g.put(15, 19, shine*2, " " + shine*2)
    # The whites flank two dark dots, three dots tall like the reference.
    if eyes == "tired":
        g.pair(16, 16, shadow*6, " " + crease + "PP" + crease, " JPPJ", " JPPJ")
    else:
        lower = "JPPJ" if eyes == "wide" else " PP "
        g.pair(17, 16, shadow + crease*3, "JPPJ", "JPPJ", lower)
    if eyes == "worried":
        g.pair(16, 13, "    ##", "####"+brow*2, " "+brow*3)
    else:
        g.pair(17, 14, "#####", brow*4 + crease)
    # Nose and closed lips. The lower lip catches only a thin shadow.
    if jaw == "young":
        g.put(22, 20, *skin(tone, "hh 4", " 44 "))
    else:
        g.put(21, 19, *skin(tone, " hh  4", " hh  4", "4    4", " 5445 "))
    g.put(23-lips//2, 26, shadow + "#"*lips + shadow)
    g.put(25-lips//2, 28, shadow*(lips-2))


def adventurer(g):
    # A tied, windswept tail on the side opposite the sword hilt.
    g.put(31, 2,
          "     #####",
          "   ##AAA11##",
          "  #1AA111001#",
          " #1A11000010#",
          "#10100###0110#",
          "#0010#  #0110#",
          " #00#   #0A110#",
          " #0#    #01A10#",
          "  #     #01110#",
          "       #001110#",
          "       #01010#",
          "       #01100#",
          "      #01110#",
          "      #01100#",
          "     #01100#",
          "     #01000#",
          "     #1100#",
          "     #1000#   #",
          "    #010000###1#",
          "    #000011111#",
          "    #00000000#",
          "     ##00####",
          "       ##")
    g.put(30, 3, "   ###", "  #T88#", " #88877#", " #87777#", "  ######")
    face(g, TAN, "oval", "0")
    g.put(10, 1,
          "          ########",
          "       ###AAAAAA11###",
          "     ##AABBAAA1111A11##",
          "    #AABAAAA11100111A10#",
          "   #AABAAA11111AA0011A10#",
          "   #ABAAA1111AA110011110#",
          "  #AAAA111AAAA110#0110110#",
          "  #AA1111AAA1110#4#010010#",
          " #AA111AAA11100#433#01000#",
          " #A111AA11100##43334#0100#",
          " #A1AA11100##43333344#110#",
          " #1A11100##43333333344#10#",
          " #1A100##4333333333334#10#",
          " #1100#               #10#",
          " #A10#                #10#",
          " #A10#                #00#",
          "  #10#                #0#",
          "  #10#                #0#",
          "  #10#                #0#",
          "  #10#                #0#",
          "  #10#                #0#",
          "  #110#               ##",
          "   #10#",
          "   #10#",
          "    #0#",
          "     #")
    g.put(16, 14, "#")
    g.put(31, 14, "##")
    g.put(29, 20, "  4", " 4", "4")
    g.put(34, 22, "#A#", "#A#", " #")


def herbalist(g):
    g.put(5, 17,
          "    #####", "   #DDEEE#", "   #DEEF#",
          "  ##EEF#", " #DD#EF#", " #DE#EF#", "#DDE#EE#",
          "#DE##EF#", "#EE# #F#", "#F#   #", " #")
    face(g, COPPER, "round", "L")
    # Faded green folded linen with a pale stitched edge.
    g.put(10, 1,
          "         ##########",
          "     ####DDDDDDDDDE####",
          "   ##DDCCDDDDDDDDDDDDEE##",
          "  #DDCCDDDDDDDDDEEEEEEEEE#",
          " #EDCDDDDEEEEEEEDDDEEEEEEE#",
          " #DDDDDEEDDDDDDDDDDDDEEEEE#",
          "#EDDDDDDDDDEEEEEEEEDDDDEEEE#",
          "#EDDDDDEEEEhhhhhhhhEEEDDEEE#",
          "#EDDDEEhhhh########hhhhEEDE#",
          "#DDEhhh####KKLMMLLL####hhEE#",
          " #Eh###KKLLM##44##LLLMM##h#",
          " #E#KKLLLM##4uuuu4##LLLMM##",
          "  #KLLLM##4uuuuuuuu4##LLMM#",
          "  #KLM#              #LLM#",
          "  #KLM#              #MLM#",
          "  #LLM#              #MMM#",
          "  #KLM#              #MLM#",
          "  #LM#                #MM#",
          "   #M#                #M#",
          "    #                  #")
    g.put(16, 20, "4    4    4    4", " 444        444")
    g.put(18, 24, "4          4", "4          4")
    g.put(16, 22, "4", " 4")


def porter(g):
    face(g, DEEP, "broad", "O")
    g.put(10, 1,
          "       ###   #####",
          "   ####MMM###MNNOO###",
          "  #LMMMNMNOOMNNOMMMNO##",
          "  #MNNOOONOOONOOONNNOON#",
          " #NNNONO#####ONNONOOOONO#",
          " #ONOO##MNNNOOONNNOO###O#",
          "#MNNO#ONNOOO#ONNOO##NNNOO#",
          "#NNOO#NOO##OOONOOONNOONOO#",
          " #OOOO##ONNOOOO##ONOOOOO#",
          " ##OONOOONOOONONOO#######",
          " #ONNNNOOOO#####OONNONOO#",
          " #ONOO##########OOOOOOOO#",
          " #ONO#544444444444455#NO#",
          " #NNO#               #OO#",
          " #NOO#               #OO#",
          "  #NO#               #OO#",
          "  #OO#               #OO#",
          "   #O#               #O#",
          "    #                 #")
    g.put(6, 9, "  ###", " #T88##", " #88887#", "  #877#", " ##77#",
          " #887#", "#887#", "#877##", " #77#", " #87#", "  ##")
    g.put(10, 7,
          "      ################",
          "  ####TT88888888888877####",
          " #8TT888888888888887777777#",
          " #888888888877778888887777#",
          " #887777777788888877777777#",
          "  #####77777777777777#####",
          "       ##############")
    g.put(16, 13, "5544444444444555")
    g.put(16, 14, "######4444######")
    g.put(16, 15, "#NNOOO4444OOOON#")
    g.put(20, 21, "u4444445", " 55##55")
    g.put(16, 27, "5             55", "5             55",
          " 5           55", "  55       555", "    55555555")
    g.put(22, 29, "5##5", "####")


def guard(g):
    face(g, FAIR, "long", "5", eyes="tired")
    # Stubble and two short creases under the lowered lids.
    g.put(17, 20, "uuuu      uuuu")
    g.put(15, 24, "u                u", "u                u",
          "uu              uu", "uuu           uuuu", "uuuu  uuuu  uuuuu",
          " uuuuuuhhuuuuuuu", "  u4uuuuuuuu4uu", "   uu4uuu4uuu")
    # Red horsehair curls over the back of the helmet.
    g.put(4, 1,
          "          ##########",
          "        ##8TT8888877##",
          "      ##8T888777788877#",
          "     #8T88777####7777#",
          "    #888777##    ####",
          "    #88777#",
          "   #88777#",
          "   #8877#",
          "   #8777#",
          "  #8877#",
          "  #8777#",
          " #88777#",
          " #8777#",
          "#88777#",
          "##777#",
          " #77#",
          "  ##")
    g.put(9, 1,
          "        ##############",
          "      ##KJKKLKKLMNLLLL##",
          "     #KJKKLLMKKLMNLLLMMM#",
          "    #KJKLLLMMKKLMNMMMMMMM#",
          "   #KJKLLLMMMKKLMNLLMMMMMN#",
          "  #KJKLLLMMMMKLLMNLLMMMMMNN#",
          "  #KKLLLMMMMMKLLMNMMMMMMNNN#",
          " ############################",
          " #KJKKKKKKKKK#AA#KLLLLLLLLLM#",
          " #LLA#LLLLLL#AB3A#MMMMMM#AMM#",
          " #MMMMMMMMMM#3AA3#NNNNNNNNNN#",
          " #############33#############")
    # Hinged cheek guards frame the eyes instead of crossing the face.
    g.pair(10, 13,
           "#LKLM#", "#KLLM#", "#LKLM#", "#LAMN#", "#LMMN#", "#LLMN#", "#LLMN#",
           "#KLMN#", "#KLMN#", "#KLMN#", "#LKLM#", "#LMKM#", "#LMLMN#", " #MLMN#",
           " #MLMN#", "  #MLN#", "   #MN#", "    ##", shade=("KL", "LM"))
    g.put(16, 13, "uuuuuuuuuuuuuuuu", "h#####hhhh#####u", " 55554hhhh45555 ")
    g.put(18, 31, "4uuuu4uuu4uu")


def blacksmith(g):
    face(g, DEEP, "broad", "N")
    # Cropped steel-grey hair with short temple streaks.
    g.put(10, 2,
          "       ###  #####",
          "    ###LLM##LLMMN####",
          "   #LLLMMMLLMMNNMMLMN##",
          "  #LMMLLLMMNNNMMNNMMNNN#",
          " #LMLLMMMNNNNNMMNNNNONNN#",
          " #LMMNNNMNNNNNNNNNOOONNO#",
          " #MMNNNNNNOOOOOOOOOOOONO#",
          "#LMMNOOOOOO########OOOONO#",
          "#LMNNOO####55554445##OONO#",
          "#LMMNO#55444444444445#ONM#",
          "#KLMN#5444444444444555#NM#",
          "#KLMN#               #NML#",
          " #LMN#               #NMM#",
          " #LMN#               #NMM#",
          " #MMN#               #MNN#",
          "  #MN#               #MN#",
          "  #MN#               #MN#",
          "   #N#               #N#")
    g.put(16, 14, "######4444######", "#MMNNN4444NNNNM#")
    g.put(16, 20, " 555", "55#55", " #M55", " 55")
    g.put(27, 10, " 55", "  5#", " 55", "5")
    g.put(20, 21, " u444455", " 55##55")
    # Boxed beard with two iron-grey streaks; lips stay level under the moustache.
    g.put(11, 20,
          "  #MM#              #NN#",
          "  #LM#              #NN#",
          "  #LMN#            #MNN#",
          "  #MMN#  ########  #MNN#",
          " #MLMN###MMNNNNNN###NMNO#",
          " #LMMNNMNNON##ONNNNNNMNO#",
          " #MMNNNNNOO5445OOONNNNNO#",
          " #LMNNOOO5######5OOONNNO#",
          " #MMNNO###544445###ONNOO#",
          " #MMNNNNNOOONNOOONNNMNOO#",
          "  #LMMNNNNNMMNNNNNNMNNO#",
          "  #MMMNNMNNMMNNMMNNNNOO#",
          "   ##MNNMMNMNNNMMNNOO##",
          "     ##NNMNNNNNMNOO##",
          "       ############")
    g.put(10, 22, "#A#", "#A#", " #")


def hunter(g):
    face(g, TAN, "oval", "O", lips=4)
    # Pine-green hood with a fur edge and two loose, dark locks.
    g.put(7, 1,
          "             ########",
          "          ###DDDDDEEE###",
          "        ##DCCDDDDDEEEEEF##",
          "      ##DCDDDDDDEEEEFFEEEF##",
          "     #DCDDDDEEEEFFFFFFFEEEEF#",
          "    #DDDDDEEFF########FFEEEEF#",
          "   #DDDDDEFF##2222KKKK##FFEEF#",
          "   #DDDEFF##2K2KKKKKKLKK##FEEF#",
          "  #DDDEF##22KKLK#LL#KLLLKK#FEF#",
          "  #DDEF#22KKL###O##O###KLKL#FFF#",
          " #DDEF#22LKL#NOONNNNNOO#KLKL#FF#",
          " #DEF#2KK#NNOO##44#OOOON#LKLK#FF#",
          " #DE#2KK#NOO##443344###OO#LKL#EF#",
          " #EF#2KL#NO#          #OO#KLL#EF#",
          " #EF#2KL#NO#          #OO#LLK#EF#",
          "#DE#2KL#NO#            #OO#LKL#FF#",
          "#DE#KKL#NO#            #OO#LKL#FF#",
          "#DE#KKL#NO#            #OO#LKL#FF#",
          "#DE#2KL#NO#            #OO#LKL#FF#",
          "#DE#KKL#NO#            #OO#LKL#FF#",
          "#DE#2KL#NO#            #OO#LKL#FF#",
          "#DE#KKL#NO#            #OO#LLL#FF#",
          "#DE#2KL#NO#            #OO#LKL#FF#",
          "#EE#KLL#NO#            #OO#LLL#FF#",
          "#EF#LKL#NO#            #OO#LKL#FF#",
          "#EF#KL#ONO#            #OOO#LL#FF#",
          "#EF#L#ONNO#            #NOO#LL#FF#",
          " #F#L#ONO#              #NO#LL#F#",
          " #FLL#ONO#              #NOO#LLF#",
          "  #LL#NOO#              #NOO#LL#",
          "    #ONNO#              #ONOO#",
          "    #ONO#                #ONO#",
          "     #OO#                #OO#",
          "      #O#                #O#",
          "       #                  #")
    g.put(15, 13, "#OO#4433333344#OO#",
          "O######3333######O", "O#NOOO533335OOON#O", "#3455533333355544#",
          "#3JPPJ333333JPPJ4#", "#3JPPJ333333JPPJ4#",
          "#h3PP33hh3343PP34#", "#hh3333hh33433344#",
          "#4403343333433044#", "#4033335445333304#",
          "#3333333333333344#", "#3333333333333344#",
          "#3333333333333344#", "#333334####433344#",
          "#4333333333333444#")


def farmer(g):
    face(g, COPPER, "long", "L")
    g.pair(12, 10, " #KKLM#", "#KLLM#", "#KLLM#", "#LLM#", "#LLM#",
           "#LLM#", "#LLM#", "#KLM#", " #LM#", " #MM#", "  ##",
           shade=("KL", "LM"))
    g.put(15, 13, "444444444444444444")
    # Straw crown, red hatband and the slightly drooping woven brim.
    g.put(10, 1,
          "        ############",
          "     ###2AAAAAA33331###",
          "    #22A33A33A33A331311#",
          "   #2AA33A33A33A33131111#",
          "   #AA33A33A33A331311111#",
          "  #AA33A33A33A33131111114#",
          "  #8855555555555555555577#",
          "  #8888888888777777777777#")
    g.put(2, 8,
          "      #########              #########",
          "   ###22AAAAAAA##############333331111###",
          "  #22AAAAA33333AAA3AAAAAA3333313313111111#",
          " #3A33A33A33A33A33A33A33A33131131131131114#",
          "#A33133133133133133133133133111311131113114#",
          "#311144455555##################555554441114#",
          " ###555##                          ##555###",
          "    ###                              ###")
    g.put(8, 2, "55", "52555", " 5A2355", "  532A35", "   55A135", "     55335",
          "        535", "         55")
    g.put(16, 20, " 4444      4444", "4   4      4   4", " 4            4")
    g.put(13, 22,
          "      ###4444###",
          "    ##KKK####LLL##",
          "   #KKKKLL##LLLLMM#",
          "  #KKLLLLM##MLLLLMM#",
          " #KLLLMM##uu##MMLLMM#",
          " #LLMM#4######4#MMLM#",
          " #LMM#  4    4  #MMM#",
          " #MM#            #MM#",
          "  ##              ##")
    g.put(22, 30, "4444", " 44")


def student(g):
    # A blunt bob, a short fringe and two enamel barrettes.
    g.form(1, [19, 15, 13, 12, 11, 11] + [10]*19
           + [9, 9, 10, 11, 13, 16], "O")
    face(g, FAIR, "young", "N", eyes="wide", lips=4)
    g.put(10, 1,
          "         ##########",
          "     ####NNNNNNNNNO####",
          "   ##MNNNMMMMMNNNNNNNNO##",
          "  #MNNMMLMMMMMMNNNNNNNNOO#",
          " #MNNMMLMMMMNNNMNNNNNNNNOO#",
          " #MNMMLMMMNNNMNNNNNNNNNNOO#",
          "#MNNMMMMNNNNNMNNNNNONNNNOOO#",
          "#NNMMMNNNNNNNMNNNMNONNNOOOO#",
          "#NNNMNNOONNNNNNNNMNONNNOOOO#",
          "#NNNNNOONNNNNOONNNOONNNOOOO#",
          "#NNNNNOONNNNNOONNNOONNOOOOO#",
          "#NNMNOOONNNNOOONNOOOOOOOOOO#",
          "#NNMNO##OOOOO#OOOO##OO#OOOO#",
          "#NNMNO#u#####u####uu###OOOO#",
          "#NNMNO#               #OOOO#",
          "#NNMNO#               #OOOO#",
          "#NNMNO#               #OOOO#",
          "#NNMNO#               #OOOO#",
          "#NNMNO#               #OOOO#",
          "#NNMNO#               #OOOO#",
          "#MNNNO#               #OOOO#",
          "#MNNNO#               #OONO#",
          "#NNNOO#               #OONO#",
          "#NNNOO#               #OONO#",
          "#NNNOO#               #OONO#",
          "#NNNOO#               #OOOO#",
          " #NNOO#               #OOO#",
          " #NNOO#               #OOO#",
          "  #OO#                 #O#",
          "   ##                   #")
    g.put(11, 10, " #BAA#", "#BAA# ", " ##BA#", " #BA#")
    # Thin round frames with a brass bridge on the nose.
    g.pair(14, 15, "   55555", "  52    #", " 5       #", "#5       #",
           " 5       #", " 5       #", "  5     #", "   #####",
           shade=("52", "#u"))
    g.put(23, 18, "AA", "55")
    g.put(17, 23, "uu          uu")


def merchant(g):
    face(g, TAN, "long", "O", eyes="tired")
    g.pair(11, 10, " #NNOO#", " #MNO#", " #MNO#", " #LNO#", " #LNO#",
           " #MNO#", " #MNO#", " #MNO#", "  #NO#", "  #NO#", "  #OO#",
           "   ##", shade=("LM", "MN"))
    # Velvet cap folds over a gilt band with a cabochon.
    g.put(8, 1,
          "          ################",
          "      ####SSSSSSSRRRRRRRRR####",
          "    ##SSTSSSSRRRRRSSRRRRRRRRRR#",
          "   #SSTSSSSRRRSSSSRRRRRRRRRRRRR#",
          "  #STSSSSRRRSSSSRRRRR##RRRRRRRR#",
          " #SSSSRRRRSSSRRRR####RRRRRRRRR#",
          " #SSSRRRSSRRR####RRRRRRRRR####",
          "#SSRRRSSRR###RRRRRRRRR####AA1#",
          "#SRRRRR###RRRRRRRR####AAA1111#",
          " #RR###RRRRRRR####AAA11115555#",
          "  ##RRRRRR####AAA11115555####",
          "   #RR####AAA11115555####",
          "   ###AAA11115555####",
          "    #############")
    g.put(20, 11, "      #######", "   ###4444444", "###4433333344")
    g.put(15, 14, "5######3333######5", " #NOOOO3333OOOON#")
    g.put(28, 5, "  ###", " #BAA#", "#BA7AA#", "#A8T71#", "#A8711#", " #A11#", "  ###")
    g.pair(16, 20, "455554", "45RR54", " 44")
    g.put(12, 22,
          " ##    ###4444###    ##",
          "#NN# ##MNN####NNN## #NN#",
          "#NO##MNNNO#33#ONNNN##NO#",
          " #NNNNNNO#4334#ONNNNNO#",
          "  ##OOO#4######4#OOO##",
          "    ###          ###")
    g.put(19, 29, "  ######", " #MNNOOO#", " #NNNOOO#",
          " #NNNONO#", "  #NOOO#", "   #OO#", "    ##")
    g.put(35, 21, "#A#", "#A#", "#1#", " #")


def request_father(g):
    face(g, TAN, "long", "5", eyes="worried")
    # A receding, uneven part and a stray forelock.
    g.put(10, 1,
          "             ######  ###",
          "        #####444445##45#",
          "      ##444u44445554455#",
          "    ##4u44344455555445##",
          "   #4u443444555444445555##",
          "   #444444555444455555555#",
          "  #4445555444555##555##55#",
          "  #4455544555###44#55#45#",
          " #44555545###433334#5#455#",
          " #445555##4333333334##455#",
          " #45555#43333333333344#55#",
          " #5545#433333333333334#45#",
          " #5455#               #55#",
          " #455#                #55#",
          " #455#                #45#",
          " #555#                #55#",
          "  #45#                #5#",
          "  #55#                #5#",
          "  #55#                #5#",
          "   #5#                #5#",
          "    #                  #")
    g.put(17, 20, "4444      4444")
    g.put(16, 22, "4              4", " 4            4")
    g.put(14, 24, "44                44", "444              444",
          " 44               4", " 44              44", "  444  4444   4444",
          "  4444443344444444", "   45444444444544",
          "    445444544544", "      44444444")
    g.put(21, 24, "443344")


def request_cat_owner(g):
    # A loose auburn bun gathered behind the crown.
    g.put(15, 0,
          "     ########",
          "   ##11110005##",
          "  #113110011005#",
          " #13110011000055#",
          " #11100110055555#",
          " #11001100555500#",
          "  #100100555005#",
          "   ##00055555##",
          "     ########")
    g.form(7, [15, 13, 11, 10, 10, 10, 10, 9, 9, 9, 9, 9, 10, 10, 10, 9, 9,
           9, 10, 10, 11, 12, 13, 15], "5")
    face(g, FAIR, "round", "5")
    g.put(9, 5,
          "         #####AA#####",
          "      ###11100##11105###",
          "    ##111110055500000105##",
          "   #1101110000555005550005#",
          "  #101110000055#55005550005#",
          "  #01100011005#u#5000055005#",
          " #0110000055##uhhu##55000055#",
          " #11000555##uhhhhhhu##555005#",
          "#101555###uhhhhhhhhhhu###5005#",
          "#00100#                 #0005#",
          "#01005#                 #5005#",
          "#01005#                 #5005#",
          "#1005#                   #505#",
          "#0005#                   #505#",
          " #00#                    #55#",
          " #05#                    #55#",
          " #05#                    #05#",
          "#105#                    #005#",
          "#005#                    #505#",
          "#005#                    #505#",
          " #005#                  #505#",
          " #0005#                #0055#",
          "  #550#                #555#",
          "   ###                  ###")
    g.put(16, 20, "u   u      u   u", " uuu        uuu")
    g.pair(16, 22, "u", " u", "  u")
    g.pair(10, 21, "  ###", " #BAA#", " #A#1#", " #AA1#", "  ###",
           shade=("BA", "A1"))


def request_apprentice(g):
    face(g, FAIR, "young", "0", lips=4)
    # Copper tufts, one shaved temple and an ash smudge from the forge.
    g.put(9, 1,
          "               ##      ##",
          "       ##    ##11#  ###1#",
          "       #1####1AA11##1A10#",
          "      #11A11AA1111AA1100#",
          "   ###1AAA1AA111A11100010##",
          "  #1AA11AAA1111A1100011000#",
          "   #111AA111A1110011110005#",
          "  #11A11111A1100011100005##",
          " #1A1110011100011100055555#",
          " #11110011000111000##55445#",
          "  #11001100011100##uu#5555#",
          "  #1001100#1100##uhhuu#445#",
          "  #00100##u#0##uhhhhuu#555#",
          "  #0100#    #          #45#",
          "  #010#                #55#",
          "   #10#                #55#",
          "   #00#                #55#",
          "   #0#                  ##",
          "    #")
    g.put(25, 11, "   5", "  45u", "  u4")
    g.put(14, 20, "u4u", "445554", "45NM554", "u4554u", "  4")
    g.put(29, 22, "u4 4", " 455", " u4")
    g.put(23, 27, " u4", "u54")
    g.put(12, 19, "u", "4")
