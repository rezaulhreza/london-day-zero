class_name Player extends CharacterBody3D
## First-person survivor: movement, combat, survival state, inventory and interaction.
signal died
signal changed
var hp := 100.0; var stamina := 100.0; var hunger := 80.0; var thirst := 75.0; var infection := 0.0; var bleed := 0.0; var leg := 0.0; var pain := 0.0; var battery := 100.0; var breath := 0.0
var alive := true; var crouching := false; var sprinting := false; var frozen := false; var aiming := false; var blocking := false; var god := false; var exhausted := false
var yaw := 0.0; var pitch := 0.0; var lean := 0.0; var eye := 1.66; var look_in := Vector2.ZERO; var punch := Vector3.ZERO; var punch_v := Vector3.ZERO
var head: Node3D; var cam: Camera3D; var vm: ViewModel; var torch: SpotLight3D; var near_k := 1.0; var fill: OmniLight3D; var body: Dictionary; var pose: ProcPose
var cs: CollisionShape3D; var cap: CapsuleShape3D
var weapons: Array[String] = ["fists"]; var cur := 0; var items := {}; var mags := {}; var dura := {}; var torch_has := false; var torch_on := false
var cd := 0.0; var atk := {}; var hold_t := -1.0; var chain := 0; var block_t := 0.0; var reload_t := -1.0; var ads := 0.0; var use_hold := 0.0; var use_target: Node = null; var throw_hold := -1.0
var vault := {}; var step_d := 0.0; var fall_v := 0.0; var dodge_t := 0.0; var dodge_d := Vector3.ZERO; var grabber: Infected = null; var grab_p := 0.0; var since_hit := 99.0; var last_dir := 0.0
var noise_t := 0.0; var dark := 0.5; var flick := 1.0; var torch_q := Quaternion.IDENTITY; var heal_busy := 0.0; var assist_t := 0.0; var coyote := 0.0; var knees := 0.0; var speed := 0.0; var in_vehicle := false; var cam_scripted := false; var last_safe := Vector3.ZERO; var bodyanim := ""; var hb := 0.0; var roll := 0.0; var fovk := 0.0

func _ready() -> void:
	Game.player = self; add_to_group("player")
	cs = CollisionShape3D.new(); cap = CapsuleShape3D.new(); cap.radius = .28; cap.height = 1.78; cs.shape = cap; cs.position.y = .89; add_child(cs)
	collision_layer = 4; collision_mask = 1 | 2 | 8 | 32; floor_snap_length = .4; floor_max_angle = deg_to_rad(48); safe_margin = .01; floor_constant_speed = true
	head = Node3D.new(); head.top_level = true; head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(head)
	cam = Camera3D.new(); cam.near = .045; cam.far = 900; cam.fov = Game.cfg.fov; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; head.add_child(cam); cam.make_current(); cam.cull_mask = 0xFFFFF & ~(1 << 10)
	vm = ViewModel.new(); cam.add_child(vm); vm.equip("fists")
	torch = SpotLight3D.new(); torch.spot_range = 34; torch.spot_angle = 27; torch.spot_angle_attenuation = .55; torch.spot_attenuation = 1.05; torch.light_color = Color(1, .93, .80); torch.light_energy = 0; torch.shadow_enabled = true; torch.shadow_bias = .04; torch.shadow_normal_bias = 1.2; torch.shadow_blur = 1.4; torch.light_volumetric_fog_energy = .9; torch.light_projector = _cookie(); torch.top_level = true; torch.visible = false; torch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; torch.light_cull_mask = 0xFFFFF & ~(1 << 11); add_child(torch)
	fill = OmniLight3D.new(); fill.omni_range = 5; fill.light_energy = 0; fill.light_color = Color(1, .9, .78); fill.shadow_enabled = false; fill.top_level = true; fill.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(fill)
	body = Chars.make("player"); add_child(body.root); body.root.position.z = 0; pose = ProcPose.new(); body.skel.add_child(pose)
	for m: MeshInstance3D in body.meshes:
		if m.name.begins_with("arms"): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		m.layers = 1 | (1 << 11) # own torch does not light the own legs from inside
	yaw = rotation.y + PI; last_safe = global_position; _legs("h_idle", 1.0)
static func _cookie() -> Texture2D:
	var im := Image.create(256, 256, true, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var v := Vector2(x - 127.5, y - 127.5) / 127.5; var r := v.length(); var a := v.angle(); var c := 1.0 - smoothstep(.72, .97, r); c *= .42 + .58 * exp(-r * r * 9.0) + .10 * exp(-pow((r - .55) * 14.0, 2)); c *= 1.0 + .05 * sin(a * 7 + r * 11) + .04 * sin(r * 46); im.set_pixel(x, y, Color(c, c, c * .97))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)

func eye_h() -> float: return eye
func wpn() -> String: return weapons[cur]
func W() -> Dictionary: return Items.W[wpn()]
func visibility_range() -> float:
	var r := 24.0 * (.45 + dark * .75); if crouching: r *= .5
	if torch_on: r = maxf(r, 26.0)
	if speed < .3: r *= .75
	return r * (1.35 if sprinting else 1.0)
func can_be_grabbed() -> bool: return alive and grabber == null and vault.is_empty() and not blocking and not frozen and since_hit > .8 and not god

# ---------- input ----------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and alive and not cam_scripted: _look(e.relative * .0021 * Game.cfg.sens)
func _look(v: Vector2) -> void:
	var k := lerpf(1.0, .55, ads); yaw -= v.x * k; pitch = clampf(pitch + (v.y if Game.cfg.invert else -v.y) * k, -1.45, 1.45); look_in += v * 60
func _pad_look(dt: float) -> void:
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)) if Game.using_pad else Vector2.ZERO; var l := v.length(); var dz: float = Game.cfg.dead
	if l > dz: v = v / l * pow((minf(l, 1.0) - dz) / (1.0 - dz), 1.8)
	else: v = Vector2.ZERO
	var k := 1.0
	if Game.cfg.assist and Game.using_pad:
		var t := _assist_target(9.0 if W().kind == "melee" else 30.0, .16 if ads > .5 else .11)
		if t:
			k = .52; if ads > .4 or not atk.is_empty() or l > dz: var d := _to_angles(t); yaw = lerp_angle(yaw, d.x, 1 - exp(-(2.4 if ads > .4 else 3.4 if not atk.is_empty() else .7) * dt)); pitch = lerpf(pitch, d.y, 1 - exp(-(1.6 if ads > .4 else 1.0) * dt))
	if v: _look(v * Vector2(3.1, 2.1) * Game.cfg.sens * k * dt)
