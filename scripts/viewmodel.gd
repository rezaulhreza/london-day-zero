class_name ViewModel extends Node3D
## First-person arms with two-bone IK onto real weapon grips, plus procedural weapon motion.
var skel: Skeleton3D; var arms: Node3D; var wnode: Node3D; var parts := {}; var torch: Node3D; var wid := ""
var bone := {}; var rest := {}; var meshes := []
var p := Vector3.ZERO; var q := Quaternion.IDENTITY          # current weapon transform in camera space
var clip := []; var ct := 0.0; var clip_len := 0.0; var clip_on := false; var hitstop := 0.0
var sway := Vector2.ZERO; var bob := 0.0; var bob_amt := 0.0; var kick := 0.0; var kick_v := 0.0; var kick_r := 0.0; var land := 0.0
var aim := 0.0; var block := 0.0; var low := 1.0; var lower_to := 0.0; var push_t := -1.0; var grab := 0.0; var grab_on := false; var rel_t := -1.0; var rel_len := 1.0; var use_t := -1.0; var torch_on := false; var torch_up := 0.0; var sprint := 0.0; var cook := 0.0; var crouch := 0.0; var throw_t := -1.0
var lh := Transform3D(); var rh := Transform3D(); var lpose := "open"; var rpose := "open"; var fcur := {}; var shell_hidden := false; var tl_reload := 0.0
const EYE := Vector3(0, 1.685, .085)
# finger flexion in degrees: index1 index2 fingers1 fingers2 thumb1(flex, across) thumb2
const POSES := {
	grip = [72, 112, 74, 114, 22, 34, 34], trigger = [14, 26, 78, 116, 18, 30, 16], open = [6, 10, 8, 14, 0, 0, 5], relax = [26, 36, 34, 46, 8, 8, 14], flat = [2, 4, 2, 4, -6, -8, 0], cup = [52, 68, 54, 74, 14, 10, 20], fist = [86, 124, 88, 126, 26, 44, 44], pinch = [44, 52, 62, 78, 10, 12, 26]}
const THUMB := {pinch = Vector3(-.046, .098, .036), grip = Vector3(-.052, .098, .030), trigger = Vector3(-.040, .105, .045), cup = Vector3(-.055, .080, .060), fist = Vector3(-.050, .098, .012)}
# grips: [bar centre, thumb direction, finger direction, bar radius, pose]
const GR := {
	fists = {}, pipe = {r = [Vector3(0, 0, 0), Vector3(0, 1, .22), Vector3(.05, .1, -1), .017, "grip"]}, crowbar = {r = [Vector3(0, 0, 0), Vector3(0, 1, .22), Vector3(.05, .1, -1), .012, "grip"]},
	cricket_bat = {r = [Vector3(0, .0, 0), Vector3(0, 1, .25), Vector3(.1, .15, -1), .018, "grip"], l = [Vector3(0, -.098, 0), Vector3(0, 1, .25), Vector3(-.1, .15, -1), .018, "grip"]},
	fire_axe = {r = [Vector3(0, .02, 0), Vector3(0, 1, .25), Vector3(.1, .15, -1), .019, "grip"], l = [Vector3(0, -.20, .0), Vector3(0, 1, .25), Vector3(-.1, .15, -1), .019, "grip"]},
	pistol = {r = [Vector3(0, -.006, -.002), Vector3(-.10, 1, .22), Vector3(.10, -.22, -1), .012, "trigger"], l = [Vector3(0, -.022, -.014), Vector3(.10, 1, -.30), Vector3(.22, -.34, -1), .026, "cup"]},
	shotgun = {r = [Vector3(0, -.018, .006), Vector3(-.12, .95, -.38), Vector3(.10, -.40, -.92), .017, "trigger"], l = [Vector3(0, .008, -.36), Vector3(-.1, -.05, -1), Vector3(.95, .12, -.35), .026, "cup"]},
	l85 = {r = [Vector3(0, .030, -.006), Vector3(-.1, 1, .25), Vector3(.1, -.2, -1), .012, "trigger"], l = [Vector3(0, .055, -.24), Vector3(-.1, -.05, -1), Vector3(.95, .12, -.35), .031, "cup"]},
	rpg = {r = [Vector3(0, -.01, .0), Vector3(0, 1, .2), Vector3(.05, -.1, -1), .020, "trigger"], l = [Vector3(0, -.01, .235), Vector3(0, 1, .1), Vector3(.2, -.05, -1), .020, "grip"]},
	m67 = {r = [Vector3(0, -.020, 0), Vector3(-.2, 1, .1), Vector3(-.1, .3, -1), .030, "cup"]}, molotov = {r = [Vector3(-.015, -.015, 0), Vector3(0, 1, .2), Vector3(0, .1, -1), .035, "cup"]}}
