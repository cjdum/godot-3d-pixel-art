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

**Tested on Godot 4.7** with:
- orthographic and perspective cameras
- all three renderers: Forward+, Mobile and Compatibility (so web exports too)
- all three stretch modes: `disabled`, `canvas_items` and `viewport`

It uses only standard nodes, but versions before 4.7 haven't been tested.

**Good starting points**
- **The classic isometric look:** an orthographic camera tilted down 30–45°, `pixel_size` 3 at 1080p, 4 at 1440p.
- **Perspective cameras:** set `focus_height` to the height of the floor the player walks on. The snap is exact on that plane.
- **Low-poly models with flat or hand-painted textures** read best. Fine detail in a texture becomes noise at art-pixel size.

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

`zoom_extra` and `zoom_at` give a pixel-perfect punch-in zoom that steps by whole pixels instead of swimming.

## Mouse picking and UI

What's on screen is a snapped copy of your camera's view, shifted by up to one art pixel. For anything that has to line up with the pixels exactly, use the PixelCamera's versions of the `Camera3D` methods. They take and return the same viewport coordinates as `get_mouse_position()` and `Control.position`, in every stretch mode.

```gdscript
# Aim or click on exactly what is drawn under the mouse
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var from := pixel.project_ray_origin(event.position)
		var dir := pixel.project_ray_normal(event.position)
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from + dir * 1000.0))

# Pin a health bar or marker over a 3D point, on the pixel grid
func _process(_delta: float) -> void:
	health_bar.position = pixel.screen_point(enemy.global_position + Vector3.UP * 2.0)
```

In the test scene, a ray cast through `screen_point()` lands back on the same world point (to within 0.00001 units) in every stretch mode.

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

## Limits

This is a camera technique. It can't fix everything that makes 3D pixel art shimmer:

- **Things that move or rotate still change pixels as they move.** Only a still world under a moving camera stays still. That's usually what you want: moving things look alive.
- **Rotating or smoothly zooming the camera** re-rasterizes the scene every frame, the same as a plain low-res render. Snap rotation to fixed angles and zoom in whole steps (`zoom_extra`) if you need to.
- **Perspective cameras** are only exact on the `focus_height` plane. Things far above or below it can still move a pixel now and then. Orthographic is exact everywhere.
- **Your camera's `Environment` and `CameraAttributes`** (glow, fog, tonemapping, depth of field) are copied to the low-res camera, so they apply at art-pixel size.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| The HUD is pixelated | It's in the 3D world. Put UI in a `CanvasLayer`: those draw at full resolution, over the pixels. |
| Some floating text is sharp and you don't want it | Add that `Label3D` to the group `pixel_camera_keep_pixelated`, or set `sharp_text = false`. |
| Clicks land a pixel off | Use `pixel.project_ray_origin/normal` instead of the camera's own (see Mouse picking). |
| Visual layer 20 is already in use | The addon moves floating text there while it runs. Change `TEXT_LAYER` at the top of `pixel_camera.gd`. |

## Where it came from

It's pulled out of a neon-noir action game I built in Godot with AI agents. Every fix in the table above came from a real bug found in playtesting: floors that crawled, a frame-wide flash when the camera stepped onto a roof, cables that turned to dots.

<p align="center">
  <img src="media/street_walk.webp" alt="Walking down a painted neon street in the game this camera came from" width="100%">
</p>

More from the same project:
- [**godot-painted-places**](https://github.com/cjdum/godot-painted-places): the painted-street pipeline. An image model paints your blockout, projected back onto the 3D shapes with live light and wet-floor reflections. Includes a Codex CLI image tool.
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
