class_name InfectedManager extends Node
## Ragdoll budget, spawning, corpse limits and the pacing director.
var pool: Array[Ragdoll] = []; var used: Array = []; var corpses: Array = []; var tension := 0.0; var calm := 0.0; var director := false; var next := 20.0; var enabled := true
const MAX_RAG := 9
const MAX_CORPSE := 22
func _ready() -> void:
	Infected.MGR = self
	for i in MAX_RAG: var r := Ragdoll.new(); add_child(r); pool.append(r)
func get_ragdoll(z: Infected) -> Ragdoll:
	if pool.is_empty():
		for c in used: if is_instance_valid(c) and c.st == Infected.S.DEAD and c.rag and c.rag.age > .8: c.settle(); break
	if pool.is_empty(): return null
	used.append(z); return pool.pop_back()
func give_back(r: Ragdoll) -> void:
	if not pool.has(r): pool.append(r)
func on_dead(z: Infected) -> void: corpses.append(z)
func _physics_process(dt: float) -> void:
	used = used.filter(func(c): return is_instance_valid(c) and c.rag != null)
	for c in used: if c.st == Infected.S.DEAD and c.rag.age > 2.5 and (c.rag.speed() < .08 or c.rag.age > 8): c.settle()
	corpses = corpses.filter(func(c): return is_instance_valid(c))
	if corpses.size() > MAX_CORPSE:
		for c in corpses: if c.dist > 12 or corpses.size() > MAX_CORPSE + 8: corpses.erase(c); c.queue_free(); break
	if director: _direct(dt)
func spawn(kind: int, pos: Vector3, yaw := randf() * TAU, cname := "", seed := -1) -> Infected:
	var z := Infected.new(); z.setup(kind, cname, seed); z.position = pos; z.rotation.y = yaw; Game.world.add_child(z); z.reset_physics_interpolation(); return z
func active() -> int: return Game.infected.filter(func(z): return is_instance_valid(z)).size()
func cap() -> int: return int([22, 30, 38][Game.cfg.quality] * Game.cfg.population)
## Dynamic pacing: quiet periods, then a small group arrives from out of sight.
func _direct(dt: float) -> void:
	var p := Game.player; if not p or not p.alive or not enabled: return
	var chasers := 0
	for z in Game.infected: if is_instance_valid(z) and z.st == Infected.S.CHASE and z.dist < 25: chasers += 1
	tension = move_toward(tension, clampf(chasers * .3 + (1.0 - p.hp / 100.0) * .4, 0, 1), dt * .15)
	calm = calm + dt if chasers == 0 else 0.0; next -= dt
	if next <= 0 and calm > 12 and tension < .35 and active() < cap() * .7:
		next = randf_range(35, 80); spawn_hidden(1 + randi() % 3, 22, 48)
func spawn_hidden(n: int, rmin: float, rmax: float, kinds := [0, 0, 0, 1], chase := false) -> int:
	var p := Game.player; var cam := get_viewport().get_camera_3d(); var m := p.get_world_3d().navigation_map; var made := 0
	for k in n * 14:
		if made >= n or active() >= cap() + (12 if chase else 0): break
		var a := randf() * TAU; var q := p.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(rmin, rmax); var c := NavigationServer3D.map_get_closest_point(m, q)
		if c.distance_to(q) > 4 or absf(c.y - p.global_position.y) > 3.5 or c.distance_to(p.global_position) < rmin * .8: continue
		var hid := true; var e := c + Vector3(0, 1.5, 0)
		if cam.is_position_in_frustum(e): hid = not p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, e, 1)).is_empty() or c.distance_to(p.global_position) > 55
		if not hid: continue
		var z := spawn(kinds.pick_random(), c); made += 1
		if chase: z.target = p; z.alert = 1.2; z.last_seen = p.global_position; z.horde = true; z.st = Infected.S.CHASE
		else: z.goal = p.global_position + Vector3(randfn(0, 8), 0, randfn(0, 8)); z._go(Infected.S.INVESTIGATE, randf() * 3)
	return made
func clear_all() -> void:
	for z in Game.infected.duplicate(): if is_instance_valid(z): z.queue_free()
	for c in corpses: if is_instance_valid(c): c.queue_free()
	Game.infected.clear(); corpses.clear()
