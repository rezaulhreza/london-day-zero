extends Node3D
## QA: every clip at 3 moments, seen from the side-front, to find broken poses
func _ready():
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.3,.32,.35); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.7,.75,.85); e.environment.ambient_light_energy = .7; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 40, 0); l.light_energy = 1.3; l.shadow_enabled = true; add_child(l)
	var c := Camera3D.new(); add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL
	Chars.setup(); var L := Chars.lib.get_animation_list(); var i := 0; var W := 10
	for n in L:
		var x := (i % W) * 3.6; var y := -(i / W) * 2.9
		var f := MeshInstance3D.new(); f.mesh = BoxMesh.new(); f.mesh.size = Vector3(3.4, .04, 2.4); f.position = Vector3(x, y - .02, 0); add_child(f)
		for k in 3:
			var d := Chars.make("inf_m1" if String(n).begins_with("z") or k == 1 else "tom"); add_child(d.root); d.root.position = Vector3(x + (k - 1) * 1.05, y, 0); d.root.rotation.y = .75
			d.anim.play(n); d.anim.seek(Chars.lib.get_animation(n).length * (.12 + .33 * k), true); d.anim.pause()
		var t := Label3D.new(); t.text = n; t.pixel_size = .008; t.position = Vector3(x, y + 2.25, 0); t.font_size = 40; add_child(t); i += 1
	var rows := (i + W - 1) / W
	get_window().size = Vector2i(1800, int(1800.0 * rows * 2.9 / (W * 3.6))); c.size = rows * 2.9 + .4; c.position = Vector3((W - 1) * 1.8, -(rows - 1) * 1.45 + 1.1, 30); c.rotation_degrees.x = 0; c.far = 80
	for k in 30: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("user://clips.jpg", .92); get_tree().quit()
