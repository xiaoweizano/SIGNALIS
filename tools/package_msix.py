#!/usr/bin/env python3
"""Build a signed-ready MSIX package from the Windows Release output.

Uses the Windows SDK's makeappx.exe (present on Visual Studio Build Tools
installs) so no third-party installer is required.

Usage:
  uv run python tools/package_msix.py
  uv run python tools/package_msix.py --sign <pfx-path> [--password ...]
"""
from __future__ import annotations

import argparse
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RELEASE = ROOT / "build" / "windows" / "x64" / "runner" / "Release"
DIST = ROOT / "build" / "dist"
STAGE = DIST / "msix-stage"
VERSION = "1.0.0.0"
SDK_BIN_CANDIDATES = [
    Path(r"C:/Program Files (x86)/Windows Kits/10/bin/10.0.26100.0/x64"),
    Path(r"C:/Program Files (x86)/Windows Kits/10/bin/10.0.22000.0/x64"),
    Path(r"C:/Program Files (x86)/Windows Kits/10/bin/10.0.19041.0/x64"),
]

MANIFEST = f"""<?xml version="1.0" encoding="utf-8"?>
<Package xmlns="http://schemas.microsoft.com/appx/manifest/foundation/windows10"
         xmlns:uap="http://schemas.microsoft.com/appx/manifest/uap/windows10"
         xmlns:rescap="http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities"
         IgnorableNamespaces="uap rescap">
  <Identity Name="SIGNALIS.Desktop" Publisher="CN=SIGNALIS" Version="{VERSION}" ProcessorArchitecture="x64" />
  <Properties>
    <DisplayName>SIGNALIS</DisplayName>
    <PublisherDisplayName>SIGNALIS</PublisherDisplayName>
    <Description>Personal Technology Intelligence Center</Description>
    <Logo>Assets\\StoreLogo.png</Logo>
  </Properties>
  <Dependencies>
    <TargetDeviceFamily Name="Windows.Desktop" MinVersion="10.0.19041.0"
                        MaxVersionTested="10.0.22621.0" />
  </Dependencies>
  <Resources>
    <Resource Language="zh-CN" />
  </Resources>
  <Applications>
    <Application Id="App" Executable="signalis.exe" EntryPoint="Windows.FullTrustApplication">
      <uap:VisualElements DisplayName="SIGNALIS" Description="SEE WHAT COMES NEXT."
                          BackgroundColor="#050A14"
                          Square150x150Logo="Assets\\Square150x150Logo.png"
                          Square44x44Logo="Assets\\Square44x44Logo.png" />
    </Application>
  </Applications>
  <Capabilities>
    <rescap:Capability Name="runFullTrust" />
    <Capability Name="internetClient" />
  </Capabilities>
</Package>
"""


def find_sdk_tool(name: str) -> Path:
    for directory in SDK_BIN_CANDIDATES:
        candidate = directory / name
        if candidate.exists():
            return candidate
    found = shutil.which(name)
    if found:
        return Path(found)
    raise SystemExit(f"{name} not found; install the Windows 10/11 SDK")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--sign", help="PFX certificate path for signing")
    parser.add_argument("--password", default="")
    args = parser.parse_args()

    if not (RELEASE / "signalis.exe").exists():
        raise SystemExit("Run tools/build_windows_cmake.py first")

    if STAGE.exists():
        shutil.rmtree(STAGE)
    shutil.copytree(RELEASE, STAGE)

    assets = STAGE / "Assets"
    assets.mkdir()
    for source, name in (
        (ROOT / "assets/brand/icons/linux/signalis-icon-50.png", "Square44x44Logo.png"),
        (ROOT / "assets/brand/icons/linux/signalis-icon-150.png", "Square150x150Logo.png"),
        (ROOT / "assets/brand/icons/linux/signalis-icon-50.png", "StoreLogo.png"),
    ):
        target = assets / name
        if source.exists():
            shutil.copy2(source, target)
        else:
            # Fall back to the in-repo 512 px icon, downscaled by the package
            # builder; placeholders keep the manifest valid.
            shutil.copy2(
                ROOT / "assets/brand/icons/linux/signalis-icon-512.png",
                target,
            )

    (STAGE / "AppxManifest.xml").write_text(MANIFEST, encoding="utf-8")
    (STAGE / "Assets" / "readme.txt").write_text(
        "SIGNALIS MSIX package assets", encoding="utf-8"
    )

    makeappx = find_sdk_tool("makeappx.exe")
    output = DIST / f"signalis-{VERSION}-windows-x64.msix"
    if output.exists():
        output.unlink()
    subprocess.run(
        [str(makeappx), "pack", "/o", "/d", str(STAGE), "/p", str(output)],
        check=True,
    )
    print(f"Built {output} ({output.stat().st_size / 1024 / 1024:.1f} MB)")

    if args.sign:
        signtool = find_sdk_tool("signtool.exe")
        subprocess.run(
            [str(signtool), "sign", "/fd", "SHA256", "/f", args.sign,
             "/p", args.password, str(output)],
            check=True,
        )
        print(f"Signed {output}")


if __name__ == "__main__":
    main()