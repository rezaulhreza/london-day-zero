extends Node3D
## Close pictures of both hands on a weapon from five sides.  -- --w=pistol [--aim] [--only=l|r] [--rel=.5]
func _ready() -> void:
	get_window().size = Vector2i(1280, 800)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.35, .38, .42); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.75, .8, .9); e.environment.ambient_light_energy = .5; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.8, .5, 0); l.light_energy = 1.2; add_child(l)
	var cam := Camera3D.new(); cam.near = .01; add_child(cam); cam.make_current(); var v := ViewModel.new(); add_child(v)
	var ws: PackedStringArray = String(Game.auto.w).split(","); var sheet := Image.create(640 * 5, 400 * ws.size(), false, Image.FORMAT_RGB8); var row := 0
	for id in ws:
		v.equip(id); v.low = 0; v.aim = 1.0 if Game.auto.has("aim") else 0.0; v.block = 1.0 if Game.auto.has("block") else 0.0; v.torch_on = Game.auto.has("torch"); v.rel_t = -1
		for k in 90: v.update(.033, Vector2.ZERO, 0)
		if Game.auto.has("rel"):
			var full := 1.7 if id == "pistol" else 2.4; v.reload(full); for k in int(float(Game.auto.rel) * full / .016): v.update(.016, Vector2.ZERO, 0)
		var T := Transform3D(Basis(v.q), v.p); var c := T * Vector3(0, .0, -.02)
		if Game.auto.get("at", "") == "l": c = T * (ViewModel.GR[id].l[0] as Vector3)
		var b := Basis(v.q).orthonormalized(); var i := 0
		for o in [Vector3.INF, Vector3(-.34, .06, .02), Vector3(.34, .06, .02), Vector3(0, .05, -.36), Vector3(0, .36, .06)]:
			if o == Vector3.INF: cam.position = Vector3.ZERO; cam.fov = 34
			else: cam.position = c + b * o; cam.fov = 48
			cam.look_at(c, Vector3.UP if absf(o.y) < .3 or o == Vector3.INF else Vector3.FORWARD)
			for k in 3: await get_tree().process_frame
			var im := get_viewport().get_texture().get_image(); im.resize(640, 400); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, 640, 400), Vector2i(i * 640, row * 400)); i += 1
		row += 1
	sheet.save_jpg("user://grip_%s.jpg" % Game.auto.get("out", "a"), .9); get_tree().quit()
