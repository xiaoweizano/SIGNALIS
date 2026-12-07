#!/usr/bin/env python3
"""Build SIGNALIS platform icon assets from the restored master logo.

The master (assets/brand/source/signalis-logo-master.png) is an exact pixel crop
of the largest logo instance on the supplied brand board, produced by
tools/extract_signalis_logo.py. This script never redraws, recolors, simplifies,
traces, or crops the artwork. It only scales the complete image proportionally
and places it on a #050A14 canvas (with a feathered outer margin so no hard
rectangle edge appears on the plain canvas).

Requires Pillow (run with: uv run --with pillow python tools/build_brand_assets.py).
"""
from __future__ import annotations

import hashlib
import json
import math
import shutil
import struct
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "assets" / "brand"
BOARD = ROOT / "assets" / "logo-source" / "signalis-logo-master.png"
BOARD_COPY = BRAND / "source" / "signalis-brand-board.png"
MASTER = BRAND / "source" / "signalis-logo-master.png"
LOGO_COPY = BRAND / "logo" / "signalis-logo-original.png"

BG = (5, 10, 20, 255)  # Void #050A14
FEATHER = 16  # px of outer-margin fade; the logo itself is untouched

PNG_SIZES = [16, 24, 32, 48, 50, 64, 128, 150, 256, 512, 1024]
ICO_SIZES = [16, 24, 32, 48, 64, 128, 256]
ANDROID_DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}

PREVIEW_BG = "#050A14"
PANEL_BG = "#0A1222"
PANEL_EDGE = "#1C2C48"
SIGNAL_BLUE = "#087EFF"
ICE_CYAN = "#36D5FF"
ELECTRIC_VIOLET = "#7957FF"
SILVER = "#DCE8F5"
STEEL = "#8295AA"
AMBER = "#FFB45C"

TOKENS = [
    ("Void", "#050A14"),
    ("Deep Space", "#0A1222"),
    ("Signal Blue", "#087EFF"),
    ("Ice Cyan", "#36D5FF"),
    ("Electric Violet", "#7957FF"),
    ("Silver White", "#DCE8F5"),
    ("Muted Steel", "#8295AA"),
    ("Amber Alert", "#FFB45C"),
]

FONT_REGULAR = Path("C:/Windows/Fonts/segoeui.ttf")
FONT_BOLD = Path("C:/Windows/Fonts/segoeuib.ttf")
FONT_LIGHT = Path("C:/Windows/Fonts/segoeuil.ttf")
FONT_FALLBACK = Path("C:/Windows/Fonts/arial.ttf")

