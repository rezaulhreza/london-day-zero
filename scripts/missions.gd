class_name Missions
extends Node
## Story missions, endings and the other game modes.
signal never
var main: Node
var w: LondonWorld
var p: Player
var hud: Hud
var over := false
var party := {}              # id -> Survivor
var clock_on := false
var clock := 0.0
var bark_t := 12.0
var kills0 := 0
var siege := []              # [Infected, window index]
var wins := []               # {out, inn, bar, glass}
var crowd: AudioStreamPlayer3D
var ug := false
const T := Infected.T
const S := Infected.S
const CARDS := {1: "The Awakening", 2: "Empty Streets", 3: "Underground", 4: "The Last Survivors", 5: "London Bridge"}
const NAMES := {nia = "Nia Okafor", frank = "Frank Doyle", priya = "Priya Shah", tom = "Tom"}

func begin(save: Dictionary) -> void:
	w = Game.world
	p = Game.player
	hud = Game.hud
	Game.missions = self
	if not save.is_empty():
		w.restore(save.get("world", {}))
		p.restore(save.player)
		var a: Array = save.player.pos
		place(Vector3(a[0], a[1], a[2]), save.player.yaw)
	match Game.mode:
		"story", "hardcore":
			if save.is_empty() and Game.mission > 1: _loadout(Game.mission)
			_run_story(not save.is_empty())
		"survival": _survival(not save.is_empty())
		"horde": _horde()
		"explore": _explore(not save.is_empty())

# ---------- helpers ----------
func stop() -> Signal: return never
## One frame. A run that has been left behind (quit, reload) stops here for good.
func tick() -> void:
	await get_tree().process_frame
	if not is_inside_tree(): await never
func until(c: Callable) -> void:
	while over or not c.call(): await tick()
func wait(t: float) -> void:
	if Game.auto.has("fast"): t = minf(t, .1)
	await get_tree().create_timer(t, false).timeout
	if not is_inside_tree(): await never
	if over: await never
func near(q: Vector3, r: float, dy := 2.5) -> bool:
	return p.alive and absf(p.global_position.y - q.y) < dy and Vector2(p.global_position.x - q.x, p.global_position.z - q.z).length() < r
func say(id: String, who := "") -> void:
	if over: await never
	if who != "":
		if not up(who): return
		await Sfx.say(id, party[who])
	else: await Sfx.say(id)
	if over: await never
func up(id: String) -> bool: return party.has(id) and is_instance_valid(party[id]) and party[id].is_up()
func living(id: String) -> bool: return party.has(id) and is_instance_valid(party[id]) and party[id].alive
func goal(t: String, at = null) -> void: hud.objective(t, at)
func place(q: Vector3, yaw: float) -> void:
	p.global_position = q + Vector3(0, .06, 0)
	p.velocity = Vector3.ZERO
	p.set_yaw(yaw)
	p.reset_physics_interpolation()
func look_yaw(a: Vector3, b: Vector3) -> float: return atan2(a.x - b.x, a.z - b.z)
func nav(q: Vector3) -> Vector3:
	var c := NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, q)
	return c if c.distance_to(q) < 6.0 else q # the map answers with the origin until its first sync
func put(kind: int, q: Vector3, st := -1, yaw := INF) -> Infected:
	var z := w.infected.spawn(kind, nav(q) + Vector3(0, .05, 0), randf() * TAU if yaw == INF else yaw)
	if st >= 0: z.st = st; z._play(z._idle_anim(), 0.0)
	return z
func wake_all(q: Vector3, r: float) -> void:
	for z in Game.infected:
		if is_instance_valid(z) and z.global_position.distance_to(q) < r:
			if z.st == S.DORMANT: z.wake(randf() * 2.0)
			z.goal = q
func survivor(id: String, q: Vector3, yaw := 0.0, anim := "h_idle") -> Survivor:
	var s := Survivor.new()
	s.setup(id)
	s.position = nav(q) + Vector3(0, .05, 0)
	s.rotation.y = yaw
	s.post_anim = anim
	s.slot = party.size()
	w.add_child(s)
	s.reset_physics_interpolation()
	party[id] = s
	s.lost.connect(_lost)
	return s
func _lost(id: String) -> void:
	await wait(1.5)
	if id == "nia": say("d_nia", "priya")
	elif id != "soldier": say("d_" + id, "nia")
func action(text: String, q: Vector3, hold := 0.0, r := 2.0) -> Usables.Switch:
	var s := Usables.Switch.new()
	s.text = text
	s.hold_time = hold
	s.use_range = r
	w.add_child(s)
	s.global_position = q
	return s
func checkpoint(m: int) -> void:
	Game.mission = m
	var l := []
	for id in party:
		if living(id) and party[id].mode in [Survivor.M.FOLLOW, Survivor.M.STAY, Survivor.M.GOTO, Survivor.M.DOWN]: l.append(id)
	Game.flags.party = l
	Game.save_game()
	hud.toasts.append(["Checkpoint saved", 3.0])
