class_name Infected extends CharacterBody3D
## One infected human: perception, behaviour, root-motion locomotion, injuries and ragdoll control.
enum S {DORMANT, IDLE, WANDER, INVESTIGATE, CHASE, ATTACK, GRAB, STAGGER, RAGDOLL, GETUP, FEED, SCREAM, DOOR, VAULT, DEAD}
enum T {WANDERER, RUNNER, DORMANT, CRAWLER, SCREAMER}
var kind: int = T.WANDERER
var st: int = S.IDLE
var hp := 100.0
var root: Node3D; var skel: Skeleton3D; var anim: AnimationPlayer; var meshes: Array; var pose: ProcPose
var rag: Ragdoll
var walk := "z_walk_a"; var idle := "z_idle_a"; var run := "z_run_a"
var rate := 1.0; var t := 0.0; var think := 0.0; var path: PackedVector3Array; var pi := 0; var repath := 0.0
var target: Node3D; var last_seen := Vector3.INF; var alert := 0.0; var goal := Vector3.INF
var crawl := false; var leg_hp := 45.0; var armless := ""
var push_v := Vector3.ZERO; var stagger_v := Vector3.ZERO; var atk_t := 0.0; var atk_hit := false; var cd := 0.0
var voice := 0.0; var step_t := 0.0; var home := Vector3.ZERO; var door: Node3D; var lod := 0; var lod_acc := 0.0; var dist := 0.0
var speed_mul := 1.0; var stuck := 0.0; var lastp := Vector3.ZERO; var outside := true; var persistent := true; var scream_cd := 0.0; var burst_t := 0.0; var nick := ""
var cap: CapsuleShape3D; var cs: CollisionShape3D; var vault_to := Vector3.ZERO; var vault_from := Vector3.ZERO; var wound := 0.0; var horde := false
static var MGR: Node

func setup(k: int, cname := "", seed := -1) -> void:
	kind = k; var r := RandomNumberGenerator.new(); r.seed = seed if seed >= 0 else randi()
	if cname == "": cname = Chars.INFECTED[r.randi() % Chars.INFECTED.size()]
	var tn := [Color(.75, .72, .66), Color(.55, .58, .6), Color(.8, .66, .56), Color(.5, .56, .46), Color(.66, .56, .5), Color(.42, .4, .44)]
	var d := Chars.make(cname, {cloth = tn[r.randi() % tn.size()], hair = [Color(1, 1, 1), Color(.6, .5, .42), Color(.45, .42, .4)][r.randi() % 3]}, [.25, .5, .7][r.randi() % 3])
	root = d.root; skel = d.skel; anim = d.anim; meshes = d.meshes; add_child(root)
	var sc := r.randf_range(.95, 1.05); root.scale = Vector3(sc, sc, sc)
	Chars.set_param(meshes, "infection", 1.0); Chars.set_param(meshes, "seed", r.randf() * 9.0); wound = [.0, .06, .14, .24][r.randi() % 4]; Chars.set_param(meshes, "blood", wound)
	for m: MeshInstance3D in meshes: m.visibility_range_end = 150.0
	pose = ProcPose.new(); skel.add_child(pose)
	cs = CollisionShape3D.new(); cap = CapsuleShape3D.new(); cap.radius = .27; cap.height = 1.72; cs.shape = cap; cs.position.y = .88; add_child(cs)
	collision_layer = 8; collision_mask = 1 | 2 | 4 | 8 | 32; floor_snap_length = .35; floor_max_angle = deg_to_rad(50); max_slides = 3; safe_margin = .02
	walk = ["z_walk_a", "z_walk_b", "z_walk_c", "z_drag_l", "z_drag_r", "z_limp", "z_drunk", "z_dark", "z_walk_d"][r.randi() % 9]; idle = ["z_idle_a", "z_idle_b", "z_idle_c", "z_idle_d"][r.randi() % 4]; run = ["z_run_a", "z_run_b", "z_run_c"][r.randi() % 3]
	rate = r.randf_range(.92, 1.2); hp = r.randf_range(80, 125)
	match kind:
		T.RUNNER: run = ["z_sprint_a", "z_sprint_b"][r.randi() % 2]; hp *= .85
		T.DORMANT: st = S.DORMANT
		T.CRAWLER: _make_crawler()
		T.SCREAMER: hp *= .7
	voice = r.randf_range(1, 7); think = r.randf() * .3

