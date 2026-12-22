"""Body types. Every curve maps a row to an x on the left half; the right mirrors.

outer: shoulder and outside of the arm. inner: arm edge facing the ribs.
ribs: torso edge. pit: first row with a line between arm and chest.
Where ribs passes inner, the torso (a belly) lies in front of the arm.
"""
from dataclasses import dataclass


@dataclass(frozen=True)
class Build:
    outer: dict
    inner: dict
    ribs: dict
    pit: int = 42
    belly: tuple = ()  # Centre x, centre y, radius x, radius y.


AVERAGE = Build({33: 13, 34: 11, 35: 8, 36: 6, 37: 5, 38: 4, 40: 3, 63: 3},
                {42: 11, 52: 11, 53: 10, 63: 10},
                {42: 11, 52: 11, 53: 12, 56: 13, 63: 13})
MUSCULAR = Build({33: 9, 34: 6, 35: 4, 36: 2, 37: 1, 49: 1, 53: 2, 63: 3},
                 {43: 12, 50: 12, 54: 11, 63: 10},
                 {43: 12, 50: 12, 56: 14, 63: 15}, pit=43)
BURLY = Build({33: 11, 34: 8, 35: 6, 36: 4, 37: 3, 39: 2, 63: 2},
              {43: 11, 53: 11, 55: 10, 63: 10},
              {43: 11, 53: 11, 55: 12, 63: 12}, pit=43)
PLUMP = Build({33: 13, 34: 10, 35: 7, 36: 5, 37: 4, 39: 3, 44: 2, 63: 2},
              {43: 12, 49: 12, 51: 11, 63: 9},
              {43: 12, 49: 12, 52: 13, 54: 13, 59: 11, 63: 10}, pit=43)
PORTLY = Build({33: 12, 34: 9, 35: 7, 36: 5, 37: 4, 39: 3, 45: 2, 63: 2},
               {43: 11, 63: 9},
               {43: 11, 47: 11, 51: 10, 59: 10, 63: 11}, pit=43,
               belly=(23, 54, 14, 12))
FAT = Build({33: 11, 34: 8, 35: 6, 36: 4, 37: 3, 39: 2, 46: 1, 63: 1},
            {43: 10, 50: 9, 63: 7},
            {43: 10, 47: 9, 50: 8, 58: 8, 61: 9, 63: 10}, pit=43,
            belly=(23, 54, 16, 13))
SLIM = Build({33: 15, 34: 12, 35: 10, 36: 8, 37: 7, 39: 6, 63: 6},
             {43: 12, 51: 12, 52: 11, 63: 11},
             {43: 12, 51: 12, 52: 13, 55: 14, 63: 14}, pit=43)
SMALL = Build({33: 16, 34: 14, 35: 11, 36: 10, 37: 9, 39: 8, 63: 8},
              {43: 14, 51: 14, 52: 13, 63: 13},
              {43: 14, 51: 14, 52: 15, 55: 16, 63: 16}, pit=43)


def curve(points, y):
    keys = sorted(points)
    if y <= keys[0]:
        return points[keys[0]]
    for a, b in zip(keys, keys[1:]):
        if y <= b:
            return round(points[a] + (points[b]-points[a])*(y-a)/(b-a))
    return points[keys[-1]]
