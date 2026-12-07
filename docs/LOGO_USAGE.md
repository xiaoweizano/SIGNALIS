# Logo Usage Rules

## Source of truth

`assets/logo-source/signalis-logo-master.png` is the canonical master, once supplied by the user.
If an approved source already exists in the repository, Claude Code must identify it and confirm it
matches the user's selected screenshot before using it.

## Absolute restrictions

- Never redraw, trace, simplify, vectorize, stylize, or reinterpret the mark.
- Never change its blue/violet colors, glow, central point, orbit geometry, or proportions.
- Never crop any part of the symbol.
- Never place text, badges, gradients, textures, or effects over the symbol.
- Never substitute a generic S, planet, ring, radar icon, or generated image.
- Do not create a "monochrome logo variant". A monochrome *container/background treatment* is allowed
  only if the original logo pixels remain unchanged.
- Do not use AI image generation to recreate the logo.

## Allowed operations

- Preserve the complete source image and place it on a canvas.
- Scale proportionally using contain/letterbox behavior; never stretch.
- Add clear space around the complete source image.
- Use a plain dark background behind it when an icon format requires a square canvas.
- Export at multiple resolutions from the same master source.
- Keep a copy of the untouched source image in the project.

## Clear space and placement

Keep clear space around the full source image of at least 12% of its displayed width.
Center the image within app icon canvases unless the target platform's safe-zone rules require
a different placement. Any adjustment must preserve the full image and its aspect ratio.

## Missing source handling

If the exact approved source image is unavailable, do not generate substitute artwork.
Create the directory structure and report the missing source to the user.
