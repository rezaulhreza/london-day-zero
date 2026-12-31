class_name Survivor
extends CharacterBody3D
## Named survivor: follows, waits, fights or panics, can be wounded, revived and lost for good.
signal lost(id: String)
enum M {POST, FOLLOW, STAY, GOTO, DOWN, DEAD}
const INFO := {
	nia = {n = "Nia", hp = 170.0, w = "pipe", dmg = 30.0, brave = 1.0, run = 5.5},
	frank = {n = "Frank", hp = 95.0, w = "cricket_bat", dmg = 34.0, brave = .7, run = 4.7},
	priya = {n = "Priya", hp = 90.0, w = "", dmg = 0.0, brave = .2, run = 5.4},
	tom = {n = "Tom", hp = 75.0, w = "", dmg = 0.0, brave = .0, run = 5.7},
	soldier = {n = "Captain Rourke", hp = 9999.0, w = "l85", dmg = 40.0, brave = 1.0, run = 3.0},
}
var id := ""
var hp := 100.0
var alive := true
var mode: int = M.POST
var goal := Vector3.INF
var post_anim := "h_idle"
var slot := 0
var root: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var meshes: Array
var pose: ProcPose
var path := PackedVector3Array()
var pi := 0
var repath := 0.0
var stuck := 0.0
var last := Vector3.ZERO
var speed := 0.0
var cur_speed := 0.0
var step_d := 0.0
var fear := 0.0
var bark := 6.0
var atk := -1.0
var atk_cd := 0.0
var foe: Infected
var foe_t := 0.0
var bleed_out := 0.0
var use_range := 2.2
var hold_time := 0.0
var talk := Callable()        # when set, the player can start a conversation
var talk_text := ""
var god := false
var home := Vector3.INF         # where a posted survivor belongs
var gun_t := 0.0

func setup(who: String) -> void:
	id = who
	hp = INFO[id].hp
	var d := Chars.make(id)
	root = d.root; skel = d.skel; anim = d.anim; meshes = d.meshes
	add_child(root)
	for p in [["infection", .55 if id == "frank" else 0.0], ["blood", .03], ["seed", 1.7], ["wet", .2]]:
		Chars.set_param(meshes, p[0], p[1])
	pose = ProcPose.new()
	skel.add_child(pose)
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = .25; s.height = 1.7
	c.shape = s; c.position.y = .87
	add_child(c)
	collision_layer = 32
	collision_mask = 1 | 2 | 8
	floor_snap_length = .4
	floor_max_angle = deg_to_rad(50)
	safe_margin = .015
	if INFO[id].w != "": _arm(INFO[id].w)

func _arm(w: String) -> void:
	var b := BoneAttachment3D.new()
	b.bone_name = "hand_r"
	skel.add_child(b)
	var n: Node3D = Items.weapon_scene(w)
	b.add_child(n)
	b.name = "Grip"
	# grip frame: palm centre sits along the hand bone, fingers curl about local Z
	if w == "l85": n.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(-.03, .08, .02))
	else: n.transform = Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 0)), Vector3(-.035, .085, 0))
	pose.limp = {"fingers_01_r": Quaternion(Vector3.BACK, 1.1), "fingers_02_r": Quaternion(Vector3.BACK, 1.2), "index_01_r": Quaternion(Vector3.BACK, 1.0), "index_02_r": Quaternion(Vector3.BACK, 1.1), "thumb_01_r": Quaternion(Vector3.BACK, .35)}

func _ready() -> void:
	add_to_group("usable")
	add_to_group("survivor")
	Game.survivors.append(self)
	last = global_position
	play(post_anim, 0.0)
	anim.seek(randf() * 2.0)

func _exit_tree() -> void:
	Game.survivors.erase(self)

func eye_h() -> float: return 1.5
func use_pos() -> Vector3: return global_position + Vector3(0, .5 if mode == M.DOWN else 1.35, 0)
func is_up() -> bool: return alive and mode != M.DOWN

func prompt() -> String:
	if not alive or id == "soldier": return ""
	if mode == M.DOWN:
		hold_time = 2.0
		return "Help %s up" % INFO[id].n if Game.player.items.get("bandage", 0) + Game.player.items.get("medkit", 0) > 0 else "%s needs a bandage" % INFO[id].n
	hold_time = 0.0
	if talk.is_valid(): return talk_text
	if mode == M.FOLLOW: return "Ask %s to wait" % INFO[id].n
	if mode == M.STAY: return "Ask %s to follow" % INFO[id].n
	return ""