func _to_angles(p: Vector3) -> Vector2: var d := (p - cam.global_position).normalized(); return Vector2(atan2(-d.x, -d.z), asin(clampf(d.y, -1, 1)))
func _assist_target(rng: float, cone: float) -> Variant:
	var best = null; var b := cone; var f := -cam.global_basis.z
	for z in Game.infected:
		if not is_instance_valid(z) or z.st in [Infected.S.DEAD, Infected.S.DORMANT]: continue
		var p: Vector3 = z.global_position + Vector3(0, .3 if z.crawl or z.st == Infected.S.RAGDOLL else 1.35, 0); var d := p - cam.global_position; var l := d.length(); if l > rng: continue
		var a := f.angle_to(d) - .25 / maxf(l, .5); if a < b: b = a; best = p
	return best

func _physics_process(dt: float) -> void:
	since_hit += dt; dodge_t -= dt; heal_busy -= dt
	if not alive: velocity = Vector3(0, velocity.y - 14 * dt, 0); move_and_slide(); return
	_survival(dt)
	if not vault.is_empty(): _vault_tick(dt); return
	var iv := Vector2(Input.get_axis("left", "right"), Input.get_axis("fwd", "back")) if not frozen and grabber == null else Vector2.ZERO
	var auto: Vector3 = get_meta("auto_move", Vector3.ZERO)
	if Game.using_pad and iv.length() < Game.cfg.dead: iv = Vector2.ZERO
	var pad_lean := Game.using_pad and crouching and Input.is_action_pressed("aim") and absf(iv.x) > .4 and absf(iv.y) < .5
	if pad_lean: lean = move_toward(lean, signf(iv.x), dt * 5); iv.x = 0
	else: var lt := Input.get_axis("lean_l", "lean_r") if not frozen else 0.0; lean = move_toward(lean, lt, dt * 5)
	if Input.is_action_just_pressed("sprint") and iv.y < -.2: sprinting = not sprinting if Game.using_pad else true
	if not Game.using_pad and not Input.is_action_pressed("sprint") and not has_meta("auto_sprint"): sprinting = false
	if has_meta("auto_sprint"): sprinting = true
	if (iv.y > -.3 and not has_meta("auto_sprint")) or exhausted or aiming or blocking or leg > .6 or crouching: sprinting = false
	if not frozen and Input.is_action_just_pressed("crouch") and grabber == null: _crouch(not crouching)
	var dir := (Basis(Vector3.UP, yaw) * Vector3(iv.x, 0, iv.y)).limit_length(1); if auto: dir = auto.limit_length(1)
	var ms := 3.0 if iv.length() < .75 and Game.using_pad else 3.35
	if sprinting: ms = 5.6 - pain * .3
	if crouching: ms = 1.55
	if aiming or blocking: ms *= .55
	if not atk.is_empty(): ms *= .72
	ms *= 1.0 - leg * .35; ms *= 1.0 - clampf((25.0 - hp) / 25.0, 0, 1) * .15; if iv.y > .3: ms *= .7
	var acc := 11.0 if is_on_floor() else 2.0; var hv := Vector3(velocity.x, 0, velocity.z).lerp(dir * ms, 1 - exp(-acc * dt))
	if dodge_t > 0: hv = dodge_d * lerpf(1.2, 6.0, clampf(dodge_t / .28, 0, 1))
	velocity.x = hv.x; velocity.z = hv.z
	if is_on_floor():
		coyote = .12; if fall_v < -7.5: _land(-fall_v)
		elif fall_v < -2.5: vm.land = .5; Sfx.at("step_" + surface(), global_position, -2, .85)
		fall_v = 0; velocity.y = -1.0; if global_position.y > -30: last_safe = global_position
	else: coyote -= dt; velocity.y -= 14.5 * dt; fall_v = velocity.y
	if not frozen and grabber == null:
		if Input.is_action_just_pressed("jump"): try_jump()
		if Input.is_action_just_pressed("dodge") and stamina > 14 and dodge_t < -.35 and is_on_floor(): dodge_d = dir.normalized() if dir.length() > .2 else Basis(Vector3.UP, yaw) * Vector3(0, 0, 1); dodge_t = .28; use_stamina(14); Sfx.at("cloth", global_position, 0); Game.make_noise(global_position, 4, self); roll += -(Basis(Vector3.UP, yaw).inverse() * dodge_d).x * .06; if crouching: _crouch(false)
	var h0 := global_position; move_and_slide(); _step_up(dir, h0)
	for i in get_slide_collision_count(): var c := get_slide_collision(i); var o := c.get_collider(); if o is RigidBody3D and not o.freeze: o.apply_impulse(-c.get_normal() * minf(o.mass, 60) * dt * 3.2, c.get_position() - o.global_position)
	speed = Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if is_on_floor(): _steps(speed * dt)
	if sprinting and speed > 3: use_stamina(9.5 * dt)
	elif not blocking and atk.is_empty(): stamina = minf(max_sta(), stamina + (17.0 if speed < 1 else 11.0) * dt * (1.0 if since_hit > 1 else .4))
	if stamina <= 1: exhausted = true
	if exhausted and stamina > 28: exhausted = false
	breath = lerpf(breath, 1 - stamina / 100, dt * .8)
	if global_position.y < -45: global_position = last_safe; velocity = Vector3.ZERO
	_combat(dt); _interact(dt); _body(dt)
	if grabber: _grab_tick(dt)
	rotation.y = yaw + PI

func _step_up(dir: Vector3, h0: Vector3) -> void:
	# small kerbs and stairs: capsule is rounded, so only help when blocked by a low edge
	if not is_on_floor() or dir.length() < .2: return
	var moved := (global_position - h0) * Vector3(1, 0, 1); if moved.length() > speed_floor() * .35: return
	var t := global_transform; var up := Vector3(0, .42, 0); if test_move(t, up): return
	var f := dir.normalized() * .22; var t2 := t.translated(up); if test_move(t2, f): return
	var k := KinematicCollision3D.new(); if test_move(t2.translated(f), -up, k) and k.get_normal().y > .7: var rise := up.y + k.get_travel().y; if rise > .04: global_position += f * .5 + Vector3(0, rise + .01, 0)