func bring_party() -> void:
	for id in Game.flags.get("party", []):
		if living(id): continue
		var s := survivor(id, p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(randf_range(-1, 1), 0, 1.6 + party.size() * .7))
		s.follow()
func clear_far(r := 45.0) -> void:
	for z in Game.infected.duplicate():
		if is_instance_valid(z) and z.global_position.distance_to(p.global_position) > r: z.queue_free()
func death_text() -> String:
	if clock_on and clock >= 5 * 3600 + 40 * 60: return "The helicopter left without you."
	if p.infection >= 80: return "The infection took hold."
	if p.hunger <= 0 or p.thirst <= 0: return "You were too weak to go on."
	return "The city keeps its dead."

func _loadout(m: int) -> void:
	p.torch_has = true
	p.add("radio")
	p.add("pipe")
	p.add("bandage", 2)
	if m >= 3: p.add("pistol", 13); p.add("ammo_pistol", 13); p.add("battery", 2)
	if m >= 4: Game.flags.party = ["nia"]; p.add("ammo_pistol", 12); p.add("planks", 3)
	if m >= 5: Game.flags.party = ["nia", "priya", "tom", "frank"]; Game.flags.frank_ok = true; p.add("shotgun", 2); p.add("ammo_shotgun", 12); p.add("bandage", 2)
	var at: Array = {2: [w.spots.street, 0.0], 3: [w.spots.esc_top, 0.0], 4: [w.spots.ramp_top, PI / 2], 5: [w.spots.safehouse, PI]}[m]
	place(at[0], at[1])

func _process(dt: float) -> void:
	if over or not is_instance_valid(p): return
	if clock_on:
		clock += dt
		hud.clock = clock
		if clock >= 5 * 3600 + 40 * 60 and p.alive and not p.cam_scripted: _too_late()
	_barks(dt)
	_windows()

func _barks(dt: float) -> void:
	bark_t -= dt
	if bark_t > 0 or not up("nia") or party.nia.mode != Survivor.M.FOLLOW or Sfx.speaking: return
	var n: Survivor = party.nia
	if n.global_position.distance_to(p.global_position) > 12: return
	if p.bleed > 0: n.say("bleed"); bark_t = 40
	elif p.torch_on and p.battery < 16: n.say("torch"); bark_t = 60
	elif Game.stats.kills > kills0 + 2: n.say("good"); kills0 = Game.stats.kills; bark_t = 45
	else:
		for z in Game.infected:
			if is_instance_valid(z) and z.st in [S.WANDER, S.IDLE] and z.dist < 9: n.say("quiet"); bark_t = 50; return
		bark_t = 2

# ---------- story ----------
func _run_story(loaded: bool) -> void:
	var m := Game.mission
	w.set_preset("final" if m == 5 else "storm")
	if m > 1: bring_party()
	if Game.flags.get("power", false) or m > 3: w.power(true); w.refs.gate_tun.set_open(true, true)
	if m > 1: _open_front(true)
	if loaded or m > 1: hud.fade_in(2.0)
	while true:
		m = Game.mission
		if m > 1: hud.title_card(CARDS[m], "Mission %d" % m)
		match m:
			1: await _m1()
			2: await _m2()
			3: await _m3()
			4: await _m4()
			5: await _m5(); return
		if over: await never
		checkpoint(m + 1)

func _open_front(quick: bool) -> void:
	Game.flags.front_open = true
	for d in w.refs.front:
		d.locked = ""
		if quick: continue
		d.set_open(true, d.global_position + Vector3(0, 0, -1))