# where each fingertip touches the weapon, in weapon space: index, other fingers, thumb
const TIPS := {
	pistol = {r = [Vector3(.004, .030, -.076), Vector3(-.022, -.012, -.022), Vector3(-.022, .050, -.030)], l = [Vector3(.030, .000, -.046), Vector3(.034, -.026, -.030), Vector3(-.024, .040, -.078)]},
	shotgun = {r = [Vector3(.004, -.034, -.074), Vector3(-.020, -.028, .004), Vector3(-.020, .026, -.012)], l = [Vector3(.034, .024, -.392), Vector3(.034, .022, -.350), Vector3(-.036, .026, -.405)]},
	l85 = {r = [Vector3(.004, .053, -.046), Vector3(-.018, .008, .0), Vector3(-.018, .062, -.012)], l = [Vector3(.034, .078, -.272), Vector3(.034, .076, -.230), Vector3(-.036, .082, -.285)]}}
const TIP_LEN := {index = .046, fingers = .048, thumb = .032}
# hold / aim: [position, shaft-or-up, forward-or-axis]
const HOLD := {
	fists = [Vector3(.2, -.5, -.3), Vector3(0, 1, 0), Vector3(0, 0, -1)], pipe = [Vector3(.235, -.255, -.40), Vector3(-.20, .93, -.42), Vector3(-.25, .3, -1)], crowbar = [Vector3(.235, -.245, -.40), Vector3(-.20, .93, -.42), Vector3(-.25, .3, -1)],
	cricket_bat = [Vector3(.17, -.27, -.40), Vector3(.16, .93, -.36), Vector3(-.55, .3, -1)], fire_axe = [Vector3(.12, -.24, -.38), Vector3(.34, .84, -.42), Vector3(-.55, .3, -1)],
	pistol = [Vector3(.10, -.175, -.40), Vector3(-.03, 1, .02), Vector3(-.03, .02, -1)], shotgun = [Vector3(.125, -.185, -.24), Vector3(-.06, 1, 0), Vector3(-.09, .05, -1)], l85 = [Vector3(.115, -.215, -.26), Vector3(-.05, 1, 0), Vector3(-.07, .03, -1)],
	rpg = [Vector3(.21, -.27, -.46), Vector3(-.05, 1, 0), Vector3(-.04, .02, -1)], m67 = [Vector3(.20, -.22, -.40), Vector3(0, 1, 0), Vector3(0, 0, -1)], molotov = [Vector3(.21, -.22, -.42), Vector3(-.1, 1, -.1), Vector3(0, 0, -1)]}
const AIM := {pistol = [Vector3(0, -.0665, -.40), Vector3(0, 1, 0), Vector3(0, 0, -1)], shotgun = [Vector3(0, -.074, -.36), Vector3(0, 1, 0), Vector3(0, 0, -1)], l85 = [Vector3(0, -.165, -.22), Vector3(0, 1, 0), Vector3(0, 0, -1)], rpg = [Vector3(.115, -.20, -.44), Vector3(0, 1, 0), Vector3(0, 0, -1)]}

func _ready() -> void:
	var d := Chars.make("player"); arms = d.root; skel = d.skel; add_child(arms); d.anim.active = false
	arms.rotation.y = PI; arms.position = Vector3(0, -EYE.y, EYE.z + .02)
	var sh: Shader = load("res://shaders/char_vm.gdshader")
	for m: MeshInstance3D in d.meshes:
		m.visible = m.name.begins_with("arms"); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 2.0
		if m.visible:
			for i in m.mesh.get_surface_count(): var mt: ShaderMaterial = m.get_surface_override_material(i).duplicate(); mt.shader = sh; m.set_surface_override_material(i, mt)
			meshes.append(m)
	for i in skel.get_bone_count(): bone[skel.get_bone_name(i)] = i; rest[i] = skel.get_bone_global_rest(i)
	torch = _model("torch"); add_child(torch); torch.visible = false
	for n in [self, arms, torch]: n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _model(id: String) -> Node3D:
	var n: Node3D = Items.weapon_scene(id)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 1.0
		for i in m.mesh.get_surface_count():
			var mt: BaseMaterial3D = m.mesh.surface_get_material(i).duplicate(); mt.use_z_clip_scale = true; mt.z_clip_scale = .35
			if mt.resource_name == "torch_glass": mt.emission_enabled = true; mt.emission = Color(1, .93, .8); mt.emission_energy_multiplier = 0
			m.set_surface_override_material(i, mt)
	return n