func _ready() -> void:
	home = global_position; lastp = home; Game.infected.append(self); Game.noise.connect(_hear); add_to_group("infected")
	_play(_idle_anim(), 0.0); anim.seek(randf() * 3.0)
func _exit_tree() -> void:
	Game.infected.erase(self)
	if rag: rag.release(); rag = null

func _idle_anim() -> String: return "crawl_idle" if crawl else ("dormant" if st == S.DORMANT else ("feed" if st == S.FEED else idle))
func _play(n: String, b := .3, sp := 1.0) -> void:
	if anim.current_animation != n or not anim.is_playing(): anim.play(n, b)
	anim.speed_scale = sp
func _root_speed(n: String) -> float:
	var i = Chars.info.get(n); if i == null or i.speed.size() < 2: return i.speed[0] if i else 0.0
	return i.speed[int(anim.current_animation_position * 30.0) % i.speed.size()] * skel.motion_scale * root.scale.x

func _make_crawler() -> void:
	crawl = true; cap.height = .7; cap.radius = .3; cs.position.y = .33; cs.shape = cap
	if st != S.DORMANT and st != S.DEAD: _play("crawl_idle", .4)

# ---------- perception ----------
func alive() -> bool: return st != S.DEAD
func can_act() -> bool: return st in [S.DORMANT, S.IDLE, S.WANDER, S.INVESTIGATE, S.CHASE, S.FEED, S.DOOR]
func head_pos() -> Vector3: return global_position + Vector3(0, .4 if crawl else 1.6, 0)

func _hear(pos: Vector3, radius: float, who: Node) -> void:
	if who == self or not can_act() or lod == 3: return
	var d := global_position.distance_to(pos); if d > radius: return
	if radius > 6 and absf(pos.y - global_position.y) > 2.4: d *= 1.7
	if d > radius: return
	var k := 1.0 - d / radius
	if st == S.DORMANT: if k > .35 or randf() < k: wake(.6 + randf()); goal = pos; return
	if st == S.CHASE and target and target.global_position.distance_to(global_position) < 14: return
	alert = minf(1.0, alert + .25 + k * .6)
	if k > .12 or randf() < .4: goal = pos + Vector3(randfn(0, 1), 0, randfn(0, 1)) * (1.5 - k) * 1.6; _go(S.INVESTIGATE, randf_range(.1, .7))

func wake(delay := .5) -> void:
	if st != S.DORMANT: return
	st = S.STAGGER; t = delay + .5; _play(idle, .9); Sfx.at("z_wake", head_pos(), 2); alert = 1.0

func _sees(o: Node3D) -> float:
	var hp_ := head_pos(); var c: Vector3 = o.global_position + Vector3(0, o.eye_h() if o.has_method("eye_h") else 1.5, 0); var to := c - hp_; var d := to.length()
	var rng := 26.0
	if o is Player: rng = o.visibility_range()
	if st == S.CHASE: rng *= 1.4
	if d > rng: return 0.0
	var f := global_basis.z.angle_to(Vector3(to.x, 0, to.z).normalized())
	if d > 1.9 and f > (1.05 if st != S.CHASE else 2.0): return 0.0
	var ss := get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.create(hp_, c, 1 | 2); q.exclude = [self]
	var h := ss.intersect_ray(q)
	if h and not (h.collider.has_meta("glass")): return 0.0
	return clampf(1.25 - d / rng, .12, 1.0)

func _perceive(dt: float) -> void:
	if st == S.DORMANT:
		if Game.player and Game.player.alive and global_position.distance_to(Game.player.global_position) < (1.1 if Game.player.crouching else 2.3) and _sees(Game.player) > 0 and randf() < .25: wake(.2)
		return
	var best: Node3D = null; var bs := 0.0
	for o in [Game.player] + Game.survivors:
		if not is_instance_valid(o) or not o.alive: continue
		var s := _sees(o); if s > 0 and o == target: s += .2
		if s > bs: bs = s; best = o
	if best:
		alert = minf(1.2, alert + bs * dt * (2.6 + 5.0 * bs))
		if alert > .55 or bs > .85:
			last_seen = best.global_position
			if st != S.CHASE and can_act():
				target = best; _go(S.CHASE, randf_range(0, .35)); Sfx.at("z_alert", head_pos(), 3); _alert_others()
				if kind == T.SCREAMER and scream_cd <= 0: _scream()
			target = best
	else:
		alert = maxf(0.0, alert - dt * .06)

