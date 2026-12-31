class_name Door extends Node3D
## Hinged door: opens away from the user, can be locked, barricaded, banged on and broken.
var w := .9; var h := 2.05; var open := 0.0; var target := 0.0; var locked := ""; var hp := 100.0; var planks := 0; var body: AnimatableBody3D; var broken := false; var style := "door"; var tint := Color(.8, .78, .7); var id := ""; var use_range := 2.1; var hold_time := 0.0; var shake := 0.0; var on_open := Callable(); var glazed := false; var pl: Array[Node3D] = []; var barricadable := true; var metal := false
static var cache := {}
func _ready() -> void:
	add_to_group("usable"); add_to_group("doors"); body = AnimatableBody3D.new(); body.sync_to_physics = false; body.collision_layer = 1; body.collision_mask = 0; body.set_meta("door", self); body.set_meta("surf", "metal" if metal else "wood"); add_child(body)
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(w - .02, h, .06); c.shape = b; c.position = Vector3(w * .5, h * .5, 0); body.add_child(c); var m := MeshInstance3D.new(); m.mesh = mesh(w, h, style, tint); body.add_child(m)
static func mesh(w: float, h: float, st: String, c: Color) -> Mesh:
	var key := [w, h, st, c]; if cache.has(key): return cache[key]
	var k := Kit.new(); k.nocol = true; k.box(st, Vector3(0, .01, -.02), Vector3(w, h - .02, .04), 63, false, c)
	for s in [1.0, -1.0]:
		var n := Vector3(0, 0, s); var d := Vector3(s, 0, 0); var x0 := 0.0 if s > 0 else w; var a := Vector3(x0, 0, .02 * s)
		for e in [[0, .01, w, .20], [0, h - .15, w, .14], [0, .01, .11, h - .02], [w - .11, .01, .11, h - .02], [0, .86, w, .16], [w * .5 - .05, .2, .10, .68]]: k.obox(st, a + d * e[0] + Vector3(0, e[1], 0), d, n, e[2], e[3], .014, 0, c)
		k.obox("#8f8a80:.3:.9", a + d * ((w - .10) if s > 0 else .03) + Vector3(0, .95, 0), d, n, .07, .18, .02, 0); k.obox("#8f8a80:.25:.9", a + d * ((w - .20) if s > 0 else .06) + Vector3(0, 1.02, 0), d, n, .14, .022, .065, -.045)
	var am := ArrayMesh.new(); for q in k.bufs: var b: Kit.Buf = k.bufs[q]; var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = b.v; r[Mesh.ARRAY_NORMAL] = b.n; r[Mesh.ARRAY_TANGENT] = b.t; r[Mesh.ARRAY_TEX_UV] = b.u; r[Mesh.ARRAY_COLOR] = b.c; r[Mesh.ARRAY_INDEX] = b.i; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r); am.surface_set_material(am.get_surface_count() - 1, Kit.mat(q[0]))
	k.free(); cache[key] = am; return am
func use_pos() -> Vector3: return global_transform * (Vector3(w * .75, 1.05, 0) if open < .5 else body.transform * Vector3(w * .75, 1.05, 0))
func can_board() -> bool: return barricadable and Game.player.items.get("planks", 0) > 0 and planks < 3 and target == 0 and not broken
func prompt() -> String:
	if broken: return ""
	hold_time = .9 if planks > 0 else (1.1 if can_board() and Game.player.crouching else 0.0)
	if planks > 0: return "Remove barricade"
	if can_board() and Game.player.crouching: return "Barricade door"
	if locked != "": return "Unlock" if Game.player.items.get(locked, 0) > 0 or Game.flags.get(locked, false) else "Locked"
	return "Close door" if target != 0 else "Open door"
func use(p: Player) -> void:
	if planks > 0: planks -= 1; pl.pop_back().queue_free(); p.add("planks"); Sfx.at("hit_wood", use_pos(), -4); return
	if can_board() and p.crouching: board(); p.take("planks", 1); return
	if locked != "":
		if p.items.get(locked, 0) > 0 or Game.flags.get(locked, false):
			locked = ""
			Sfx.at("unlock", use_pos())
			if on_open.is_valid(): on_open.call()
		else: Sfx.at("door_locked", use_pos()); shake = .3; Game.make_noise(use_pos(), 5, p)
		return
	set_open(target == 0, p.global_position); if on_open.is_valid() and target != 0: on_open.call()
func set_open(o: bool, from: Vector3) -> void:
	target = 0.0 if not o else (1.0 if (global_transform.affine_inverse() * from).z > 0 else -1.0); Sfx.at("door_metal" if metal else ("door_open" if o else "door_close"), use_pos(), -2); Game.make_noise(use_pos(), 6.5, Game.player); Game.rumble(.15, .1, .08)
func board() -> void:
	planks += 1; var k := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(w + .35, .16, .035); k.mesh = b; k.material_override = Kit.mat("wood"); k.position = Vector3(w * .5, .55 + planks * .42, .07 if (global_transform.affine_inverse() * Game.player.global_position).z > 0 else -.07); k.rotation.z = randf_range(-.12, .12); add_child(k); pl.append(k); hp += 70; Sfx.at("hammer", use_pos(), 0); Game.make_noise(use_pos(), 14, Game.player)
func blocks() -> bool: return not broken and absf(open) < .55
func bang(who: Node, d: float) -> void:
	if broken: return
	shake = .35; Sfx.at("door_metal_bang" if metal else "door_bang", use_pos(), 4, .95); Game.make_noise(use_pos(), 12, who); if Game.player and Game.player.global_position.distance_to(global_position) < 6: Game.shake(.07); Game.rumble(.2, .35, .1)
	hp -= d * (.35 if metal else 1.0); if locked == "" and planks == 0 and who is Infected and randf() < .28 and target == 0: set_open(true, who.global_position); return
	if hp <= 0: smash(Vector3.ZERO)
func smash(_d: Vector3, _dm := 0.0) -> void:
	broken = true
	if link: link.enabled = true
	Sfx.at("break_wood", use_pos(), 6); Fx.burst("wood", use_pos()); Fx.burst("dust", use_pos()); for q in pl: q.queue_free()
	pl.clear(); planks = 0; var r := RigidBody3D.new(); r.mass = 18; r.collision_layer = 2; r.collision_mask = 1 | 2 | 16; r.set_meta("surf", "wood"); get_parent().add_child(r); r.global_transform = body.global_transform; for c in body.get_children(): c.reparent(r, false)
	r.apply_impulse(global_basis.z * (30 if randf() < .5 else -30) + Vector3(0, 6, 0), Vector3(0, 1.5, 0)); body.queue_free(); set_physics_process(false)
var link: NavigationLink3D ## route across the doorway; closed while the door is locked
func _physics_process(dt: float) -> void:
	if link and link.enabled != (locked == ""): link.enabled = locked == ""
	var o := open; open = move_toward(open, target, dt * 2.1); shake = maxf(0, shake - dt)
	if o != open or shake > 0: body.rotation.y = sin(absf(open) * PI * .5) * 1.75 * signf(open) + sin(shake * 60) * shake * .06
func restore(a: Array) -> void:
	locked = a[3]; hp = a[4]
	for i in int(a[2]): planks = i; board()
	planks = int(a[2])
	if a[1]: smash(Vector3.ZERO)
	else: target = a[0]; open = a[0]
