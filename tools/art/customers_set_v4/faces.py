"""Face changes on top of the v2 heads. Eyes, brows and hair stay as they are."""


def request_father(rows):
    """Slimmer cheeks and jaw: narrows step by step from the ears to the chin."""
    jaw = {
        23: (12, "##43334333333333333444##"),
        24: (14, "#443333443344333444#"),
        25: (14, "#444333333333333444#"),
        26: (15, "#443334####433444#"),
        27: (15, "#44334#3333#43444#"),
        28: (16, "#44334444433444#"),
        29: (16, "#44444334444444#"),
        30: (17, "#544444444454#"),
        31: (18, "#4544454454#"),
        32: (19, "##444444##"),
        33: (21, "######"),
    }
    rows = list(rows)
    for y, (x, row) in jaw.items():
        rows[y] = "."*x + row + "."*(48-x-len(row))
    return rows