func _m1() -> void:
	p.frozen = true
	p.cam_scripted = true
	var bed: Vector3 = w.spots.bedlook
	var stand: Vector3 = w.spots.wake
	place(stand, look_yaw(stand, stand + Vector3(1, 0, 1)))
	p.head.global_transform = Transform3D(Basis.from_euler(Vector3(1.15, PI / 2, .12)), bed + Vector3(0, .12, 0))
	p.hp = 82
	hud.on = false
	put(T.WANDERER, w.refs.flatdoor.global_position + Vector3(-2.5, 0, 1.0), S.IDLE)
	put(T.WANDERER, w.spots.flat10, S.FEED)
	put(T.DORMANT, Vector3(175.2, .2, 82.0))
	put(T.DORMANT, Vector3(174.4, .2, 85.4))
	await wait(1.0)
	hud.title_card("The Awakening", "London, day 14. 02:51")
	await wait(3.6)
	hud.fade_in(5.0)
	Sfx.say("bc1")
	await wait(4.0)
	if not Game.auto.has("fast"):
		var t0 := p.head.global_transform
		var up_ := Transform3D(Basis.from_euler(Vector3(-.15, PI / 2 + .5, .04)), bed + Vector3(-.25, .62, .1))
		var tw := create_tween()
		tw.tween_method(func(k: float): p.head.global_transform = t0.interpolate_with(up_, smoothstep(0.0, 1.0, k)), 0.0, 1.0, 2.8)
		await tw.finished
		Sfx.at("cloth", bed, 0)
		await wait(1.0)
		var t1 := p.head.global_transform
		var st := Transform3D(Basis(Vector3.UP, p.yaw), stand + Vector3(0, p.eye, 0))
		tw = create_tween()
		tw.tween_method(func(k: float): p.head.global_transform = t1.interpolate_with(st, smoothstep(0.0, 1.0, k)), 0.0, 1.0, 1.9)
		await tw.finished
	p.cam_scripted = false
	p.frozen = false
	hud.on = true
	var torch: Node = null
	for n in w.get_tree().get_nodes_in_group("pickups"):
		if n.item == "torch": torch = n
	goal("Find your torch", torch)
	await until(func(): return p.torch_has)
	hud.tip(["torch"], "Torch")
	await wait(1.6)
	Sfx.at("radio_click", w.refs.radio_pos, 6)
	var sw := action("Answer the radio", w.refs.radio_pos + Vector3(0, .1, 0))
	goal("Answer the radio", w.refs.radio_pos)
	Sfx.say("n1_1")
	await until(func(): return sw.on)
	Sfx.hush()
	await wait(.4)
	await say("n1_2")
	await say("n1_3")
	p.add("radio")
	var pipe: Node = null
	for n in w.get_tree().get_nodes_in_group("pickups"):
		if n.item == "pipe": pipe = n
	goal("Find something heavy. Try the kitchen", pipe)
	await say("n1_4")
	await until(func(): return p.weapons.size() > 1)
	hud.tip(["attack"], "Swing. Hold for a heavy blow")
	Game.make_noise(p.global_position, 16, p)
	await wait(2.4)
	w.refs.flatdoor.bang(self, 1.0)
	main.music.sting()
	await wait(1.6)
	w.refs.flatdoor.bang(self, 1.0)
	goal("Leave the flat", w.refs.flatdoor.global_position + Vector3(-1.3, 1.2, .5))
	hud.tip(["push"], "Push them back")
	await until(func(): return p.global_position.x < w.refs.flatdoor.global_position.x - .6 or p.global_position.y < 5)
	goal("Go down to the lobby", Vector3(175.4, 1.2, 84))
	Sfx.say("n1_5")
	await until(func(): return p.global_position.y < 1.0)
	var fd: Door = w.refs.front[0]
	var rel := action("Release the front doors", _release_pos())
	goal("Release the front doors", rel.global_position)
	await until(func(): return rel.on)
	Sfx.at("alarm", fd.global_position + Vector3(0, 2.4, 0), 4, 1, 12, 90)
	_open_front(false)
	Game.make_noise(fd.global_position, 26, p)
	wake_all(p.global_position, 14)
	goal("Get out to Marsh Lane", w.spots.street)
	await until(func(): return near(w.spots.street, 6) or p.global_position.z > 89.4)

func _release_pos() -> Vector3: return w.refs.front[0].global_position + Vector3(-.62, 1.3, -.28)

func _pop_streets() -> void:
	for q in [[153, 99, 0], [150, 95, 0], [146, 98.5, 0], [136, 94, 1], [120, 98, 0], [110, 95, 2], [92, 98, 0], [141, 60, 0], [139, 40, 2], [143, 30, 0]]: put(q[2], Vector3(q[0], .1, q[1]), S.DORMANT if q[2] == 2 else S.IDLE)
	for q in [[122, 70], [132, 80], [138, 66], [118, 82]]: put(T.WANDERER, Vector3(q[0], .1, q[1]), S.FEED if q[0] == 138 else S.IDLE)
	for q in [[134, 2, 0], [122, -3, 0], [112, 3, 1], [104, -4, 0], [94, 4, 0], [88, -5, 4], [80, 1, 0], [70, -4, 0], [61, 4, 3], [98, 1, 0], [152, -1, 0]]: put(q[2], Vector3(q[0], .1, q[1]), S.IDLE)