func use(p: Player) -> void:
	if mode == M.DOWN:
		var it := "bandage" if p.items.get("bandage", 0) > 0 else ("medkit" if p.items.get("medkit", 0) > 0 else "")
		if it == "": return
		p.take(it, 1)
		p.vm.use_t = 0
		Sfx.at("bandage", global_position)
		revive()
		return
	if talk.is_valid():
		var c := talk
		talk = Callable()
		c.call()
		return
	if mode == M.FOLLOW: mode = M.STAY; say("stay")
	elif mode == M.STAY: mode = M.FOLLOW; say("follow")

func revive() -> void:
	mode = M.FOLLOW
	hp = maxf(hp, INFO[id].hp * .6)
	play("getup", .3)
	atk = -1.0
	atk_cd = 1.4
	Game.toast.emit(INFO[id].n + " is back up")

func follow() -> void:
	if is_up(): mode = M.FOLLOW; talk = Callable()
func go(p: Vector3) -> void:
	if is_up(): goal = p; mode = M.GOTO; repath = 0
func post(a: String) -> void:
	if mode != M.POST or home == Vector3.INF: home = global_position
	post_anim = a
	if is_up(): mode = M.POST; play(a, .4)
func say(k: String) -> void:
	if not Sfx.speaking and Sfx.lines.has(id + "_" + k): Sfx.say(id + "_" + k, self)

func play(n: String, b := .28, sp := 1.0) -> void:
	if anim.current_animation != n or not anim.is_playing(): anim.play(n, b)
	anim.speed_scale = sp

func hurt(d: float, from: Vector3, who: Node = null, _q := false) -> void:
	if not is_up() or god: return
	if mode == M.POST and is_instance_valid(Game.player) and global_position.distance_to(Game.player.global_position) > 28: return # nobody dies out of sight
	hp -= d * (.55 if id == "nia" else .8)
	fear = 1.0
	Fx.blood(global_position + Vector3(0, 1.3, 0), (global_position - from).normalized(), .6)
	Sfx.at("hit_flesh", global_position + Vector3(0, 1.3, 0), 0)
	var ld := global_basis.inverse() * (global_position - from).normalized()
	pose.kick("spine_02", Vector3(ld.z, 0, -ld.x) * 5.0)
	Chars.set_param(meshes, "blood", clampf(.05 + (1.0 - hp / INFO[id].hp) * .4, 0, .5))
	if who is Infected and INFO[id].brave > .5: foe = who
	if hp <= 0: _fall()
	elif randf() < .5: say("hurt")

func _fall() -> void:
	mode = M.DOWN
	bleed_out = 32.0
	hp = 0
	foe = null
	velocity = Vector3.ZERO
	play("death", .2)
	Game.toast.emit(INFO[id].n + " is down. Help them within 30 seconds")
	Sfx.say(id + "_hurt", self)

func _die() -> void:
	alive = false
	mode = M.DEAD
	collision_layer = 0
	remove_from_group("usable")
	pose.look = Vector3.INF
	Game.flags["dead_" + id] = true
	Game.toast.emit(INFO[id].n + " has died")
	lost.emit(id)

func _threat() -> void:
	foe_t = .25
	var best: Infected = null
	var bd := 7.5
	var n := 0
	for z in Game.infected:
		if not is_instance_valid(z) or z.st in [Infected.S.DEAD, Infected.S.DORMANT, Infected.S.IDLE, Infected.S.WANDER, Infected.S.FEED]: continue
		var d: float = z.global_position.distance_to(global_position)
		if absf(z.global_position.y - global_position.y) > 2: continue
		if d < 9: n += 1
		if d < bd: bd = d; best = z
	foe = best
	fear = move_toward(fear, clampf(n * .22 * (1.3 - INFO[id].brave) + (.4 if best and bd < 3 else 0.0), 0, 1), .12)
	if best and bd < 5.0 and bark <= 0:
		bark = randf_range(9, 18)
		if id == "nia" and Game.player and best.global_position.distance_to(Game.player.global_position) < 4 and (-Game.player.cam.global_basis.z).dot((best.global_position - Game.player.global_position).normalized()) < -.2: say("behind")
		elif fear > .35: say("fear")

