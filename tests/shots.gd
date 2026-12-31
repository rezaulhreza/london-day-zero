extends Node3D
## Renders a list of camera positions to user://shots/<set>_<n>.jpg.  -- --shots=<json file>
var cam: Camera3D
func _ready() -> void:
	var t0 := Time.get_ticks_msec(); Kit.warm()
	while Kit.warm_progress() < 1.0: await get_tree().process_frame
	Kit.warm_done(); print("warm ", Time.get_ticks_msec() - t0)
	var w := LondonWorld.new(); add_child(w)
	cam = Camera3D.new(); cam.fov = 74; cam.far = 900; cam.near = .05; add_child(cam); cam.make_current()
	var tl := SpotLight3D.new(); tl.light_energy = 0; tl.spot_range = 26; tl.spot_angle = 26; tl.light_color = Color(1, .93, .82); cam.add_child(tl)
	var J: Array = JSON.parse_string(FileAccess.get_file_as_string(Game.auto.shots)); DirAccess.make_dir_recursive_absolute("user://shots")
	await get_tree().create_timer(.5).timeout
	for s in J:
		if s.get("preset", "") != "" and s.preset != w.preset: w.set_preset(s.preset)
		if s.has("power"): w.power(s.power)
		if s.has("open"): for d in get_tree().get_nodes_in_group("doors"): if d.locked == "": d.target = 1.0
		tl.light_energy = 9.0 if s.get("torch", false) else 0.0
		cam.global_position = Vector3(s.p[0], s.p[1], s.p[2]); cam.look_at(Vector3(s.t[0], s.t[1], s.t[2])); cam.reset_physics_interpolation(); cam.fov = s.get("fov", 74)
		await get_tree().create_timer(s.get("wait", 1.6)).timeout
		var f := []; for i in 20: await get_tree().process_frame; f.append(get_process_delta_time())
		var avg := 0.0; for q in f: avg += q / f.size()
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.resize(960, 600); im.save_jpg("user://shots/%s.jpg" % s.n, .88)
		print("%s fps=%.0f draw=%d prim=%dk gpu=%.1fms" % [s.n, 1.0 / avg, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
	get_tree().quit()