func speed_floor() -> float: return 3.0 * get_physics_process_delta_time()
func max_sta() -> float: return 100.0 - clampf(30 - hunger, 0, 30) - clampf(30 - thirst, 0, 30) * 1.2
func use_stamina(a: float) -> void: if not god: stamina = maxf(0, stamina - a)
func _crouch(on: bool) -> void:
	if not on:
		var q := PhysicsShapeQueryParameters3D.new(); var s := CapsuleShape3D.new(); s.radius = .24; s.height = 1.7; q.shape = s; q.transform = Transform3D(Basis(), global_position + Vector3(0, .95, 0)); q.collision_mask = 1; q.exclude = [self]; if get_world_3d().direct_space_state.intersect_shape(q, 1): return
	crouching = on; cap.height = 1.05 if on else 1.78; cs.position.y = cap.height * .5; Sfx.at("cloth", global_position, -10)
func surface() -> String:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, .3, 0), global_position - Vector3(0, .5, 0), 1 | 2)); return h.collider.get_meta("surf", "stone") if h else "stone"
func _steps(d: float) -> void:
	step_d += d; vm.bob += d * (2.05 if sprinting else 2.35); var stride := 1.55 if not sprinting else 1.95; if crouching: stride = 1.1
	if step_d > stride:
		step_d = 0; var s := surface(); var db := -4.0 if sprinting else (-19.0 if crouching else -10.0); Sfx.at("step_" + s, global_position, db, 1.0); if Game.world and Game.world.get("raining") and dark > .0 and s in ["stone", "metal"] and _outside(): Sfx.at("splash", global_position, db - 6)
		Game.make_noise(global_position, 15.0 if sprinting else (1.6 if crouching else 5.5), self); if sprinting: Game.rumble(.05, .08, .06)
func _outside() -> bool: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.9, 0), global_position + Vector3(0, 40, 0), 1)).is_empty()
func _land(v: float) -> void:
	vm.land = 1.4; Sfx.at("body_fall", global_position, 0); Game.make_noise(global_position, 11, self); Game.shake(.25); if v > 9.5: hurt((v - 9.0) * 11, global_position, null, true); leg = minf(1, leg + .35); Game.toast.emit("You have hurt your leg")

# ---------- vault ----------
func try_jump() -> bool:
	var f := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1); if has_meta("auto_move") and get_meta("auto_move"): f = (get_meta("auto_move") as Vector3).normalized()
	var ss := get_world_3d().direct_space_state; var o := global_position; var best := -1.0; var land := Vector3.ZERO
	for d in [.45, .65, .9]:
		var h := ss.intersect_ray(PhysicsRayQueryParameters3D.create(o + f * d + Vector3(0, 2.35, 0), o + f * d + Vector3(0, .35, 0), 1 | 2)); if h and h.normal.y > .6 and h.position.y - o.y > .4: best = h.position.y; land = h.position; break
	if best > 0 and best - o.y < 2.15 and stamina > 6:
		var ht := best - o.y; var beyond := ss.intersect_ray(PhysicsRayQueryParameters3D.create(land + f * .75 + Vector3(0, .5, 0), land + f * .75 - Vector3(0, 2.6, 0), 1 | 2)); var over := false; var to := land + f * .32
		if beyond and best - beyond.position.y > .35 and _fits(beyond.position + f * .1): over = true; to = beyond.position + f * .1
		if _fits(to) or over:
			vault = {a = o, b = to, top = best, t = 0.0, len = (.55 if ht < 1.2 else .95), over = over}; use_stamina(7 if ht < 1.2 else 13); Sfx.at("scuff", o, -2); Sfx.at("breath_effort", o, -6); vm.push_t = 0; _legs("climb", 1.4); return true
	if coyote > 0 and stamina > 8: velocity.y = 4.7; coyote = 0; use_stamina(7); Sfx.at("cloth", o, -6); Game.make_noise(o, 5, self); _legs("jump", 1.2); return true
	return false