func _alert_others() -> void:
	for z in Game.infected:
		if z != self and is_instance_valid(z) and z.can_act() and z.st != S.CHASE and z.global_position.distance_to(global_position) < 11:
			z.goal = last_seen; if z.st == S.DORMANT: if randf() < .4: z.wake(randf() * 1.5)
			else: z._go(S.INVESTIGATE, randf_range(.2, 1.2))

func _scream() -> void:
	st = S.SCREAM; t = 2.2; scream_cd = 14; _play("scream", .2); Sfx.at("z_scream", head_pos(), 10, 1, 22, 140); Game.make_noise(global_position, 55, self); if Game.player and dist < 14: Game.rumble(.6, .2, 1.4)

func _go(s: int, delay := 0.0) -> void:
	if s == S.CHASE: burst_t = randf_range(2, 6)
	st = s; t = delay; repath = 0; stuck = 0

# ---------- main loop ----------
func _physics_process(dt: float) -> void:
	if st == S.DEAD: return
	var pl: Player = Game.player
	dist = global_position.distance_to(pl.global_position) if pl else 0.0
	var nl := 0 if dist < 28 else (1 if dist < 55 else (2 if dist < 110 else 3))
	if st == S.RAGDOLL: _ragdoll_tick(dt); return
	if nl != lod: lod = nl; anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if lod > 0 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE; pose.active = lod < 2
	if lod > 0:
		lod_acc += dt; var step: float = [0, .034, .1, .5][lod]
		if lod_acc < step: return
		dt = lod_acc; lod_acc = 0; if lod < 3: anim.advance(dt)
		if lod == 3 and not horde: return
	cd -= dt; scream_cd -= dt; think -= dt
	if think <= 0: think = .16 if lod == 0 else .4; _perceive(think)
	_voice(dt); t -= dt
	var want := Vector3.ZERO; var face := Vector3.ZERO; var an := _idle_anim(); var sp := 1.0
	match st:
		S.DORMANT: pass
		S.IDLE, S.FEED:
			if t <= 0 and st == S.IDLE: goal = _wander_pt(); _go(S.WANDER); t = randf_range(6, 16)
		S.WANDER, S.INVESTIGATE, S.CHASE:
			if t > 0 and st != S.WANDER: pass
			else:
				var g := goal
				if st == S.CHASE:
					if not is_instance_valid(target) or not target.alive: target = null; _go(S.IDLE, 2); return
					g = target.global_position if alert > .3 else last_seen
					var fl := Vector2(g.x - global_position.x, g.z - global_position.z).length()
					if fl < (1.15 if not crawl else 1.0) and absf(g.y - global_position.y) < 1.3 and cd <= 0 and _my_turn(): _attack(); return
					if alert <= .02: goal = last_seen; _go(S.INVESTIGATE); return
				var mv := _steer(g, dt); want = mv
				var close := Vector2(g.x - global_position.x, g.z - global_position.z).length() < (.95 if st == S.CHASE else 1.2)
				if close: want = Vector3.ZERO; face = (g - global_position) * Vector3(1, 0, 1)
				if (close or (t < -25 and st == S.WANDER)) and st != S.CHASE: _go(S.IDLE, randf_range(2, 9)); alert *= .6
				if want.length() > .01: face = want
				if crawl: an = "crawl" if want else "crawl_idle"; sp = 1.25 if st == S.CHASE else .8
				elif want:
					an = walk; sp = rate * (1.0 if st == S.WANDER else 1.3)
					if st == S.CHASE:
						if kind == T.RUNNER:
							an = run
							sp = 1.18 * rate
							burst_t -= dt
							if burst_t < -1.6: burst_t = randf_range(2.5, 6)
						elif kind == T.SCREAMER or dist < 9 or horde: an = run if run.begins_with("z_run") else "z_run_b"; sp = 1.75 * rate
						if kind == T.RUNNER and burst_t < 0: an = "z_run_b"; sp = 1.3
					if randf() < dt * .05 and kind != T.RUNNER: stagger_v = Vector3(randfn(0, .5), 0, randfn(0, .5))
		S.ATTACK: _attack_tick(dt); face = (target.global_position - global_position) * Vector3(1, 0, 1) if is_instance_valid(target) else Vector3.ZERO; an = anim.current_animation; sp = anim.speed_scale; want = global_basis.z * (.9 if atk_t < .45 else .0)
		S.GRAB: return
		S.STAGGER, S.SCREAM: an = anim.current_animation; sp = anim.speed_scale; if t <= 0: _go(S.CHASE if is_instance_valid(target) and target.alive else (S.INVESTIGATE if goal != Vector3.INF else S.IDLE), 0)
		S.GETUP: an = "getup"; sp = 1.0; if t <= 0: _go(S.CHASE if is_instance_valid(target) else S.INVESTIGATE, 0); if goal == Vector3.INF: goal = global_position
		S.DOOR: _door_tick(dt); an = anim.current_animation; sp = anim.speed_scale; if is_instance_valid(door): face = (door.global_position - global_position) * Vector3(1, 0, 1)
		S.VAULT:
			var k := 1.0 - t / 1.0; global_position = vault_from.lerp(vault_to, smoothstep(.15, 1.0, k)) + Vector3(0, sin(k * PI) * .75, 0); if t <= 0: _go(S.CHASE if target else S.INVESTIGATE)
			return
	if an and st not in [S.ATTACK, S.STAGGER, S.SCREAM, S.DOOR]: _play(an, .3 if st != S.GETUP else .05, sp)
	if face.length_squared() > .01:
		var ty := atan2(face.x, face.z); var turn := (3.2 if st == S.CHASE else 1.7) * (.6 if crawl else 1.0) * (1.6 if kind == T.RUNNER else 1.0); rotation.y = lerp_angle(rotation.y, ty, 1.0 - exp(-turn * dt))
	var v := Vector3.ZERO
	if want and st != S.ATTACK: var align := maxf(0.0, global_basis.z.dot(want.normalized())); v = global_basis.z * _root_speed(an) * sp * lerpf(.25, 1.0, align) * speed_mul
	elif st == S.ATTACK: v = want
	stagger_v = stagger_v.lerp(Vector3.ZERO, 1.0 - exp(-3.5 * dt)); push_v = push_v.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * dt)); v += stagger_v + push_v
	if lod < 2: v += _separate()
	if lod == 0 or push_v.length() > .1:
		velocity.x = v.x; velocity.z = v.z; velocity.y = velocity.y - 14 * dt if not is_on_floor() else -.5; move_and_slide(); _bump(dt)
	else: _cheap_move(v, dt)
	pose.look = target.global_position + Vector3(0, 1.5, 0) if st in [S.CHASE, S.ATTACK] and is_instance_valid(target) and lod == 0 and not crawl else Vector3.INF
	_steps(v.length() * dt)
	if want and st in [S.CHASE, S.INVESTIGATE, S.WANDER]:
		repath -= 0
		stuck = stuck + dt if global_position.distance_to(lastp) < .12 * dt * 60 * .25 else maxf(0, stuck - dt * 2); lastp = global_position
		if stuck > 1.4: stuck = 0; _unstick()

