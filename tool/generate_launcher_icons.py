"""Generate launcher icons for Android and the web. Requires Pillow."""

from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parent.parent
SIZE = 1024
BACKGROUND = "#07534F"
ACCENT = "#16A897"
WHITE = "#FFFFFF"


def foreground(scale=1.0, monochrome=False):
    image = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(image)

    def rect(box):
        return tuple(round(512 + (coordinate - 512) * scale) for coordinate in box)

    draw.rounded_rectangle(
        rect((240, 332, 784, 692)), radius=round(58 * scale), fill=WHITE
    )
    draw.rounded_rectangle(
        rect((312, 402, 560, 426)),
        radius=round(12 * scale),
        fill=(0, 0, 0, 0) if monochrome else ACCENT,
    )
    draw.rounded_rectangle(
        rect((552, 470, 808, 606)),
        radius=round(35 * scale),
        fill=WHITE if monochrome else ACCENT,
    )
    draw.ellipse(
        rect((612, 516, 656, 560)),
        fill=(0, 0, 0, 0) if monochrome else WHITE,
    )
    return image


def save(image, path, size):
    target = ROOT / path
    image.resize((size, size), Image.Resampling.LANCZOS).save(target)


def icon(*, maskable=False):
    image = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(image)
    if maskable:
        draw.rectangle((0, 0, SIZE, SIZE), fill=BACKGROUND)
    else:
        draw.rounded_rectangle((0, 0, SIZE, SIZE), radius=220, fill=BACKGROUND)
    image.alpha_composite(foreground(scale=1.0 if maskable else 1.16))
    return image


def main():
    res = Path("android") / "app" / "src" / "main" / "res"
    save(foreground(), res / "drawable-nodpi" / "ic_launcher_foreground.png", SIZE)
    save(
        foreground(monochrome=True),
        res / "drawable-nodpi" / "ic_launcher_monochrome.png",
        SIZE,
    )
    for folder in ("drawable", "drawable-v21"):
        save(icon(), res / folder / "splash_logo.png", 160)
    save(icon(), Path("assets") / "icons" / "app_icon.png", 512)
    for density, size in (
        ("mdpi", 48),
        ("hdpi", 72),
        ("xhdpi", 96),
        ("xxhdpi", 144),
        ("xxxhdpi", 192),
    ):
        save(icon(), res / f"mipmap-{density}" / "ic_launcher.png", size)
    for size in (192, 512):
        save(icon(), Path("web") / "icons" / f"Icon-{size}.png", size)
        save(
            icon(maskable=True),
            Path("web") / "icons" / f"Icon-maskable-{size}.png",
            size,
        )
    save(
        foreground(monochrome=True),
        Path("web") / "icons" / "Icon-monochrome-512.png",
        512,
    )
    save(icon(), Path("web") / "favicon.png", 48)


if __name__ == "__main__":
    main()