MANIFEST: dict = {
    "brand": "SIGNALIS",
    "tagline": "SEE WHAT COMES NEXT.",
    "principles": ["DISCOVER", "ANALYZE", "ANTICIPATE"],
    "canvas": "#050A14",
    "rules": {
        "artwork": "Exact pixel crop of the largest logo instance on the supplied brand board. "
                   "No redraw, recolor, simplification, tracing, vectorization, or clipping.",
        "scaling": "Proportional contain scaling only; aspect ratio preserved.",
        "clear_space": "Icon content occupies at most 80% of the canvas side (>=12% clear space "
                       "relative to the displayed width).",
        "background": "Solid #050A14 where a square/opaque canvas is required; Android adaptive "
                      "foreground is transparent and the background layer is #050A14.",
        "margin_fade": f"Outer {FEATHER}px of the restored crop fades into the canvas; logo pixels "
                       "inside that margin are background-level only.",
        "logo_variants": "No monochrome, simplified, or alternate logo variants are produced.",
    },
    "integration": {
        "flutter_project_detected": True,
        "app_source": [
            "pubspec.yaml", "lib/main.dart", "test/widget_test.dart", "analysis_options.yaml",
        ],
        "platform_icon_targets": [
            "windows/runner/resources/app_icon.ico",
            "macos/Runner/Assets.xcassets/AppIcon.appiconset",
            "android/app/src/main/res",
            "linux/packaging",
        ],
        "platform_runners_generated": True,
        "build_status": {
            "flutter_doctor": "no issues",
            "flutter_analyze": "passed",
            "flutter_test": "passed",
            "windows": "built: official CMake path (tools/build_windows_cmake.py) produced "
                       "build/windows/x64/runner/Release/signalis.exe; launch verified, window "
                       "title SIGNALIS. Standard flutter build windows still blocked by the "
                       "migration reading C++ sources encrypted by the document guard.",
            "android": "blocked: Gradle 9.5/AGP/Kotlin dependencies require network; proxy "
                       "upstream returned 502/TLS errors",
            "macos": "not buildable on a Windows host",
            "linux": "not buildable on a Windows host (WSL not installed)",
        },
        "note": "App source and platform runners live in this repository. Windows/Android builds "
                "were attempted but blocked by environment security/network controls; no failure "
                "is reported as success. See docs/BUILD_ENVIRONMENT.md.",
    },
    "assets": [],
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    for attempt in range(30):
        try:
            with path.open("rb") as handle:
                for chunk in iter(lambda: handle.read(1 << 20), b""):
                    digest.update(chunk)
            return digest.hexdigest()
        except PermissionError:
            if attempt == 29:
                raise
            digest = hashlib.sha256()
            time.sleep(0.5)


def read_bytes_retry(path: Path, attempts: int = 30, delay: float = 0.5) -> bytes:
    for attempt in range(attempts):
        try:
            return path.read_bytes()
        except PermissionError:
            if attempt == attempts - 1:
                raise
            time.sleep(delay)
    raise AssertionError("unreachable")


def font(size: int, bold: bool = False, light: bool = False) -> ImageFont.FreeTypeFont:
    path = FONT_BOLD if bold else FONT_LIGHT if light else FONT_REGULAR
    if not path.exists():
        path = FONT_FALLBACK
    try:
        return ImageFont.truetype(str(path), size)
    except OSError:
        try:
            return ImageFont.load_default(size)
        except TypeError:
            return ImageFont.load_default()


def load_master() -> Image.Image:
    """Return the complete crop as RGBA with a feathered outer margin."""
    rgb = Image.open(MASTER).convert("RGB")
    rgba = rgb.convert("RGBA")
    width, height = rgba.size
    mask = Image.new("L", (width, height), 255)
    pixels = mask.load()
    for y in range(height):
        for x in range(width):
            distance = min(x, y, width - 1 - x, height - 1 - y)
            if distance < FEATHER:
                pixels[x, y] = int(255 * distance / FEATHER)
    rgba.putalpha(mask)
    return rgba


def contain(logo: Image.Image, max_w: int, max_h: int) -> Image.Image:
    scale = min(max_w / logo.width, max_h / logo.height)
    size = (max(1, round(logo.width * scale)), max(1, round(logo.height * scale)))
    return logo.resize(size, Image.LANCZOS)


def ratio_for(size: int) -> float:
    # 0.80 still keeps clear space >= 12% of the displayed width (margin 12.5%).
    return 0.80 if size <= 48 else 0.78


def square_icon(logo: Image.Image, size: int, ratio: float, rounded: str | None = None) -> Image.Image:
    max_side = max(1, round(size * ratio))
    scaled = contain(logo, max_side, max_side)
    canvas = Image.new("RGBA", (size, size), BG)
    canvas.alpha_composite(scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2))
    if rounded is not None:
        canvas.putalpha(shape_mask(size, rounded))
    return canvas


def shape_mask(size: int, kind: str) -> Image.Image:
    scale = 4
    side = size * scale
    mask = Image.new("L", (side, side), 0)
    draw = ImageDraw.Draw(mask)
    if kind == "circle":
        draw.ellipse((0, 0, side - 1, side - 1), fill=255)
    elif kind == "rounded-square":
        draw.rounded_rectangle((0, 0, side - 1, side - 1), radius=round(side * 0.22), fill=255)
    elif kind == "squircle":
        points = []
        steps = 720
        for index in range(steps):
            angle = 2 * math.pi * index / steps
            cos_t, sin_t = math.cos(angle), math.sin(angle)
            x = math.copysign(abs(cos_t) ** 0.5, cos_t)
            y = math.copysign(abs(sin_t) ** 0.5, sin_t)
            points.append((side / 2 + x * side / 2, side / 2 + y * side / 2))
        draw.polygon(points, fill=255)
    else:
        raise ValueError(kind)
    return mask.resize((size, size), Image.LANCZOS)


