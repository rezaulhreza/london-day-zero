extends Node3D
## Renders clean head-and-shoulder portraits, used for the missing posters.
func _ready() -> void:
	get_window().size = Vector2i(640, 660); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(.62, .63, .65); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = .55; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.5, .6, 0); l.light_energy = 1.1; add_child(l); var c := Camera3D.new(); c.fov = 22; add_child(c); c.make_current()
	for n in ["inf_f1", "inf_f2", "inf_f3", "inf_f4", "inf_m1", "inf_m2", "inf_m3", "inf_m4", "inf_m5"]:
		var d := Chars.make(n); add_child(d.root); d.anim.play("h_idle"); await get_tree().create_timer(.25).timeout
		var sk: Skeleton3D = d.skel; var h := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin; c.global_position = h + Vector3(.12, .06, 1.55); c.look_at(h + Vector3(0, .03, 0)); await get_tree().create_timer(.25).timeout; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://face_%s.png" % n); d.root.queue_free()
	get_tree().quit()
