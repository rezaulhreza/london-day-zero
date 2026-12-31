class_name Projectile extends RigidBody3D
## Thrown grenades, petrol bombs, rockets and placed charges.
var kind := ""; var who: Node; var t := 0.0; var gone := false; var trail := 0.0
func setup(k: String, w: Node, _d: Dictionary) -> void:
	kind = k; who = w; mass = .4 if k != "rpg" else 2.2; collision_layer = 0; collision_mask = 1 | 2 | 8 | 16; contact_monitor = true; max_contacts_reported = 3; continuous_cd = true
	var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = .035 if k == "m67" else .05; c.shape = s; add_child(c); if who is CollisionObject3D: add_collision_exception_with(who)
	if k == "rpg":
		gravity_scale = .12
		var src := _load("rpg"); add_child(src)
		for m: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
			m.visible = String(m.name).begins_with("rocket"); m.position = Vector3(0, -.06, .35)
	else: add_child(_load(k))
	var pm := PhysicsMaterial.new(); pm.bounce = .28; pm.friction = .7; physics_material_override = pm; angular_damp = 1.2
static func _load(k: String) -> Node3D: return load("res://assets/weapons/%s/%s.gltf" % [k, k]).instantiate()
func launch(p: Vector3, v: Vector3) -> void:
	global_position = p; linear_velocity = v; if kind == "rpg": look_at(p + v); lock_rotation = true; Sfx.loop3d(self, "rocket_fly", 6, 12, 120)
	else: angular_velocity = Vector3(randf_range(-9, -4), randf_range(-3, 3), randf_range(-3, 3))
	reset_physics_interpolation(); body_entered.connect(_touch); if kind == "molotov": var l := OmniLight3D.new(); l.light_color = Color(1, .55, .2); l.omni_range = 5; l.light_energy = 2; add_child(l)
func _touch(_b: Node) -> void:
	if kind == "m67": Sfx.at("hit_metal", global_position, -12, 1.6); Game.make_noise(global_position, 12, self)
	elif t > .02: _boom.call_deferred()
func _physics_process(dt: float) -> void:
	t += dt
	if kind == "m67" and t > 3.6 or t > 8: _boom()
	if kind == "rpg": if t < .7: apply_central_force(-global_basis.z * 260); trail -= dt; if trail < 0: trail = .035; Fx.burst("smoke", global_position + global_basis.z * .6, global_basis.z)
func _boom() -> void:
	if gone: return
	gone = true; var p := global_position + Vector3(0, .1, 0)
	if kind == "molotov": Sfx.at("glass_break", p, 3); var f := FirePatch.new(); f.life = 11; Game.world.add_child(f); f.global_position = p; Game.make_noise(p, 30, who)
	else: Fx.explode(p, 6.5 if kind == "m67" else 8.5, 190 if kind == "m67" else 320, who)
	queue_free()