def adaptive_foreground(logo: Image.Image, size: int) -> Image.Image:
    """Transparent foreground sized for the 108dp canvas.

    The complete logo bounding box is fitted inside the central 66dp safe-zone
    circle (with a small margin), so circular/squircle/rounded launcher masks
    never clip the logo.
    """
    safe_diameter = size * (66 / 108) * 0.98
    factor = safe_diameter / math.hypot(logo.width, logo.height)
    scaled = logo.resize(
        (max(1, round(logo.width * factor)), max(1, round(logo.height * factor))),
        Image.LANCZOS,
    )
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(scaled, ((size - scaled.width) // 2, (size - scaled.height) // 2))
    return canvas


def adaptive_view(logo: Image.Image, viewpoint: int = 108, display: int = 180,
                  kind: str = "circle", density: int = 4) -> Image.Image:
    """Render the 72dp visible area of an adaptive icon, then apply a launcher mask."""
    size = viewpoint * density
    fg = adaptive_foreground(logo, size)
    base = Image.new("RGBA", (size, size), BG)
    base.alpha_composite(fg)
    visible = round(size * 72 / 108)
    offset = (size - visible) // 2
    tile = base.crop((offset, offset, offset + visible, offset + visible))
    tile = tile.resize((display, display), Image.LANCZOS)
    tile.putalpha(shape_mask(display, kind))
    return tile


def save_png(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, format="PNG", optimize=True)


def apply_rounded(image: Image.Image, kind: str) -> Image.Image:
    result = image.copy()
    result.putalpha(shape_mask(image.width, kind))
    return result


def image_size_retry(path: Path, attempts: int = 30, delay: float = 0.5) -> tuple[tuple[int, int], str]:
    for attempt in range(attempts):
        try:
            with Image.open(path) as image:
                return image.size, image.mode
        except PermissionError:
            if attempt == attempts - 1:
                raise
            time.sleep(delay)
    raise AssertionError("unreachable")


def icns_sizes_retry(path: Path, attempts: int = 30, delay: float = 0.5) -> list[tuple[int, int]]:
    for attempt in range(attempts):
        try:
            with Image.open(path) as image:
                return sorted(list(image.ico.sizes()))
        except PermissionError:
            if attempt == attempts - 1:
                raise
            time.sleep(delay)
    raise AssertionError("unreachable")


def record(path: Path, platform: str, usage: str, note: str | None = None) -> None:
    entry = {
        "file": str(path.relative_to(ROOT)).replace("\\", "/"),
        "platform": platform,
        "usage": usage,
        "sha256": sha256(path),
    }
    if path.suffix.lower() == ".png":
        size, mode = image_size_retry(path)
        entry["width"], entry["height"] = size
        entry["mode"] = mode
    elif path.suffix.lower() == ".ico":
        entry["sizes"] = icns_sizes_retry(path)
    elif path.suffix.lower() == ".icns":
        entry["types"] = icns_types(path)
    if note:
        entry["note"] = note
    MANIFEST["assets"].append(entry)


# --------------------------------------------------------------------------- #
# Windows
# --------------------------------------------------------------------------- #

def build_windows(logo: Image.Image) -> None:
    directory = BRAND / "icons" / "windows"
    directory.mkdir(parents=True, exist_ok=True)
    icons = {size: square_icon(logo, size, ratio_for(size)) for size in ICO_SIZES}
    base = icons[256]
    path = directory / "signalis.ico"
    base.save(
        path,
        format="ICO",
        sizes=[(size, size) for size in ICO_SIZES],
        append_images=[icons[size] for size in ICO_SIZES if size != 256],
        bitmap_format="bmp",
    )
    with Image.open(path) as check:
        embedded = sorted(check.ico.sizes())
    if embedded != sorted((s, s) for s in ICO_SIZES):
        raise SystemExit(f"ICO sizes mismatch: {embedded}")
    record(path, "Windows", "Multi-resolution application icon", "16-256 px, 32-bit BMP payloads")


# --------------------------------------------------------------------------- #
# macOS
# --------------------------------------------------------------------------- #

ICNS_CHUNKS = [
    ("icp4", 16), ("ic11", 32), ("icp5", 32), ("ic12", 64), ("icp6", 64),
    ("ic07", 128), ("ic13", 256), ("ic08", 256), ("ic14", 512),
    ("ic09", 512), ("ic10", 1024),
]

ICONSET_FILES = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024),
]


def icns_types(path: Path) -> list[str]:
    data = path.read_bytes()
    if data[:4] != b"icns":
        raise SystemExit("Not an ICNS file")
    total, offset, types = struct.unpack(">I", data[4:8])[0], 8, []
    while offset < total:
        kind = data[offset:offset + 4].decode("ascii")
        length = struct.unpack(">I", data[offset + 4:offset + 8])[0]
        types.append(kind)
        offset += length
    return types