func _m2() -> void:
	_pop_streets()
	w.infected.director = true
	Sfx.say("n2_1")
	var shop := Vector3(126.4, 1.0, 84)
	goal("Search the Fairway supermarket", shop)
	await until(func(): return p.global_position.x < 160)
	if not over: Sfx.say("n2_2")
	var bag := func(): return p.items.get("beans", 0) + p.items.get("crisps", 0) + p.items.get("water", 0)
	await until(func(): return w.area(p.global_position)[0] == "shop" or p.global_position.z < 20)
	if p.global_position.z > 20:
		var b0: int = bag.call()
		goal("Take food and water")
		await until(func(): return bag.call() >= b0 + 2 or p.global_position.z < 45)
	Sfx.say("n2_3")
	if is_instance_valid(w.refs.keys): hud.marks = [w.refs.keys]
	goal("Cross to Bridge Road", Vector3(152, 1, 9))
	await until(func(): return p.global_position.z < 12)
	goal("Reach Marsh Gate station", w.spots.hall + Vector3(0, 1.4, 0))
	Sfx.say("n2_4")
	hud.marks = [w.refs.pistol]
	var warned := false
	while over or not near(w.spots.hall, 7):
		if not warned:
			for z in Game.infected:
				if is_instance_valid(z) and z.st == S.SCREAM and z.dist < 60: warned = true
			if warned and not Sfx.speaking: Sfx.say("n2_5")
		await tick()
	goal("Go down the escalators", w.spots.esc_top + Vector3(0, 1.2, 0))
	await until(func(): return near(w.spots.esc_top, 4))
	hud.marks = []
	w.infected.director = false

func _m3() -> void:
	clear_far(30)
	var yb := -14.0
	for q in [[70, -66, 2], [86, -66, 2], [58, -69, 2], [88, -69, 2], [104, -68, 2], [120, -69, 3], [52, -69, 2]]: put(q[2], Vector3(q[0], yb, q[1]), S.DORMANT if q[2] == 2 else S.IDLE)
	put(T.CRAWLER, Vector3(148, yb - 1, -72))
	var nia: Survivor = party.get("nia")
	if not living("nia"): nia = survivor("nia", Vector3(95.4, yb, -61.4), -PI / 2, "h_scared")
	goal("Find Nia in the staff room", Vector3(93.4, yb + 1.2, -60.4))
	Sfx.say("n3_1")
	await until(func(): return near(nia.global_position, 4.2) and p.global_position.x > 90.4)
	Sfx.hush()
	nia.post("h_talk")
	await say("n3_2", "nia")
	goal("Take the fuse", w.refs.fuse)
	await say("n3_3", "nia")
	await until(func(): return p.items.get("fuse", 0) > 0 or w.refs.power.on)
	nia.follow()
	goal("Fit the fuse at the far end of the platform", w.refs.power.global_position)
	await say("n3_4", "nia")
	await until(func(): return w.refs.power.on)
	Game.flags.power = true
	Sfx.at("switch", w.refs.power.global_position, 8, .5, 12, 80)
	w.power(true)
	w.refs.gate_tun.set_open(true)
	main.music.sting()
	Game.shake(.3)
	wake_all(p.global_position, 120)
	for z in Game.infected: if is_instance_valid(z) and z.global_position.y < -8: z.target = p; z.last_seen = p.global_position; z.alert = 1.2
	for q in [[72, -58], [80, -57], [76, -60]]: var z := put(T.RUNNER if q[0] == 80 else T.WANDERER, Vector3(q[0], yb, q[1])); z.target = p; z.last_seen = p.global_position; z.alert = 1.2; z.horde = true; z.st = S.CHASE
	goal("Run for the tunnel", Vector3(142, yb + 1, -72))
	Sfx.say("n3_5", nia)
	await until(func(): return p.global_position.x > 139 and p.global_position.y < -8)
	await wait(1.2)
	if living("nia") and nia.global_position.x < 136: nia._catch_up()
	w.refs.gate_tun.set_open(false)
	goal("Follow the tunnel to the escape shaft", Vector3(163.4, yb, -72.3))
	for q in [[186, -52, 0], [196, -34, 0], [176, -30, 0], [204, -56, 1], [170, -44, 2]]: put(q[2], Vector3(q[0], -4.4, q[1]), S.DORMANT if q[2] == 2 else S.IDLE)
	await until(func(): return p.global_position.x > 161 and p.global_position.y < -6)
	Sfx.say("n3_6", nia if up("nia") else null)
	goal("Climb to the car park", Vector3(167.2, -3.2, -65.2))
	await until(func(): return p.global_position.z > -67.2 and p.global_position.y > -6)
	goal("Leave by the ramp to Baylis Street", w.spots.ramp_top + Vector3(0, 1.0, 0))
	await until(func(): return near(w.spots.ramp_top, 5))
	await say("n3_7", "nia")