func equip(id: String) -> void:
	if wnode: wnode.queue_free(); wnode = null
	wid = id; parts = {}; clip_on = false; rel_t = -1; low = 1.0
	if id != "fists":
		wnode = _model(id); add_child(wnode); wnode.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for m in wnode.find_children("*", "MeshInstance3D", true, false): parts[String(m.name)] = m
func muzzle() -> Vector3: return global_transform * (Transform3D(Basis(q), p) * Vector3(0, .05, {pistol = -.2, shotgun = -.72, l85 = -.5, rpg = -.35}.get(wid, -.3)))
func tip(len := .6) -> Vector3: return global_transform * (Transform3D(Basis(q), p) * Vector3(0, len, 0))

static func frame(up: Vector3, fwd: Vector3) -> Quaternion:
	var y := up.normalized(); var x := y.cross(-fwd).normalized(); return Basis(x, y, x.cross(y)).get_rotation_quaternion()
## Attack clips: [time, position, shaft, swing axis]; the edge always leads the motion.
static func _k(t: float, pos: Vector3, shaft: Vector3, axis: Vector3) -> Array: return [t, pos, frame(shaft, axis.cross(shaft))]
func swing(kind: String, w: Dictionary) -> void:
	var a: float = w.wind; var b: float = a + w.hit; var c: float = b + w.rec; var h: Array = HOLD[wid]; var u := Vector3(0, 1, 0)
	var home := [0.0, h[0], frame(h[1], h[2])]
	match kind:
		"right": var ax := Vector3(-.25, 1, .1); clip = [home, _k(a, Vector3(.33, -.12, -.27), Vector3(.86, .42, .22), ax), _k((a + b) * .5, Vector3(.16, -.13, -.46), Vector3(.30, .10, -1), ax), _k(b, Vector3(-.10, -.20, -.42), Vector3(-.86, -.22, -.42), ax), _k(b + .09, Vector3(-.17, -.26, -.33), Vector3(-.92, -.30, .12), ax), [c, h[0], frame(h[1], h[2])]]
		"left": var ax := Vector3(-.2, -1, -.1); clip = [home, _k(a, Vector3(-.16, -.12, -.30), Vector3(-.86, .44, .14), ax), _k((a + b) * .5, Vector3(.0, -.13, -.46), Vector3(-.26, .10, -1), ax), _k(b, Vector3(.24, -.20, -.42), Vector3(.84, -.2, -.44), ax), _k(b + .09, Vector3(.33, -.27, -.32), Vector3(.93, -.26, .1), ax), [c, h[0], frame(h[1], h[2])]]
		"over": var ax := Vector3(-1, 0, -.12); clip = [home, _k(a, Vector3(.17, .06, -.27), Vector3(.18, .82, .56), ax), _k((a + b) * .5, Vector3(.10, .02, -.45), Vector3(.03, .42, -1), ax), _k(b, Vector3(.05, -.26, -.44), Vector3(-.08, -.42, -1), ax), _k(b + .12, Vector3(.04, -.34, -.38), Vector3(-.12, -.75, -.72), ax), [c, h[0], frame(h[1], h[2])]]
		"punch_r", "punch_l": clip = [[0.0, Vector3.ZERO, Quaternion.IDENTITY], [c, Vector3.ZERO, Quaternion.IDENTITY]]
	set_meta("punch", kind); ct = 0; clip_len = c; clip_on = true
func bounce() -> void: ## weapon stopped by a solid surface
	if clip_on and clip.size() > 4: clip = [[0.0, p, q], [.10, p + Vector3(.05, .05, .10), q.slerp(clip[1][2], .35)], [.42, HOLD[wid][0], frame(HOLD[wid][1], HOLD[wid][2])]]; ct = 0; clip_len = .42
func recoil(k: float) -> void: kick_v += k * 1.35; kick_r += randf_range(-.5, .5) * k
func reload(t: float) -> void: rel_t = 0; rel_len = t

