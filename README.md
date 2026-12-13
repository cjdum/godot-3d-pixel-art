# PixelCamera for Godot 4

**Make a 3D game look like pixel art without shimmer, crawl or broken lines.** One node, no setup.

<p align="center">
  <img src="media/pixel_compare.gif" alt="Side by side: a plain low-resolution render, where neon lines break into dots and the floor crawls, and PixelCamera, where lines stay solid and the floor stays still" width="100%">
</p>

Rendering 3D at low resolution and scaling it up is the easy part. The hard part is what happens when the camera **moves**. Every texel lands on a slightly different bit of the world each frame, so floors crawl, edges shimmer, and anything thinner than a pixel (cables, neon trim, lasers, outlines) breaks into dancing dots. t3ssel8r showed the fix: snap the camera to the texel grid. This addon does that, and also fixes the problems you hit next.

## What it fixes

| Problem | Plain low-res render | PixelCamera |
|---|---|---|
| Floors and walls **crawl and shimmer** when the camera moves | ✗ | Camera snaps to whole texels on its own image plane, so every texel stays locked to the world |
| The view **steps a whole pixel at a time** once you snap | — | The leftover sub-texel move is applied as a whole-screen-pixel shift of the picture, so the follow camera still glides |
| The whole frame **flashes** when the camera shakes, zooms a hair or steps up a ledge far from the origin | ✗ | Texel size is held until it really changes, and the grid is re-anchored where the camera is at that moment |
| **Thin bright lines break into dashes** | ✗ | Supersampling that *picks* a sample instead of averaging: thin bright lines win, ink stays ink, no muddy blends |
| **Z-fighting** with an orthographic camera whose near plane is behind it | ✗ | The copy camera sits back along its axis with a positive near plane: same picture, far better depth precision |
| **Floating text** (names, damage numbers) turns to mush | ✗ | Billboarded and always-on-top `Label3D`s are drawn sharp on top; signs in the world stay pixelated |
| **Dither crawls** over the world instead of sticking to it | ✗ | Optional Bayer dither anchored to the snapped grid, plus OKLab posterize that keeps each colour's hue |

<p align="center">
  <img src="media/thin_lines.png" alt="Close-up: on the left, thin cables render as broken dots; on the right, as solid pixel lines" width="100%">
  <br><sub>Same frame, 2x zoom. Left: plain low-res render. Right: PixelCamera with <code>supersample = 2</code>.</sub>
</p>

## Install

1. Copy `addons/pixel_camera/` into your project.
2. Add a `PixelCamera` node anywhere in your scene.

That's it. It finds the current `Camera3D`, so your gameplay code, aiming and audio still use your own camera. The HUD and any other `CanvasLayer` stay at full resolution.

```gdscript
var pixel := PixelCamera.new()
pixel.pixel_size = 3        # screen pixels per art pixel
pixel.supersample = 2       # keeps thin bright lines whole (1 is cheapest)
add_child(pixel)
```

Works with orthographic and perspective cameras. Tested on Godot 4.7 (Forward+); it uses only standard nodes, so 4.3+ should work.

## Options

| Property | Default | What it does |
|---|---|---|
| `pixel_size` | 3 | Screen pixels per art pixel. Every art pixel is exactly this size, always square. |
| `supersample` | 2 | Samples per art pixel per side. Picks one sample, never averages. |
| `snap` | on | The anti-shimmer snap. Turn it off to see what it does. |
| `sharp_text` | on | Floating `Label3D`s drawn at full resolution. Add a label to the group `pixel_camera_keep_pixelated` to opt it out. |
| `focus_height` | 0 | Perspective cameras only: the ground height the snap is measured on. Set it to the floor the player stands on. |
| `dither` | 0 | Ordered Bayer 4x4 dither on lightness, anchored to the world. |
| `dither_gradients_only` | on | Dither only light falloff and soft gradients, never flat areas or hard edges. |
| `posterize_levels` / `_chroma` / `_hues` | 0 | OKLab posterize: limits lightness levels, chroma steps and hue steps. |

`screen_point(world_pos)` gives the on-screen position of a world point through the pixel view, for UI that has to sit on the pixel grid. `zoom_extra` and `zoom_at` give a pixel-perfect punch-in zoom that steps by whole pixels instead of swimming.

<p align="center">
  <img src="media/pixel_styled.gif" alt="The demo with dither and posterize on" width="80%">
  <br><sub>The demo with <code>dither = 1</code> and posterize on.</sub>
</p>

## Demo

Open this folder in Godot and press Play. A small neon block, with fine floor detail, thin cables and lamps, scrolls under a follow camera.

| Key | Toggles |
|---|---|
| `1` | snap |
| `2` | supersample 1 / 2 |
| `3` | dither |
| `4` | posterize |
| `5` | the whole pixel view (full-resolution render) |
| `-` / `=` | pixel size |

## Where it came from

It's pulled out of a neon-noir action game I built in Godot with AI agents. Every fix in the table above came from a real bug found in playtesting: floors that crawled, a frame-wide flash when the camera stepped onto a roof, cables that turned to dots.

<p align="center">
  <img src="media/street_walk.webp" alt="Walking down a painted neon street in the game this camera came from" width="100%">
</p>

More from the same project:
- [**game-dev-skills**](https://github.com/cjdum/game-dev-skills): six skills that make Claude Code think like a game designer.

## How the snap works

Every frame the PixelCamera:

1. Copies your camera into a `SubViewport` that is `ceil(screen / pixel_size)` texels plus a 2-texel margin on each side (times `supersample`).
2. Measures one texel's width on the ground under the middle of the screen (from the orthographic size, or the perspective FOV and the distance to `focus_height`).
3. Projects the camera's position onto its own right and up axes, rounds it to whole texels from an anchor, and moves the copy camera there. The anchor and texel size are only reset when the texel size changes by more than `texel_keep` (1%).
4. Draws the texture over the screen with nearest-neighbour filtering, offset by the rounded-off remainder in whole screen pixels, so motion stays smooth.

Because the copy camera only ever moves in whole texels across its image plane, a static object always covers the same texels. Only things that really move change pixels.

## License

MIT. See [LICENSE](LICENSE).
