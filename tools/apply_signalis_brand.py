#!/usr/bin/env python3
"""Apply the generated SIGNALIS launcher icons to an existing Flutter project.

Safety rules:
  * Dry-run by default; nothing is written unless --apply is passed.
  * Only icon resource files are written. pubspec.yaml, AndroidManifest.xml,
    build.gradle(.kts), Info.plist, Runner.rc, CMakeLists.txt and application /
    bundle identifiers are never edited.
  * Every file that would be overwritten is backed up first under
    <project>/.signalis-brand-backup/<timestamp>/.
  * Linux packaging is reported, not guessed: icons and a .desktop template are
    already staged in the brand kit.

Usage:
  python tools/apply_signalis_brand.py --project ../signalis_app
  python tools/apply_signalis_brand.py --project ../signalis_app --apply
  python tools/apply_signalis_brand.py --project ../signalis_app --apply --build
  python tools/apply_signalis_brand.py --project ../signalis_app --platforms windows,android
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "assets" / "brand"

PROTECTED = [
    "pubspec.yaml",
    "android/app/src/main/AndroidManifest.xml",
    "android/app/build.gradle",
    "android/app/build.gradle.kts",
    "android/settings.gradle",
    "android/settings.gradle.kts",
    "macos/Runner/Info.plist",
    "macos/Runner.xcodeproj/project.pbxproj",
    "windows/runner/Runner.rc",
    "windows/CMakeLists.txt",
    "linux/CMakeLists.txt",
]


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def parse_platforms(value: str) -> list[str]:
    allowed = {"windows", "macos", "android", "linux"}
    chosen = [item.strip().lower() for item in value.split(",") if item.strip()]
    unknown = set(chosen) - allowed
    if unknown:
        raise SystemExit(f"Unknown platform(s): {', '.join(sorted(unknown))}")
    return chosen


def gather_operations(project: Path, platforms: list[str]) -> tuple[list[tuple[str, Path, Path]], list[str]]:
    operations: list[tuple[str, Path, Path]] = []
    notes: list[str] = []

    if "windows" in platforms:
        if (project / "windows").is_dir():
            operations.append((
                "windows",
                BRAND / "icons" / "windows" / "signalis.ico",
                project / "windows" / "runner" / "resources" / "app_icon.ico",
            ))
        else:
            notes.append("Windows: no windows/ directory; skipped.")

    if "macos" in platforms:
        if (project / "macos").is_dir():
            source = BRAND / "integration" / "macos" / "AppIcon.appiconset"
            target = project / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
            for file in sorted(source.iterdir()):
                if file.is_file():
                    operations.append(("macos", file, target / file.name))
        else:
            notes.append("macOS: no macos/ directory; skipped.")

    if "android" in platforms:
        android_res = project / "android" / "app" / "src" / "main" / "res"
        if (project / "android").is_dir():
            source = BRAND / "icons" / "android" / "res"
            for file in sorted(source.rglob("*")):
                if file.is_file():
                    operations.append(("android", file, android_res / file.relative_to(source)))
        else:
            notes.append("Android: no android/ directory; skipped.")

    if "linux" in platforms:
        if (project / "linux").is_dir():
            packaging = project / "linux" / "packaging"
            for size in (16, 24, 32, 48, 64, 128, 256, 512, 1024):
                operations.append((
                    "linux",
                    BRAND / "icons" / "linux" / f"signalis-icon-{size}.png",
                    packaging / "icons" / "hicolor" / f"{size}x{size}" / "apps" / "signalis.png",
                ))
            operations.append((
                "linux",
                BRAND / "integration" / "linux" / "signalis.desktop",
                packaging / "signalis.desktop",
            ))
        else:
            notes.append("Linux: no linux/ directory; skipped.")

    return operations, notes


def protected_hashes(project: Path) -> dict[str, str]:
    result = {}
    for relative in PROTECTED:
        path = project / relative
        if path.exists():
            result[relative] = sha256(path)
    return result


def apply_operations(project: Path, operations: list[tuple[str, Path, Path]], apply: bool) -> None:
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    backup_root = project / ".signalis-brand-backup" / stamp
    for platform, source, target in operations:
        if not source.exists():
            raise SystemExit(f"Missing generated asset: {source}")
        status = "same"
        if not target.exists():
            status = "new"
        elif sha256(target) != sha256(source):
            status = "update"
        action = "would copy" if not apply else "copy"
        print(f"[{action}] {platform}: {source.relative_to(ROOT)} -> {target}")
        if not apply or status == "same":
            continue
        if target.exists():
            backup = backup_root / target.relative_to(project)
            backup.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(target, backup)
            print(f"         backup: {backup}")
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)


def flutter_command(flutter: str, arguments: list[str]) -> list[str]:
    if os.name == "nt" and Path(flutter).suffix.lower() in {".bat", ".cmd"}:
        return ["cmd", "/c", flutter, *arguments]
    return [flutter, *arguments]


def run(command: list[str], project: Path) -> None:
    print(f"\n$ {' '.join(command)}")
    result = subprocess.run(command, cwd=project)
    if result.returncode != 0:
        raise SystemExit(f"Command failed ({result.returncode}): {' '.join(command)}")


def build(project: Path, platforms: list[str], flutter_path: str | None = None) -> None:
    flutter = flutter_path or shutil.which("flutter")
    if not flutter:
        raise SystemExit(
            "flutter executable not found in PATH. Install the Flutter SDK or pass "
            "--flutter <path>, then re-run with --build (or run flutter analyze / builds manually)."
        )
    run(flutter_command(flutter, ["pub", "get"]), project)
    run(flutter_command(flutter, ["analyze"]), project)
    if (project / "test").is_dir():
        run(flutter_command(flutter, ["test"]), project)
    else:
        print("\nNo test/ directory; skipping flutter test.")

    if "android" in platforms:
        run(flutter_command(flutter, ["build", "apk", "--debug"]), project)
    if "windows" in platforms:
        if sys.platform == "win32":
            run(flutter_command(flutter, ["build", "windows"]), project)
        else:
            print("\nWindows build skipped: host is not Windows.")
    if "macos" in platforms:
        if sys.platform == "darwin":
            run(flutter_command(flutter, ["build", "macos"]), project)
        else:
            print("\nmacOS build skipped: host is not macOS.")
    if "linux" in platforms:
        if sys.platform.startswith("linux"):
            run(flutter_command(flutter, ["build", "linux"]), project)
        else:
            print("\nLinux build skipped: host is not Linux.")


def main() -> None:
    parser = argparse.ArgumentParser(description="Apply SIGNALIS icons to a Flutter project (dry-run by default).")
    parser.add_argument("--project", required=True, type=Path, help="Path to the Flutter project")
    parser.add_argument("--apply", action="store_true", help="Actually write icon files")
    parser.add_argument("--platforms", default="windows,macos,android,linux",
                        help="Comma-separated subset of windows,macos,android,linux")
    parser.add_argument("--build", action="store_true", help="Run flutter pub get/analyze/test/builds after applying")
    parser.add_argument("--flutter", help="Path to flutter or flutter.bat (used with --build)")
    args = parser.parse_args()

    project = args.project.expanduser().resolve()
    if not (project / "pubspec.yaml").is_file():
        raise SystemExit(f"Not a Flutter project (no pubspec.yaml): {project}")
    if args.build and not args.apply:
        raise SystemExit("--build requires --apply")

    platforms = parse_platforms(args.platforms)
    print(f"Project : {project}")
    print(f"Platforms: {', '.join(platforms)}")
    print(f"Mode    : {'APPLY' if args.apply else 'DRY-RUN'}")

    operations, notes = gather_operations(project, platforms)
    for note in notes:
        print(f"NOTE  {note}")
    if not operations:
        print("\nNo icon files to write.")
    before = protected_hashes(project)
    apply_operations(project, operations, args.apply)

    after = protected_hashes(project)
    if before == after:
        print("\nProtected files unchanged (pubspec, manifests, gradle, Xcode project, CMake).")
    else:
        changed = sorted(set(before) | set(after))
        raise SystemExit(f"Protected file hash mismatch: {changed}")

    if not args.apply:
        print("\nDRY-RUN complete: no files changed. Re-run with --apply to write.")
        return

    print(f"\nApplied {len(operations)} file(s).")
    if args.build:
        build(project, platforms, args.flutter)
    else:
        print("Build not requested. Re-run with --apply --build to run Flutter analysis/builds.")


if __name__ == "__main__":
    main()