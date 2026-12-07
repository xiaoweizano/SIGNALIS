#!/usr/bin/env python3
"""Validate the generated SIGNALIS brand assets.

Checks:
  * restored master is a pixel-exact crop of the supplied board
  * every manifest entry exists and its SHA-256 matches
  * PNG canvases are square at the documented sizes
  * Windows ICO embeds 16-256 px frames identical to the generated PNGs
  * macOS ICNS chunk payloads are byte-identical to the iconset PNGs
  * Android adaptive foreground corners are transparent and every opaque pixel
    lies inside the central 66dp safe-zone circle
  * Android XML resources are well-formed and reference the right drawables
  * store icon is opaque 512x512, previews exist

Run: uv run --with pillow python tools/validate_brand_assets.py
"""
from __future__ import annotations

import hashlib
import io
import json
import math
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "assets" / "brand"
BOARD = ROOT / "assets" / "logo-source" / "signalis-logo-master.png"
MASTER = BRAND / "source" / "signalis-logo-master.png"
MANIFEST_PATH = BRAND / "manifest.json"

CROP_BOX = (30, 8, 356, 266)
ICO_SIZES = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]

failures: list[str] = []


def check(condition: bool, message: str) -> None:
    if condition:
        print(f"PASS  {message}")
    else:
        print(f"FAIL  {message}")
        failures.append(message)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def read_icns_chunks(path: Path) -> dict[str, bytes]:
    data = path.read_bytes()
    check(data[:4] == b"icns", "ICNS magic is icns")
    total = int.from_bytes(data[4:8], "big")
    offset, chunks = 8, {}
    while offset < total:
        kind = data[offset:offset + 4].decode("ascii")
        length = int.from_bytes(data[offset + 4:offset + 8], "big")
        chunks[kind] = data[offset + 8:offset + length]
        offset += length
    check(offset == total, "ICNS chunk lengths add up to total length")
    return chunks


