#!/usr/bin/env python3
"""Package the Windows Release build into a distributable ZIP.

Usage (after `uv run python tools/build_windows_cmake.py`):
  uv run python tools/package_windows.py
"""
from __future__ import annotations

import shutil
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RELEASE = ROOT / "build" / "windows" / "x64" / "runner" / "Release"
DIST = ROOT / "build" / "dist"
VERSION = "1.0.0"


def main() -> None:
    exe = RELEASE / "signalis.exe"
    if not exe.exists():
        raise SystemExit("Release build missing; run tools/build_windows_cmake.py first.")
    DIST.mkdir(parents=True, exist_ok=True)
    package_name = f"signalis-{VERSION}-windows-x64"
    stage = DIST / package_name
    if stage.exists():
        shutil.rmtree(stage)
    shutil.copytree(RELEASE, stage)
    readme = ROOT / "docs" / "RELEASE_NOTES.md"
    if readme.exists():
        shutil.copy2(readme, stage / "RELEASE_NOTES.md")
    archive = DIST / f"{package_name}.zip"
    if archive.exists():
        archive.unlink()
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as bundle:
        for file in sorted(stage.rglob("*")):
            if file.is_file():
                bundle.write(file, file.relative_to(DIST))
    size_mb = archive.stat().st_size / (1024 * 1024)
    print(f"Packaged {archive} ({size_mb:.1f} MB)")


if __name__ == "__main__":
    main()