# ghostty-earthrise

A quiet, space-themed [Ghostty](https://ghostty.org) setup: an Earthrise background,
a soft palette sampled from it, and a sky that's alive but never loud.

![terminal](screenshots/terminal.png)

![sky](screenshots/sky.png)

## What's in it

- **Earthrise palette**: muted colours taken from the image (space black, cloud white, earth blue, lunar grey).
- **Twinkling starfield** ([`shaders/starfield.glsl`](shaders/starfield.glsl)): faint stars that twinkle slowly,
  drawn **only on the black space** of the image. Never on the Earth (including its dark side), the moon or your text.
- **Real constellations**: Orion, the Big Dipper and Cassiopeia, at their true relative star positions,
  as stars only (no lines). Brighter stars like Betelgeuse and Rigel are a touch larger.
- **Rare shooting stars**: about one every 15-20 s (roughly 1 in 1000 frames at 60 fps); short, thin and slow.
- **Block cursor with a Neovide-style trail** via [`cursor_warp.glsl`](shaders/cursor_warp.glsl)
  from [sahaj-b/ghostty-cursor-shaders](https://github.com/sahaj-b/ghostty-cursor-shaders) (MIT).
- Opaque window, Hack font at 11.5pt, roomy padding.

## Install

```bash
git clone https://github.com/Wizhill05/ghostty-earthrise
cd ghostty-earthrise
./install.sh        # copies into ~/.config/ghostty, backing up anything it replaces
```

Then reload Ghostty with `ctrl+shift+,`. Needs a recent Ghostty (tested on 1.4) for the cursor uniforms.
The config uses the **Hack** font; install it or change `font-family`.

## Tweaking

All knobs are at the top of each shader:

| File | Setting | What it does |
|---|---|---|
| `starfield.glsl` | `FIELD_BRIGHTNESS` | background star brightness |
| | `CONST_BRIGHTNESS` | constellation star brightness |
| | `CONST_LINE_ALPHA` | set to e.g. `0.07` to draw constellation lines |
| | `METEOR_CHANCE` / `METEOR_BRIGHTNESS` | shooting star frequency / visibility |
| `cursor_warp.glsl` | `DURATION`, `TRAIL_SIZE`, `FADE_ENABLED` | trail speed, smear length, fade |

To turn effects off, delete the matching `custom-shader = ...` line in `config.ghostty`.

### How the stars avoid the planet

Ghostty doesn't give shaders the background image in a form that can be thresholded reliably, so
`starfield.glsl` has the geometry of `earthrise.jpg` baked in: the Earth's disc (fitted to the lit limb)
and the lunar horizon (a fitted curve). Each pixel is mapped into image space using the same placement as
the config (`background-image-fit = cover`, `background-image-position = bottom-center`). If you swap
the image or change its fit/position, update those constants or the sky won't line up.

## Credits

- Cursor trail: [sahaj-b/ghostty-cursor-shaders](https://github.com/sahaj-b/ghostty-cursor-shaders), MIT.
- Background: an Earthrise-style wallpaper (moon horizon with Earth). Not covered by this repo's license;
  all rights belong to its original creator.