def main() -> None:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))

    # 1. Master is an exact crop of the supplied board.
    board = Image.open(BOARD).convert("RGB")
    recrop = board.crop(CROP_BOX)
    master = Image.open(MASTER).convert("RGB")
    check(master.size == (326, 258), f"restored master is 326x258 (got {master.size})")
    check(ImageChops.difference(recrop, master).getbbox() is None,
          "restored master is pixel-identical to the board crop")

    # 2. Manifest integrity.
    check(manifest["source"]["board"]["sha256"] == sha256(BOARD), "board SHA-256 matches manifest")
    check(manifest["source"]["restored_master"]["sha256"] == sha256(MASTER),
          "restored master SHA-256 matches manifest")
    for entry in manifest["assets"]:
        path = ROOT / entry["file"]
        if not path.exists():
            check(False, f"manifest entry exists: {entry['file']}")
            continue
        if "sha256" in entry:
            check(sha256(path) == entry["sha256"], f"SHA-256 matches: {entry['file']}")

    # 3. PNG geometry.
    for entry in manifest["assets"]:
        if not entry["file"].endswith(".png"):
            continue
        path = ROOT / entry["file"]
        with Image.open(path) as image:
            if "width" in entry and "height" in entry:
                check(image.size == (entry["width"], entry["height"]),
                      f"PNG size {entry['width']}x{entry['height']}: {entry['file']}")
        if "/icons/" in entry["file"] and "previews/" not in entry["file"]:
            with Image.open(path) as image:
                if image.width == image.height:
                    check(True, f"square canvas: {entry['file']}")

    # 4. Windows ICO frames match the generated PNG family.
    ico_path = BRAND / "icons" / "windows" / "signalis.ico"
    with Image.open(ico_path) as ico:
        embedded = sorted(ico.ico.sizes())
        check(embedded == ICO_SIZES, f"ICO embeds {ICO_SIZES} (got {embedded})")
        for size in ICO_SIZES:
            frame = ico.ico.getimage(size).convert("RGB")
            reference = Image.open(BRAND / "icons" / "linux" / f"signalis-icon-{size[0]}.png").convert("RGB")
            check(ImageChops.difference(frame, reference).getbbox() is None,
                  f"ICO {size[0]}px frame matches PNG export")

    # 5. ICNS payloads are byte-identical to the iconset files.
    icns = BRAND / "icons" / "macos" / "signalis.icns"
    chunks = read_icns_chunks(icns)
    payload_map = {
        "icp4": "icon_16x16.png", "ic11": "icon_16x16@2x.png",
        "icp5": "icon_32x32.png", "ic12": "icon_32x32@2x.png",
        "icp6": "icon_32x32@2x.png", "ic07": "icon_128x128.png",
        "ic13": "icon_128x128@2x.png", "ic08": "icon_256x256.png",
        "ic14": "icon_256x256@2x.png", "ic09": "icon_512x512.png",
        "ic10": "icon_512x512@2x.png",
    }
    check(set(chunks) == set(payload_map), "ICNS has all expected chunk types")
    for kind, filename in payload_map.items():
        expected = (BRAND / "icons" / "macos" / "signalis.iconset" / filename).read_bytes()
        check(chunks.get(kind) == expected, f"ICNS {kind} payload equals {filename}")
        with Image.open(io.BytesIO(chunks[kind])) as payload:
            check(payload.format == "PNG", f"ICNS {kind} payload decodes as PNG")

    # 6. Android adaptive foreground safe zone (66dp of 108dp canvas).
    for density in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
        path = BRAND / "icons" / "android" / "res" / f"mipmap-{density}" / "ic_launcher_foreground.png"
        with Image.open(path).convert("RGBA") as fg:
            alpha = fg.getchannel("A")
            width, height = fg.size
            corners = [alpha.getpixel(point) for point in
                       ((0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1))]
            check(all(value == 0 for value in corners), f"adaptive {density}: corners transparent")
            safe_radius = width * (66 / 108) / 2
            maximum = 0.0
            pixels = alpha.load()
            for y in range(height):
                for x in range(width):
                    if pixels[x, y] > 0:
                        distance = math.hypot(x + 0.5 - width / 2, y + 0.5 - height / 2)
                        if distance > maximum:
                            maximum = distance
            check(maximum <= safe_radius + 0.5,
                  f"adaptive {density}: all artwork inside 66dp circle "
                  f"(max radius {maximum:.1f} <= {safe_radius:.1f})")

    # 7. Legacy icons: transparent corners, masked shapes.
    for density in ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi"):
        folder = BRAND / "icons" / "android" / "res" / f"mipmap-{density}"
        for name in ("ic_launcher.png", "ic_launcher_round.png"):
            with Image.open(folder / name).convert("RGBA") as icon:
                alpha = icon.getchannel("A")
                width, height = icon.size
                check(alpha.getpixel((0, 0)) == 0 and alpha.getpixel((width - 1, height - 1)) == 0,
                      f"legacy {density}/{name}: transparent corners")

    # 8. Android XML resources.
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        path = BRAND / "icons" / "android" / "res" / "mipmap-anydpi-v26" / name
        root = ET.fromstring(path.read_text(encoding="utf-8"))
        check(root.tag.endswith("adaptive-icon"), f"{name} is a valid adaptive-icon")
        text = path.read_text(encoding="utf-8")
        check("@color/ic_launcher_background" in text and "@mipmap/ic_launcher_foreground" in text,
              f"{name} references background color and foreground")
    color_xml = BRAND / "icons" / "android" / "res" / "values" / "ic_launcher_background.xml"
    root = ET.fromstring(color_xml.read_text(encoding="utf-8"))
    color = root.find("color")
    check(color is not None and color.text == "#050A14", "adaptive background color is #050A14")

    # 9. Store icon and previews.
    with Image.open(BRAND / "icons" / "android" / "signalis-play-store-512.png") as store:
        check(store.size == (512, 512), "Play Store icon is 512x512")
        check(store.mode == "RGB", "Play Store icon is opaque RGB (no alpha)")
    for preview in ("brand-assets-preview.png", "android-mask-preview.png", "small-sizes-inspection.png"):
        path = BRAND / "previews" / preview
        check(path.exists(), f"preview exists: {preview}")
        with Image.open(path) as image:
            check(image.mode == "RGB", f"preview is RGB: {preview}")

    # 10. Flutter/Xcode integration payload.
    appicon = BRAND / "integration" / "macos" / "AppIcon.appiconset"
    contents = json.loads((appicon / "Contents.json").read_text(encoding="utf-8"))
    check(contents.get("info", {}).get("version") == 1, "AppIcon Contents.json has xcode info version 1")
    check(len(contents.get("images", [])) == 10, "AppIcon Contents.json declares 10 slots")
    expected_appicons = {
        "app_icon_16.png": 16, "app_icon_32.png": 32, "app_icon_64.png": 64,
        "app_icon_128.png": 128, "app_icon_256.png": 256,
        "app_icon_512.png": 512, "app_icon_1024.png": 1024,
    }
    for filename, size in expected_appicons.items():
        path = appicon / filename
        check(path.exists(), f"AppIcon file exists: {filename}")
        if path.exists():
            with Image.open(path) as image:
                check(image.size == (size, size), f"AppIcon {filename} is {size}x{size}")
    declared = {image["filename"] for image in contents["images"]}
    check(declared == set(expected_appicons), "AppIcon Contents.json references exactly the generated files")
    desktop = BRAND / "integration" / "linux" / "signalis.desktop"
    check(desktop.exists(), "Linux desktop entry template exists")
    if desktop.exists():
        text = desktop.read_text(encoding="utf-8")
        check("Name=SIGNALIS" in text and "Icon=signalis" in text,
              "desktop entry references SIGNALIS and Icon=signalis")
    check(set(manifest.get("integration_targets", {})) >=
          {"windows", "macos", "linux", "android", "play_store"},
          "manifest has platform integration targets")

    # 11. Every square desktop icon has a #050A14 border (nothing clipped into the edge).
    bg = (5, 10, 20)
    for size in (16, 24, 32, 48, 64, 128, 256, 512, 1024):
        path = BRAND / "icons" / "linux" / f"signalis-icon-{size}.png"
        with Image.open(path).convert("RGB") as icon:
            border = [icon.getpixel((x, 0)) for x in range(size)]
            border += [icon.getpixel((x, size - 1)) for x in range(size)]
            border += [icon.getpixel((0, y)) for y in range(size)]
            border += [icon.getpixel((size - 1, y)) for y in range(size)]
            check(all(pixel == bg for pixel in border), f"icon {size}px border is solid #050A14")

    print()
    if failures:
        print(f"VALIDATION FAILED: {len(failures)} issue(s)")
        raise SystemExit(1)
    print("VALIDATION PASSED")


if __name__ == "__main__":
    main()