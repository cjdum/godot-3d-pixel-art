<h1 align="center">Pixel-Perfect 3D for Godot 4</h1>

<p align="center">
  <b>The t3ssel8r pixel-art look, without the shimmer.</b><br>
  Render your 3D game as crisp pixel art that holds perfectly still while the camera moves. One drop-in node.
</p>

<p align="center">
  <img alt="Godot 4" src="https://img.shields.io/badge/Godot-4.x-478cbf?logo=godotengine&logoColor=white">
  <img alt="Renderers" src="https://img.shields.io/badge/Forward%2B%20%C2%B7%20Mobile%20%C2%B7%20Web-supported-3fb950">
  <img alt="Setup" src="https://img.shields.io/badge/setup-1%20node-ff3e9a">
  <img alt="License" src="https://img.shields.io/badge/license-MIT-7a5cff">
</p>

<p align="center">
  <img src="media/pixel_compare.gif" alt="Left: a plain low-resolution render, where thin neon lines break into dots and the floor crawls. Right: this camera, where lines stay solid and the floor stays still." width="100%">
  <br><sub><b>Left:</b> 3D rendered at low resolution the usual way. <b>Right:</b> the same scene through this camera.</sub>
</p>

## The problem

Rendering 3D at a low resolution and scaling it up gets you a pixel-art look in a still screenshot. The moment the camera moves, it falls apart:

- **The ground crawls.** Every pixel lands on a slightly different patch of the world each frame, so floors and walls shimmer.
- **Thin things flicker.** Cables, neon trim, lasers and outlines break into dancing dots.
- **The screen flashes** when the camera shakes, zooms or steps up a ledge.

This addon fixes all three, and keeps your camera movement smooth.

## Quick start

1. Copy [`addons/pixel_camera/`](addons/pixel_camera) into your project.
2. Add a **PixelCamera** node anywhere in your scene.
3. Press Play.

It finds your `Camera3D` by itself, so your movement, aiming and audio code don't change, and your UI stays at full resolution. To set it up from code:

```gdscript
var pixel := PixelCamera.new()
pixel.pixel_size = 3   # how big one art pixel is, in screen pixels
add_child(pixel)
```

Works with orthographic and perspective cameras, on the Forward+, Mobile and Compatibility renderers (so web exports too), in every stretch mode. Tested on Godot 4.7.

## What it fixes

| You see... | Why | What the camera does |
|---|---|---|
| Floors and walls **shimmer** as the camera moves | each art pixel samples a new spot every frame | moves the camera only in whole art-pixel steps, so the world stays locked to the pixel grid |
| Movement goes **choppy** once you add snapping | the camera now jumps a whole art pixel at a time | shifts the finished picture by the leftover amount, one screen pixel at a time, so the follow camera still glides |
| The whole frame **flashes** on camera shake or a small zoom | the pixel grid gets rebuilt | keeps the grid until the zoom really changes, then re-anchors it where the camera is |
| **Thin bright lines break up** | they're thinner than one art pixel | renders a little bigger and *picks* a sample instead of blurring them, so lines stay solid and colours stay clean |
| **Flickering surfaces** with an orthographic camera | the depth buffer runs out of precision | renders from further back with a better near plane: the same picture, no flicker |
| **Name tags and damage numbers** turn to mush | they're rendered at art-pixel size too | draws floating text sharp on top. Signs in the world stay pixelated |
| **Dithering slides** over the world | the dither pattern is stuck to the screen | anchors the optional dither to the world grid, plus a colour reducer that keeps hues true |

<p align="center">
  <img src="media/thin_lines.png" alt="Close-up: on the left, thin cables render as broken dots; on the right, as solid pixel lines" width="100%">
  <br><sub>The same frame, zoomed in. Left: a plain low-res render. Right: this camera.</sub>
</p>

## Good starting settings

- **The classic isometric look:** an orthographic camera tilted down 30–45°, `pixel_size` 3 at 1080p or 4 at 1440p.
- **Perspective cameras:** set `focus_height` to the height of the floor the player walks on. That plane is locked exactly.
- **Low-poly models with flat or hand-painted textures** read best. Fine texture detail turns into noise at art-pixel size.

<p align="center">
  <img src="media/pixel_styled.gif" alt="The demo with dither and colour reduction on" width="80%">
  <br><sub>The demo with <code>dither = 1</code> and the colour reducer on.</sub>
</p>

## Try the demo

Download this repo, open the folder in Godot and press Play: a little neon block with thin cables and lamps scrolls under a follow camera. Number keys switch each fix on and off, so you can see what each one does.

| Key | Switches |
|---|---|
| `1` | snapping |
| `2` | line-keeping supersampling |
| `3` | dither |
| `4` | colour reduction |
| `5` | the whole effect (full-resolution render) |
| `-` / `=` | pixel size |

## Settings