func _m4() -> void:
	clear_far(20)
	w.infected.director = true
	for q in [[152, -20, 0], [154, 12, 0], [150, 34, 0], [155, 56, 1], [152, 80, 0], [136, 97, 0], [112, 95, 0], [100, 98, 0], [90, 95, 2], [54, 50, 0], [52, 20, 0], [55, 80, 3]]: put(q[2], Vector3(q[0], .1, q[1]), S.DORMANT if q[2] == 2 else S.IDLE)
	var pd: Door = w.refs.pubdoor
	pd.locked = "nobody"
	w.refs.pubback.locked = "nobody"
	w.refs.pubgun.remove_from_group("usable")
	var priya := survivor("priya", w.spots.priya, PI, "h_fold")
	var tom := survivor("tom", w.spots.tom, PI, "h_scared")
	var frank := survivor("frank", w.spots.frank, PI, "h_idle")
	pd.remove_from_group("usable")
	var knock := action("Knock on the door", pd.global_position + Vector3(-.56, 1.3, -.25), 0, 2.4)
	goal("Reach the Lamplighter pub on Marsh Lane", knock)
	await until(func(): return knock.on)
	Sfx.at("door_bang", knock.global_position, -2)
	knock.queue_free()
	await wait(.8)
	await say("f4_1", "frank")
	await say("n4_1", "nia")
	await say("f4_2", "frank")
	pd.locked = ""
	pd.add_to_group("usable")
	pd.set_open(true, w.spots.pubfront)
	goal("Get inside", w.spots.pub + Vector3(0, 1.2, 0))
	await until(func(): return near(w.spots.pub, 3.6))
	await wait(1.0)
	pd.set_open(false, p.global_position)
	w.refs.pubgun.add_to_group("usable")
	if up("nia"): party.nia.post("h_idle")
	priya.post("h_talk")
	await say("p4_1", "priya")
	await say("t4_1", "tom")
	await say("p4_2", "priya")
	await say("f4_3", "frank")
	await say("p4_3", "priya")
	priya.post("h_fold")
	if up("nia"): party.nia.follow()
	for q in [[24, -20, 0], [30, -30, 0], [18, -40, 0], [34, -44, 1], [26, -50, 0], [14, -28, 2], [40, -22, 0]]: put(q[2], Vector3(q[0], .1, q[1]), S.IDLE)
	goal("Get antibiotics from the army camp by the river", w.refs.meds)
	_frank_locks_up(pd)
	await until(func(): return p.items.get("antibiotics", 0) > 0 or not is_instance_valid(w.refs.meds))
	w.infected.spawn_hidden(5, 20, 45, [0, 0, 1], true)
	goal("Take the antibiotics to Priya", priya)
	await until(func(): return near(w.spots.pub, 6))
	pd.set_open(false, p.global_position)
	priya.talk_text = "Talk to Priya"
	var done := [false]
	priya.talk = func(): done[0] = true
	await until(func(): return done[0] or not priya.is_up())
	if priya.is_up():
		if p.items.get("antibiotics", 0) > 0:
			await say("p4_4", "priya")
			var c: int = await main.menus.choose("There is one course of antibiotics.", ["Give it to Frank", "Keep it for yourself"])
			if c == 0:
				p.take("antibiotics", 1)
				Game.flags.frank_ok = true
				Chars.set_param(frank.meshes, "infection", .15)
				await say("f4_4", "frank")
			else: await say("p4_5", "priya")
		else: await say("p4_5", "priya")
	await _siege()
	w.refs.pubback.locked = ""
	w.refs.pubback.set_open(true, p.global_position)
	Sfx.say("n4_2", party.nia if up("nia") else priya)
	for id in ["nia", "priya", "tom"]: if living(id): party[id].follow()
	if living("frank"):
		if Game.flags.get("frank_ok", false): frank.follow()
		else:
			await wait(3.5)
			frank.go(w.spots.frank)
			Sfx.say("f4_6", frank)
			_frank_stays(frank)
	goal("Leave by the back door", Vector3(78.1, 1.3, 120.5))
	await until(func(): return p.global_position.z > 118.5 or p.global_position.distance_to(w.spots.pub) > 16)
	goal("Reach the railway arch on The Cut", w.spots.safehouse + Vector3(0, 1.2, 0))
	for q in [[54, 30, 0], [53, -20, 0], [55, -46, 1], [57, -70, 0], [70, -93, 0], [82, -95, 0], [104, -92, 2]]: put(q[2], Vector3(q[0], .1, q[1]), S.IDLE)
	await until(func(): return near(w.spots.safehouse, 4))
	for id in party: if living(id) and party[id].mode == Survivor.M.FOLLOW: party[id]._catch_up()
	await wait(1.0)
	w.refs.safedoor.set_open(false, p.global_position)
	w.infected.director = false
	await say("n4_3", "nia")

## Frank bolts the pub behind you, so the group inside is safe while you are out.
func _frank_locks_up(pd: Door) -> void:
	await until(func(): return not near(w.spots.pub, 11))
	if up("frank") and not pd.broken:
		pd.set_open(false, p.global_position)
		pd.locked = "nobody"
		await until(func(): return near(w.spots.pubfront, 5))
		Sfx.at("unlock", pd.use_pos())
		pd.locked = ""