def build_macos(logo: Image.Image) -> None:
    directory = BRAND / "icons" / "macos"
    iconset = directory / "signalis.iconset"
    iconset.mkdir(parents=True, exist_ok=True)
    pngs: dict[int, bytes] = {}
    for name, size in ICONSET_FILES:
        path = iconset / name
        image = square_icon(logo, size, ratio_for(size))
        save_png(image, path)
        record(path, "macOS", f"Iconset source {name}", "Xcode AppIcon image; same master artwork")
        pngs[size] = read_bytes_retry(path)

    icns = directory / "signalis.icns"
    chunks = b""
    for kind, size in ICNS_CHUNKS:
        payload = pngs[size]
        chunks += kind.encode("ascii") + struct.pack(">I", len(payload) + 8) + payload
    icns.write_bytes(b"icns" + struct.pack(">I", len(chunks) + 8) + chunks)
    record(icns, "macOS", "Application icon", "ICNS with 16-1024 px PNG chunks")
    expected = [kind for kind, _ in ICNS_CHUNKS]
    if icns_types(icns) != expected:
        raise SystemExit("ICNS chunk validation failed")


# --------------------------------------------------------------------------- #
# Linux / general PNG
# --------------------------------------------------------------------------- #

def build_linux(logo: Image.Image) -> None:
    directory = BRAND / "icons" / "linux"
    directory.mkdir(parents=True, exist_ok=True)
    for size in PNG_SIZES:
        path = directory / f"signalis-icon-{size}.png"
        save_png(square_icon(logo, size, ratio_for(size)), path)
        note = "Upscaled from the 326x258 restored master" if size > 326 else None
        record(path, "Linux", f"Application icon {size} px", note)
        if size in (256, 512, 1024):
            # Common extra copy names used by desktop packaging.
            alias = directory / f"signalis-{size}.png"
            shutil.copyfile(path, alias)
            record(alias, "Linux", f"Application icon alias {size} px", note)


# --------------------------------------------------------------------------- #
# Android
# --------------------------------------------------------------------------- #

def build_android(logo: Image.Image) -> None:
    android = BRAND / "icons" / "android"
    res = android / "res"
    for density, scale in ANDROID_DENSITIES.items():
        folder = res / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)

        legacy_size = round(48 * scale)
        legacy = square_icon(logo, legacy_size, 0.72, rounded="rounded-square")
        save_png(legacy, folder / "ic_launcher.png")
        record(folder / "ic_launcher.png", "Android",
               f"Legacy launcher icon {legacy_size} px ({density})",
               "Rounded-square canvas; full logo contained")

        round_icon = square_icon(logo, legacy_size, 0.66, rounded="circle")
        save_png(round_icon, folder / "ic_launcher_round.png")
        record(folder / "ic_launcher_round.png", "Android",
               f"Legacy round launcher icon {legacy_size} px ({density})",
               "Circular canvas; full logo contained")

        fg_size = round(108 * scale)
        fg = adaptive_foreground(logo, fg_size)
        save_png(fg, folder / "ic_launcher_foreground.png")
        record(folder / "ic_launcher_foreground.png", "Android",
               f"Adaptive foreground {fg_size} px ({density})",
               "Transparent background; logo inside 66dp safe zone")

        corner = fg.getpixel((0, 0))[3]
        if corner != 0:
            raise SystemExit("Adaptive foreground corners must be transparent")

    anydpi = res / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    adaptive_xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '</adaptive-icon>\n'
    )
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        path = anydpi / name
        path.write_text(adaptive_xml, encoding="utf-8")
        MANIFEST["assets"].append({
            "file": str(path.relative_to(ROOT)).replace("\\", "/"),
            "platform": "Android",
            "usage": "Adaptive icon declaration",
            "sha256": sha256(path),
        })

    values = res / "values"
    values.mkdir(parents=True, exist_ok=True)
    color_xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<resources>\n'
        '    <color name="ic_launcher_background">#050A14</color>\n'
        '</resources>\n'
    )
    color_path = values / "ic_launcher_background.xml"
    color_path.write_text(color_xml, encoding="utf-8")
    MANIFEST["assets"].append({
        "file": str(color_path.relative_to(ROOT)).replace("\\", "/"),
        "platform": "Android",
        "usage": "Adaptive icon background color (#050A14)",
        "sha256": sha256(color_path),
    })

    store = android / "signalis-play-store-512.png"
    save_png(square_icon(logo, 512, 0.76).convert("RGB"), store)
    record(store, "Android", "Play Store icon 512x512", "Opaque #050A14; Google Play applies its own mask")


# --------------------------------------------------------------------------- #
# Previews
# --------------------------------------------------------------------------- #

