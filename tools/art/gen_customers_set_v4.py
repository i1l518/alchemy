"""Customers standing with their arms down.

Run py -3.14 -B tools/art/gen_customers_set_v4.py with Pillow installed.
Only art/candidates/customers_set_v4 is written.
"""

if __package__:
    from . import gen_customers_set_v1 as v1, gen_customers_set_v3 as v3
    from .customers_set_v4 import average, faces, round, slight, stand, strong
else:
    import gen_customers_set_v1 as v1
    import gen_customers_set_v3 as v3
    from customers_set_v4 import average, faces, round, slight, stand, strong

OUT = v3.OUT.with_name("customers_set_v4")


def request_father(palette):
    old = v3.old_rows("request_father", palette)
    return v3.compose("request_father", lambda g: stand.request_father(g, old),
                      faces.request_father(old))


# These draw their own pack, or carry none.
OWN_BACK = ("woodcutter", "porter", "guard", "herbalist", "hunter")


def head_cells(name, rows):
    cells = v3.head_cells(name)
    if name == "woodcutter":
        # The old logs have no outline colour, so it marks where the hair ends.
        cells = {(x, y) for x, y in cells
                 if y >= 30 or rows[y].find("#") <= x <= rows[y].rfind("#")}
    if name == "herbalist":
        # Leave out the old leaves that were painted next to the ear.
        cells = {(x, y) for x, y in cells
                 if x >= (0 if y < 12 else 10 if y < 24 else 12 if y < 26 else 14)}
    return cells


def person(module, name, head=list):
    def make(palette):
        old = v3.old_rows(name, palette)
        grid = v1.Grid()
        if name not in OWN_BACK and hasattr(v1.backs, name):
            getattr(v1.backs, name)(grid)
        getattr(module, name)(grid, old)
        rows = head(old)
        for x, y in head_cells(name, rows):
            if rows[y][x] != ".":
                grid.put(x, y, rows[y][x])
        return grid
    make.__name__ = name
    return make


PEOPLE = (
    request_father,
    person(strong, "woodcutter"),
    person(strong, "porter"),
    person(strong, "blacksmith"),
    person(round, "merchant", round.merchant_head),
    person(round, "request_cat_owner", round.cat_owner_head),
    person(round, "farmer"),
    person(average, "guard"),
    person(average, "adventurer"),
    person(slight, "hunter"),
    person(slight, "herbalist"),
    person(slight, "student"),
    person(slight, "request_apprentice"),
)


def main():
    palette = v1.load_palette()
    OUT.mkdir(parents=True, exist_ok=True)
    for make in PEOPLE:
        name, grid = make.__name__, make(palette)
        im = grid.rgba(palette).resize(v1.SIZE, v1.NEAREST)
        v1.validate(im, palette)
        v1.face_x(im, palette)
        im.save(OUT / f"{name}.png")
        print(OUT / f"{name}.png")


if __name__ == "__main__":
    main()