func update(dt: float, look: Vector2, speed: float) -> void:
	hitstop = maxf(0, hitstop - dt); var sdt := dt * (.06 if hitstop > 0 else 1.0)
	var h: Array = HOLD[wid]; var tp: Vector3 = h[0]; var tq := frame(h[1], h[2])
	low = move_toward(low, lower_to, dt * 3.6)
	if AIM.has(wid): var a: Array = AIM[wid]; var s := smoothstep(0., 1., aim); tp = tp.lerp(a[0], s); tq = tq.slerp(frame(a[1], a[2]), s)
	elif block > 0 and wid != "fists": var s := smoothstep(0., 1., block); tp = tp.lerp(Vector3(.20, -.13, -.38), s); tq = tq.slerp(frame(Vector3(-.92, .38, -.12), Vector3(.1, .4, -1)), s)
	if sprint > 0 and not clip_on: var s := smoothstep(0., 1., sprint) * (1 - aim); tp += Vector3(-.02, -.07, .05) * s; tq = tq.slerp(tq * Quaternion(Vector3(1, .35, 0).normalized(), .55 if AIM.has(wid) else -.22), s)
	if clip_on:
		ct += sdt
		if ct >= clip_len: clip_on = false
		elif wid != "fists":
			var i := 0
			while i < clip.size() - 2 and ct > clip[i + 1][0]: i += 1
			var u := clampf((ct - clip[i][0]) / maxf(.001, clip[i + 1][0] - clip[i][0]), 0, 1); u = smoothstep(0., 1., u) if i == 0 or i == clip.size() - 2 else u
			tp = (clip[i][1] as Vector3).lerp(clip[i + 1][1], u); tq = (clip[i][2] as Quaternion).slerp(clip[i + 1][2], u)
	if throw_t >= 0:
		throw_t += dt
		var u := throw_t / .34
		tp = tp.lerp(Vector3(.26, .10, -.12), clampf(u * 2.2, 0, 1)).lerp(Vector3(.10, .0, -.62), smoothstep(.5, .8, u))
		if throw_t > .6: throw_t = -1
	elif cook > 0: tp = tp.lerp(Vector3(.26, .06, -.18), cook)
	if rel_t >= 0:
		rel_t += dt; var u := rel_t / rel_len; var k := smoothstep(0., .15, u) * (1 - smoothstep(.85, 1., u)); tp += (Vector3(-.03, .045, .02) if wid != "shotgun" else Vector3(-.03, .035, -.13)) * k; tq = tq * Quaternion(Vector3(.35, 0, .55).normalized(), .55 * k) if wid != "shotgun" else tq * Quaternion(Vector3(1, .2, .3).normalized(), .40 * k)
		if u >= 1: rel_t = -1
	# secondary motion
	sway = sway.lerp((look * .9).limit_length(9), 1 - exp(-9 * dt)); var am := 1 - aim * .8
	for i in ceili(dt * 60.0):
		var ds := minf(1.0 / 60.0, dt - i / 60.0)
		kick_v += (-kick * 190 - kick_v * 19) * ds
		kick += kick_v * ds
	kick_r = lerpf(kick_r, 0, 1 - exp(-12 * dt)); land = lerpf(land, 0, 1 - exp(-7 * dt))
	bob_amt = lerpf(bob_amt, clampf(speed / 3.0, 0, 1.6), 1 - exp(-6 * dt)); var tm := Time.get_ticks_msec() * .001
	tp += Vector3(-sway.x * .0032, sway.y * .0032, 0) * am + Vector3(sin(bob) * .013, -absf(cos(bob)) * .015, 0) * bob_amt * am + Vector3(sin(tm * .9) * .0016, sin(tm * 1.7) * .0030, 0) * (1 - aim * .55) + Vector3(0, kick * .10 - land * .06, kick * .42)
	tp += Vector3(.05, -.42, .10) * smoothstep(0., 1., low) + Vector3(0, -.45, .1) * grab
	tq = Quaternion(Vector3.RIGHT, kick * .95 + sway.y * .006 * am - low * .5) * Quaternion(Vector3.UP, sway.x * .008 * am + kick_r * .02) * Quaternion(Vector3.BACK, sway.x * .010 * am + sin(bob) * .012 * bob_amt) * tq
	p = p.lerp(tp, 1 - exp(-(34 if clip_on else 20) * dt)) if hitstop <= 0 else p; q = q.slerp(tq, 1 - exp(-(34 if clip_on else 20) * dt)) if hitstop <= 0 else q
	if wnode: wnode.transform = Transform3D(Basis(q), p); wnode.visible = low < .98 and grab < .9 and not (throw_t > .22)
	_hands(dt)