def paste_center(canvas: Image.Image, image: Image.Image, box: tuple[int, int, int, int]) -> tuple[int, int]:
    x = box[0] + (box[2] - box[0] - image.width) // 2
    y = box[1] + (box[3] - box[1] - image.height) // 2
    if image.mode != "RGBA":
        image = image.convert("RGBA")
    canvas.alpha_composite(image, (x, y))
    return x, y


def panel(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], label: str, sub: str | None = None) -> None:
    draw.rounded_rectangle(box, radius=18, fill=PANEL_BG, outline=PANEL_EDGE, width=1)
    draw.text((box[0] + 28, box[1] + 20), label, font=font(22, bold=True), fill=SILVER)
    if sub:
        draw.text((box[0] + 28, box[1] + 52), sub, font=font(14), fill=STEEL)


def build_preview(logo: Image.Image) -> None:
    width, height = 1800, 1360
    preview = Image.new("RGBA", (width, height), Image.new("RGBA", (1, 1), PREVIEW_BG).getpixel((0, 0)))
    draw = ImageDraw.Draw(preview)

    draw.rectangle((0, 0, width, 4), fill=SIGNAL_BLUE)
    draw.text((70, 48), "SIGNALIS", font=font(58, bold=True), fill=SILVER)
    draw.text((72, 124), "S E E   W H A T   C O M E S   N E X T .", font=font(20), fill=ICE_CYAN)
    draw.text((width - 70, 60), "BRAND ASSET PREVIEW", font=font(20, bold=True), fill=SILVER, anchor="ra")
    draw.text((width - 70, 92), "restored from the supplied brand board", font=font(15), fill=STEEL, anchor="ra")
    draw.line((70, 172, width - 70, 172), fill=PANEL_EDGE, width=1)

    # Restored master
    panel(draw, (60, 195, 880, 735), "RESTORED MASTER",
          "exact pixel crop · no redraw / recolor / simplify / clip")
    master_rgba = logo.convert("RGBA")
    displayed = master_rgba.resize((round(master_rgba.width * 1.7), round(master_rgba.height * 1.7)), Image.LANCZOS)
    paste_center(preview, displayed, (80, 258, 860, 685))
    draw.text((88, 698), f"{master_rgba.width} × {master_rgba.height} px · source: assets/brand/source/signalis-logo-master.png",
              font=font(14), fill=STEEL)

    # Platform exports
    panel(draw, (910, 195, 1740, 735), "PLATFORM EXPORTS", "one master artwork · every platform")
    tiles = [
        ("WINDOWS  .ICO", square_icon(logo, 256, 0.78), "16 / 24 / 32 / 48 / 64 / 128 / 256"),
        ("macOS  .ICNS", square_icon(logo, 256, 0.78), "16 → 1024 · .iconset + .icns"),
        ("LINUX  PNG", square_icon(logo, 256, 0.78), "16 → 1024 px family"),
        ("ANDROID  ADAPTIVE", adaptive_view(logo, display=180, kind="circle"), "66dp safe zone · 512 store"),
    ]
    tile_w, gap, top = 180, 24, 322
    x = 938
    for label, image, caption in tiles:
        icon = image.resize((tile_w, tile_w), Image.LANCZOS)
        paste_center(preview, icon, (x, top, x + tile_w, top + tile_w))
        draw.text((x + tile_w // 2, top + tile_w + 24), label, font=font(15, bold=True), fill=SILVER, anchor="ma")
        draw.text((x + tile_w // 2, top + tile_w + 48), caption, font=font(11), fill=STEEL, anchor="ma")
        x += tile_w + gap
    draw.text((938, 700), "Every platform file is derived from the same 326 × 258 restored master — "
                          "no platform-specific redraw.", font=font(13), fill=STEEL)

    # Size ladder (actual pixels)
    panel(draw, (60, 755, 880, 1225), "ICON SIZE LADDER", "actual pixel size")
    draw.text((92, 838), "small-size legibility inspected in previews/small-sizes-inspection.png",
              font=font(13), fill=STEEL)
    ladder = [256, 128, 64, 48, 32, 24, 16]
    x = 92
    baseline = 1120
    for size in ladder:
        icon = square_icon(logo, size, ratio_for(size))
        preview.alpha_composite(icon, (x, baseline - size))
        draw.text((x + size // 2, baseline + 16), str(size), font=font(13), fill=STEEL, anchor="ma")
        draw.text((x + size // 2, baseline + 34), "px", font=font(10), fill=(58, 76, 102, 255), anchor="ma")
        x += size + 24

    # Android masks
    panel(draw, (910, 755, 1740, 1225), "ANDROID LAUNCHER MASKS",
          "72dp visible area · complete logo inside 66dp safe zone")
    masks = [("CIRCLE", "circle"), ("SQUIRCLE", "squircle"), ("ROUNDED", "rounded-square")]
    x = 978
    for label, kind in masks:
        tile = adaptive_view(logo, display=180, kind=kind)
        preview.alpha_composite(tile, (x, 840))
        draw.text((x + 90, 1040), label, font=font(15, bold=True), fill=SILVER, anchor="ma")
        draw.text((x + 90, 1064), "no clipping", font=font(12), fill=STEEL, anchor="ma")
        x += 260

    legacy = square_icon(logo, 96, 0.72, rounded="rounded-square")
    preview.alpha_composite(legacy, (978, 1110))
    draw.text((1090, 1122), "Legacy ic_launcher", font=font(15, bold=True), fill=SILVER)
    draw.text((1090, 1148), "rounded-square tile · 48–192 px", font=font(12), fill=STEEL)
    draw.text((1090, 1170), "Play Store 512 × 512 provided separately", font=font(12), fill=STEEL)

    # Footer tokens
    draw.line((70, 1248, width - 70, 1248), fill=PANEL_EDGE, width=1)
    draw.text((70, 1262), "DESIGN TOKENS / SUPPORTING SURFACES ONLY — NEVER APPLIED TO THE LOGO",
              font=font(13, bold=True), fill=STEEL)
    x = 70
    for name, hex_value in TOKENS:
        draw.rounded_rectangle((x, 1292, x + 36, 1328), radius=6, fill=hex_value, outline=PANEL_EDGE)
        draw.text((x + 48, 1294), name, font=font(13), fill=SILVER)
        draw.text((x + 48, 1312), hex_value, font=font(11), fill=STEEL)
        x += 213

    draw.text((width - 70, 1338), "Method: proportional contain scaling on #050A14 · outer 16 px feathered · no logo variants",
              font=font(12), fill=STEEL, anchor="ra")

    path = BRAND / "previews" / "brand-assets-preview.png"
    save_png(preview.convert("RGB"), path)
    record(path, "All", "Brand asset preview sheet", "Visual validation against the restored master")


def build_android_mask_preview(logo: Image.Image) -> None:
    width, height = 1500, 640
    preview = Image.new("RGBA", (width, height), Image.new("RGBA", (1, 1), PREVIEW_BG).getpixel((0, 0)))
    draw = ImageDraw.Draw(preview)
    draw.rectangle((0, 0, width, 4), fill=ELECTRIC_VIOLET)
    draw.text((60, 40), "ANDROID ADAPTIVE ICON — MASK CHECK", font=font(30, bold=True), fill=SILVER)
    draw.text((60, 84), "Foreground = exact restored artwork on transparency · background layer = #050A14",
              font=font(16), fill=STEEL)

    entries = [
        ("Circle", "circle", 330),
        ("Squircle", "squircle", 740),
        ("Rounded square", "rounded-square", 1150),
    ]
    for label, kind, center_x in entries:
        tile = adaptive_view(logo, display=260, kind=kind)
        preview.alpha_composite(tile, (center_x - 130, 180))
        draw.text((center_x, 476), label, font=font(20, bold=True), fill=SILVER, anchor="ma")
    draw.text((60, 560), "All three masks show the complete logo: orbit, central light point, glow and lens flares "
                         "remain uncropped.", font=font(14), fill=STEEL)
    draw.text((60, 588), "Full foreground artwork is fitted inside the central 66dp safe-zone circle of the 108dp canvas.",
              font=font(14), fill=STEEL)

    path = BRAND / "previews" / "android-mask-preview.png"
    save_png(preview.convert("RGB"), path)
    record(path, "Android", "Adaptive mask preview", "Circle, squircle and rounded-square launcher masks")


def build_small_size_preview(logo: Image.Image) -> None:
    width, height = 1400, 740
    preview = Image.new("RGBA", (width, height), Image.new("RGBA", (1, 1), PREVIEW_BG).getpixel((0, 0)))
    draw = ImageDraw.Draw(preview)
    draw.rectangle((0, 0, width, 4), fill=ICE_CYAN)
    draw.text((60, 36), "SMALL SIZE INSPECTION — 16 / 24 / 32 / 48 / 64 / 128 PX",
              font=font(26, bold=True), fill=SILVER)
    draw.text((60, 74), "Left: actual size. Below: nearest-neighbour enlargement to inspect pixel fidelity "
                        "(inspection only, not a deliverable).", font=font(14), fill=STEEL)

    x = 80
    for size in (16, 24, 32, 48, 64, 128):
        icon = square_icon(logo, size, ratio_for(size))
        preview.alpha_composite(icon, (x, 250 - size // 2))
        draw.text((x + size // 2, 278), f"{size}px", font=font(13), fill=STEEL, anchor="ma")
        x += max(size, 48) + 34

    baseline = 560
    x = 80
    for size, factor in ((16, 6), (24, 6), (32, 5), (48, 4)):
        icon = square_icon(logo, size, ratio_for(size)).resize((size * factor, size * factor), Image.NEAREST)
        preview.alpha_composite(icon, (x, baseline - icon.height))
        draw.text((x, baseline + 12), f"{size}px · {factor}× nearest", font=font(12), fill=STEEL)
        x += icon.width + 30

    draw.text((60, 640), "Thin orbital lines and the central light point degrade at 16-24 px; the artwork is never "
                         "simplified or redrawn to compensate.", font=font(13), fill=STEEL)
    draw.text((60, 672), "Clear space is kept at >= 12% of the displayed width at every size; no optical "
                         "re-crop or simplification is applied.", font=font(13), fill=STEEL)

    path = BRAND / "previews" / "small-sizes-inspection.png"
    save_png(preview.convert("RGB"), path)
    record(path, "All", "Small-size inspection sheet (actual + nearest enlargement)",
           "Legibility check for 16-128 px; no simplification applied")


def build_flutter_integration(logo: Image.Image) -> None:
    """Flutter/Xcode-ready payloads that can be merged without editing app code."""
    appicon = BRAND / "integration" / "macos" / "AppIcon.appiconset"
    appicon.mkdir(parents=True, exist_ok=True)
    for name, size in (
        ("app_icon_16.png", 16), ("app_icon_32.png", 32), ("app_icon_64.png", 64),
        ("app_icon_128.png", 128), ("app_icon_256.png", 256),
        ("app_icon_512.png", 512), ("app_icon_1024.png", 1024),
    ):
        path = appicon / name
        save_png(square_icon(logo, size, ratio_for(size)), path)
        record(path, "macOS", f"Flutter AppIcon asset {name}",
               "Drop-in replacement for macos/Runner/Assets.xcassets/AppIcon.appiconset")
    contents = {
        "images": [
            {"filename": "app_icon_16.png", "idiom": "mac", "scale": "1x", "size": "16x16"},
            {"filename": "app_icon_32.png", "idiom": "mac", "scale": "2x", "size": "16x16"},
            {"filename": "app_icon_32.png", "idiom": "mac", "scale": "1x", "size": "32x32"},
            {"filename": "app_icon_64.png", "idiom": "mac", "scale": "2x", "size": "32x32"},
            {"filename": "app_icon_128.png", "idiom": "mac", "scale": "1x", "size": "128x128"},
            {"filename": "app_icon_256.png", "idiom": "mac", "scale": "2x", "size": "128x128"},
            {"filename": "app_icon_256.png", "idiom": "mac", "scale": "1x", "size": "256x256"},
            {"filename": "app_icon_512.png", "idiom": "mac", "scale": "2x", "size": "256x256"},
            {"filename": "app_icon_512.png", "idiom": "mac", "scale": "1x", "size": "512x512"},
            {"filename": "app_icon_1024.png", "idiom": "mac", "scale": "2x", "size": "512x512"},
        ],
        "info": {"author": "xcode", "version": 1},
    }
    contents_path = appicon / "Contents.json"
    contents_path.write_text(json.dumps(contents, indent=2) + "\n", encoding="utf-8")
    record(contents_path, "macOS", "Flutter AppIcon Contents.json",
           "Matches the Flutter macOS template keys")

    linux_desktop = (
        "[Desktop Entry]\n"
        "Type=Application\n"
        "Name=SIGNALIS\n"
        "GenericName=Personal Technology Intelligence Center\n"
        "Comment=SEE WHAT COMES NEXT.\n"
        "Exec=signalis\n"
        "Icon=signalis\n"
        "Terminal=false\n"
        "Categories=Utility;\n"
        "StartupWMClass=signalis\n"
    )
    desktop_path = BRAND / "integration" / "linux" / "signalis.desktop"
    desktop_path.parent.mkdir(parents=True, exist_ok=True)
    desktop_path.write_text(linux_desktop, encoding="utf-8")
    record(desktop_path, "Linux", "Desktop entry template",
           "Exec/StartupWMClass are placeholders; adjust to the app binary name")


# --------------------------------------------------------------------------- #
# Manifest / entry point
# --------------------------------------------------------------------------- #

def main() -> None:
    if not MASTER.exists():
        raise SystemExit(f"Restored master is missing: {MASTER}. Run tools/extract_signalis_logo.py first.")
    if not BOARD.exists():
        raise SystemExit(f"Supplied brand board is missing: {BOARD}")

    logo = load_master()
    if logo.size != (326, 258):
        raise SystemExit(f"Unexpected master size {logo.size}")

    BRAND.joinpath("icons", "windows").mkdir(parents=True, exist_ok=True)
    BRAND.joinpath("icons", "macos").mkdir(parents=True, exist_ok=True)
    BRAND.joinpath("icons", "linux").mkdir(parents=True, exist_ok=True)
    BRAND.joinpath("icons", "android").mkdir(parents=True, exist_ok=True)
    BRAND.joinpath("previews").mkdir(parents=True, exist_ok=True)

    # Keep byte-identical copies of the supplied board and restored master.
    if BOARD.resolve() != BOARD_COPY.resolve():
        shutil.copy2(BOARD, BOARD_COPY)
    shutil.copyfile(MASTER, LOGO_COPY)

    build_windows(logo)
    build_macos(logo)
    build_linux(logo)
    build_android(logo)
    build_preview(logo)
    build_android_mask_preview(logo)
    build_small_size_preview(logo)
    build_flutter_integration(logo)

    MANIFEST["source"] = {
        "board": {
            "file": "assets/logo-source/signalis-logo-master.png",
            "width": 1536,
            "height": 1024,
            "sha256": sha256(BOARD),
            "description": "Supplied brand presentation board (not an isolated logo).",
        },
        "restored_master": {
            "file": "assets/brand/source/signalis-logo-master.png",
            "width": 326,
            "height": 258,
            "sha256": sha256(MASTER),
            "extraction_box": [30, 8, 356, 266],
            "method": "Exact pixel crop of the largest complete logo instance (top-left hero area).",
        },
        "original_copy": {
            "file": "assets/brand/logo/signalis-logo-original.png",
            "sha256": sha256(LOGO_COPY),
        },
        "board_copy": {
            "file": "assets/brand/source/signalis-brand-board.png",
            "sha256": sha256(BOARD_COPY),
        },
    }
    MANIFEST["integration_targets"] = {
        "windows": [{
            "asset": "assets/brand/icons/windows/signalis.ico",
            "target": "windows/runner/resources/app_icon.ico",
        }],
        "macos": [{
            "asset": "assets/brand/integration/macos/AppIcon.appiconset",
            "target": "macos/Runner/Assets.xcassets/AppIcon.appiconset",
            "note": "Drop-in folder (app_icon_*.png + Contents.json); keep the Bundle Identifier unchanged.",
        }, {
            "asset": "assets/brand/icons/macos/signalis.icns",
            "target": "Distribution / not used by the default Flutter Xcode template",
            "note": "Provided for packagers that use .icns directly.",
        }],
        "linux": [{
            "asset": "assets/brand/icons/linux/signalis-icon-{size}.png",
            "target": "/usr/share/icons/hicolor/{size}x{size}/apps/signalis.png",
            "note": "Set Icon=signalis in the desktop entry.",
        }, {
            "asset": "assets/brand/integration/linux/signalis.desktop",
            "target": "Distribution .desktop template",
            "note": "Exec/StartupWMClass are placeholders; adjust to the binary name.",
        }],
        "android": [{
            "asset": "assets/brand/icons/android/res",
            "target": "android/app/src/main/res",
            "note": "Merge mipmap-* and values/ic_launcher_background.xml; keep applicationId/namespace unchanged.",
        }],
        "play_store": [{
            "asset": "assets/brand/icons/android/signalis-play-store-512.png",
            "target": "Google Play Console store listing icon (512x512)",
        }],
    }
    MANIFEST["assets"] = sorted(MANIFEST["assets"], key=lambda item: item["file"])
    manifest_path = BRAND / "manifest.json"
    manifest_path.write_text(json.dumps(MANIFEST, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    print(f"Built {len(MANIFEST['assets'])} assets")
    for entry in MANIFEST["assets"]:
        size = ""
        if "width" in entry:
            size = f" {entry['width']}x{entry['height']}"
        elif "sizes" in entry:
            size = f" {entry['sizes']}"
        print(f"  {entry['file']}{size}")
    print("manifest:", manifest_path)


if __name__ == "__main__":
    main()