func _frank_stays(f: Survivor) -> void:
	await wait(40)
	if is_instance_valid(f) and f.alive and f.mode != Survivor.M.FOLLOW:
		for i in 3: Sfx.at("shotgun", f.global_position, 2, .9, 20, 200); await wait(1.4)
		f._die()

# ---------- pub siege ----------
func _windows_setup() -> void:
	if not wins.is_empty(): return
	for q: Vector3 in w.spots.pubwin:
		var b := Barricade.new()
		b.setup(2.0)
		w.add_child(b)
		b.global_position = q + Vector3(0, .02, .05)
		var g: Node = null
		for n in w.get_children():
			if n is Usables.Glass and n.global_position.distance_to(q + Vector3(0, .85, -.3)) < .8: g = n
		wins.append({bar = b, glass = g, out = nav(q + Vector3(0, -1, -1.3)), inn = nav(q + Vector3(0, -1, 1.0))})

func _windows() -> void:
	for e in siege.duplicate():
		var z = e[0]
		if not is_instance_valid(z) or z.st == S.DEAD: siege.erase(e); continue
		if z.st in [S.RAGDOLL, S.GETUP, S.STAGGER, S.VAULT, S.GRAB, S.ATTACK]: continue
		var q: Dictionary = wins[e[1]]
		var d: float = z.global_position.distance_to(q.out)
		if d > 1.0 and z.st != S.DOOR:
			if z.st != S.INVESTIGATE or z.goal != q.out: z.goal = q.out; z._go(S.INVESTIGATE)
			continue
		var block = q.glass if is_instance_valid(q.glass) and not q.glass.broken else (q.bar if q.bar.planks > 0 else null)
		if block:
			if z.st != S.DOOR or z.door != block: z.door = block; z.st = S.DOOR; z.t = .4
			z.rotation.y = lerp_angle(z.rotation.y, 0.0, .1)
		else:
			z.vault_from = z.global_position
			z.vault_to = q.inn
			z.st = S.VAULT
			z.t = 1.0
			z.target = p
			z.last_seen = p.global_position
			z.alert = 1.2
			z._play("climb", .15, .8)
			siege.erase(e)

func attack_pub(n: int, kinds := [0, 0, 0, 1]) -> void:
	for i in n:
		var a := Vector3(randf_range(56, 100), .1, randf_range(93, 99))
		if absf(a.x - p.global_position.x) < 9: a.x += 16
		var z := put(kinds.pick_random(), a, S.IDLE)
		z.horde = true
		z.alert = 1.0
		if i % 3 == 2: z.target = p; z.last_seen = p.global_position; z.alert = 1.2; z.st = S.CHASE
		else: siege.append([z, randi() % wins.size()])

func _siege() -> void:
	_windows_setup()
	p.add("planks", 3)
	hud.toasts.append(["Frank gives you timber and nails", 4.0])
	await say("t4_2", "tom")
	for id in ["nia", "priya", "tom", "frank"]:
		if living(id) and party[id].mode == Survivor.M.FOLLOW: party[id].post("h_idle")
	Sfx.say("f4_5", party.frank if up("frank") else null)
	goal("Board the windows", wins[0].bar)
	hud.marks = wins.map(func(q): return q.bar)
	await wait(16)
	hud.marks = []
	goal("Hold the pub")
	main.music.sting()
	for wave in 3:
		attack_pub([5, 6, 7][wave], [0, 0, 0, 1] if wave < 2 else [0, 0, 1, 1])
		var t := 0.0
		while over or (t < 34 and _besiegers() > 1): t += get_process_delta_time(); await tick()
		await wait(3)
	hud.marks = []

func _besiegers() -> int:
	var n := 0
	for z in Game.infected: if is_instance_valid(z) and z.horde and z.st != S.DEAD: n += 1
	return n