func _physics_process(dt: float) -> void:
	if not alive: return
	if mode == M.DOWN:
		bleed_out -= dt
		velocity = Vector3(0, velocity.y - 14 * dt, 0)
		move_and_slide()
		if bleed_out <= 0: _die()
		return
	bark -= dt
	atk_cd -= dt
	foe_t -= dt
	if foe_t <= 0: _threat()
	var p := Game.player
	var away_far := p != null and p.global_position.distance_to(global_position) > 28
	if mode == M.POST and home != Vector3.INF and away_far: # out of sight: stay put
		foe = null
		if global_position.distance_to(home) > 1.5: global_position = home; reset_physics_interpolation()
	var want := Vector3.ZERO
	var face := Vector3.ZERO
	var sp := 0.0
	if atk >= 0:
		_attack_tick(dt)
		if is_instance_valid(foe): face = foe.global_position - global_position
	elif id == "soldier" and is_instance_valid(foe): _shoot(dt); face = foe.global_position - global_position
	elif foe and is_instance_valid(foe) and INFO[id].brave > .5 and mode != M.GOTO and foe.global_position.distance_to(global_position) < 4.5 and (not p or p.global_position.distance_to(global_position) < 12):
		var d := foe.global_position - global_position
		face = d
		if d.length() < 1.75:
			if atk_cd <= 0: atk = 0.0; play("h_swing", .12, 1.25); Sfx.at("whoosh", global_position + Vector3(0, 1.4, 0), -4)
		else: want = _steer(foe.global_position, dt); sp = 3.0
	elif foe and is_instance_valid(foe) and INFO[id].brave <= .5 and mode != M.GOTO and foe.global_position.distance_to(global_position) < 3.4:
		var away := (global_position - foe.global_position) * Vector3(1, 0, 1)
		var g := global_position + away.normalized() * 4.0
		if p: g = g.lerp(p.global_position - away.normalized() * .5, .45)
		want = _steer(g, dt)
		sp = INFO[id].run
	elif mode == M.GOTO:
		var l := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
		if l > .5: want = _steer(goal, dt); sp = INFO[id].run if l > 4 else 2.2
	elif mode == M.FOLLOW and p:
		var back := Basis(Vector3.UP, p.yaw) * Vector3([.9, -.9, .3, -1.6][slot % 4], 0, [1.5, 1.7, 2.7, 2.6][slot % 4])
		var g := p.global_position + back
		var l := p.global_position.distance_to(global_position)
		var lg := Vector2(g.x - global_position.x, g.z - global_position.z).length()
		if lg > (1.1 if cur_speed > .3 else 2.0) and l > 1.5:
			want = _steer(g if l < 7 else p.global_position, dt)
			sp = INFO[id].run if l > 7 or p.sprinting else (3.4 if l > 3.6 else maxf(1.5, p.speed))
			if p.crouching and l < 7: sp = 1.6
		elif l < 1.0: want = (global_position - p.global_position) * Vector3(1, 0, 1); sp = 1.4
		if l > 34 or absf(global_position.y - p.global_position.y) > 7 and l > 16: _catch_up()
	if mode == M.POST and not foe and atk < 0 and home != Vector3.INF and Vector2(home.x - global_position.x, home.z - global_position.z).length() > .7: want = _steer(home, dt); sp = 1.8
	if mode == M.POST or cur_speed < .2:
		if p and p.global_position.distance_to(global_position) < 5 and not foe:
			var to := p.global_position - global_position
			if absf(global_basis.z.signed_angle_to(to * Vector3(1, 0, 1), Vector3.UP)) > 1.0 and post_anim != "sit": face = to
			pose.look = p.global_position + Vector3(0, p.eye, 0)
		else: pose.look = foe.global_position + Vector3(0, 1.5, 0) if is_instance_valid(foe) else Vector3.INF
	else: pose.look = Vector3.INF
	if want.length() > .01: face = want
	if face.length_squared() > .01: rotation.y = lerp_angle(rotation.y, atan2(face.x, face.z), 1.0 - exp(-7.0 * dt))
	cur_speed = move_toward(cur_speed, sp if want.length() > .01 else 0.0, dt * 11.0)
	var v := want.normalized() * cur_speed if want.length() > .01 else Vector3.ZERO
	for o in Game.survivors:
		if o != self and is_instance_valid(o) and o.is_up():
			var q: Vector3 = (global_position - o.global_position) * Vector3(1, 0, 1)
			if q.length() < .7 and q.length() > .01: v += q.normalized() * (.7 - q.length()) * 3.0
	velocity.x = v.x
	velocity.z = v.z
	velocity.y = velocity.y - 14.5 * dt if not is_on_floor() else -.8
	var h0 := global_position
	move_and_slide()
	_step_up(want, h0)
	_doors()
	speed = Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if global_position.y < -40: _catch_up()
	_animate()
	step_d += speed * dt
	if step_d > (1.7 if speed > 4 else 1.4) and is_on_floor():
		step_d = 0
		Sfx.at("step_stone", global_position, -14 if p and p.crouching else -9)
	if want.length() > .01 and mode in [M.FOLLOW, M.GOTO]:
		stuck = stuck + dt if speed < .35 else maxf(0, stuck - dt * 2)
		if stuck > 1.2 and stuck < 1.3: repath = 0; velocity += global_basis.x * (2.0 if randf() < .5 else -2.0)
		if stuck > 3.5: stuck = 0; _catch_up()

