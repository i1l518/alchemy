"""Tools and packs behind the shoulders use softer edges than the portraits."""


def adventurer(g):
    # Pommel and wrapped grip lean out over the left shoulder.
    g.put(0, 7,
          "  MMM", " MKLLM", "MKLLLNM", "MLLLMNM", " MLLMNM", "  MMMM",
          "  53335", "   5555", "   57375", "   57575", "    55775", "    57755",
          "    575775", "     55775", "     57755", "      5355")
    g.put(0, 20,
          "          555", "        55335", "      553A345", "    553AA345M",
          "  553AA345LLMM", " 5333345MLLLMM", "5334455MKLLLMMM", "55555   MKLLLMMM",
          "        MKLLLMMMM", "         MLLLMMMM", "         MKLLMMMM")


def herbalist(g):
    # Bundles of broad leaves and two flowering stems above a woven pack.
    g.put(1, 7,
          "   EE", "  ECDE", "  ECDE", "  EDDE  EE", "   EDE EDE",
          "    EDEDDDE", "EEE EDEDDE", "ECDDEEEDE", " ECDDDEE", "  EDDEEDDEE",
          "   EEEEDDE", "  EEDEEEE", " EDEEDDEE", " ECDDEEDE", "  EEDDEDE")
    g.put(7, 9, " R", "RSR", "STS", " RS", " E")
    g.put(1, 16, " RR", "RST", " RS", "  E")
    g.put(36, 8,
          "      EE", "     ECDE", "     EDDE", " EE  EDDE", " EDEEEEEE",
          " EDDDEEE  E", "  EDDDDE EDE", "  EEDDEEEDDE", "   EEDDEDEE",
          " EDDEEEDEE", " EDDDEEDEEE", "  EEDDEEDDE", "   EEDDEEE")
    g.put(42, 11, " RR", "RSR", "STS", " RS", " E")
    # The reeds alternate over and under the upright stakes.
    g.pair(1, 20,
           " 5555555555555", "5h333h333h3333", "54443444344434", " 5555555555555",
           " 5345534553455", " 5344434443444", " 5553455534555", " 5334333343333",
           " 5345534553455", " 5344434443444", "  553455534555", "  534333343333",
           "  555534553455", "  544434443444", "  553455534555", "   55555555555",
           shade=("h", "3"))


def porter(g):
    # Knotted blue-grey bundle, with a square parcel lashed behind it.
    g.form(9, [(6, 31), (4, 33), (3, 34), (2, 35), (2, 36), (1, 36),
               (1, 36), (1, 36)] + [(0, 36)]*9 + [(1, 36)]*5
           + [(2, 36)]*6, "M", "N")
    g.poly("L", (2, 15), (4, 12), (9, 10), (10, 12), (6, 17), (4, 21), (1, 23))
    g.line("N", (3, 14), (7, 11), (10, 10))
    g.line("M", (2, 19), (5, 17), (6, 14))
    g.line("N", (3, 26), (8, 20), (13, 18))
    g.put(1, 2,
          "  NN     N", " NKLN  NNLN", " NKLLN NLLN", " NLLMMNMLMN",
          "  NMLMNMMN", "  NNMMMLMN", "   NNNNNN", "   Nh33hN",
          "   N3333N", "   NNNNNN")
    g.line("L", (3, 23), (5, 21), (10, 19))
    g.line("N", (3, 29), (5, 26), (8, 22))
    g.put(0, 21,
          "5h5", "53355", " 533355", " N55333555", " NMM553333555", " NMMMM555333355",
          " NMMNMMMM555533", " NMNMMMMMMMM555")
    g.box("4", 25, 9, 45, 35, "5")
    g.put(33, 10,
          "3333333333335", "3333333333335", "5555555555555",
          "4444433334555", "4444444444545", "3355533334545",
          "4444444444545", "5555555555545", "4444444434545",
          "3333444444545", "4444444444545", "5555555555545",
          "4444444444545", "4444443444545", "4444444444545",
          "5555555555555", "3333333333335", "4444444444445", "5555555555555")
    g.box("3", 38, 8, 41, 31, "5")
    g.line("h", (39, 9), (39, 12))
    g.box("3", 28, 18, 46, 21, "5")
    g.put(38, 18, "5h35", "5h35", "5335", "5335")


def guard(g):
    # Leaf-shaped spearhead with an unpolished central ridge.
    g.put(38, 4,
          "     N", "    NLN", "    NKN", "   NKLMN", "   NKLMN",
          "  NKKLLMN", "  NKLLMMN", " NKLLLMMMN", " NLLLMMMMN",
          "  NLLMMMN", "   NLLMN", "    NNN", "   NLLLMN", "   NLMMMN",
          "    NNN")
    g.box("4", 41, 19, 45, 40, "5")
    g.line("3", (42, 20), (42, 35))
    g.put(38, 19, "   555555", "  5777775", " 5777555", " 575", " 575", "5775",
          "575", "55")


def blacksmith(g):
    # The haft behind the left arm runs into the steel head at a slight angle.
    for i in range(17):
        g.put(4+i//3, 20+i, "53445")
    g.put(0, 13,
          "         NNNN", "        NMLLMN", "       NMLLLMN", "   NNNNMMLMMMN",
          "  NKKNNLLLMMMN", " NKLLLMLMMNNNN", "NKLLLMMLMNNNN", "NKLLLMMNNN",
          " NLLLMMNNN", " NLLLMMN55", "  NLLMMN", "  NMMNN", "   NN")
    g.put(6, 26, "55555", "54445", "55555")


def hunter(g):
    # Recurved bow, string and horn tips on the left.
    g.line("5", (6, 6), (6, 34))
    g.put(0, 4,
          "      MM", "     MLM", "     MLM", "    5345", "   5345",
          "   535", "  5345", "  535", " 5345", " 5345", " 5345",
          "5345", "5345", "5345", "5345", "5345", "5345", "5345", "5345",
          " 5345", " 5345", " 5345", "  535", "  5345", "   535",
          "   5345", "    535", "    5345", "     535", "     5345")
    g.put(0, 20, "5445", "5555", "5445", " 5555", " 5445")
    # Muted red and linen fletching above a leather quiver.
    g.put(38, 4,
          " 5", "575     5", "5715   535", "5175  5h35", "5715  53h5",
          "5575  5h35", " 555  535", " 555  55", "  55  55", "  55  55",
          "  555 55", "  555 55", "   55 55", "   5555", "   5355",
          "   5355", "   5355")
    g.put(37, 21,
          " 55555555", " 534443455", " 543333345", " 554444445", "  55555455",
          "  5444555", "  544445", " 544445", " 544445", " 544445",
          " 54445", " 54445", "54445", "54445")


def farmer(g):
    # Wood handle angled into a bent, wide iron hoe blade.
    for y in range(18, 38):
        g.put(39-(y-18)//3, y, "53445")
    g.put(37, 16,
          "   55", "  5335", " N55555", " NLLLLNN", " NLLMMMLN", "  NNNLMLLN",
          "      NKLLN", "      NKLLN", "     NKLLMN", "     NKLLMN",
          "     NLLMMN", "     NMLMMN", "     NNNNN")