func _cheap_move(v: Vector3, dt: float) -> void:
	var p := global_position + v * dt; var m := get_world_3d().navigation_map
	var c := NavigationServer3D.map_get_closest_point(m, p); if c.distance_to(p) < 1.6: p = Vector3(c.x, lerpf(p.y, c.y, .5), c.z)
	global_position = p
func _separate() -> Vector3:
	var o := Vector3.ZERO
	for z in Game.infected:
		if z == self or not is_instance_valid(z) or z.st == S.DEAD: continue
		var d: Vector3 = global_position - z.global_position; d.y = 0; var l := d.length_squared()
		if l < .55 and l > .0001: o += d.normalized() * (.75 - sqrt(l)) * 1.6
	return o.limit_length(.8)
func _wander_pt() -> Vector3:
	var a := randf() * TAU; var p := home.lerp(global_position, .5) + Vector3(cos(a), 0, sin(a)) * randf_range(3, 13); return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p)
func _steer(g: Vector3, dt: float) -> Vector3:
	repath -= dt
	if repath <= 0:
		repath = randf_range(.35, .6) * (1 + lod) if st == S.CHASE else 1.5
		path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, g, true); pi = 1 if path.size() > 1 else 0
	if path.is_empty(): return (g - global_position) * Vector3(1, 0, 1)
	while pi < path.size() - 1 and Vector2(path[pi].x - global_position.x, path[pi].z - global_position.z).length() < .45: pi += 1
	var d := (path[pi] - global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > .05 else Vector3.ZERO

func _bump(_dt: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var o := c.get_collider()
		if o is RigidBody3D: o.apply_impulse(-c.get_normal() * 1.4 * minf(o.mass, 30) * .06, c.get_position() - o.global_position)
		elif o and o.has_meta("door") and st in [S.CHASE, S.INVESTIGATE]:
			door = o.get_meta("door")
			if door.blocks(): st = S.DOOR; t = .4
		elif o and o.is_in_group("breakable") and st == S.CHASE and cd <= 0: door = o; st = S.DOOR; t = .3
func _door_tick(_dt: float) -> void:
	if not is_instance_valid(door) or not door.blocks() or door.global_position.distance_to(global_position) > 2.8:
		door = null
		_go(S.CHASE if is_instance_valid(target) else S.INVESTIGATE)
		if goal == Vector3.INF: goal = global_position;
	elif t <= 0:
		t = randf_range(.8, 1.5); _play(["attack_l", "attack_r"].pick_random(), .15, 1.3); anim.seek(0); door.bang(self, 9.0 if kind != T.RUNNER else 13.0)
func _unstick() -> void:
	# try to climb a low obstacle in front, otherwise wander to the side
	var ss := get_world_3d().direct_space_state; var f := global_basis.z; var a := global_position + Vector3(0, .5, 0)
	var h := ss.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + f * .9, 1 | 2))
	if h and not crawl:
		var top := ss.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + f * 1.5 + Vector3(0, 1.45, 0), global_position + f * 1.5 - Vector3(0, .6, 0), 1 | 2)); var clear := ss.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.35, 0), global_position + f * 1.6 + Vector3(0, 1.35, 0), 1 | 2))
		if top and not clear: vault_from = global_position; vault_to = top.position; st = S.VAULT; t = 1.0; _play("climb", .15, .8); Sfx.at("scuff", global_position); return
	stagger_v = global_basis.x * (1.4 if randf() < .5 else -1.4); repath = 0

