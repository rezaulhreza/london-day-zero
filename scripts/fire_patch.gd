class_name FirePatch extends Node3D
## Fire: particles, flickering light and heat damage. life < 0 burns forever (scenery).
var life := -1.0; var size := 1.0; var t := 0.0; var l: OmniLight3D; var tick := 0.0; var smoke := true; var harm := true; var parts := []
static var fm: ParticleProcessMaterial; static var sm: ParticleProcessMaterial; static var fq: QuadMesh; static var sq: QuadMesh
static func _mk() -> void:
	if fm: return
	for k in 2:
		var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .55; m.direction = Vector3.UP; m.spread = 12; m.gravity = Vector3(0, 1.8, 0) if k == 0 else Vector3(.35, 1.1, .1); m.initial_velocity_min = .4; m.initial_velocity_max = 1.3; m.scale_min = .5; m.scale_max = 1.25; m.angle_max = 360; m.angular_velocity_max = 40; m.angular_velocity_min = -40
		var c := Curve.new(); c.add_point(Vector2(0, .5 if k == 0 else .3)); c.add_point(Vector2(.25, 1)); c.add_point(Vector2(1, .12 if k == 0 else 1.0)); c.max_value = 1.0; var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct
		var g := Gradient.new(); if k == 0: g.set_color(0, Color(5.0, 3.0, 1.1, .0)); g.set_color(1, Color(1.6, .22, .03, 0)); g.add_point(.15, Color(5.5, 2.7, .75, .75)); g.add_point(.6, Color(3.6, .95, .12, .5))
		else: g.set_color(0, Color(.05, .045, .04, 0)); g.set_color(1, Color(.12, .12, .125, 0)); g.add_point(.2, Color(.05, .045, .04, .5))
		var gt := GradientTexture1D.new(); gt.gradient = g; gt.use_hdr = true; m.color_ramp = gt
		var q := QuadMesh.new(); q.size = Vector2(.75, .95) if k == 0 else Vector2(1.7, 1.7); var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://assets/ui/smoke.png"); mt.vertex_color_use_as_albedo = true; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mt.billboard_keep_scale = true; mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if k == 0 else BaseMaterial3D.SHADING_MODE_PER_VERTEX; if k == 0: mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mt.proximity_fade_enabled = true; mt.proximity_fade_distance = .35; q.material = mt
		if k == 0: fm = m; fq = q
		else: sm = m; sq = q
func _ready() -> void:
	_mk()
	for k in (2 if smoke else 1):
		var p := GPUParticles3D.new(); p.amount = 26 if k == 0 else 14; p.lifetime = .95 if k == 0 else 4.5; p.preprocess = 2.0 if life < 0 else 0.0; p.process_material = fm if k == 0 else sm; p.draw_pass_1 = fq if k == 0 else sq; p.scale = Vector3.ONE * size; p.position.y = .15 if k == 0 else 1.0; p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8)); p.visibility_range_end = 120; add_child(p); parts.append(p)
	l = OmniLight3D.new(); l.light_color = Color(1, .50, .17); l.omni_range = 9 * size; l.light_energy = 2.4; l.position.y = .9; l.shadow_enabled = false; l.distance_fade_enabled = true; l.distance_fade_begin = 55; l.distance_fade_length = 15; add_child(l); Sfx.loop3d(self, "fire", 0, 4, 28)
func _process(dt: float) -> void:
	t += dt; l.light_energy = (2.3 + sin(t * 11.3) * .35 + sin(t * 23.7 + 1) * .3 + sin(t * 5.1) * .3) * size
	if life > 0 and t > life: for p in parts: p.emitting = false
	if life > 0 and t > life - 1: l.light_energy *= maxf(0, life - t); if t > life + 4: queue_free()
func _physics_process(dt: float) -> void:
	tick -= dt; if tick > 0 or not harm or (life > 0 and t > life): return
	tick = .4; var r := 1.5 * size
	if Game.player and Game.player.global_position.distance_to(global_position) < r * .75: Game.player.hurt(5, global_position, null, true)
	if life < 0: return
	for z in Game.infected.duplicate(): if is_instance_valid(z) and z.global_position.distance_to(global_position) < r + .4: z.take_hit({dmg = 16.0, point = z.global_position + Vector3(0, 1, 0), dir = Vector3.UP, force = .6, kind = "push", who = null}); Chars.set_param(z.meshes, "blood", 1.0)
