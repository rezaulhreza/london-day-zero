extends Node
## Automated player for tests: follows the objective marker, uses what it needs, fights and takes screenshots.
## Run: godot --path . -- --test --bot --mode=story --mission=1 [--fast] [--god] [--shots=6] [--limit=90] [--speed=2] [--tag=m1]
var t := 0.0
var shot_t := 1.0
var log_t := 0.0
var n := 0
var path := PackedVector3Array()
var pi := 0
var rep := 0.0
var last := Vector3.ZERO
var stuck := 0.0
var fps := []
var tag := "p"
var use_t := 0.0
var last_obj := ""
var side := 1.0
var stuck_n := 0
var real0 := 0
var kills := 0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	tag = Game.auto.get("tag", "p")
	Engine.time_scale = float(Game.auto.get("speed", "1"))
	Engine.physics_ticks_per_second = int(60 * Engine.time_scale)
	Engine.max_physics_steps_per_frame = 12
	if Game.auto.has("uncap"): Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute("user://shots")
	real0 = Time.get_ticks_msec()
func _snap(why := "") -> void:
	if DisplayServer.get_name() == "headless": return
	n += 1
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 600)
	im.save_jpg("user://shots/%s_%02d.jpg" % [tag, n], .86)
	print("SHOT %s_%02d %s" % [tag, n, why])
func _done(msg: String) -> void:
	fps.sort()
	print("END ", msg, " t=%.0f fps median=%d low5=%d min=%d" % [t, fps[fps.size() / 2] if fps else 0, fps[fps.size() / 20] if fps else 0, fps[0] if fps else 0])
	_snap("end")
	get_tree().quit()