# ---------- attacking ----------
## A crowd takes turns: two at a time at most, with a short gap after each hit that lands.
func _my_turn() -> bool:
	if target != Game.player: return true
	if Game.player.since_hit < 1.1 / Game.hard(): return false
	var busy := 0
	for z in Game.infected: if is_instance_valid(z) and z != self and z.target == target and z.st in [S.ATTACK, S.GRAB]: busy += 1
	return busy < 2
func _attack() -> void:
	st = S.ATTACK; atk_t = 0; atk_hit = false
	var grab: bool = target == Game.player and not crawl and randf() < .34 and Game.player.can_be_grabbed() and hp > 25
	if grab: anim.play("grab", .22); anim.speed_scale = 1.0; set_meta("grab", true)
	else: remove_meta("grab"); anim.play("crawl" if crawl else ["attack_l", "attack_r"].pick_random(), .14); anim.speed_scale = 1.15 if kind != T.RUNNER else 1.4
	Sfx.at("z_attack", head_pos(), 3)
func _attack_tick(dt: float) -> void:
	atk_t += dt * anim.speed_scale
	if not is_instance_valid(target): _go(S.IDLE, 1); return
	var d := Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length(); var f := global_basis.z.dot(((target.global_position - global_position) * Vector3(1, 0, 1)).normalized())
	if not atk_hit and atk_t > .52:
		atk_hit = true
		if d < 1.45 and f > .35:
			if has_meta("grab") and target == Game.player and Game.player.can_be_grabbed(): st = S.GRAB; Game.player.grabbed(self); return
			target.hurt((13.0 if kind != T.RUNNER else 10.0) * randf_range(.8, 1.2) * Game.hard(), global_position, self)
	if atk_t > 1.05: cd = randf_range(.25, .9); _go(S.CHASE, 0)
func grab_end(thrown: Vector3) -> void:
	remove_meta("grab"); st = S.STAGGER; t = 1.1; cd = 1.4; stagger_v = thrown; _play(idle, .25); pose.kick("spine_02", Vector3(-7, 0, 0)); pose.kick("neck_01", Vector3(-6, 0, 0))