func _grip(T: Transform3D, g: Array, side: float) -> Transform3D:
	var z: Vector3 = (g[1] as Vector3).normalized(); var x := (g[2] as Vector3).cross(z).normalized(); var b := Basis(x, z.cross(x), z)
	return T * Transform3D(b, g[0] - b * Vector3(-side * (g[3] + .016), .078, .004))
static func hand(pos: Vector3, thumb: Vector3, fingers: Vector3) -> Transform3D:
	var z := thumb.normalized(); var x := fingers.cross(z).normalized(); return Transform3D(Basis(x, z.cross(x), z), pos)
func _hands(dt: float) -> void:
	var T := Transform3D(Basis(q), p); var g: Dictionary = GR[wid]; var tl: Transform3D; var tr: Transform3D; var pl := "relax"; var pr := "relax"; var tm := Time.get_ticks_msec() * .001
	var idle := Vector3(sin(bob) * .02 * bob_amt, -absf(cos(bob)) * .02 * bob_amt + sin(tm * 1.7) * .003, 0)
	if g.has("r"): tr = _grip(T, g.r, 1.0); pr = g.r[4]
	else: tr = hand(Vector3(.22, -.36 - low * .1, -.24) + idle, Vector3(-.5, .75, -.2), Vector3(-.15, .35, -1)); pr = "fist" if clip_on or block > 0 or aim > 0 else "relax"
	if g.has("l"): tl = _grip(T, g.l, -1.0); pl = g.l[4]
	else: tl = hand(Vector3(-.24, -.40, -.22) - idle * Vector3(1, -1, 1), Vector3(.5, .75, -.2), Vector3(.15, .35, -1)); pl = "relax"
	torch_up = move_toward(torch_up, 1.0 if torch_on and not g.has("l") and push_t < 0 and not grab_on and rel_t < 0 and use_t < 0 else 0.0, dt * 4.0)
	torch.visible = torch_up > .02
	if torch.visible:
		var tt := Transform3D(Basis.from_euler(Vector3(.03 - sway.y * .006, sway.x * .008 - .02, 0)), Vector3(-.205, -.205 - (1 - smoothstep(0., 1., torch_up)) * .35, -.40) + idle * .6 + Vector3(-sway.x * .003, sway.y * .003, 0))
		torch.transform = tt; tl = _grip(tt, [Vector3(0, 0, .02), Vector3(-.12, -.10, -1), Vector3(.80, .35, -.62), .0165, "grip"], -1.0); pl = "grip"
	if wid == "fists":
		if block > .01: var s := smoothstep(0., 1., block); tr = tr.interpolate_with(hand(Vector3(.13, -.10, -.33), Vector3(-.75, .55, .2), Vector3(-.35, .9, -.35)), s); tl = tl.interpolate_with(hand(Vector3(-.13, -.10, -.33), Vector3(.75, .55, .2), Vector3(.35, .9, -.35)), s); pl = "fist"; pr = "fist"
		if clip_on:
			var k := clampf(ct / (clip_len * .42), 0, 1); var o := sin(minf(k, 1.0) * PI * .5) * (1 - smoothstep(.42, 1., ct / clip_len)); var r := String(get_meta("punch", "")) == "punch_r"
			var ht := hand(Vector3(.05 if r else -.05, -.12, -.62), Vector3(-1 if r else 1, .35, 0), Vector3(-.08 if r else .08, .06, -1))
			if r: tr = tr.interpolate_with(ht, o); pr = "fist"
			else: tl = tl.interpolate_with(ht, o); pl = "fist"
	if push_t >= 0:
		push_t += dt; var u := push_t / .42; var o := smoothstep(0., .28, u) * (1 - smoothstep(.45, 1., u)); tl = tl.interpolate_with(hand(Vector3(-.13, -.16, -.56), Vector3(1, .25, 0), Vector3(.1, 1, -.25)), o); pl = "flat"
		if wid == "fists": tr = tr.interpolate_with(hand(Vector3(.13, -.16, -.56), Vector3(-1, .25, 0), Vector3(-.1, 1, -.25)), o); pr = "flat"
		if u >= 1: push_t = -1
	grab = move_toward(grab, 1.0 if grab_on else 0.0, dt * 6)
	if grab > 0:
		var j := Vector3(sin(tm * 23), sin(tm * 19 + 1), sin(tm * 27)) * .009; tl = tl.interpolate_with(hand(Vector3(-.15, -.17, -.43) + j, Vector3(1, .3, 0), Vector3(.1, .95, -.4)), grab); tr = tr.interpolate_with(hand(Vector3(.15, -.15, -.43) - j, Vector3(-1, .3, 0), Vector3(-.1, .95, -.4)), grab); pl = "cup"; pr = "cup"
	if rel_t >= 0:
		var u := rel_t / rel_len; var mg := Vector3(0, -.10, .02) if wid == "pistol" else (Vector3(0, -.06, .13) if wid == "l85" else (Vector3(0, .06, -.14) if wid == "shotgun" else Vector3(0, .1, -.45)))
		var o := smoothstep(.12, .22, u) * (1 - smoothstep(.80, .92, u)); var dn := smoothstep(.26, .40, u) * (1 - smoothstep(.46, .62, u)); var at := T * mg
		if wid == "shotgun": dn = 1 - smoothstep(.46, .62, u) # straight to the pocket, then back with the cartridges
		tl = tl.interpolate_with(hand(at + (Vector3(-.05, -.09, .02) if wid != "shotgun" else Vector3(-.125, .020, .075)).lerp(Vector3(-.16, -.42, .2), dn), Vector3(.55, .5, -.6) if wid != "shotgun" else Vector3(.45, .75, .45), Vector3(.5, .85, -.1) if wid != "shotgun" else Vector3(.86, -.12, -.50)), o); pl = "cup" if wid != "shotgun" else "pinch"
		tl_reload = o
		if wid == "shotgun": _held_shells(u > .40 and u < .66)
		if parts.has("mag"): parts.mag.visible = not (u > .24 and u < .5); parts.mag.position = Vector3(0, -.28 * clampf((u - .16) / .08, 0, 1), .05) if u < .3 else Vector3(0, -.22 * (1 - smoothstep(.5, .68, u)), .03 * (1 - smoothstep(.5, .68, u)))
		if parts.has("barrels"): parts.barrels.rotation.x = -.62 * smoothstep(.10, .22, u) * (1 - smoothstep(.78, .86, u))
		if parts.has("rocket"): parts.rocket.visible = u > .45; parts.rocket.position = Vector3(0, 0, -.5 * (1 - smoothstep(.5, .75, u)))
	else:
		_held_shells(false)
		if parts.has("mag"): parts.mag.position = Vector3.ZERO; parts.mag.visible = true
		if parts.has("barrels"): parts.barrels.rotation.x = 0.0
		if parts.has("rocket"): parts.rocket.visible = not shell_hidden; parts.rocket.position = Vector3.ZERO
	if use_t >= 0:
		use_t += dt; var o := smoothstep(0., .25, use_t) * (1 - smoothstep(.9, 1.15, use_t)); var c := use_t * 9; tl = tl.interpolate_with(hand(Vector3(-.06, -.2, -.34), Vector3(.2, .8, .3), Vector3(1, .1, -.3)), o); tr = tr.interpolate_with(hand(Vector3(.05 + cos(c) * .04, -.19 + sin(c) * .05, -.31), Vector3(-.4, .6, .4), Vector3(-1, .1, -.3)), o * (1.0 if wid == "fists" else 0.0)); if use_t > 1.15: use_t = -1
	var k := 1 - exp(-26 * dt); if g.has("l") and rel_t < 0 and push_t < 0: k = 1
	lh = lh.interpolate_with(tl, k); rh = tr if g.has("r") else rh.interpolate_with(tr, 1 - exp(-26 * dt))
	if shells and shells.visible: shells.transform = lh * Transform3D(Basis.IDENTITY, Vector3(.050, .150, .052))
	_arm("l", lh, 1.0); _arm("r", rh, -1.0); _fingers("l", pl, dt); _fingers("r", pr, dt)
	var tips: Dictionary = TIPS.get(wid, {}); var free := rel_t >= 0 or push_t >= 0 or use_t >= 0 or grab > .01
	_contact("r", tips, g.get("r", []), rh.affine_inverse() * T, grab < .01 and g.has("r"), dt)
	if rel_t >= 0 and wid == "shotgun" and tl_reload > .01:
		for q in [["index", Vector3(.040, .150, .046)], ["fingers", Vector3(.052, .132, .004)], ["thumb", Vector3(.036, .122, .060)]]: _reach(q[0], "l", q[1], tl_reload)
	_contact("l", tips, [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, .0165, "grip"] if torch.visible else g.get("l", []), lh.affine_inverse() * T, not free and (g.has("l") or torch.visible), dt)

