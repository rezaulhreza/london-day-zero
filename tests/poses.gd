extends Node3D
## QA: every survivor clip at eight moments, in rows.  -- [--who=nia]
func _ready() -> void:
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.3, .32, .35); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.7, .75, .8); e.environment.ambient_light_energy = .7; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 40, 0); l.light_energy = 1.2; add_child(l)
	var c := Camera3D.new(); add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL
	Chars.setup(); var L := ["h_scared", "h_talk", "h_fold", "h_sad", "h_idle", "h_eat", "h_swing", "h_walk", "h_jog", "sprint", "crouch_idle", "crouch_walk"].filter(func(n): return Chars.lib.has_animation(n)); var i := 0
	for n in L:
		for k in 8:
			var d := Chars.make(["nia", "priya", "tom", "frank"][k % 4] if not Game.auto.has("who") else Game.auto.who); add_child(d.root); d.root.position = Vector3((i % 2) * 11.0 + k * 1.3, -(i / 2) * 2.15, 0); d.root.rotation.y = .5
			d.anim.play(n); d.anim.seek(Chars.lib.get_animation(n).length * k / 8.0, true); d.anim.pause()
		var t := Label3D.new(); t.text = n; t.pixel_size = .007; t.position = Vector3((i % 2) * 11.0 - .9, -(i / 2) * 2.15 + 1.9, 0); t.font_size = 40; add_child(t); i += 1
	get_window().size = Vector2i(1800, 1110); c.size = 13.2; c.position = Vector3(9.9, -4.45, 30); c.far = 80
	for k in 30: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("user://poses.jpg", .92); get_tree().quit()