# ---------- damage ----------
## info: dmg, point, dir, force, kind(melee|bullet|push|blast), weapon, who
func take_hit(i: Dictionary) -> String:
	if st == S.DEAD: if rag: rag.hit(i.point, i.dir * i.force); return "dead"
	var part := _part(i.point); var dmg: float = i.dmg; var dir: Vector3 = i.dir.normalized(); var force: float = i.force
	if st == S.GRAB and Game.player: Game.player.release_grab(false)
	match part:
		"head": dmg *= 3.2 if i.kind == "bullet" else 2.1
		"leg": leg_hp -= dmg; dmg *= .45
		"arm": dmg *= .5
	hp -= dmg; alert = 1.2; wound = minf(1.0, wound + dmg * .0032); Chars.set_param(meshes, "blood", wound)
	if i.kind != "push": Fx.blood(i.point, dir if i.kind != "bullet" else dir, clampf(dmg / 40.0, .3, 2.0))
	if is_instance_valid(i.get("who")) and i.who is Node3D and not (i.who is Infected): target = i.who; last_seen = i.who.global_position; goal = last_seen
	if st == S.RAGDOLL: if rag: rag.hit(i.point, dir * force * 6); if hp <= 0: _die(i); return part
	# rotational reaction in model space
	var ld := global_basis.inverse() * dir; var ax := Vector3(ld.z, 0, -ld.x); var tw: float = (global_basis.inverse() * (i.point - global_position)).x
	var k := clampf(force * .9, 1.0, 13.0)
	pose.kick("spine_02", ax * k * .6 + Vector3(0, tw * ld.z * k * 2.2, 0)); pose.kick("spine_01", ax * k * .25)
	if part == "head": pose.kick("neck_01", ax * k * .8); pose.kick("head", ax * k * .8 + Vector3(0, -ld.x * k * .5, 0))
	if part == "arm": pose.kick("upperarm_l" if tw > 0 else "upperarm_r", ax * k * 1.2)
	if hp <= 0: _die(i); return part
	if leg_hp <= 0 and not crawl: _make_crawler(); _to_ragdoll(dir * force * .5, i.point, dir * force * 3.0, .35); return part
	var down := force > 7.5 or (force > 4.0 and randf() < force * .06) or (part == "leg" and force > 3.5 and randf() < .5)
	if crawl: down = force > 9
	if down: _to_ragdoll(dir * force * .45, i.point, dir * force * 5.0, .75)
	else:
		push_v += dir * Vector3(1, 0, 1) * force * .42; stagger_v += Vector3(randfn(0, .3), 0, randfn(0, .3))
		if st == S.DORMANT: st = S.STAGGER; t = .8; _play(idle, .3)
		elif force > 1.5 or part == "head": st = S.STAGGER; t = clampf(force * .12, .25, .85); _play(idle, .2)
	return part

func _part(p: Vector3) -> String:
	var l := skel.to_local(p); var best := ""; var bd := 9e9
	for b in ["head", "neck_01", "spine_02", "pelvis", "lowerarm_l", "lowerarm_r", "upperarm_l", "upperarm_r", "calf_l", "calf_r", "thigh_l", "thigh_r"]:
		var o := skel.get_bone_global_pose(skel.find_bone(b)); var c := o.origin + o.basis.y * (.1 if b == "head" else .14); var d := c.distance_to(l) - (.12 if b in ["head", "spine_02", "pelvis"] else 0.0)
		if d < bd: bd = d; best = b
	return "head" if best in ["head", "neck_01"] else ("leg" if best.begins_with("calf") or best.begins_with("thigh") else ("arm" if "arm" in best else "torso"))

## nearest bone along a bullet ray, or null when the ray only clips the capsule
func bone_hit(o: Vector3, d: Vector3) -> Variant:
	var best = null; var bd := 1.0
	for b in [["head", .11, .09], ["neck_01", .07, .04], ["spine_02", .17, .1], ["spine_01", .16, .06], ["pelvis", .16, .02], ["upperarm_l", .06, .13], ["upperarm_r", .06, .13], ["lowerarm_l", .05, .13], ["lowerarm_r", .05, .13], ["thigh_l", .09, .2], ["thigh_r", .09, .2], ["calf_l", .07, .2], ["calf_r", .07, .2]]:
		var g: Transform3D = skel.global_transform * skel.get_bone_global_pose(skel.find_bone(b[0])); var c: Vector3 = g.origin + g.basis.y.normalized() * b[2]; var t: float = (c - o).dot(d); if t < 0: continue
		var e: float = (o + d * t).distance_to(c) / (b[1] * 1.25); if e < bd: bd = e; best = o + d * (t - b[1] * .6)
	return best