func _fits(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var s := CapsuleShape3D.new(); s.radius = .24; s.height = 1.05; q.shape = s; q.transform = Transform3D(Basis(), p + Vector3(0, .62, 0)); q.collision_mask = 1 | 2; return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func _vault_tick(dt: float) -> void:
	vault.t += dt / vault.len; var t: float = minf(vault.t, 1); var a: Vector3 = vault.a; var b: Vector3 = vault.b; var up := smoothstep(0, .55, t); var fw := smoothstep(.35, 1, t); var y := lerpf(a.y, vault.top + .05, up); y = lerpf(y, b.y, smoothstep(.6, 1, t)); global_position = Vector3(lerpf(a.x, b.x, fw), y, lerpf(a.z, b.z, fw)); roll = lerpf(roll, .05, dt * 6)
	if t >= 1: if _fits(b) and crouching == false and test_move(global_transform.translated(Vector3(0, .02, 0)), Vector3(0, .01, 0)): _crouch(true)
	if t >= 1: vault = {}; velocity = Basis(Vector3.UP, yaw) * Vector3(0, 0, -1.6); fall_v = 0; Sfx.at("step_" + surface(), global_position, -4); Game.make_noise(global_position, 6, self)

# ---------- combat ----------
func _combat(dt: float) -> void:
	cd -= dt; var w := W(); var can := not frozen and grabber == null and heal_busy <= 0
	var aim_in = can and Input.is_action_pressed("aim") and not (crouching and absf(lean) > .3 and w.kind == "melee"); aiming = aim_in and w.kind in ["gun", "rpg"] and reload_t < 0; blocking = aim_in and w.kind == "melee" and atk.is_empty() and stamina > 3
	block_t = block_t + dt if blocking else 0.0; ads = move_toward(ads, 1.0 if aiming else 0.0, dt * (5.5 if w.wt < 1 else 3.6)); vm.aim = ads; vm.block = move_toward(vm.block, 1.0 if blocking else 0.0, dt * 7); vm.sprint = move_toward(vm.sprint, 1.0 if sprinting and speed > 3.5 else 0.0, dt * 5); vm.lower_to = 1.0 if frozen and has_meta("lower") or heal_busy > .2 and wpn() != "fists" else 0.0
	if can:
		if Input.is_action_just_pressed("push"): push()
		if Input.is_action_just_pressed("torch"): toggle_torch()
		if Input.is_action_just_pressed("switch") or Input.is_action_just_pressed("eq_next"): cycle(1)
		if Input.is_action_just_pressed("eq_prev"): cycle(-1)
		if Input.is_action_just_pressed("quick"): quick()
		if Input.is_action_just_pressed("heal"): quick_heal()
		if Input.is_action_just_pressed("reload") and (not Game.using_pad or use_target == null): reload()
		match w.kind:
			"melee":
				if Input.is_action_just_pressed("attack"): hold_t = 0
				if hold_t >= 0: hold_t += dt; if hold_t > .30: hold_t = -1; swing(true)
				if hold_t >= 0 and Input.is_action_just_released("attack"): hold_t = -1; swing(false)
			"gun", "rpg":
				if Input.is_action_just_pressed("attack") or (w.get("auto", false) and Input.is_action_pressed("attack") and mags.get(wpn(), 0) > 0): fire()
			"throw":
				if Input.is_action_just_pressed("attack"): throw_hold = 0
				if throw_hold >= 0: throw_hold += dt; vm.cook = minf(1, throw_hold * 4); if Input.is_action_just_released("attack"): throw()
	if not atk.is_empty(): _swing_tick(dt)
	if reload_t >= 0:
		reload_t += dt; if reload_t >= w.rel: reload_t = -1; var need: int = w.mag - mags.get(wpn(), 0); var n := mini(need, items.get(w.ammo, 0)); mags[wpn()] = mags.get(wpn(), 0) + n; take(w.ammo, n); vm.shell_hidden = false; changed.emit()
func swing(heavy: bool) -> void:
	if cd > 0 or not atk.is_empty() or stamina < 4: return
	var w := W().duplicate(); var id := wpn(); chain = chain + 1 if cd > -.7 else 0; var k := "over" if heavy else ("right" if chain % 2 == 0 else "left"); if id == "fists": k = "punch_r" if chain % 2 == 0 else "punch_l"
	var tired := 1.0 + clampf((30 - stamina) / 30, 0, 1) * .45; for x in ["wind", "hit", "rec"]: w[x] *= tired * (1.2 if heavy else 1.0)
	atk = {t = 0.0, w = w, heavy = heavy, k = k, done = {}, whoosh = false}; vm.swing(k, w); use_stamina(w.sta * (1.5 if heavy else 1.0)); cd = w.wind + w.hit + w.rec * .72
	if stamina < 35: Sfx.at("breath_effort", global_position + Vector3(0, 1.5, 0), -8)
func _swing_tick(dt: float) -> void:
	atk.t += dt; var w: Dictionary = atk.w; var s: float = atk.t - w.wind
	if s >= -.03 and not atk.whoosh: atk.whoosh = true; Sfx.at("whoosh", global_position + Vector3(0, 1.4, 0), -5, 1.15 - w.wt * .22); punch_v += {"right": Vector3(-.2, .9, .25), "left": Vector3(-.2, -.9, -.25), "over": Vector3(-1.3, .1, 0)}.get(atk.k, Vector3(-.3, 0, 0)) * w.wt * .55
	if s > w.hit + .03: atk = {}; return
	if s < 0: return
	var u := clampf(s / w.hit, 0, 1); var a: float; var b := cam.global_basis; var d: Vector3
	match atk.k:
		"right": a = lerpf(.75, -.8, u); d = b * Vector3(sin(a), -.08, -cos(a))
		"left": a = lerpf(-.75, .8, u); d = b * Vector3(sin(a), -.08, -cos(a))
		"over": a = lerpf(.5, -.75, u); d = b * Vector3(.02, sin(a), -cos(a))
		_: d = b * Vector3(0, -.03, -1)
	var o := cam.global_position; var ss := get_world_3d().direct_space_state
	for off in ([0.0, -.22, .16] if atk.k != "over" else [0.0]):
		var dd = (d + b.y * off).normalized(); var q := PhysicsRayQueryParameters3D.create(o, o + dd * w.reach, 1 | 2 | 8 | 16 | 32); q.exclude = [self]; var h := ss.intersect_ray(q)
		if h and _melee_hit(h, dd, off == 0.0): return
func _melee_hit(h: Dictionary, d: Vector3, solid: bool) -> bool:
	var o: Object = h.collider; var w: Dictionary = atk.w; var side: Vector3 = cam.global_basis * {"right": Vector3(-1, .05, -.55), "left": Vector3(1, .05, -.55), "over": Vector3(0, -.8, -.7)}.get(atk.k, Vector3(0, .1, -1)); var z: Infected = null
	if o is Infected: z = o
	elif o.has_meta("rag") and o.get_meta("rag").owner_z is Infected: z = o.get_meta("rag").owner_z
	if z:
		if atk.done.has(z): return false
		atk.done[z] = 1; var m := (1.75 if atk.heavy else 1.0) * (.65 if stamina < 8 else 1.0); var dormant := z.st == Infected.S.DORMANT; var pt: Vector3 = h.position
		if atk.k in ["right", "left"] and not z.crawl: pt.y = maxf(pt.y, z.global_position.y + 1.42 + pitch * .9) if pitch > -.35 else pt.y
		if atk.k == "over" and not z.crawl and pitch > -.4: pt = z.global_position + Vector3(0, 1.66, 0)
		var part := z.take_hit({dmg = w.dmg * m * (2.6 if dormant else 1.0), point = pt, dir = side.normalized(), force = w.force * (1.3 if atk.heavy else 1.0), kind = "melee", who = self}); vm.hitstop = .055 + w.wt * .03; Game.rumble(.45, .85, .13); Game.shake(.10 + w.wt * .08); Sfx.at("hit_flesh", pt, 2, 1.1 - w.wt * .15); if part == "head": Sfx.at("hit_bone", pt, 1)
		if w.snd in ["metal", "wood"]: Sfx.at("hit_" + w.snd, pt, -6)
		Game.make_noise(pt, 9, self); _wear(1.0); if w.wt < 1.1 or atk.done.size() > 1: atk.t = w.wind + w.hit + .05
		return w.wt < 1.1
	if not solid: return false
	if atk.done.has(o): return false
	atk.done[o] = 1; var br: Object = o.get_meta("part_of", o)
	if br.is_in_group("breakable"): br.smash(d, w.dmg * (1.7 if atk.heavy else 1.0)); vm.hitstop = .05; Game.rumble(.4, .5, .1); _wear(.5); return false
	if o.has_meta("door") and o.get_meta("door").has_method("bang"): o.get_meta("door").bang(self, w.dmg * .5)
	if o is RigidBody3D: o.apply_impulse(side.normalized() * w.force * minf(o.mass, 12) * .35, h.position - o.global_position)
	var sf: String = o.get_meta("surf", "stone"); Sfx.at("hit_metal" if sf == "metal" else ("hit_wood" if sf == "wood" else "hit_stone"), h.position, 0); Fx.burst("spark" if sf in ["metal", "stone"] and w.snd == "metal" else ("wood" if sf == "wood" else "dust"), h.position, h.normal); Game.make_noise(h.position, 13, self); vm.bounce(); Game.rumble(.3, .6, .1); Game.shake(.08); _wear(1.5); cd = .42; atk = {}; return true
func _wear(a: float) -> void:
	var id := wpn(); if Items.W[id].get("dur", -1.0) < 0 or god: return
	dura[id] = dura.get(id, Items.W[id].dur) - a
	if dura[id] <= 0: Sfx.at("break_wood", global_position, 3); Fx.burst("wood", vm.tip(.3)); Game.toast.emit(Items.W[id].n + " broke"); drop_weapon(id)
	changed.emit()
func push() -> void:
	if cd > 0 and not blocking or stamina < 9 or vm.push_t >= 0: return
	vm.push_t = 0; use_stamina(11); cd = .4; Sfx.at("whoosh", global_position, -8, .8); await get_tree().create_timer(.10, false).timeout
	var f := cam.global_basis * Vector3(0, 0, -1); f.y = 0; f = f.normalized(); var n := 0
	for z: Infected in Game.infected.duplicate():
		if not is_instance_valid(z): continue
		var d := z.global_position - global_position; if absf(d.y) > 1.4: continue
		d.y = 0; if d.length() < 1.65 and f.dot(d.normalized()) > .45 and n < 3: n += 1; z.take_hit({dmg = 2.0, point = z.global_position + Vector3(0, .3 if z.crawl else 1.3, 0), dir = f, force = 6.6 + randf() * 2.6 + (1.5 if sprinting else 0.0), kind = "push", who = self})
	if n: Game.rumble(.5, .8, .15); Sfx.at("hit_body", global_position + f, 0); Game.shake(.12)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 1.5, 2)); if h and h.collider is RigidBody3D: h.collider.sleeping = false; h.collider.apply_impulse(f * minf(h.collider.mass, 45) * 2.4, h.position - h.collider.global_position)
