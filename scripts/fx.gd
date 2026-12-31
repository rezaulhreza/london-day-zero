extends Node
## Pooled visual effects: blood, decals, sparks, dust, glass, muzzle flash, explosions.
var decals: Array[Decal] = []
var di := 0
var bursts := {}
var blood_tex: Array[Texture2D] = []
var flash: OmniLight3D
const MAX_DECALS := 70

func _ready() -> void:
	for i in 4: blood_tex.append(load("res://assets/ui/blood_%d.png" % i))
	for i in MAX_DECALS:
		var d := Decal.new(); d.visible = false; d.cull_mask = 1; d.distance_fade_enabled = true; d.distance_fade_begin = 25; d.distance_fade_length = 8; d.upper_fade = 0.02; d.lower_fade = 0.02; add_child(d); decals.append(d)
	flash = OmniLight3D.new(); flash.light_color = Color(1, .75, .42); flash.omni_range = 11; flash.light_energy = 0; flash.shadow_enabled = false; add_child(flash)
	_mk("blood", "soft", 6, 26, 0.75, Color(.10, .004, .004), 3.4, .035, Vector3(0, -9.8, 0), 34, "streak")
	_mk("mist", "smoke", 4, 7, 0.55, Color(.16, .01, .01, .42), .9, .32, Vector3(0, -.8, 0), 60)
	_mk("dust", "smoke", 5, 9, 1.3, Color(.42, .40, .37, .30), .9, .5, Vector3(0, .1, 0), 70)
	_mk("spark", "soft", 4, 18, 0.4, Color(4, 2.1, .7), 5.5, .018, Vector3(0, -9.8, 0), 45, "streak")
	_mk("glass", "soft", 4, 34, 1.0, Color(.62, .72, .75, .8), 2.6, .04, Vector3(0, -9.8, 0), 60)
	_mk("wood", "soft", 4, 16, 0.9, Color(.22, .15, .09), 2.6, .045, Vector3(0, -9.8, 0), 60)
	_mk("smoke", "smoke", 4, 12, 1.6, Color(.35, .35, .36, .32), 1.0, .5, Vector3(0, .7, 0), 25)
	_mk("fireball", "smoke", 3, 40, 0.75, Color(5.5, 2.2, .5, .9), 6.5, 2.2, Vector3(0, 2, 0), 180)
	_mk("bigsmoke", "smoke", 3, 30, 4.0, Color(.07, .065, .06, .75), 3.2, 3.4, Vector3(0, 1.4, 0), 180)
	_mk("debris", "soft", 3, 50, 1.8, Color(.12, .11, .10), 11.0, .09, Vector3(0, -9.8, 0), 90)

func _mk(n: String, tex: String, count: int, amt: int, life: float, col: Color, vel: float, size: float, grav: Vector3, spread: float, _t2 := "") -> void:
	var a: Array[GPUParticles3D] = []
	for i in count:
		var p := GPUParticles3D.new(); p.one_shot = true; p.emitting = false; p.amount = amt; p.lifetime = life; p.explosiveness = 0.95; p.visibility_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 12, 12)); p.interpolate = true
		var m := ParticleProcessMaterial.new(); m.direction = Vector3(0, 0, -1); m.spread = spread; m.initial_velocity_min = vel * .35; m.initial_velocity_max = vel; m.gravity = grav; m.damping_min = .4; m.damping_max = 1.6; m.scale_min = .5; m.scale_max = 1.5; m.angle_max = 360; m.color = col
		var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.set_offset(0, .35); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt
		if tex == "smoke": var c := Curve.new(); c.add_point(Vector2(0, .35)); c.add_point(Vector2(1, 1)); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct
		p.process_material = m
		var q := QuadMesh.new(); q.size = Vector2(size, size); var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://assets/ui/%s.png" % tex); mt.vertex_color_use_as_albedo = true; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mt.billboard_keep_scale = true
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if n in ["spark", "fireball"] else BaseMaterial3D.SHADING_MODE_PER_VERTEX
		if n == "smoke" or n == "dust" or n == "mist" or n == "bigsmoke": mt.proximity_fade_enabled = true; mt.proximity_fade_distance = .4
		q.material = mt; p.draw_pass_1 = q; add_child(p); a.append(p)
	bursts[n] = {a = a, i = 0}