# ---------- mission 5 ----------
func _m5() -> void:
	clear_far(12)
	w.set_preset("final")
	clock = 5 * 3600 + 33 * 60 + 30
	clock_on = true
	for q in [[88, -93, 0], [72, -91, 0], [56, -80, 0], [52, -60, 0], [55, -40, 1], [53, -22, 0], [40, 2, 0], [28, -3, 0], [18, 4, 0]]: put(q[2], Vector3(q[0], .1, q[1]), S.IDLE)
	var heli := Sfx.loop3d(w.refs.chinook, "heli", 6, 26, 420)
	var r := survivor("soldier", w.spots.lz + Vector3(-5, 0, 6), PI / 2)
	r.god = true
	goal("Cross Westminster Bridge to the helicopter", w.spots.lz + Vector3(0, 2, 0))
	await say("n5_1", "nia")
	Sfx.say("r5_1")
	await until(func(): return p.global_position.x < 8 and absf(p.global_position.z) < 9)
	main.music.set_cue("final")
	Sfx.at("bigben", Vector3(-160, 60, 20), 14, 1, 120, 900)
	await wait(1.0)
	Sfx.say("n5_2", party.nia if up("nia") else null)
	crowd = Sfx.loop3d(p, "horde_run", -2, 14, 80)
	_chase()
	var said := {}
	while over or not near(w.spots.board, 5):
		var x := p.global_position.x
		if not Sfx.speaking:
			if x < -40 and not said.has(1):
				said[1] = 1
				if up("tom"): Sfx.say("t5_1", party.tom)
			elif x < -95 and not said.has(2): said[2] = 1; Sfx.say("r5_2")
			elif clock > 5 * 3600 + 38 * 60 and not said.has(3): said[3] = 1; Sfx.say("r5_3")
			elif clock > 5 * 3600 + 39 * 60 and not said.has(4): said[4] = 1; Sfx.say("r5_4")
		if x < -205 and not said.has(5): said[5] = 1; goal("Get on board", w.spots.board + Vector3(0, 1.4, 0))
		await tick()
	var b := action("Board the helicopter", w.spots.board + Vector3(-1.2, 1.3, 0), .6, 4.5)
	b.once = false
	goal("Get on board", b)
	while true:
		await until(func(): return b.on)
		b.on = false
		var left := []
		var saved := []
		for id in ["nia", "frank", "priya", "tom"]:
			if living(id) and party[id].mode in [Survivor.M.FOLLOW, Survivor.M.STAY, Survivor.M.GOTO, Survivor.M.DOWN]:
				if party[id].is_up() and party[id].global_position.distance_to(p.global_position) < 26: saved.append(id)
				else: left.append(id)
		if not left.is_empty():
			var c: int = await main.menus.choose(", ".join(left.map(func(i): return NAMES[i])) + (" is" if left.size() == 1 else " are") + " still out there.", ["Wait", "Leave now"])
			if c == 0: continue
		_board(saved, left)
		return

func _chase() -> void:
	var n := 0
	while not over and p.alive and not p.cam_scripted:
		var act := w.infected.active()
		if act < w.infected.cap() + 6 and p.global_position.x > -200:
			for i in 4:
				var x := minf(p.global_position.x + randf_range(26, 44), 64)
				var z := put([T.WANDERER, T.WANDERER, T.RUNNER][n % 3], Vector3(x, 1, randf_range(-6, 6)), S.IDLE)
				n += 1
				z.horde = true
				z.target = p
				z.last_seen = p.global_position
				z.alert = 1.2
				z.st = S.CHASE
		for z in Game.infected.duplicate():
			if is_instance_valid(z) and z.global_position.x > p.global_position.x + 75: z.queue_free()
			elif is_instance_valid(z) and z.horde: z.alert = 1.0
		await wait(1.1)

func _too_late() -> void:
	p.alive = false
	p.torch_on = false
	Sfx.at("heli", w.spots.board, 10, 1.1, 60, 600)
	p.died.emit()

func _board(saved: Array, left: Array) -> void:
	clock_on = false
	hud.clock = -1
	p.god = true
	p.frozen = true
	if p.infection >= 75:
		await say("r5_6", "soldier")
		over = true
		p.cam_scripted = true
		hud.fade_out(3.0)
		await get_tree().create_timer(3.2).timeout
		if not is_inside_tree(): return
		Sfx.say("e_left" if "nia" in saved else "bc4")
		_end("left", "Left behind", "The infection had gone too far. The helicopter took off without you. You watched the lights go over the river.", saved, left)
		return
	await say("r5_5", "soldier")
	over = true
	p.cam_scripted = true
	hud.fade_out(2.5)
	await get_tree().create_timer(2.8).timeout
	if not is_inside_tree(): return
	if crowd: crowd.stop()
	var kind := "all" if saved.size() >= 4 else ("some" if saved.size() > 0 else "alone")
	Sfx.say("e_alone" if kind == "alone" or not "nia" in saved else "e_" + kind)
	var head: String = {all = "Everyone", some = "The empty seats", alone = "One survivor"}[kind]
	var body: String = {all = "At 05:40 the last helicopter left Westminster. You brought all of them.", some = "At 05:40 the last helicopter left Westminster. Some of the people you met were on board.", alone = "At 05:40 the last helicopter left Westminster. You were the only one who came."}[kind]
	_end(kind, head, body, saved, left)

func _end(kind: String, head: String, body: String, saved: Array, _left: Array) -> void:
	var rows := []
	for id in ["nia", "frank", "priya", "tom"]:
		var ok: bool = id in saved
		var why := "got out" if ok else ("died in London" if Game.flags.get("dead_" + id, false) else ("stayed behind" if party.has(id) or id == "frank" else "was never found"))
		rows.append([NAMES[id] + " " + why, Style.INK if ok else Style.DIM])
	rows.append(["%d infected killed in %d minutes" % [Game.stats.kills, int(Game.stats.time) / 60], Style.DIM])
	main.finish(kind, head, body, rows)

