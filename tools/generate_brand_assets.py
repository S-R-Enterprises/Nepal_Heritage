"""Generate the Nepal Heritage app icon and native splash artwork.

Run from the repository root:

    python tools/generate_brand_assets.py

The script is deterministic and only writes binary images into assets/images, so it is
safe to re-run after tweaking the colours or the pagoda mark below.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
IMAGES = ROOT / "assets" / "images"

FOREST = (32, 64, 32)
FOREST_LIGHT = (47, 90, 47)
PURPLE = (64, 32, 80)
GOLD = (240, 192, 80)
GOLD_DEEP = (176, 128, 28)

SUPERSAMPLE = 4


def _lerp(start, end, t):
    return tuple(round(start[i] + (end[i] - start[i]) * t) for i in range(3))


def _gradient(size, top, bottom):
    strip = Image.new("RGB", (1, size))
    for y in range(size):
        strip.putpixel((0, y), _lerp(top, bottom, y / (size - 1)))
    return strip.resize((size, size), Image.Resampling.BILINEAR)


def _background(size):
    base = _gradient(size, FOREST, FOREST_LIGHT)
    glow = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(glow)
    draw.ellipse(
        [-0.35 * size, 0.50 * size, 0.55 * size, 1.35 * size], fill=170
    )
    draw.ellipse(
        [0.72 * size, -0.25 * size, 1.30 * size, 0.35 * size], fill=80
    )
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.16))
    glow = glow.point(lambda value: int(value * 0.5))
    return Image.composite(Image.new("RGB", (size, size), PURPLE), base, glow)


def _pagoda(draw, cx, cy, mark_height, fill=GOLD, door=GOLD_DEEP):
    scale = mark_height / 71.3

    def point(x, y):
        return (cx + (x - 54.0) * scale, cy + (y - 52.5) * scale)

    def polygon(points):
        draw.polygon([point(x, y) for x, y in points], fill=fill)

    def rect(x0, y0, x1, y1):
        draw.rectangle([point(x0, y0), point(x1, y1)], fill=fill)

    # Finial.
    fx, fy = point(54, 19.0)
    radius = 2.1 * scale
    draw.ellipse([fx - radius, fy - radius, fx + radius, fy + radius], fill=fill)
    rect(53.3, 21.0, 54.7, 29.5)

    # Three tiered roofs and bodies.
    polygon([(47.5, 29.5), (60.5, 29.5), (68, 38.5), (40, 38.5)])
    rect(46, 38.5, 62, 45.5)
    polygon([(43, 45.5), (65, 45.5), (74.5, 53.5), (33.5, 53.5)])
    rect(44.5, 53.5, 63.5, 62.5)
    polygon([(41, 62.5), (67, 62.5), (80.5, 71.5), (27.5, 71.5)])
    rect(42.5, 71.5, 65.5, 81.5)
    rect(34.5, 81.5, 73.5, 88.5)

    # Doorway.
    x0, y0 = point(50.8, 73.2)
    x1, y1 = point(57.2, 81.5)
    draw.rounded_rectangle(
        [x0, y0, x1, y1], radius=2.6 * scale, fill=door
    )


def _ring(draw, cx, cy, radius, width):
    draw.ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius],
        outline=GOLD,
        width=width,
    )


def _downsample(image, size):
    return image.resize((size, size), Image.Resampling.LANCZOS)


def render_icon(size, rounded=False):
    canvas = size * SUPERSAMPLE
    image = _background(canvas).convert("RGBA")
    draw = ImageDraw.Draw(image)
    center = canvas / 2
    _ring(draw, center, center, 0.365 * canvas, max(1, int(0.011 * canvas)))
    _pagoda(draw, center, center + 0.012 * canvas, 0.50 * canvas)
    image = _downsample(image, size)
    if rounded:
        mask = Image.new("L", (canvas, canvas), 0)
        ImageDraw.Draw(mask).rounded_rectangle(
            [0, 0, canvas - 1, canvas - 1],
            radius=int(0.22 * canvas),
            fill=255,
        )
        image.putalpha(mask.resize((size, size), Image.Resampling.LANCZOS))
    return image


def render_foreground(size):
    canvas = size * SUPERSAMPLE
    image = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    _pagoda(ImageDraw.Draw(image), canvas / 2, canvas / 2, 0.46 * canvas)
    return _downsample(image, size)


def render_logo(size, ring_radius=0.38, mark_height=0.54):
    canvas = size * SUPERSAMPLE
    image = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    center = canvas / 2
    _ring(draw, center, center, ring_radius * canvas, max(1, int(0.013 * canvas)))
    _pagoda(draw, center, center, mark_height * canvas)
    return _downsample(image, size)


def _save_png(image, path, rgb=False):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.convert("RGB" if rgb else "RGBA").save(path, optimize=True)
    print(f"wrote {path.relative_to(ROOT)}")


def main():
    _save_png(render_icon(1024), IMAGES / "app_icon.png", rgb=True)
    _save_png(render_icon(1024, rounded=True), IMAGES / "app_icon_rounded.png")
    _save_png(render_logo(512), IMAGES / "splash_logo.png")

    android = ROOT / "android" / "app" / "src" / "main" / "res"
    legacy_sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    foreground_sizes = {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }
    splash_sizes = {
        "drawable-mdpi": 144,
        "drawable-hdpi": 216,
        "drawable-xhdpi": 288,
        "drawable-xxhdpi": 432,
        "drawable-xxxhdpi": 576,
    }
    for folder, size in legacy_sizes.items():
        _save_png(render_icon(size, rounded=True), android / folder / "ic_launcher.png")
    for folder, size in foreground_sizes.items():
        _save_png(
            render_foreground(size),
            android / folder / "ic_launcher_foreground.png",
        )
    for folder, size in splash_sizes.items():
        _save_png(render_logo(size), android / folder / "splash_logo.png")

    ios_icons = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    ios_icon_dir = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for filename, size in ios_icons.items():
        _save_png(render_icon(size), ios_icon_dir / filename, rgb=True)

    launch_dir = (
        ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"
    )
    logo = render_logo(144)
    _save_png(logo, launch_dir / "LaunchImage.png")
    _save_png(logo.resize((288, 288), Image.Resampling.LANCZOS), launch_dir / "LaunchImage@2x.png")
    _save_png(logo.resize((432, 432), Image.Resampling.LANCZOS), launch_dir / "LaunchImage@3x.png")

    web_icons = ROOT / "web" / "icons"
    _save_png(render_icon(192), web_icons / "Icon-192.png")
    _save_png(render_icon(512), web_icons / "Icon-512.png")
    _save_png(render_icon(192), web_icons / "Icon-maskable-192.png")
    _save_png(render_icon(512), web_icons / "Icon-maskable-512.png")
    _save_png(render_icon(64), ROOT / "web" / "favicon.png")


if __name__ == "__main__":
    main()