func _animate() -> void:
	if atk >= 0 or anim.current_animation == "getup" and anim.is_playing(): return
	var cr: bool = Game.player and Game.player.crouching and mode == M.FOLLOW
	if speed > 4.0: play("sprint", .2, speed / 3.4)
	elif speed > 1.9: play("h_jog", .22, speed / 1.6)
	elif speed > .25: play("crouch_walk" if cr else "h_walk", .25, speed / (.74 if cr else .95))
	elif cr: play("crouch_idle", .3)
	elif id == "soldier": play("h_idle", .3)
	elif fear > .35: play("h_scared", .4)
	elif mode == M.POST: play(post_anim, .4)
	else: play("h_idle", .35)

func _step_up(dir: Vector3, h0: Vector3) -> void:
	if not is_on_floor() or dir.length() < .01: return
	if ((global_position - h0) * Vector3(1, 0, 1)).length() > cur_speed * get_physics_process_delta_time() * .35: return
	var t := global_transform
	var up := Vector3(0, .42, 0)
	var f := dir.normalized() * .22
	if test_move(t, up) or test_move(t.translated(up), f): return
	var k := KinematicCollision3D.new()
	if test_move(t.translated(up + f), -up, k) and k.get_normal().y > .7:
		var rise := up.y + k.get_travel().y
		if rise > .04: global_position += f * .5 + Vector3(0, rise + .01, 0)

func _doors() -> void:
	for i in get_slide_collision_count():
		var o := get_slide_collision(i).get_collider()
		if o and o.has_meta("door"):
			var d = o.get_meta("door")
			if d is Door and d.locked == "" and d.planks == 0 and d.target == 0: d.set_open(true, global_position)

func _steer(g: Vector3, dt: float) -> Vector3:
	repath -= dt
	if repath <= 0:
		repath = .35 if mode == M.FOLLOW else .6
		path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, g, true)
		pi = 1 if path.size() > 1 else 0
	if path.is_empty(): return (g - global_position) * Vector3(1, 0, 1)
	while pi < path.size() - 1 and Vector2(path[pi].x - global_position.x, path[pi].z - global_position.z).length() < .4: pi += 1
	var d := (path[pi] - global_position) * Vector3(1, 0, 1)
	return d if d.length() > .08 else Vector3.ZERO

## Rejoin the player from out of sight when the path is lost or the gap is too large.
func _catch_up() -> void:
	var p := Game.player
	if not p or mode not in [M.FOLLOW, M.GOTO]: return
	var m := get_world_3d().navigation_map
	for i in 8:
		var a := p.yaw + randf_range(-.9, .9)
		var q := p.global_position + Basis(Vector3.UP, a) * Vector3(0, 0, randf_range(4.0, 8.0))
		var c := NavigationServer3D.map_get_closest_point(m, q)
		if absf(c.y - p.global_position.y) > 1.2 or c.distance_to(p.global_position) > 9: continue
		if p.cam.is_position_in_frustum(c + Vector3(0, 1, 0)): continue
		global_position = c + Vector3(0, .05, 0)
		reset_physics_interpolation()
		velocity = Vector3.ZERO
		repath = 0
		return

func _attack_tick(dt: float) -> void:
	var o := atk
	atk += dt
	if o < .34 and atk >= .34 and is_instance_valid(foe) and foe.global_position.distance_to(global_position) < 2.1:
		var d := (foe.global_position - global_position).normalized()
		foe.take_hit({dmg = INFO[id].dmg * randf_range(.8, 1.2), point = foe.head_pos() - Vector3(0, .1 + randf() * .25, 0) - d * .1, dir = d, force = 6.0, kind = "melee", weapon = INFO[id].w, who = self})
		Sfx.at("hit_bone", foe.head_pos(), 0)
	if atk > .85: atk = -1.0; atk_cd = randf_range(.7, 1.3)

func _shoot(dt: float) -> void:
	gun_t -= dt
	if gun_t > 0: return
	gun_t = randf_range(.12, .5)
	var o := global_position + Vector3(0, 1.45, 0) + global_basis.z * .6
	Sfx.at("rifle", o, 2, 1, 14, 120)
	if foe.global_position.distance_to(global_position) < 30 and randf() < .5:
		var d := (foe.global_position + Vector3(0, 1.2, 0) - o).normalized()
		foe.take_hit({dmg = 30.0, point = foe.global_position + Vector3(0, 1.25, 0), dir = d, force = 3.0, kind = "bullet", who = self})

func serialize() -> Dictionary:
	return {id = id, hp = hp, pos = [global_position.x, global_position.y, global_position.z], mode = mode}

## Orders give way to anything else in reach; a story talk does not.
func prio() -> float: return .4 if talk.is_valid() else -.5
