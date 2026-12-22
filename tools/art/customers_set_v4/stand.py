"""Relaxed standing body: slim neck, low shoulders, full chest, arms down.

The v2 shoulders are raised because the arms fold forward, so they cannot be
reused with hanging arms. Light comes from the upper left: K, L, M, then N.
"""

EDGE = {33: 13, 34: 11, 35: 8, 36: 6, 37: 5, 38: 4, 39: 4}
SPLIT = 53  # First row where the arm leaves the ribs.


def span(g, y, a, b, c):
    if b >= a:
        g.put(a, y, c*(b-a+1))


def silhouette(g):
    for y in range(33, 64):
        x0 = EDGE.get(y, 3)
        last = 16 if y == 33 else EDGE.get(y-1, 3)
        span(g, y, x0, 47-x0, "L")
        span(g, y, x0, max(x0, last-1), "#")
        span(g, y, 47-max(x0, last-1), 47-x0, "#")


def chest(g):
    # row: (light from, light to, shade from, dark from)
    tone = {38: (1, 0, 34, 99), 39: (1, 0, 33, 99), 40: (1, 0, 32, 99),
            41: (14, 17, 31, 99), 42: (14, 18, 30, 36), 43: (14, 18, 30, 35),
            44: (14, 17, 29, 34), 45: (15, 16, 29, 34), 46: (1, 0, 28, 34),
            47: (1, 0, 27, 33), 48: (1, 0, 25, 33), 49: (1, 0, 24, 33),
            50: (1, 0, 26, 32), 51: (1, 0, 28, 33), 52: (1, 0, 29, 33)}
    for y in range(38, 63):
        a, b, m, n = tone.get(y, (1, 0, 29, 33) if y < 56 else (1, 0, 28, 32))
        span(g, y, a, b, "K")
        span(g, y, m, 36, "M")
        span(g, y, n, 36, "N")
    # Cloth pulled from the near armpit, then shade beside the arm.
    for y, a, b in ((44, 12, 12), (45, 12, 13), (46, 12, 14), (47, 12, 15),
                    (48, 13, 17), (49, 15, 18)):
        span(g, y, a, b, "M")
    for y in range(50, 63):
        span(g, y, 12, 13 if y < 56 else 14, "M")


def near_arm(g):
    for y in range(36, 63):
        x0 = EDGE.get(y, 3) + 1
        k = {36: 11, 37: 10, 38: 9, 39: 8, 40: 8, 41: 7, 42: 7, 43: 6, 44: 6,
             45: 6, 50: 4, 51: 4, 52: 4}.get(y, 5 if y < 58 else 4)
        m = {41: 11, 42: 10, 43: 10, 44: 9, 45: 9, 46: 9, 50: 7, 51: 6,
             52: 7}.get(y, 8 if y < 58 else 7)
        span(g, y, x0, k, "K")
        if y >= 41:
            span(g, y, m, 10, "M")
        if y >= 46:
            g.put(10 if y < SPLIT else 9, y, "N")


def far_arm(g):
    for y in range(37, 63):
        x1 = 46 - EDGE.get(y, 3)
        m = {37: 40, 38: 40, 39: 40, 40: 39}.get(y, 40 if y < 50 else 39)
        n = {37: 99, 38: 43, 39: 42}.get(y, 42 if y < 50 else 41)
        if y >= 40:
            g.put(37, y, "MLL")
        span(g, y, m, x1, "M")
        span(g, y, n, x1, "N")


def gaps(g):
    # One line while the arm rests on the ribs, open below that.
    g.put(11, 42, "M", "N")
    g.put(36, 42, "N", "N")
    for y in range(44, SPLIT):
        g.put(11, y, "#")
        g.put(36, y, "#")
    for y in range(SPLIT, 64):
        w = 1 if y < 56 else 2
        g.put(10, y, "#" + "."*w + "#")
        g.put(36-w, y, "#" + "."*w + "#")


def collar(g):
    g.put(16, 32, "###")
    g.put(29, 32, "###")
    # Skin between the flaps, darkest right under the chin.
    g.put(19, 33, "5"*10)
    g.put(20, 34, "5"*8)
    g.put(21, 35, "444555")
    g.put(22, 36, "4455")
    g.put(23, 37, "45")
    for y, x, row in (
            (33, 15, "#KL#"), (34, 15, "#KKL#"), (35, 15, "#KKLL#"),
            (36, 14, "#KKKLLM#"), (37, 14, "#KKLLLMM#"), (38, 14, "#LLLLMML##"),
            (39, 14, "M#LM##MML#"), (40, 15, "M##MM#ML#"), (41, 16, "MM   M###"),
            (33, 29, "#LL#"), (34, 28, "#MLL#"), (35, 27, "#MMLL#"),
            (36, 26, "#MMMMLL#"), (37, 25, "#NMMMMML#"), (38, 24, "#NNMMMMML#"),
            (39, 24, "#NNM##MM#M"), (40, 24, "#NN#MM##M"), (41, 24, "##MM  MM")):
        g.put(x, y, row)
    # Shade where the flaps meet.
    g.put(22, 42, "MMMM", " MM ")


def request_father(g, rows):
    silhouette(g)
    chest(g)
    near_arm(g)
    far_arm(g)
    gaps(g)
    collar(g)
    for a, b in ((3, 10), (13, 34), (37, 44)):
        span(g, 63, a, b, "#")