func fire() -> void:
	var id := wpn(); var w := W(); if cd > 0 or reload_t >= 0 or sprinting and ads < .1 and false: return
	if mags.get(id, 0) <= 0:
		Sfx.at("dry", global_position + Vector3(0, 1.4, 0), -2)
		cd = .3
		if items.get(w.ammo, 0) > 0: reload()
	else:
		mags[id] -= 1; cd = w.cd; sprinting = false; vm.recoil(w.kick); punch_v += Vector3(.55, randf_range(-.18, .18), 0) * w.kick * (1 - ads * .35); Game.rumble(.6, minf(1, .5 + w.kick * .3), .08 + w.kick * .04); Game.shake(.06 * w.kick); Sfx.at(w.snd, cam.global_position - cam.global_basis.z * .5, 6, 1, 20, 300); Fx.muzzle(vm.muzzle()); Game.make_noise(global_position, w.noise, self); changed.emit()
		if w.kind == "rpg": vm.shell_hidden = true; var r := Projectile.new(); r.setup("rpg", self, w); Game.world.add_child(r); r.launch(cam.global_position - cam.global_basis.z * .7 + cam.global_basis.x * .1, -cam.global_basis.z * 14); Fx.burst("bigsmoke", cam.global_position + cam.global_basis.z * 1.1, cam.global_basis.z); return
		var sp := deg_to_rad(lerpf(w.spread, w.aimspread, ads) + speed * .25 * (1 - ads * .5) + pain * .3); var ss := get_world_3d().direct_space_state; var hits := {}
		for i in w.pellets:
			var d := (-cam.global_basis.z + cam.global_basis.x * randfn(0, sp * .55) + cam.global_basis.y * randfn(0, sp * .55)).normalized(); _bullet(ss, cam.global_position, d, w, hits, 2 if id == "l85" else 1)
		for z in hits: if is_instance_valid(z): var i: Dictionary = hits[z]; z.take_hit(i)
func _bullet(ss: PhysicsDirectSpaceState3D, o: Vector3, d: Vector3, w: Dictionary, hits: Dictionary, pen: int) -> void:
	var ex: Array[RID] = [get_rid()]
	for n in 5:
		var q := PhysicsRayQueryParameters3D.create(o, o + d * 160, 1 | 2 | 8 | 16 | 32); q.exclude = ex; var h := ss.intersect_ray(q); if not h: return
		var z: Infected = h.collider if h.collider is Infected else (h.collider.get_meta("rag").owner_z if h.collider.has_meta("rag") and h.collider.get_meta("rag").owner_z is Infected else null)
		if z:
			var p = z.bone_hit(o, d); ex.append(h.collider.get_rid()); if p == null: continue
			if hits.has(z): hits[z].dmg += w.dmg; hits[z].force += w.force * .35
			else: hits[z] = {dmg = w.dmg * clampf(1.25 - o.distance_to(p) / 90, .4, 1), point = p, dir = d, force = w.force if w.pellets == 1 else w.force * .45, kind = "bullet", who = self}
			pen -= 1; if pen <= 0: return
			continue
		var br: Object = h.collider.get_meta("part_of", h.collider); if br.is_in_group("breakable"): br.smash(d, w.dmg); ex.append(h.collider.get_rid()); continue
		if h.collider.has_method("shot"): h.collider.shot(h.position, d)
		if h.collider is RigidBody3D: h.collider.apply_impulse(d * 3.5, h.position - h.collider.global_position)
		var sf: String = h.collider.get_meta("surf", "stone"); Fx.burst("spark" if sf == "metal" else ("wood" if sf == "wood" else "dust"), h.position, h.normal); Fx.decal(h.position, h.normal, .085, HOLE(), Color(.05, .05, .05)); Sfx.at("ricochet" if sf == "metal" else "impact", h.position, -4); return
static var _hole: Texture2D
static func HOLE() -> Texture2D:
	if _hole == null: _hole = load("res://assets/ui/soft.png")
	return _hole
func reload() -> void:
	var w := W(); if w.kind not in ["gun", "rpg"] or reload_t >= 0 or mags.get(wpn(), 0) >= w.mag: return
	if items.get(w.ammo, 0) <= 0: Sfx.at("dry", global_position, -6); Game.toast.emit("No " + Items.DB[w.ammo].n.to_lower()); return
	reload_t = 0; vm.reload(w.rel); Sfx.at("reload_" + w.snd, global_position + Vector3(0, 1.3, 0), -3); sprinting = false