func _to_ragdoll(vel: Vector3, point: Vector3, imp: Vector3, strength: float) -> void:
	if rag == null: rag = MGR.get_ragdoll(self) if MGR else null
	if rag == null: # budget exhausted: animated fallback
		st = S.STAGGER; t = 1.2; push_v += vel; return
	st = S.RAGDOLL if hp > 0 else S.DEAD; t = randf_range(1.0, 2.2); cs.disabled = true; anim.stop(true); anim.active = false; pose.active = false; collision_layer = 0
	rag.start(skel, velocity * .8 + vel * .35, self, strength, .9 if hp > 0 else .45); rag.hit(point, imp)
func _ragdoll_tick(dt: float) -> void:
	if rag == null: return
	t -= dt * (1.0 if rag.speed() < .5 else .25)
	if rag.pelvis().global_position.y < -40: queue_free(); return
	if t <= 0 and rag.speed() < .6: _get_up()
func _get_up() -> void:
	var pb := rag.pelvis().global_position; var ub := rag.bodies[1].global_position; var ss := get_world_3d().direct_space_state
	var h := ss.intersect_ray(PhysicsRayQueryParameters3D.create(pb + Vector3(0, .4, 0), pb - Vector3(0, 1.5, 0), 1)); var gp: Vector3 = h.position if h else pb
	var up := (ub - pb) * Vector3(1, 0, 1); var chest := (rag.bodies[1].global_transform * rag.off[1].affine_inverse()).basis.z; var on_back := chest.y > 0
	# keep the body still while the root moves under it
	var old := skel.global_transform * skel.get_bone_global_pose(0)
	global_position = gp; rotation.y = atan2(-up.x, -up.z) if on_back else atan2(up.x, up.z); force_update_transform(); reset_physics_interpolation()
	var nl := skel.global_transform.affine_inverse() * old; skel.set_bone_pose_position(0, nl.origin); skel.set_bone_pose_rotation(0, nl.basis.orthonormalized().get_rotation_quaternion())
	pose.capture(); pose.blend_w = 1.0; pose.blend_t = .65; pose.active = true; rag.release(); MGR.give_back(rag); rag = null; cs.disabled = false; collision_layer = 8; anim.active = true
	if crawl: _go(S.CHASE if target else S.IDLE, .3); _play("crawl_idle", 0)
	elif on_back: st = S.GETUP; anim.play("getup", 0); t = 1.45
	else: st = S.GETUP; anim.play("getup", 0); anim.seek(.55); t = .95
	Sfx.at("z_idle", global_position, 0)
func _die(i: Dictionary) -> void:
	hp = 0; if st != S.RAGDOLL: st = S.DEAD; _to_ragdoll(i.dir * i.force * .5, i.point, i.dir * i.force * 5.0, .28)
	st = S.DEAD; pose.look = Vector3.INF; Sfx.at("z_die", head_pos(), 1); Game.stats.kills += 1; cs.set_deferred("disabled", true); collision_layer = 0; remove_from_group("infected"); Game.infected.erase(self); add_to_group("corpses")
	if rag: rag.muscle *= .3
	else: anim.active = true; _play("death", .2)
	if MGR: MGR.on_dead(self)
func settle() -> void: ## called by the manager when the corpse has come to rest: keep the pose, free the bodies
	if rag: rag.release(); MGR.give_back(rag); rag = null
	set_physics_process(false); set_process(false); anim.active = false; pose.active = false

# ---------- sound ----------
func _voice(dt: float) -> void:
	voice -= dt
	if voice <= 0:
		voice = randf_range(1.6, 3.6) if st == S.CHASE else randf_range(4, 13)
		if st == S.DORMANT:
			if dist < 7: Sfx.at("z_breath", head_pos(), -6)
		elif dist < 45: Sfx.at("z_chase" if st == S.CHASE else "z_idle", head_pos(), 1 if st == S.CHASE else -2, 1.12 if skel.motion_scale < .9 else .95)
func _steps(d: float) -> void:
	step_t += d
	if step_t > (.95 if kind == T.RUNNER and st == S.CHASE else .55): step_t = 0; if dist < 26: Sfx.at("drag" if crawl else "step_z", global_position, -7 if st != S.CHASE else -3)
