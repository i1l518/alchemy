"""Convert workshop art to opaque 640x360 PNGs with 2x2 palette pixels."""

import argparse
from cmath import exp, phase
from collections import Counter
from functools import cache
from math import dist, hypot, isfinite, tau
from pathlib import Path
from statistics import median_low

from PIL import Image, ImageChops, ImageOps

from palette import RGB, Palette, load_palette, validate_palette


ART_SIZE = (320, 180)
OUTPUT_SIZE = (640, 360)


def linearize(channel: int) -> float:
    value = channel / 255
    if value <= 0.04045:
        return value / 12.92
    return ((value + 0.055) / 1.055) ** 2.4


LINEAR_SRGB = tuple(linearize(channel) for channel in range(256))


def weighted_oklab(color: RGB) -> tuple[float, float, float]:
    """Convert sRGB to Oklab and give chromatic differences extra weight."""
    red, green, blue = (LINEAR_SRGB[channel] for channel in color)
    l = (0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue) ** (1 / 3)
    m = (0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue) ** (1 / 3)
    s = (0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue) ** (1 / 3)
    lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    b = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    # Keep nearby hues distinct when the palette has few shades of each hue.
    return lightness, 2 * a, 2 * b


def cell_bounds(source_size: int, target_size: int) -> list[tuple[int, int]]:
    edges = [index * source_size // target_size for index in range(target_size + 1)]
    return [(start, max(start + 1, stop)) for start, stop in zip(edges, edges[1:])]


def edge_profile(image: Image.Image) -> list[float]:
    """Strength of each row boundary. Transpose the image to measure columns."""
    delta = ImageChops.difference(image, ImageChops.offset(image, 0, 1))
    r, g, b = delta.split()
    edges = ImageChops.lighter(ImageChops.lighter(r, g), b)
    # Ignore texture noise and cap strong contrasts.
    data = edges.point(lambda d: max(0, min(d - 12, 60))).tobytes()
    w = image.width
    # Row zero wraps around in ImageChops.offset and isn't a real boundary.
    strength = [0] + [sum(data[i:i + w]) for i in range(w, len(data), w)]
    # Normalize locally so a long straight edge doesn't drown out fine details.
    return [
        value / max(1, max(strength[max(0, i - 3):i + 4]))
        for i, value in enumerate(strength)
    ]


def detect_axis(weights: list[float], nominal: float) -> tuple[float, float]:
    """Estimate pitch and the signed boundary offset nearest the source origin."""
    length = len(weights)
    total = sum(weights)
    if length < 4 or sum(w > 0 for w in weights) < 3:
        return nominal, 0.0

    # At the grid frequency the edge vectors point the same way. Their angle
    # gives the offset, so no separate search over pixel phases is necessary.
    backwards = weights[::-1]

    def response(cycles: float) -> complex:
        rotation = exp(1j * tau * cycles / length)
        value = 0j
        for weight in backwards:
            value = value * rotation + weight
        return value / total

    # Search from two periods per image to two source pixels per period.
    coarse = [(k / 4, abs(response(k / 4))) for k in range(8, 2 * length + 1)]
    peak = max(strength for _, strength in coarse)
    # Sparse profiles need stronger evidence than densely sampled ones.
    noise = sum(w * w for w in weights) ** 0.5 / total
    regular = peak >= max(0.2, min(0.6, 3 * noise))
    expected = length / nominal

    def score(cycles: float, strength: float) -> float:
        # On irregular artwork guide a weak signal toward the intended scale.
        return strength if regular else strength - abs(cycles / expected - 1)

    if regular:
        # An integer grid also aligns with its harmonics. Prefer the fundamental.
        best = next(c for c, strength in coarse if strength >= peak * 0.97)
    elif nominal < 2:
        return nominal, 0.0
    else:
        best = max(coarse, key=lambda pair: score(*pair))[0]
    fine = (best + k / 64 for k in range(-16, 17))
    candidates = ((c, response(c)) for c in fine if 2 <= c <= length / 2)
    cycles, vector = max(candidates, key=lambda pair: score(pair[0], abs(pair[1])))
    pitch = length / cycles
    offset = phase(vector) * pitch / tau
    return pitch, 0.0 if abs(offset) < 1e-8 else offset


def center_bounds(length: int, pitch: float, offset: float) -> list[tuple[int, int]]:
    """Keep cells whose centers are in-frame and sample the middle 60% of each."""
    count = max(1, round((length - offset) / pitch))
    bounds = []
    for i in range(count):
        start = max(0, min(length - 1, round(offset + (i + 0.2) * pitch)))
        stop = min(length, round(offset + (i + 0.8) * pitch))
        bounds.append((start, max(start + 1, stop)))
    return bounds


def hue_weighted_distance(
    source: tuple[float, float, float],
    swatch: tuple[float, float, float],
    source_chroma: float,
    swatch_chroma: float,
    hue_weight: float,
    chroma_divisor: float,
) -> float:
    lightness, a, b = source
    swatch_lightness, swatch_a, swatch_b = swatch
    chroma_delta = source_chroma - swatch_chroma
    # The a/b distance splits into a chroma difference and a hue difference.
    # The hue term approaches zero as either color approaches neutral gray.
    hue_squared = max(0.0, (a - swatch_a) ** 2 + (b - swatch_b) ** 2 - chroma_delta ** 2)
    lightness_delta = lightness - swatch_lightness
    return (lightness_delta / hue_weight) ** 2 + (chroma_delta / chroma_divisor) ** 2 + hue_squared


def stabilize_centers(colors: list[RGB], width: int) -> list[RGB]:
    """Keep tiny variations in a flat patch from alternating between swatches."""
    cleaned = colors.copy()
    seen = bytearray(len(colors))
    for start in range(len(colors)):
        if seen[start]:
            continue
        patch = [start]
        seen[start] = 1
        for i in patch:
            left = i - 1 if i % width else -1
            right = i + 1 if (i + 1) % width else -1
            for j in (left, right, i - width, i + width):
                if 0 <= j < len(colors) and not seen[j] and dist(colors[i], colors[j]) <= 8:
                    seen[j] = 1
                    patch.append(j)
        if len(patch) > 1:
            channels = zip(*(colors[i] for i in patch))
            median = tuple(median_low(channel) for channel in channels)
            for i in patch:
                # Reject drift along chains of gradually changing colors.
                if dist(colors[i], median) <= 16:
                    cleaned[i] = median
    return cleaned


def despeckle_cells(colors: list[RGB], width: int, height: int) -> list[RGB]:
    cleaned = colors.copy()
    for y in range(height):
        for x in range(width):
            index = y * width + x
            neighbors = [
                colors[ny * width + nx]
                for ny in range(max(0, y - 1), min(height, y + 2))
                for nx in range(max(0, x - 1), min(width, x + 2))
                if (nx, ny) != (x, y)
            ]
            # Matching diagonal cells can be part of a one-cell outline.
            if not neighbors or colors[index] in neighbors:
                continue
            replacement, count = Counter(neighbors).most_common(1)[0]
            if count * 2 > len(neighbors):
                cleaned[index] = replacement
    return cleaned


def quantize(
    image: Image.Image,
    palette: Palette,
    *,
    hue_weight: float = 1.0,
    despeckle: bool = False,
    detect_grid: bool = False,
) -> Image.Image:
    if not isfinite(hue_weight) or hue_weight < 1.0:
        raise ValueError("--hue-weight must be a finite number of at least 1")

    rgba = image.convert("RGBA")
    if rgba.getchannel("A").getextrema() != (255, 255):
        # Flatten transparent inputs onto the first swatch, including hidden RGB.
        backdrop = Image.new("RGBA", rgba.size, (*palette[0], 255))
        rgba = Image.alpha_composite(backdrop, rgba)
    rgb = rgba.convert("RGB")
    pixels = rgb.load()
    if detect_grid:
        nominal = max(1.0, min(image.width / ART_SIZE[0], image.height / ART_SIZE[1]))
        dx, x0 = detect_axis(edge_profile(rgb.transpose(Image.Transpose.TRANSPOSE)), nominal)
        dy, y0 = detect_axis(edge_profile(rgb), nominal)
        x_bounds = center_bounds(image.width, dx, x0)
        y_bounds = center_bounds(image.height, dy, y0)
        print(
            f"Estimated grid: {len(x_bounds)}x{len(y_bounds)} cells, "
            f"pitch=({dx:.4f}, {dy:.4f}) px, offset=({x0:.4f}, {y0:.4f}) px"
        )
    else:
        x_bounds = cell_bounds(image.width, ART_SIZE[0])
        y_bounds = cell_bounds(image.height, ART_SIZE[1])
    grid_size = (len(x_bounds), len(y_bounds))
    swatches = tuple(weighted_oklab(color) for color in palette)
    swatch_chromas = tuple(hypot(a, b) for _, a, b in swatches)
    # Relative to lightness, raise chroma more gently than hue.
    chroma_divisor = hue_weight ** 0.75

    @cache
    def closest(color: RGB) -> RGB:
        lab = weighted_oklab(color)
        if hue_weight == 1.0:
            index = min(range(len(swatches)), key=lambda i: dist(lab, swatches[i]))
        else:
            chroma = hypot(lab[1], lab[2])
            index = min(
                range(len(swatches)),
                key=lambda i: hue_weighted_distance(
                    lab, swatches[i], chroma, swatch_chromas[i], hue_weight, chroma_divisor
                ),
            )
        return palette[index]

    centers = []
    for top, bottom in y_bounds:
        for left, right in x_bounds:
            samples = [pixels[x, y] for y in range(top, bottom) for x in range(left, right)]
            red, green, blue = zip(*samples)
            median = (median_low(red), median_low(green), median_low(blue))
            centers.append(median)

    if detect_grid and despeckle:
        centers = stabilize_centers(centers, grid_size[0])
    colors = [closest(color) for color in centers]
    if despeckle:
        colors = despeckle_cells(colors, *grid_size)
    result = Image.new("RGB", grid_size)
    result.putdata(colors)
    if grid_size != ART_SIZE:
        result = ImageOps.fit(result, ART_SIZE, method=Image.Resampling.NEAREST)
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument(
        "--hue-weight",
        type=float,
        default=1.0,
        help="favor hue and chroma over lightness in the Oklab distance (default: 1)",
    )
    parser.add_argument(
        "--detect-grid",
        action="store_true",
        help="estimate the pixel grid and sample cell centers before fitting to 320x180",
    )
    parser.add_argument(
        "--despeckle",
        action="store_true",
        help=(
            "replace isolated cells with the neighbor majority. With --detect-grid also "
            "stabilize nearly identical colors in flat areas"
        ),
    )
    args = parser.parse_args()
    try:
        palette = load_palette()
        with Image.open(args.input) as image:
            result = quantize(
                image,
                palette,
                hue_weight=args.hue_weight,
                despeckle=args.despeckle,
                detect_grid=args.detect_grid,
            ).resize(OUTPUT_SIZE, Image.Resampling.NEAREST)
        validate_palette(result, palette)
        result.save(args.output, format="PNG")
    except (OSError, ValueError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