func _process(dt: float) -> void:
	t += dt
	var p := Game.player
	var hud = Game.hud
	if (Time.get_ticks_msec() - real0) / 1000.0 > float(Game.auto.get("limit", "80")): _done("limit"); return
	if Game.auto.has("until") and Game.mission >= int(Game.auto.until): _done("reached mission " + Game.auto.until); return
	var main := get_parent()
	if main.menus.screen in ["dead", "ending"]:
		if use_t < 100: use_t = 100; t = 0
		if t > 2.5: _done(main.menus.screen + " " + str(Game.flags))
		return
	if main.menus.screen == "choice":
		print("  CHOICE ", Game.auto.get("choice", "0"))
		main.menus.chosen.emit(int(Game.auto.get("choice", "0")))
		return
	if not is_instance_valid(p) or p == null or not hud: return
	if t > 4: fps.append(Engine.get_frames_per_second())
	if Game.auto.has("god"): p.god = true; p.hp = maxf(p.hp, 60)
	if hud.obj != last_obj:
		if last_obj == "": real0 = Time.get_ticks_msec(); t = 0
		last_obj = hud.obj
		print("OBJ [%.0fs] m%d %s" % [t, Game.mission, last_obj])
	shot_t -= dt / Engine.time_scale
	if shot_t <= 0 and hud.fade < .4: shot_t = float(Game.auto.get("shots", "6")); _snap(last_obj)
	log_t -= dt
	if log_t <= 0:
		log_t = 5
		print("  %.0fs pos=(%.1f,%.1f,%.1f) hp=%d act=%d fps=%d wpn=%s surv=%s" % [t, p.global_position.x, p.global_position.y, p.global_position.z, p.hp, Game.world.infected.active(), Engine.get_frames_per_second(), p.wpn(), Game.survivors.map(func(s): return "%s:%d:%.0fm" % [s.id, s.hp, s.global_position.distance_to(p.global_position)])])
	if hud.note.size() > 0 and hud.note.t > 1.0: hud.close_note()
	if p.frozen or not p.alive or get_tree().paused: p.set_meta("auto_move", Vector3.ZERO); return
	# fight
	var foe = null
	var fd := 2.4
	for z in Game.infected:
		if is_instance_valid(z) and z.st in [4, 5, 7, 9, 12]:
			var d: float = z.global_position.distance_to(p.global_position)
			if d < fd: fd = d; foe = z
	# shoot what is near and in sight
	if p.W().kind == "gun" and not p.grabber and fmod(t, 6) < 3.6:
		var near_z = null
		var nd := 16.0
		for z in Game.infected:
			if is_instance_valid(z) and z.st != 14 and z.hp > 0 and z.global_position.distance_to(p.global_position) < nd:
				var r := PhysicsRayQueryParameters3D.create(p.cam.global_position, z.head_pos(), 1)
				if not p.get_world_3d().direct_space_state.intersect_ray(r): nd = z.global_position.distance_to(p.global_position); near_z = z
		if near_z:
			var a2 := p._to_angles(near_z.head_pos())
			p.yaw = a2.x
			p.pitch = a2.y
			if p.mags.get(p.wpn(), 0) <= 0: p.reload()
			elif p.cd <= 0 and fmod(t, .5) < dt: p.fire(); kills += 1
			if Game.auto.has("god"): p.items[p.W().ammo] = 30
			p.set_meta("auto_move", Vector3.ZERO)
			return
	if p.grabber: p.set_meta("auto_fight", true)
	elif p.has_meta("auto_fight"): p.remove_meta("auto_fight")
	if p.weapons.size() > 1 and p.wpn() == "fists": p.equip(p.weapons[1])
	Input.action_release("attack")
	if foe:
		var a := p._to_angles(foe.head_pos() - Vector3(0, .15, 0))
		p.yaw = lerp_angle(p.yaw, a.x, .3)
		p.pitch = a.y
		if p.W().kind == "melee" and p.atk.is_empty() and fmod(t, .5) < .25: Input.action_press("attack")
		if not Game.auto.has("god"): p.set_meta("auto_move", Vector3.ZERO); return
	var g = hud.where()
	if g == null and last_obj.begins_with("Take food"):
		var b := 99.0
		for q in get_tree().get_nodes_in_group("pickups"):
			if q.item in ["beans", "water", "crisps"] and q.global_position.distance_to(p.global_position) < b: b = q.global_position.distance_to(p.global_position); g = q.global_position
	if p.bleed > 0 and p.items.get("bandage", 0) > 0: p.quick_heal()
	if g == null: p.set_meta("auto_move", Vector3.ZERO); return
	rep -= dt
	if rep <= 0: rep = .5; path = NavigationServer3D.map_get_path(p.get_world_3d().navigation_map, p.global_position, g, true); pi = 1 if path.size() > 1 else 0
	# doors on the way: open the ones the path goes through
	for q in get_tree().get_nodes_in_group("usable"):
		if q is Door and use_t <= 0 and not q.broken and q.target == 0 and pi < path.size() and q.global_position.distance_to(p.global_position) < 2.2:
			var mid: Vector3 = q.global_transform * Vector3(q.w * .5, .1, 0)
			for i in range(maxi(pi - 1, 0), mini(pi + 2, path.size() - 1)):
				if Geometry3D.get_closest_point_to_segment(mid, path[i], path[i + 1]).distance_to(mid) < .5:
					print("  DOOR ", q.id, " locked=", q.locked)
					q.use(p)
					use_t = 1.5
					break
	var hd := Vector2(g.x - p.global_position.x, g.z - p.global_position.z).length()
	use_t -= dt
	if hd < 1.9 and absf(g.y - p.global_position.y) < 2.4:
		var a := p._to_angles(g)
		p.yaw = lerp_angle(p.yaw, a.x, .25)
		p.pitch = a.y
		if p.use_target and use_t <= 0 and not (p.use_target is Door) and not (p.use_target is Survivor and not p.use_target.talk.is_valid()): print("  USE ", p.use_target.prompt()); p.use_target.use(p); use_t = 1.0
		p.set_meta("auto_move", ((g - p.global_position) * Vector3(1, 0, 1)).normalized() * (.5 if hd > .8 else (.3 if hd > .25 else 0.0)))
		return
	while pi < path.size() - 1 and Vector2(path[pi].x - p.global_position.x, path[pi].z - p.global_position.z).length() < .4: pi += 1
	if path.is_empty(): return
	var dir := (path[pi] - p.global_position) * Vector3(1, 0, 1)
	if dir.length() > .05: dir = dir.normalized()
	if stuck > .8: dir = (dir + dir.cross(Vector3.UP) * side * 1.4).normalized()
	p.yaw = lerp_angle(p.yaw, atan2(-dir.x, -dir.z), 1 - exp(-6 * dt))
	p.pitch = lerpf(p.pitch, -.08, .1)
	p.set_meta("auto_move", dir)
	if Game.auto.has("sprint"): p.set_meta("auto_sprint", true)
	if p.global_position.distance_to(last) > .7:
		last = p.global_position
		stuck = 0
	else: stuck += dt
	if stuck > 2.4:
		stuck = 0
		side = -side
		stuck_n += 1
		for i in p.get_slide_collision_count():
			var c := p.get_slide_collision(i)
			print("    TOUCH ", c.get_collider(), " in ", c.get_collider().get_parent().name, " at ", c.get_position(), " n ", c.get_normal(), " vel ", p.velocity)
		print("  STUCK at ", p.global_position, " next ", path[pi], " goal ", g, " path ", path.slice(0, 5), " use ", p.use_target, " doors ", get_tree().get_nodes_in_group("usable").filter(func(q): return q is Door and q.global_position.distance_to(p.global_position) < 2.5).map(func(q): return [q.global_position, q.locked, q.open, q.target]))
		p.try_jump()
