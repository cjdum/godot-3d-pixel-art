# A small neon block to show the PixelCamera off: fine floor detail (shows crawl), thin neon strips (shows
# broken lines), lamps (shows gradient banding and dither) and floating text (shows sharp labels).
#
# Keys: 1 snap on/off, 2 supersample 1/2, 3 dither on/off, 4 posterize on/off, 5 pixel view on/off,
#       - and = change the pixel size.
# Command line (after --): --snap-off --ss1 --dither --posterize --no-pixel --pixel=N --still
extends Node3D

var pixel: PixelCamera
var cam: Camera3D
var walker: Node3D
var hud: Label
var t := 0.0
var still := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	still = args.has("--still")
	_build_world()
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 22.0
	cam.near = 0.1
	cam.far = 200.0
	cam.rotation_degrees = Vector3(-42.0, 35.0, 0.0)
	add_child(cam)
	cam.make_current()
	pixel = PixelCamera.new()
	pixel.supersample = 2
	for a in args:
		if a.begins_with("--pixel="):
			pixel.pixel_size = int(a.get_slice("=", 1))
	pixel.snap = not args.has("--snap-off")
	if args.has("--ss1"):
		pixel.supersample = 1
	if args.has("--dither"):
		pixel.dither = 1.0
	if args.has("--posterize"):
		pixel.posterize_levels = 14
		pixel.posterize_chroma = 0.03
	if not args.has("--no-pixel"):
		add_child(pixel)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Label.new()
	hud.position = Vector2(12, 8)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	ui.add_child(hud)
	_update_hud()


func _process(delta: float) -> void:
	# time from the frame count, so recordings of different settings line up frame for frame
	t = float(Engine.get_process_frames()) / 30.0 if Engine.get_frames_per_second() > 0.0 and OS.get_cmdline_user_args().has("--frame-time") else t + delta
	# the walker loops a slow figure eight; the camera follows it smoothly, as a game camera would
	var p := Vector3(sin(t * 0.35) * 9.0, 0.0, -1.0 + sin(t * 0.7) * 3.0)
	walker.position = p
	var back := cam.global_basis.z * 40.0
	cam.position = p + back
	if still:
		cam.position = back


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match (e as InputEventKey).keycode:
		KEY_1: pixel.snap = not pixel.snap
		KEY_2: pixel.supersample = 1 if pixel.supersample > 1 else 2
		KEY_3: pixel.dither = 0.0 if pixel.dither > 0.0 else 1.0
		KEY_4:
			var on := pixel.posterize_levels == 0
			pixel.posterize_levels = 14 if on else 0
			pixel.posterize_chroma = 0.03 if on else 0.0
		KEY_5:
			if pixel.is_inside_tree():
				remove_child(pixel)
			else:
				add_child(pixel)
		KEY_MINUS: pixel.pixel_size = maxi(1, pixel.pixel_size - 1)
		KEY_EQUAL: pixel.pixel_size = mini(8, pixel.pixel_size + 1)
	_update_hud()


func _update_hud() -> void:
	if not pixel.is_inside_tree():
		hud.text = "pixel view OFF (full resolution)   [5]"
		return
	hud.text = "snap %s [1]   supersample %d [2]   dither %s [3]   posterize %s [4]   pixel %d [-/=]" % [
		"ON" if pixel.snap else "OFF", pixel.supersample, "ON" if pixel.dither > 0.0 else "off",
		"ON" if pixel.posterize_levels > 0 else "off", pixel.pixel_size]


func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


func _box(pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi


func _floor_texture() -> ImageTexture:
	# small tiles with a 1-pixel grout and some speckle: the kind of detail that crawls under a moving camera
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in 256:
		for x in 256:
			var c := Color(0.16, 0.15, 0.2)
			if x % 16 == 0 or y % 16 == 0:
				c = Color(0.07, 0.07, 0.1)
			elif rng.randf() < 0.05:
				c = c.lightened(0.1)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.25, 0.4)
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, -30, 0)
	moon.light_energy = 0.25
	moon.light_color = Color(0.6, 0.65, 1.0)
	moon.shadow_enabled = true
	add_child(moon)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = _floor_texture()
	fm.uv1_scale = Vector3(12, 12, 1)
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	fm.roughness = 0.35
	_box(Vector3(0, -0.05, 0), Vector3(60, 0.1, 40), fm)
	var neon := [Color(1.0, 0.2, 0.6), Color(0.1, 0.9, 1.0), Color(1.0, 0.7, 0.15), Color(0.6, 0.3, 1.0)]
	var wall := _mat(Color(0.09, 0.09, 0.13))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# a row of buildings along the back and some kiosks: each has thin neon trim (narrower than an art pixel)
	for i in 9:
		var x := -20.0 + float(i) * 5.0
		var h := rng.randf_range(4.0, 9.0)
		_box(Vector3(x, h * 0.5, -9.0), Vector3(4.2, h, 4.0), wall)
		var c: Color = neon[i % neon.size()]
		for k in 3:
			_box(Vector3(x, 1.2 + float(k) * 1.4, -6.98), Vector3(3.6, 0.04, 0.04), _mat(c, 4.0))
		var sign := _box(Vector3(x + 1.0, h - 1.2, -6.9), Vector3(1.2, 0.9, 0.1), _mat(c, 2.5))
		sign.rotation_degrees.y = 0.0
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 2.5, -5.5)
		lamp.light_color = c
		lamp.light_energy = 2.0
		lamp.omni_range = 5.5
		add_child(lamp)
	for i in 6:
		var p := Vector3(rng.randf_range(-16, 16), 0.0, rng.randf_range(-2, 7))
		var c: Color = neon[(i + 1) % neon.size()]
		_box(p + Vector3(0, 0.6, 0), Vector3(1.4, 1.2, 1.0), _mat(Color(0.2, 0.12, 0.1)))
		_box(p + Vector3(0, 1.25, 0.52), Vector3(1.3, 0.03, 0.03), _mat(c, 5.0))
		var pole := _box(p + Vector3(1.2, 1.5, 0), Vector3(0.08, 3.0, 0.08), _mat(Color(0.3, 0.3, 0.35)))
		pole.rotation_degrees.y = 20.0
		var l := OmniLight3D.new()
		l.position = p + Vector3(1.2, 3.0, 0)
		l.light_color = Color(1.0, 0.8, 0.55)
		l.light_energy = 1.6
		l.omni_range = 6.0
		add_child(l)
	# thin diagonal cables: the classic case for broken lines
	for i in 5:
		var cable := _box(Vector3(-12.0 + float(i) * 6.0, 5.5, -2.0), Vector3(0.03, 0.03, 12.0), _mat(Color(0.1, 0.9, 1.0), 3.0))
		cable.rotation_degrees = Vector3(18.0, 25.0 + float(i) * 8.0, 0.0)
	walker = Node3D.new()
	add_child(walker)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = 1.7
	body.mesh = cap
	body.position.y = 0.85
	body.material_override = _mat(Color(0.2, 0.95, 1.0), 1.5)
	walker.add_child(body)
	var tag := Label3D.new()
	tag.text = "you"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.pixel_size = 0.012
	tag.position.y = 2.2
	tag.outline_size = 8
	walker.add_child(tag)