# ---------- other modes ----------
func _survival(loaded: bool) -> void:
	if not loaded:
		p.torch_has = true
		p.add("pipe")
		p.add("bandage", 2)
		p.add("water", 1)
		p.add("beans", 1)
		p.add("planks", 2)
		place(w.spots.safehouse, PI)
	_open_front(true)
	w.power(true)
	w.refs.gate_tun.set_open(true, true)
	hud.fade_in(2.0)
	var night := int(Game.stats.wave)
	hud.title_card("Endless survival", "Stay alive")
	Sfx.say("bc3")
	w.infected.director = true
	while true:
		w.set_preset(["day", "dusk"][night % 2])
		goal("Scavenge before dark")
		w.infected.spawn_hidden(10 + night, 25, 90, [0, 0, 0, 2])
		await _count(150, "Night in")
		night += 1
		Game.stats.wave = night
		w.set_preset("night" if night % 2 else "storm")
		hud.title_card("Night %d" % night, "They are coming")
		main.music.sting()
		goal("Survive until morning")
		var t := 0.0
		while over or t < 130.0:
			hud.info = "Morning in %d:%02d" % [int(130 - t) / 60, int(130 - t) % 60]
			if fmod(t, 9.0) < get_process_delta_time(): w.infected.spawn_hidden(mini(2 + night / 2, 6), 20, 45, [0, 0, 1] if night < 4 else [0, 1, 1, 4], true)
			t += get_process_delta_time()
			await tick()
		hud.info = ""
		hud.title_card("Morning", "You survived night %d" % night, 4)
		_restock()
		Game.save_game()

func _count(t: float, label: String) -> void:
	while over or t > 0:
		t -= get_process_delta_time()
		hud.info = "%s %d:%02d" % [label, int(maxf(t, 0)) / 60, int(maxf(t, 0)) % 60]
		await tick()
	hud.info = ""

func _restock() -> void:
	for c in w.get_tree().get_nodes_in_group("containers"):
		if c.searched and randf() < .6: c.searched = false; c.loot = [[["water", "beans", "crisps", "bandage", "battery", "planks", "ammo_pistol"].pick_random(), 1 + randi() % 3]]

func _horde() -> void:
	p.torch_has = true
	place(w.spots.pub, 0.0)
	p.add("cricket_bat")
	p.add("pistol", 13)
	p.add("ammo_pistol", 26)
	p.add("bandage", 2)
	p.add("planks", 6)
	_windows_setup()
	for id in ["frank", "nia"]: survivor(id, w.spots.frank + Vector3(0 if id == "frank" else 4, 0, -2), PI).post("h_idle")
	w.set_preset("night")
	hud.fade_in(1.6)
	hud.title_card("Horde", "Hold the Lamplighter")
	goal("Board the windows")
	await _count(25, "First wave in")
	var n := 0
	while true:
		n += 1
		Game.stats.wave = n
		hud.title_card("Wave %d" % n, "", 2.6)
		main.music.sting()
		goal("Hold the pub")
		var todo := 5 + n * 3
		while over or todo > 0 or _besiegers() > 0:
			if todo > 0 and _besiegers() < mini(8 + n, 22):
				var k := mini(todo, 3)
				attack_pub(k, [0, 0, 0, 1] if n < 3 else [0, 0, 1, 1, 4])
				todo -= k
			hud.info = "Wave %d. %d left" % [n, todo + _besiegers()]
			await wait(.5)
		p.add("ammo_pistol", 13)
		p.add("planks", 3)
		if n % 2 == 0: p.add("bandage", 2); p.add("ammo_shotgun", 6)
		if n % 3 == 0: p.add("m67", 1); p.add("medkit", 1)
		if n == 4: p.add("l85", 30); p.add("ammo_l85", 60)
		if n == 7: p.add("rpg", 1); p.add("ammo_rpg", 2)
		for id in party: if living(id): party[id].hp = Survivor.INFO[id].hp
		hud.toasts.append(["Supplies added", 3.0])
		goal("Repair the windows")
		await _count(22, "Next wave in")

func _explore(loaded: bool) -> void:
	if not loaded:
		p.torch_has = true
		p.add("pipe")
		p.add("bandage", 2)
		place(w.spots.street, PI / 2)
	_open_front(true)
	w.power(true)
	w.refs.gate_tun.set_open(true, true)
	w.set_preset("day")
	hud.fade_in(2.0)
	hud.title_card("Free exploration", "London, day 14")
	for q in [[146, 98, 0], [120, 94, 0], [130, 74, 0], [112, 3, 0], [80, 1, 0], [54, -40, 0], [26, -40, 0], [80, -58, 2], [190, -50, 0], [-60, 2, 0]]: put(q[2], Vector3(q[0], 0 if q[2] == 0 else -14, q[1]))
	w.infected.director = true