| Property | Default | What it does |
|---|---|---|
| `pixel_size` | 3 | Screen pixels per art pixel. Always whole and square. |
| `supersample` | 2 | Keeps thin bright lines whole. 1 is cheapest. |
| `snap` | on | The anti-shimmer snap. Turn it off to see the difference. |
| `sharp_text` | on | Floating `Label3D`s drawn at full resolution. Put a label in the group `pixel_camera_keep_pixelated` to leave it pixelated. |
| `focus_height` | 0 | Perspective cameras only: the floor height that stays exactly locked. |
| `dither` | 0 | Ordered dither on light falloff, stuck to the world. |
| `dither_gradients_only` | on | Dither only soft gradients, never flat areas or hard edges. |
| `posterize_levels` / `_chroma` / `_hues` | 0 | Colour reduction: limits brightness steps, saturation steps and hues. |

`zoom_extra` and `zoom_at` give a punch-in zoom that steps by whole pixels instead of swimming.

## Mouse clicks and UI over 3D

What's on screen is a snapped copy of your camera's view, shifted by up to one art pixel. For anything that must line up exactly with what's drawn, use the PixelCamera's versions of the `Camera3D` methods. They use the same coordinates as `get_mouse_position()` and `Control.position`, in every stretch mode.

```gdscript
# Click on exactly what's drawn under the mouse
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var from := pixel.project_ray_origin(event.position)
		var dir := pixel.project_ray_normal(event.position)
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from + dir * 1000.0))

# Pin a health bar over an enemy, on the pixel grid
func _process(_delta: float) -> void:
	health_bar.position = pixel.screen_point(enemy.global_position + Vector3.UP * 2.0)
```

## FAQ

**Is this the t3ssel8r effect?** It's the camera half of it: snapping to the pixel grid with smooth sub-pixel scrolling, which is what stops the shimmer. Outlines and toon lighting are separate shaders; this works with whatever materials you already use.

**Will it make my game look like HD-2D or Octopath?** Those games keep the 3D sharp and use pixel-art sprites. This does the opposite: it renders the whole 3D world as pixel art.

**Does it work in 2D games?** It's for 3D scenes. For 2D, Godot's own pixel snapping settings are enough.

**Does it cost much?** It renders your scene at a fraction of the screen's resolution, so it's usually *faster* than rendering at full resolution.

**Can I rotate or smoothly zoom the camera?** Yes, but those re-draw everything, so they shimmer like any low-res render. Turn in fixed steps and zoom with `zoom_extra`.

## Limits

- **Moving things still change pixels as they move.** Only a still world under a moving camera stays still. That's usually what you want: moving things look alive.
- **Perspective cameras** are exact only on the `focus_height` floor. Things far above or below it can still shift a pixel now and then. Orthographic cameras are exact everywhere.
- **Your camera's `Environment` and `CameraAttributes`** (glow, fog, tonemapping, depth of field) are copied over, so they apply at art-pixel size.

## Troubleshooting

| Symptom | Fix |
|---|---|
| The HUD is pixelated | It's in the 3D world. Put UI in a `CanvasLayer`: those draw at full resolution, on top. |
| Some floating text is sharp and shouldn't be | Add that `Label3D` to the group `pixel_camera_keep_pixelated`, or set `sharp_text = false`. |
| Clicks land a pixel off | Use `pixel.project_ray_origin` / `project_ray_normal` (see above). |
| Visual layer 20 is already in use | The addon uses it for floating text. Change `TEXT_LAYER` at the top of `pixel_camera.gd`. |

<details>
<summary><b>How the snap works</b></summary>

Every frame the PixelCamera:

1. Copies your camera into a `SubViewport` that is `ceil(screen / pixel_size)` texels plus a 2-texel margin on each side (times `supersample`).
2. Measures one texel's width on the ground under the middle of the screen (from the orthographic size, or the perspective FOV and the distance to `focus_height`).
3. Projects the camera's position onto its own right and up axes, rounds it to whole texels from an anchor, and moves the copy camera there. The anchor and texel size are only reset when the texel size changes by more than `texel_keep` (1%).
4. Draws the texture over the screen with nearest-neighbour filtering, offset by the rounded-off remainder in whole screen pixels, so motion stays smooth.

Because the copy camera only ever moves in whole texels across its image plane, a static object always covers the same texels. Only things that really move change pixels.

</details>

## Where it came from

It's pulled out of a neon-noir action game I built in Godot with AI agents. Every fix in the table came from a real bug found in playtesting: floors that crawled, a frame-wide flash when the camera stepped onto a roof, cables that turned to dots.

<p align="center">
  <img src="media/street_walk.webp" alt="Walking down a painted neon street in the game this camera came from" width="100%">
</p>

**More from the same game:**
- [**codex-imagegen**](https://github.com/cjdum/codex-imagegen): give Claude Code image generation, on the ChatGPT plan you already pay for. No API key.
- [**godot-ai-paintover**](https://github.com/cjdum/godot-ai-paintover): turn a grey-box level into a hand-painted one. An image model paints it, and Godot projects the paint back onto the 3D and lights it live. It made the street above.
- [**claude-gamedev-skills**](https://github.com/cjdum/claude-gamedev-skills): six skills that make Claude Code think like a game designer.

If this saved you a week of shimmer-hunting, a ⭐ helps other people find it.

## License

MIT. See [LICENSE](LICENSE).