## Two cartridges between the finger and thumb while the shotgun is open.
var shells: Node3D
func _held_shells(on: bool) -> void:
	if not shells:
		if not on: return
		shells = Node3D.new()
		add_child(shells)
		for i in 2:
			for q in [["#7d1712", .0098, .048, .012, .45, 0.0], ["#b08a3c", .0104, .016, -.020, .3, .9]]:
				var c := CylinderMesh.new()
				c.top_radius = q[1]; c.bottom_radius = q[1]; c.height = q[2]; c.radial_segments = 20
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(q[0]); m.roughness = q[4]; m.metallic = q[5]
				c.material = m
				var n := MeshInstance3D.new()
				n.mesh = c
				n.position = Vector3(0, q[3], (i - .5) * .021)
				n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
				shells.add_child(n)
	shells.visible = on

func _arm(s: String, target_cam: Transform3D, sx: float) -> void:
	var inv := arms.transform.affine_inverse(); var tg := inv * target_cam; var ua: int = bone["upperarm_" + s]; var la: int = bone["lowerarm_" + s]; var ha: int = bone["hand_" + s]
	var A: Vector3 = rest[ua].origin; var L1: float = (rest[la].origin - A).length(); var L2: float = (rest[ha].origin - rest[la].origin).length(); var C := tg.origin; var d := C - A; var D := d.length()
	if D > (L1 + L2) * .995: A += d.normalized() * (D - (L1 + L2) * .995); d = C - A; D = d.length() # let the shoulder roll forward
	D = clampf(D, absf(L1 - L2) + .02, (L1 + L2) * .995); var n := d.normalized(); var pole := Vector3(sx * .55, -1, -.25); pole = (pole - n * pole.dot(n)).normalized()
	var ca := (L1 * L1 + D * D - L2 * L2) / (2 * L1 * D); var E := A + n * L1 * ca + pole * L1 * sqrt(maxf(0, 1 - ca * ca))
	var bend := (E - A).cross(C - E).normalized() # hinge axis
	var ru: Transform3D = rest[ua]; var rl: Transform3D = rest[la]; var rhand: Transform3D = rest[ha]
	var rb := (rl.origin - ru.origin).cross(rhand.origin - rl.origin).normalized()
	var ub := _map(ru.basis, (rl.origin - ru.origin).normalized(), rb, (E - A).normalized(), bend); var lb := _map(rl.basis, (rhand.origin - rl.origin).normalized(), rb, (C - E).normalized(), bend)
	# share the wrist twist with the forearm so the skin does not collapse
	var want := (tg.basis.orthonormalized() * (rl.basis.orthonormalized().inverse() * rhand.basis.orthonormalized()).inverse()).get_rotation_quaternion(); var cur := lb.get_rotation_quaternion(); var dq := want * cur.inverse(); if dq.w < 0: dq = -dq
	var ax := (C - E).normalized(); var tw := 2.0 * atan2(Vector3(dq.x, dq.y, dq.z).dot(ax), dq.w); lb = Basis(ax, clampf(tw * .62, -1.5, 1.5)) * lb
	var par: Transform3D = rest[skel.get_bone_parent(ua)]; var pb := par.basis.orthonormalized()
	skel.set_bone_pose_position(ua, par.affine_inverse() * A); skel.set_bone_pose_rotation(ua, (pb.inverse() * ub).get_rotation_quaternion()); skel.set_bone_pose_rotation(la, (ub.inverse() * lb).get_rotation_quaternion()); skel.set_bone_pose_rotation(ha, (lb.inverse() * tg.basis.orthonormalized()).get_rotation_quaternion())
