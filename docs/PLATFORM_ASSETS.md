# Platform Asset Deliverables

## Required outputs

| Platform | Deliverable |
|---|---|
| Shared | untouched master PNG |
| Windows | `.ico` multi-resolution icon |
| macOS | `.icns` or Xcode-compatible icon asset catalog |
| Linux | PNG icon family and desktop entry references if needed |
| Android | adaptive launcher icon foreground/background and 512 px store icon |
| All | source/target mapping manifest and preview sheet |

## Suggested output structure

```text
assets/brand/
  source/
    signalis-logo-master.png
  logo/
    signalis-logo-original.png
  icons/
    windows/signalis.ico
    macos/signalis.icns
    linux/
    android/
  previews/
    brand-assets-preview.png
  manifest.json
```

## Quality checks

- Compare every generated asset with the master image.
- Confirm no cropping, stretching, recoloring, tracing, or logo replacement.
- Confirm transparency/background handling is intentional and documented.
- Inspect small sizes (16, 24, 32, 48 px) for legibility.
- Check Android adaptive icon masking on circle, squircle, and rounded-square masks.
- Verify desktop app packaging actually references the new assets.
- Keep original source and generation script in version control.
- Run format, tests, and platform builds relevant to changed configuration.
- Report unsupported platform packaging rather than claiming completion.

## Naming

Use lowercase, stable filenames beginning with `signalis-`.
Avoid temporary names, timestamps, and machine-specific absolute paths.