func throw() -> void:
	var id := wpn(); throw_hold = -1; vm.cook = 0; vm.throw_t = 0; cd = .8; Sfx.at("whoosh", global_position, -5, .8)
	await get_tree().create_timer(.2, false).timeout
	var r := Projectile.new(); r.setup(id, self, {}); Game.world.add_child(r); r.launch(cam.global_position - cam.global_basis.z * .55 + cam.global_basis.x * .16, (-cam.global_basis.z + Vector3(0, .22, 0)).normalized() * 13.5 + velocity * .5)
	take(id, 1); await get_tree().create_timer(.4, false).timeout
	if items.get(id, 0) <= 0: drop_weapon(id)

# ---------- being attacked ----------
func hurt(d: float, from: Vector3, who: Node = null, quiet := false) -> void:
	if not alive or god or dodge_t > 0 and who != null: return
	if who is Infected and since_hit < .35: return
	var to := (from - global_position); var ang := wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI); last_dir = ang
	if blocking and who and absf(ang) < 1.1:
		Sfx.at("hit_wood" if W().snd == "wood" else "hit_metal", global_position + Vector3(0, 1.3, 0), 0); use_stamina(9 + d * .5); vm.kick_v += .6; Game.rumble(.6, .5, .15); _wear(1); d *= .15
		if block_t < .22 and who is Infected: who.take_hit({dmg = 4.0, point = who.global_position + Vector3(0, 1.4, 0), dir = -to.normalized() * -1, force = 6.0, kind = "push", who = self}); return
		if d < 3: return
	hp -= d; since_hit = 0; pain = minf(1, pain + d * .02); Game.shake(clampf(d * .022, .1, .7)); Game.rumble(1, .8, .25); punch_v += Vector3(-1.2, -signf(ang) * 1.0, signf(ang) * 1.6) * clampf(d * .06, .3, 1.6); Sfx.at("hurt", cam.global_position, 0); if not quiet: Sfx.at("hit_flesh", cam.global_position, -2)
	if who is Infected: infection = minf(100, infection + d * .22); if randf() < .30: bleed = minf(3, bleed + 1); Game.toast.emit("You are bleeding")
	if hud(): hud().damage(ang, d)
	if grabber == null and reload_t >= 0 and d > 12: reload_t = -1; vm.rel_t = -1
	if hp <= 0: _die(from)
	changed.emit()
func hud() -> Node: return Game.hud
func _die(from: Vector3) -> void:
	hp = 0; alive = false; release_grab(false); torch_on = false; vm.visible = false; Sfx.at("die", cam.global_position, 2); var t := create_tween(); t.set_parallel(); t.tween_property(self, "eye", .22, .9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); t.tween_property(self, "roll", 1.25, .8); t.tween_property(self, "pitch", .15, .9); var a := _to_angles(from + Vector3(0, 1.3, 0)); t.tween_property(self, "yaw", yaw + wrapf(a.x - yaw, -PI, PI), .7); body.root.visible = false; died.emit()
func grabbed(z: Infected) -> void:
	grabber = z; grab_p = 0; vm.grab_on = true; sprinting = false; aiming = false; atk = {}; if crouching: _crouch(false)
	Sfx.at("z_grab", cam.global_position, 4); Game.rumble(1, 1, .4); Game.shake(.5); if hud(): hud().struggle(true)
func _grab_tick(dt: float) -> void:
	if not is_instance_valid(grabber) or grabber.st != Infected.S.GRAB: release_grab(false); return
	var z := grabber; var f := z.global_position - global_position; f.y = 0; var want := global_position + f.normalized() * .78; z.global_position = z.global_position.lerp(Vector3(want.x, global_position.y, want.z), 1 - exp(-10 * dt)); z.rotation.y = lerp_angle(z.rotation.y, atan2(-f.x, -f.z), 1 - exp(-12 * dt)); z._play("grab", .2, 1.0); if z.anim.current_animation_position > .95: z.anim.seek(.62)
	var a := _to_angles(z.global_position + Vector3(0, 1.55, 0)); yaw = lerp_angle(yaw, a.x, 1 - exp(-9 * dt)); pitch = lerpf(pitch, a.y, 1 - exp(-9 * dt)); punch_v += Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * dt * 9
	z.pose.look = cam.global_position; hurt_slow(dt * 4.5 * Game.hard())
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump") or has_meta("auto_fight"): grab_p += .13 if not has_meta("auto_fight") else dt * 1.4; Game.rumble(.3, .6, .08); use_stamina(1.5)
	grab_p = maxf(0, grab_p - dt * .16); if hud(): hud().struggle_p(grab_p)
	if grab_p >= 1: release_grab(true)
func hurt_slow(d: float) -> void:
	if god: return
	hp -= d; infection = minf(100, infection + d * .3); since_hit = 0; if hp <= 0 and alive: _die(grabber.global_position if grabber else global_position)
func release_grab(won: bool) -> void:
	var z := grabber; grabber = null; vm.grab_on = false; if hud(): hud().struggle(false)
	if z and is_instance_valid(z) and z.st == Infected.S.GRAB:
		var f := (z.global_position - global_position) * Vector3(1, 0, 1); z.grab_end(f.normalized() * 2.2)
		if won: vm.push_t = .05; z.take_hit({dmg = 6.0, point = z.global_position + Vector3(0, 1.3, 0), dir = f.normalized(), force = 8.6, kind = "push", who = self}); Game.shake(.2); Sfx.at("hit_body", z.global_position, 2)

# ---------- survival ----------
func _survival(dt: float) -> void:
	var k := 0.0 if god or Game.mode == "explore" and false else 1.0; hunger = maxf(0, hunger - dt * .026 * k); thirst = maxf(0, thirst - dt * (.040 + (.05 if sprinting else 0.0)) * k); pain = maxf(0, pain - dt * .02); leg = maxf(0, leg - dt * .006)
	if bleed > 0: hp -= bleed * .55 * dt * k; if fmod(noise_t, 1.3) < dt and speed > .1: Fx.decal(global_position, Vector3.UP, .22)
	if infection > 0: infection = minf(100, infection + dt * .030 * k); if infection > 80: hp -= dt * .5 * k
	if hunger <= 0 or thirst <= 0: hp -= dt * .35 * k
	elif bleed <= 0 and since_hit > 9 and hp < 45: hp = minf(45, hp + dt * .9)
	noise_t += dt; if hp <= 0: _die(global_position)
	if torch_on: battery = maxf(0, battery - dt * .16 * k); if battery <= 0: torch_on = false; Sfx.at("torch", cam.global_position, -8); Game.toast.emit("Torch is dead. Find batteries")
