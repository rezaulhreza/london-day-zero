extends Node3D
## Renders inventory icons from the real models.
func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 320)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.7, .75, .8)
	env.ambient_light_energy = .9
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var c := Camera3D.new()
	c.environment = env
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(c)
	for q in [[Vector3(-40, 35, 0), 2.2], [Vector3(-10, -120, 0), .9]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		vp.add_child(l)
	c.look_at_from_position(Vector3(1.1, .9, 1.6) * 4, Vector3.ZERO)
	var ids: Array = Items.DB.keys()
	var out := "res://assets/ui/icon_%s.png"
	if Game.auto.has("models"):
		ids = Game.auto.models.split(",")
		out = "user://cand_%s.png"
	for id in ids:
		var n: Node3D = Kit.scene(id).instantiate() if Game.auto.has("models") else Interiors.model_of(id)
		vp.add_child(n)
		var bb := AABB()
		var first := true
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.visibility_range_end = 0
			var a := m.global_transform * m.get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		n.position = -bb.get_center()
		c.size = bb.size.length() * .98
		for i in 4: await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out % id)
		n.queue_free()
		await get_tree().process_frame
	get_tree().quit()