func burst(n: String, pos: Vector3, dir := Vector3.UP) -> void:
	var b: Dictionary = bursts[n]; var p: GPUParticles3D = b.a[b.i]; b.i = (b.i + 1) % b.a.size()
	p.global_position = pos; if dir.length() > .01: p.look_at(pos + dir, Vector3.UP if absf(dir.normalized().y) < .95 else Vector3.RIGHT)
	p.reset_physics_interpolation(); p.restart()

func decal(pos: Vector3, normal: Vector3, size: float, tex: Texture2D = null, col := Color.WHITE) -> void:
	if tex == null:
		if Game.cfg.gore <= 0.05: return
		tex = blood_tex.pick_random()
	var d := decals[di]; di = (di + 1) % MAX_DECALS
	d.visible = true; d.texture_albedo = tex; d.modulate = col; d.size = Vector3(size, .5, size); d.normal_fade = .35
	var y := normal.normalized(); var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < .9 else Vector3.RIGHT).normalized(); d.global_basis = Basis(x, y, x.cross(y)).rotated(y, randf() * TAU); d.global_position = pos
	d.reset_physics_interpolation()

func blood(pos: Vector3, dir: Vector3, amt := 1.0) -> void:
	if Game.cfg.gore <= 0.05: burst("dust", pos, dir); return
	burst("mist", pos, dir)
	if Game.cfg.gore > .4: burst("blood", pos, (dir + Vector3.UP * .35).normalized())
	var ss := (Game.world as Node3D).get_world_3d().direct_space_state
	for k in 1 + int(amt * 1.5 * Game.cfg.gore):
		var v := (dir + Vector3(randfn(0, .35), randfn(-.35, .35), randfn(0, .35))).normalized() * 3.2
		var h := ss.intersect_ray(PhysicsRayQueryParameters3D.create(pos, pos + v, 1))
		if not h: h = ss.intersect_ray(PhysicsRayQueryParameters3D.create(pos + v * .4, pos + v * .4 + Vector3.DOWN * 3, 1))
		if h: decal(h.position, h.normal, randf_range(.3, .95) * (.7 + amt * .4))

func muzzle(pos: Vector3) -> void:
	flash.global_position = pos; flash.reset_physics_interpolation(); flash.light_energy = 9.0
	var t := create_tween(); t.tween_property(flash, "light_energy", 0.0, .07); burst("smoke", pos)

func explode(pos: Vector3, radius: float, dmg: float, who: Node = null) -> void:
	burst("fireball", pos); burst("bigsmoke", pos + Vector3.UP * .5); burst("debris", pos, Vector3.UP); burst("spark", pos, Vector3.UP)
	flash.global_position = pos + Vector3.UP; flash.omni_range = 34; flash.light_energy = 40; flash.reset_physics_interpolation()
	var t := create_tween(); t.tween_property(flash, "light_energy", 0.0, .5); t.tween_callback(func(): flash.omni_range = 11)
	Sfx.at("explosion", pos, 12, .8, 30, 300); Game.make_noise(pos, 120, who); decal(pos, Vector3.UP, radius * 1.1, load("res://assets/ui/grime.png"), Color(.2, .2, .2))
	var ss := (Game.world as Node3D).get_world_3d().direct_space_state
	for z in Game.infected.duplicate():
		if not is_instance_valid(z): continue
		var c: Vector3 = z.global_position + Vector3.UP; var d: float = c.distance_to(pos)
		if d < radius:
			var los := ss.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3.UP * .4, c, 1)); var k := (1.0 - d / radius) * (0.25 if los else 1.0)
			z.take_hit({dmg = dmg * k, point = c, dir = (c - pos).normalized() + Vector3.UP * .55, force = 14.0 * k + 3, kind = "blast", who = who})
	if Game.player:
		var d: float = Game.player.global_position.distance_to(pos); Game.shake(clampf(1.4 - d / (radius * 3), 0, 1)); Game.rumble(1, 1, .6)
		if d < radius: Game.player.hurt(dmg * .45 * (1.0 - d / radius), pos)
	for b in get_tree().get_nodes_in_group("props"):
		if b is RigidBody3D and b.global_position.distance_to(pos) < radius * 1.3: b.freeze = false; b.apply_central_impulse(((b.global_position - pos).normalized() + Vector3.UP * .6) * b.mass * 6)
	for b in get_tree().get_nodes_in_group("breakable"):
		if b.global_position.distance_to(pos) < radius: b.smash((b.global_position - pos).normalized())