static func _map(b: Basis, d0: Vector3, h0: Vector3, d1: Vector3, h1: Vector3) -> Basis:
	return (Basis(h1, d1, h1.cross(d1)) * Basis(h0, d0, h0.cross(d0)).inverse() * b).orthonormalized()
func _fingers(s: String, pose: String, dt: float) -> void:
	var t: Array = POSES[pose]; if not fcur.has(s): fcur[s] = t.duplicate()
	var c: Array = fcur[s]; var k := 1 - exp(-18 * dt); var sg := 1.0 if s == "r" else -1.0
	for i in 7: c[i] = lerpf(c[i], t[i], k)
	var j := 0
	for b in ["index_01_", "index_02_", "fingers_01_", "fingers_02_"]: _bend(b + s, Vector3.BACK, sg * deg_to_rad(c[j])); j += 1
	_bend("thumb_02_" + s, Vector3.BACK, sg * deg_to_rad(c[6])); var ti: int = bone["thumb_01_" + s]; var hi: int = bone["hand_" + s]; var tr0 := skel.get_bone_rest(ti); var cur := Quaternion.IDENTITY
	if THUMB.has(pose): # swing the thumb so that its tip closes over the grip
		var tgt: Vector3 = THUMB[pose] * Vector3(sg, 1, 1); var tip0: Vector3 = tr0.origin + (tr0.basis.y * rest[bone["thumb_02_" + s]].origin.distance_to(rest[ti].origin) + tr0.basis.y * .03); var a := (tip0 - tr0.origin).normalized(); var b := (tgt - tr0.origin).normalized(); var ax := a.cross(b)
		if ax.length() > .01: cur = Quaternion(ax.normalized(), minf(a.angle_to(b), 1.05))
	var key := "t" + s; var pq: Quaternion = fcur.get(key, cur); pq = pq.slerp(cur, k); fcur[key] = pq; skel.set_bone_pose_rotation(ti, (Basis(pq) * tr0.basis.orthonormalized()).get_rotation_quaternion())
