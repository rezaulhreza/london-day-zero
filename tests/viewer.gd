extends Node3D
func _ready():
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.25,.27,.3); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(.6,.65,.75); e.environment.ambient_light_energy = .5; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 30, 0); l.light_energy = 1.6; l.shadow_enabled = true; add_child(l)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(60, 60); add_child(f)
	var c := Camera3D.new(); add_child(c); c.fov = 40
	var set1 := [["inf_m1","z_walk_a"],["inf_m2","z_drag_l"],["inf_m3","z_sprint_a"],["inf_m4","dormant"],["inf_m5","attack_l"],["inf_f1","scream"],["inf_f2","z_dark"],["inf_f3","grab"],["inf_f4","crawl"],["frank","h_idle"],["priya","h_talk"],["tom","h_scared"],["nia","h_walk"],["soldier","feed"]]
	var i := 0
	for s in set1:
		var d := Chars.make(s[0]); add_child(d.root); d.root.position = Vector3((i % 7 - 3) * 1.25, 0, -(i / 7) * 2.6); d.anim.play(s[1]); d.anim.seek(0.9, true)
		if s[0].begins_with("inf"): Chars.set_param(d.meshes, "infection", 1.0); Chars.set_param(d.meshes, "seed", i * 1.7)
		i += 1
	c.look_at_from_position(Vector3(0, 2.1, 9.5), Vector3(0, .9, -1)); await shot("v1")
	c.fov = 22; c.look_at_from_position(Vector3(-3.2, 1.65, 3.2), Vector3(-3.1, 1.35, 0)); await shot("v2")
	c.fov = 40; c.look_at_from_position(Vector3(.4, 1.5, 2.6), Vector3(.8, 1.2, 0)); await shot("v3")
	print(ap_info()); get_tree().quit()
func ap_info(): return Chars.lib.get_animation_list().size()
func shot(n):
	for k in 25: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("user://%s.jpg" % n, .9)