func quick_heal() -> void:
	if bleed > 0 or hp < 60: for i in ["bandage", "medkit"] if hp > 35 else ["medkit", "bandage"]: if items.get(i, 0) > 0: use_item(i); return
	if infection > 25 and items.get("antibiotics", 0) > 0: use_item("antibiotics"); return
	if pain > .3 and items.get("painkillers", 0) > 0: use_item("painkillers"); return
	for i in ["bandage", "medkit"]: if hp < 96 and items.get(i, 0) > 0: use_item(i); return
	Game.toast.emit("Nothing to treat" if hp > 95 else "No medical supplies")
func use_item(id: String) -> bool:
	if items.get(id, 0) <= 0 or heal_busy > 0: return false
	var d: Dictionary = Items.DB[id]
	match id:
		"bandage": hp = minf(100, hp + 24); bleed = 0; leg *= .4
		"medkit": hp = minf(100, hp + 75); bleed = 0; leg = 0; pain = 0
		"antibiotics": infection = maxf(0, infection - 45)
		"painkillers": pain = 0; leg *= .3; hp = minf(100, hp + 6)
		"battery":
			if battery > 90 or not torch_has: return false
			battery = 100
		"planks", "fuse", "radio", "keys": return false
		_:
			if d.kind == "food": hunger = minf(100, hunger + d.get("food", 0)); thirst = minf(100, thirst + d.get("water", 0)); hp = minf(100, hp + 3)
			else: return false
	take(id, 1); heal_busy = 1.2; vm.use_t = 0; Sfx.at({"med": "bandage", "food": "eat"}.get(d.kind, "click") if id != "water" else "drink", cam.global_position, -4); changed.emit(); return true
func add(id: String, n := 1) -> int:
	if Items.W.has(id) and not Items.DB.has(id):
		if weapons.has(id):
			if dura.has(id): dura[id] = Items.W[id].get("dur", 0)
		else: weapons.append(id); if Items.W[id].has("mag"): mags[id] = n
		equip(id); changed.emit(); return n
	var mx: int = Items.DB[id].max; var have: int = items.get(id, 0); if have == 0 and items.size() >= Items.SLOTS: Game.toast.emit("Your bag is full"); return 0
	var a := mini(n, mx - have); if a <= 0: Game.toast.emit("You cannot carry more " + Items.DB[id].n.to_lower()); return 0
	items[id] = have + a; if Items.W.has(id) and not weapons.has(id): weapons.append(id)
	changed.emit(); return a
func take(id: String, n: int) -> void:
	if not items.has(id): return
	items[id] -= n; if items[id] <= 0: items.erase(id)
	changed.emit()
func drop_weapon(id: String) -> void:
	var i := weapons.find(id); if i <= 0: return
	weapons.remove_at(i); dura.erase(id); cur = clampi(cur if cur < i else cur - 1, 0, weapons.size() - 1); vm.equip(wpn()); atk = {}; changed.emit()
func equip(id: String) -> void:
	var i := weapons.find(id); if i < 0: return
	cur = i; vm.equip(id); atk = {}; hold_t = -1; throw_hold = -1; vm.cook = 0; reload_t = -1; cd = .25; Sfx.at("cloth", cam.global_position, -10); changed.emit()
func cycle(d: int) -> void: if weapons.size() > 1: equip(weapons[posmod(cur + d, weapons.size())])
func quick() -> void:
	for i in ["m67", "molotov"]: if items.get(i, 0) > 0 and wpn() != i: equip(i); return
	var best := "fists"; for w in weapons: if Items.W[w].kind == "gun" and mags.get(w, 0) + items.get(Items.W[w].ammo, 0) > 0 and wpn() != w: best = w
	if best != "fists": equip(best)
	else: cycle(1)
func toggle_torch() -> void:
	if not torch_has: return
	if battery <= 0 and items.get("battery", 0) > 0: use_item("battery")
	torch_on = not torch_on and battery > 0; Sfx.at("torch", cam.global_position, -6)

# ---------- interaction ----------
func _interact(dt: float) -> void:
	var best: Node = null; var bs := -9.0
	if not frozen and grabber == null:
		var o := cam.global_position; var f := -cam.global_basis.z
		for n in get_tree().get_nodes_in_group("usable"):
			var p: Vector3 = n.use_pos() if n.has_method("use_pos") else n.global_position; var d := p - o; var l := d.length(); var rng: float = n.get("use_range") if n.get("use_range") else 2.1; if l > rng: continue
			var a := f.dot(d / maxf(l, .01)); var s: float = a - l * .06 + (n.prio() if n.has_method("prio") else 0.0); if a < (.80 if l > .8 else .55) or s <= bs or n.prompt() == "": continue
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, p, 1)); if h and h.position.distance_to(p) > (.9 if h.collider.get_meta("surf", "stone") in ["metal", "wood"] else .4) and not (h.collider == n or n.is_ancestor_of(h.collider) or (h.collider.has_meta("door") and h.collider.get_meta("door") == n)): continue
			bs = s; best = n
	if best != use_target: use_target = best; use_hold = 0
	if use_target == null:
		if hud(): hud().prompt("", 0)
	else:
		var need: float = use_target.get("hold_time") if use_target.get("hold_time") else 0.0
		if Input.is_action_pressed("interact") and need > 0 and heal_busy <= 0:
			use_hold += dt
			if use_hold >= need: use_hold = 0; use_target.use(self)
		elif need > 0: use_hold = 0
		elif Input.is_action_just_pressed("interact"): use_target.use(self)
		if hud() and is_instance_valid(use_target): hud().prompt(use_target.prompt(), use_hold / need if need > 0 else 0.0, need > 0)

# ---------- presentation ----------
func _legs(n: String, sp: float) -> void:
	if body.anim.current_animation != n or not body.anim.is_playing(): body.anim.play(n, .22)
	body.anim.speed_scale = sp; bodyanim = n