## Closes each finger on its contact point. The joints only bend the way a finger bends.
func _contact(s: String, tips: Dictionary, bar: Array, to_hand: Transform3D, on: bool, dt: float) -> void:
	var key := "ik" + s
	var w: float = move_toward(fcur.get(key, 0.0), 1.0 if on and (tips.has(s) or bar.size() > 0) else 0.0, dt * 7.0)
	fcur[key] = w
	if w <= 0.0: return
	var names := ["index", "fingers", "thumb"]
	var pts := []
	if tips.has(s): for q in tips[s]: pts.append(to_hand * (q as Vector3))
	elif bar.size() > 0: pts = _wrap(bar[3], 1.0 if s == "r" else -1.0, bar[4] == "trigger")
	for i in pts.size(): if pts[i] != null: _reach(names[i], s, pts[i], smoothstep(0.0, 1.0, w))
## Contact points for a round handle in the palm: fingers go round the front, the thumb closes from behind over them.
func _wrap(r: float, side: float, trigger: bool) -> Array:
	var c := Vector3(-side * (r + .016), .078, .0)
	var a := clampf(.088 / (r + .009), 1.8, 3.55)
	var b := clampf(.088 / (r + .014), 1.1, 2.75)
	var f := c + Vector3(side * cos(a), sin(a), 0) * (r + .009)
	var th := c + Vector3(side * cos(b), -sin(b), 0) * (r + .019) + Vector3(0, .012, .047)
	return [null if trigger else f + Vector3(0, 0, .040), f, th]
func _reach(n: String, s: String, target: Vector3, w: float) -> void:
	var i1: int = bone[n + "_01_" + s]; var i2: int = bone[n + "_02_" + s]
	var r1 := skel.get_bone_rest(i1); var r2 := skel.get_bone_rest(i2)
	var b1 := r1.basis.orthonormalized(); var b2 := b1 * r2.basis.orthonormalized()
	var l1 := r2.origin.length(); var l2: float = TIP_LEN[n]
	var hinge := b1.z * (1.0 if s == "r" else -1.0)
	var d := target - r1.origin
	var dist := clampf(d.length(), absf(l1 - l2) + .006, (l1 + l2) * .995)
	var dir := d.normalized()
	var ax := (hinge - dir * hinge.dot(dir)).normalized()
	var a := acos(clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0))
	var d1 := dir.rotated(ax, -a)
	var d2 := (dir * dist - d1 * l1).normalized()
	var m1 := _map(b1, b1.y, hinge, d1, ax)
	var h2 := (hinge - b2.y * hinge.dot(b2.y)).normalized()
	var m2 := _map(b2, b2.y, h2, d2, ax)
	skel.set_bone_pose_rotation(i1, skel.get_bone_pose_rotation(i1).slerp(m1.get_rotation_quaternion(), w))
	skel.set_bone_pose_rotation(i2, skel.get_bone_pose_rotation(i2).slerp((m1.inverse() * m2).get_rotation_quaternion(), w))
func _bend(b: String, ax: Vector3, a: float) -> void:
	var i: int = bone[b]; skel.set_bone_pose_rotation(i, skel.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(ax, a))
