#!/usr/bin/env python3
"""Restore the SIGNALIS logo from the supplied brand presentation board.

The supplied board (assets/logo-source/signalis-logo-master.png, 1536x1024) is a
marketing/presentation sheet, not the isolated logo. The largest complete logo
instance sits in the top-left hero area. This script copies that instance as an
exact pixel crop -- no redraw, recolor, simplify, trace, or per-pixel edit.

Crop box (left, top, right, bottom) was chosen from measured pixel profiles:
  * left   = 30  -> horizontal lens flare has faded into background before this
  * top    = 8   -> vertical lens flare has faded into background before this
  * right  = 356 -> stays left of the wordmark divider at x=368
  * bottom = 266 -> stays above the section border at y=272

Requires Pillow (run with: uv run --with pillow python tools/extract_signalis_logo.py).
"""
from __future__ import annotations

import hashlib
import shutil
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BOARD = ROOT / "assets" / "logo-source" / "signalis-logo-master.png"
BRAND = ROOT / "assets" / "brand"
SOURCE_OUT = BRAND / "source" / "signalis-logo-master.png"
BOARD_OUT = BRAND / "source" / "signalis-brand-board.png"
LOGO_OUT = BRAND / "logo" / "signalis-logo-original.png"

# Measured around the complete hero logo (glow and lens flares included).
CROP_BOX = (30, 8, 356, 266)
DIVIDER_X = 368
SECTION_BORDER_Y = 272


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> None:
    if not BOARD.exists():
        raise SystemExit(f"Supplied brand board is missing: {BOARD}")

    board = Image.open(BOARD).convert("RGB")
    left, top, right, bottom = CROP_BOX
    if not (0 <= left < right <= board.width and 0 <= top < bottom <= board.height):
        raise SystemExit(f"Crop box {CROP_BOX} is outside board {board.size}")
    if right >= DIVIDER_X:
        raise SystemExit("Crop box would include the wordmark divider")
    if bottom >= SECTION_BORDER_Y:
        raise SystemExit("Crop box would include the section border")

    for directory in (BRAND / "source", BRAND / "logo"):
        directory.mkdir(parents=True, exist_ok=True)

    # Keep the untouched board alongside the restored master for traceability.
    if BOARD.resolve() != BOARD_OUT.resolve():
        shutil.copy2(BOARD, BOARD_OUT)

    # Exact pixel crop. The complete symbol, central point, orbital geometry,
    # glow and lens flares stay in their original colors and proportions.
    master = board.crop(CROP_BOX)
    master.save(SOURCE_OUT, format="PNG")
    master.save(LOGO_OUT, format="PNG")

    print("source board :", BOARD)
    print("  size       :", board.size, "sha256", sha256(BOARD))
    print("restore box  :", CROP_BOX)
    print("restored logo:", SOURCE_OUT)
    print("  size       :", master.size, "sha256", sha256(SOURCE_OUT))
    print("copy         :", LOGO_OUT)
    print("board copy   :", BOARD_OUT)


if __name__ == "__main__":
    main()