func _body(_dt: float) -> void:
	if not vault.is_empty() or not is_on_floor() and bodyanim == "jump": return
	if crouching: _legs("crouch_walk" if speed > .3 else "crouch_idle", maxf(.8, speed / .74 * .8))
	elif speed > 4.2: _legs("sprint", speed / 3.4)
	elif speed > 1.9: _legs("h_jog", speed / 1.6)
	elif speed > .25: _legs("h_walk", speed / .95)
	else: _legs("h_idle", 1.0)
func _process(dt: float) -> void:
	if not Game.paused_by_ui and alive and not cam_scripted and grabber == null and not frozen: _pad_look(dt)
	Game.trauma = maxf(0, Game.trauma - dt * 1.5); var tr := Game.trauma * Game.trauma; var tm := Time.get_ticks_msec() * .001
	if alive: eye = lerpf(eye, (.98 if crouching else 1.66) - (.35 if not vault.is_empty() and vault.t < .7 else 0.0), 1 - exp(-9 * dt))
	for i in ceili(dt * 60.0): # fixed steps: the spring is unstable with long frames
		var ds := minf(1.0 / 60.0, dt - i / 60.0)
		punch_v += (-punch * 120 - punch_v * 15) * ds
		punch += punch_v * ds
	roll = lerpf(roll, 0, 1 - exp(-6 * dt)) if alive else roll
	var bp := get_global_transform_interpolated().origin; var b := Basis(Vector3.UP, yaw); var amp := clampf(speed / 3.3, 0, 1.7) * (1 - ads * .6) * (1.0 if is_on_floor() else 0.0); var bob := Vector3(sin(vm.bob) * .016, -absf(cos(vm.bob)) * .032 + .016, 0) * amp; var br := breath * .006 + .002
	var off := Vector3(lean * .42, -absf(lean) * .06, 0); if lean != 0: var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(bp + Vector3(0, eye, 0), bp + Vector3(0, eye, 0) + b * Vector3(signf(lean) * .65, 0, 0), 1)); if h: off.x *= clampf((h.position.distance_to(bp + Vector3(0, eye, 0)) - .2) / .45, 0, 1)
	if not cam_scripted:
		head.global_position = bp + Vector3(0, eye, 0) + b * (off + bob + Vector3(0, 0, -.06)) + Vector3(0, sin(tm * (1.5 + breath * 3.0)) * br, 0)
		head.global_basis = b * Basis(Vector3.RIGHT, pitch) * Basis.from_euler(punch * .16 + Vector3(sin(tm * 31) * .022, sin(tm * 27 + 2) * .022, sin(tm * 23 + 4) * .03) * tr + Vector3(cos(vm.bob * 2) * .0028, sin(vm.bob) * .0022, sin(vm.bob) * .0035) * amp) * Basis(Vector3.BACK, roll - lean * .16)
	fovk = lerpf(fovk, (5.0 if sprinting and speed > 4 else 0.0), 1 - exp(-5 * dt)); cam.fov = lerpf(Game.cfg.fov + fovk, 44.0 if wpn() == "l85" else 52.0, smoothstep(0, 1, ads))
	vm.torch_on = torch_on; vm.update(dt, look_in, speed if is_on_floor() else 0.0); look_in = look_in.lerp(Vector2.ZERO, 1 - exp(-16 * dt)); vm.visible = alive and not cam_scripted
	# torch beam with hand lag and dying flicker
	var tq := cam.global_basis.get_rotation_quaternion() * Quaternion(Vector3.UP, .02); torch_q = torch_q.slerp(tq, 1 - exp(-15 * dt)); var lp := cam.global_transform * Vector3(-.17, -.15, -.30) if vm.torch_up > .3 else cam.global_transform * Vector3(.10, -.22, -.12); var near := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 1.0, 1 | 2))
	if near: lp = lp.lerp(cam.global_position + cam.global_basis.z * .12, 1.0 - smoothstep(.45, 1.0, cam.global_position.distance_to(near.position))) # keep the lamp on this side of a close wall
	torch.global_transform = Transform3D(Basis(torch_q), lp)
	if battery < 18 and torch_on: if randf() < dt * (3 + (18 - battery) * .4): flick = randf_range(.05, .6)
	flick = minf(1, flick + dt * 5); torch.visible = torch_on; torch.light_energy = 7.5 * flick * lerpf(.35, 1, clampf(battery / 25, 0, 1)); torch.light_volumetric_fog_energy = .75
	fill.visible = torch_on; if torch_on: var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(lp, lp - torch.global_basis.z * 9, 1 | 2)); var wall_k: float = smoothstep(.5, 5.5, lp.distance_to(h.position)) if h else 1.0; near_k = lerpf(near_k, lerpf(.22, 1.0, wall_k), 1 - exp(-7 * dt)); torch.light_energy *= near_k; fill.global_position = fill.global_position.lerp(h.position + h.normal * .5 if h else lp - torch.global_basis.z * 4, 1 - exp(-9 * dt)); fill.light_energy = .32 * flick * clampf(battery / 25, .3, 1)
	for m in vm.torch.find_children("lens*", "MeshInstance3D", true, false): m.get_surface_override_material(0).emission_energy_multiplier = 9.0 * flick if torch_on else 0.0
	hb -= dt; if alive and hp < 38 and hb <= 0: hb = lerpf(.62, 1.0, hp / 38); Sfx.ui("heartbeat", lerpf(2, -9, hp / 38), 1, "World"); Game.rumble(.0, .22 * (1 - hp / 38) + .05, .09)
	body.root.position = Vector3(0, 0, -.17 if not crouching else -.30); body.root.visible = alive and vault.is_empty() and not cam_scripted
func set_yaw(y: float, p := 0.0) -> void: yaw = y; pitch = p; torch_q = Basis.from_euler(Vector3(p, y, 0)).get_rotation_quaternion(); rotation.y = yaw + PI
func serialize() -> Dictionary: return {pos = [global_position.x, global_position.y, global_position.z], yaw = yaw, hp = hp, hunger = hunger, thirst = thirst, infection = infection, bleed = bleed, battery = battery, weapons = weapons, cur = cur, items = items, mags = mags, dura = dura, torch = torch_has}
func restore(d: Dictionary) -> void:
	hp = maxf(d.hp, 35); hunger = d.hunger; thirst = d.thirst; infection = d.infection; bleed = d.bleed; battery = d.battery; weapons.assign(d.weapons); items = {}; for k in d.items: items[k] = int(d.items[k])
	mags = {}; for k in d.mags: mags[k] = int(d.mags[k])
	dura = d.dura; torch_has = d.torch; equip(weapons[clampi(int(d.cur), 0, weapons.size() - 1)])
