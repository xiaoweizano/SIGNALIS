#!/usr/bin/env python3
"""Build the Windows release with Flutter's generated CMake project.

Why this path exists: Flutter's `flutter build windows` first runs project
migrations that make the Dart process read `windows/runner/*.cpp`. On this
machine the corporate document guard (Cobra DocGuard / E-SafeNet) gives Dart
ciphertext for C++ sources, so that step fails. The actual compiler (MSVC) is
trusted by the guard and compiles the same files successfully. This script
therefore uses the official generated CMake project directly:

  1. write windows/flutter/ephemeral/generated_config.cmake (same variables the
     Flutter tool generates);
  2. CMake configure with the Visual Studio 17 2022 generator;
  3. CMake build Release; Flutter's CMake custom command runs
     `flutter assemble` for Dart assets only, then MSVC compiles the runner;
  4. CMake install to build/windows/x64/runner/Release.

No encrypted source is decrypted, copied, renamed, or read by Dart. No DLP or
endpoint security setting is changed.

Usage:
  uv run python tools/build_windows_cmake.py
  uv run python tools/build_windows_cmake.py --launch
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VSWHERE = Path(r"C:/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe")


def find_flutter_root() -> Path:
    if os.environ.get("FLUTTER_ROOT"):
        return Path(os.environ["FLUTTER_ROOT"]).resolve()
    flutter = shutil.which("flutter")
    if not flutter:
        raise SystemExit("flutter not found; set FLUTTER_ROOT or source tools/env_signalis.sh")
    return Path(flutter).resolve().parent.parent


def find_cmake() -> Path:
    cmake = shutil.which("cmake")
    if cmake:
        return Path(cmake)
    if VSWHERE.exists():
        result = subprocess.run(
            [str(VSWHERE), "-latest", "-products", "*",
             "-requires", "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
             "-property", "installationPath"],
            capture_output=True, text=True,
        )
        install = result.stdout.strip().splitlines()
        if install:
            candidate = (Path(install[-1]) / "Common7" / "IDE" / "CommonExtensions"
                         / "Microsoft" / "CMake" / "CMake" / "bin" / "cmake.exe")
            if candidate.exists():
                return candidate
    raise SystemExit("cmake not found; install Visual Studio Build Tools with Desktop development with C++")


def version_from_pubspec() -> tuple[str, int]:
    text = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    match = re.search(r"^version:\s*([0-9][^\s#]*)", text, re.MULTILINE)
    if not match:
        return "1.0.0", 1
    version = match.group(1)
    name, _, number = version.partition("+")
    try:
        return name, int(number or 1)
    except ValueError:
        return name, 1


def write_config(flutter_root: Path) -> None:
    build_name, build_number = version_from_pubspec()
    project = ROOT.as_posix()
    flutter = flutter_root.as_posix()
    config = f"""# Generated code do not commit.
file(TO_CMAKE_PATH "{flutter}" FLUTTER_ROOT)
file(TO_CMAKE_PATH "{project}" PROJECT_DIR)

set(FLUTTER_VERSION "{build_name}+{build_number}" PARENT_SCOPE)
set(FLUTTER_VERSION_MAJOR 1 PARENT_SCOPE)
set(FLUTTER_VERSION_MINOR 0 PARENT_SCOPE)
set(FLUTTER_VERSION_PATCH 0 PARENT_SCOPE)
set(FLUTTER_VERSION_BUILD {build_number} PARENT_SCOPE)

# Environment variables to pass to tool_backend.bat
list(APPEND FLUTTER_TOOL_ENVIRONMENT
  "FLUTTER_ROOT={flutter}"
  "PROJECT_DIR={project}"
  "FLUTTER_TARGET=lib/main.dart"
  "BUILD_NAME={build_name}"
  "BUILD_NUMBER={build_number}"
  "TRACK_WIDGET_CREATION=true"
  "TREE_SHAKE_ICONS=true"
)
"""
    path = ROOT / "windows" / "flutter" / "ephemeral" / "generated_config.cmake"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(config, encoding="utf-8")
    print(f"wrote {path.relative_to(ROOT)}")


def build_env() -> dict[str, str]:
    env = dict(os.environ)
    # MSBuild's ProcessStartInfo treats environment names case-insensitively.
    # Keep the uppercase proxy variables and drop the lowercase duplicates.
    for key in ("http_proxy", "https_proxy", "no_proxy", "all_proxy"):
        env.pop(key, None)
    return env


def run(command: list[str], env: dict[str, str] | None = None) -> None:
    print(f"\n$ {' '.join(str(item) for item in command)}")
    result = subprocess.run(command, cwd=ROOT, env=env)
    if result.returncode != 0:
        raise SystemExit(f"Command failed ({result.returncode})")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", default="Release")
    parser.add_argument("--launch", action="store_true")
    args = parser.parse_args()

    if not (ROOT / "pubspec.yaml").is_file():
        raise SystemExit("run from the SIGNALIS repository root")
    flutter_root = find_flutter_root()
    cmake = find_cmake()
    write_config(flutter_root)

    build_dir = ROOT / "build" / "windows" / "x64"
    run([str(cmake), "-S", "windows", "-B", str(build_dir),
         "-G", "Visual Studio 17 2022", "-A", "x64"])
    env = build_env()
    run([str(cmake), "--build", str(build_dir), "--config", args.config, "--parallel"], env)
    run([str(cmake), "--install", str(build_dir), "--config", args.config], env)

    exe = build_dir / "runner" / args.config / "signalis.exe"
    print(f"\nBuilt: {exe}")
    if args.launch:
        print("Launching (close the window to continue)...")
        subprocess.run([str(exe)], cwd=exe.parent)


if __name__ == "__main__":
    main()