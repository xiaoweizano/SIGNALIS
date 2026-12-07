# Claude Code Task — Integrate SIGNALIS Brand Assets

You are working on the SIGNALIS application. Implement the brand asset integration carefully.
This is an implementation task, not a redesign task.

## Product context

- Product: SIGNALIS
- Positioning: Personal Technology Intelligence Center
- Tagline: SEE WHAT COMES NEXT.
- Principles: DISCOVER · ANALYZE · ANTICIPATE
- Target platforms: Windows, macOS, Linux, Android
- App technology: Flutter + Dart (verify the actual repository before making assumptions)

## Critical user decision — do not violate

The user explicitly selected one exact blue-violet luminous S-shaped orbital logo from their screenshot.
That exact artwork is the only official logo.

**Do not redraw, simplify, recolor, trace, vectorize, crop, stylize, regenerate, or replace it.**
Do not make alternate standard/compact/monochrome logos.
All platforms must use the same original image. Only proportional scaling and placement on a plain
canvas/background are allowed.

The original screenshot binary may not be included in this handoff ZIP. Search the repository and
the expected path `assets/logo-source/signalis-logo-master.png`. If no exact approved source is found,
STOP before generating any logo/icon artwork and ask the user to provide the original image.
Do not use an approximate generated image.

## Required workflow

### Phase 1 — inspect only

1. Inspect repository structure, Flutter configuration, existing assets, app identifiers, and build scripts.
2. Search for the exact approved SIGNALIS logo image in existing assets and project history.
3. Read all files in `docs/`.
4. Report the current asset pipeline and the files that will be changed.
5. Do not overwrite unrelated assets or replace existing working branding without identifying it.

### Phase 2 — source validation

1. Confirm the candidate logo is the exact user-approved screenshot artwork.
2. Confirm image dimensions and format.
3. Copy the untouched source to `assets/brand/source/signalis-logo-master.png`.
4. If no exact source is available, stop and ask the user. Do not proceed with substitute artwork.

### Phase 3 — asset generation

After source validation, generate:
- Original preserved PNG
- PNG icon sizes for Linux and general use
- Windows multi-resolution ICO
- macOS ICNS or the current supported asset catalog
- Android adaptive launcher icon assets and store icon
- Preview sheet and `manifest.json`

Rules:
- Preserve complete image and aspect ratio.
- Never crop or stretch.
- Never recolor or remove parts of the source image.
- Use solid `#050A14` canvas only where a square canvas is required.
- Keep source image unchanged.
- Use the existing project's asset generation pipeline where possible.
- Do not add large dependencies for a trivial export task.

### Phase 4 — app integration

1. Update Flutter asset declarations only where required.
2. Update Windows/macOS/Linux/Android icon references using the project's actual packaging setup.
3. Keep platform-specific app identifiers unchanged unless explicitly approved by the user.
4. Do not modify product UI or unrelated application logic in this task.
5. Add brand name and tagline only to suitable surfaces (splash/about/onboarding) if these surfaces already exist.
6. Do not make the logo itself into a text lockup by editing the source image.

### Phase 5 — validation

1. Run formatter, analyzer, tests, and relevant builds.
2. Verify each platform points to the correct asset.
3. Inspect all generated images visually against the source.
4. Confirm icon mask safe zones and no clipping.
5. List exact changed files and commands/results.
6. Clearly mark any platform not buildable in the current environment.

## Design tokens

- Void: `#050A14`
- Deep Space: `#0A1222`
- Signal Blue: `#087EFF`
- Ice Cyan: `#36D5FF`
- Electric Violet: `#7957FF`
- Silver White: `#DCE8F5`
- Muted Steel: `#8295AA`
- Amber Alert: `#FFB45C`

These colors are for the interface and supporting surfaces only. They must not be applied to or used to reconstruct the logo.

## Completion report

Return:
- Source logo path used
- List of generated assets and dimensions
- Platform integration changes
- Tests/builds run and outcomes
- Any missing platform support
- Any blockers requiring user input

Do not claim that assets were generated if the source image was missing.
