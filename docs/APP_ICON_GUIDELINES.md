# Application Icon Guidelines

## Common rule

Every platform uses the same approved master logo image. No platform-specific redraws.
The icon canvas may differ by platform, but the complete logo image must remain visually unchanged,
proportionally scaled, and uncropped.

## Background

Use a solid `#050A14` background unless the platform requires transparency.
Do not add rings, stars, extra orbital elements, gradients, text, or decorative overlays.

## Desktop

- Windows: provide a multi-resolution `.ico` containing standard sizes such as 16, 24, 32, 48,
  64, 128 and 256 px.
- macOS: provide an `.icns` asset or the current Xcode asset-catalog representation required by
  the app packaging setup. Use the exact same master image.
- Linux: provide PNG assets at common sizes (at least 16, 24, 32, 48, 64, 128, 256 and 512 px),
  plus a 1024 px master export where useful.

## Android

- Provide a 512×512 Play Store image if required by the release workflow.
- Provide adaptive icon foreground and background assets using the project's current Flutter/Android
  conventions. Respect Android's safe zone; do not clip the logo.
- Use a plain dark background. Foreground artwork must remain the exact source image, proportionally
  contained. If the source itself has a black background, preserve it rather than attempting
  background removal.

## Flutter integration

Inspect the current Flutter version, `pubspec.yaml`, Android launcher icon setup, and desktop
packaging configuration before choosing generation/integration tools. Prefer the project's existing
icon pipeline. Do not add dependencies unnecessarily.
