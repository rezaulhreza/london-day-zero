class_name Interiors
## Accessible interiors: Albany Mansions, Fairway supermarket, The Lamplighter, viaduct safehouse, Marsh Gate station, tunnel and car park.
const FL := 3.2
static func room(k: Kit, x0: float, z0: float, x1: float, z1: float, y: float, h: float, fl: String, ce := "i_ceil", fsolid := true) -> void:
	k.floor_(fl, x0, z0, x1, z1, y, .22, fsolid); k.ceil_(ce, x0, z0, x1, z1, y + h)
## partition from (x0,z0) to (x1,z1), centred on the line, both faces, with real openings
static func part(k: Kit, a: Vector3, b: Vector3, h: float, ops: Array, ma: String, mb: String, t := .12) -> void: var d := (b - a).normalized(); var n := d.cross(Vector3.UP); k.wall(a + n * t * .5, d, a.distance_to(b), h, t, ops, ma, mb)
static func door(w: Node3D, p: Vector3, yaw: float, o := {}) -> Door:
	var d := Door.new(); for q in o: d.set(q, o[q])
	w.add_child(d); d.position = p; d.rotation.y = yaw; return d
static func frame_(k: Kit, p: Vector3, d: Vector3, w: float, h: float, t := .12, m := "door", tint := Color(.9, .88, .82)) -> void:
	## architrave both sides
	var n := d.cross(Vector3.UP); for s in [1.0, -1.0]: var o = p + n * t * .5 * s; var dd: Vector3 = d * s; var o0 = o if s > 0 else o + d * w; k.obox(m, o0 - dd * .09, dd, n * s, .09, h + .09, .022, 0, tint); k.obox(m, o0 + dd * w, dd, n * s, .09, h + .09, .022, 0, tint); k.obox(m, o0 + Vector3(0, h, 0), dd, n * s, w, .09, .022, 0, tint)
static func skirting(k: Kit, a: Vector3, b: Vector3, m := "door") -> void: k.obox(m, a, (b - a).normalized(), (b - a).normalized().cross(Vector3.UP), a.distance_to(b), .13, .018, 0, Color(.85, .83, .78))
static func glass(w: Node3D, p: Vector3, yaw: float, s: Vector2, hits := 1.0) -> void: var g := Usables.Glass.new(); g.setup(s, hits); w.add_child(g); g.position = p; g.rotation.y = yaw
static func sash(k: Kit, p: Vector3, d: Vector3, w: float, h: float, m := "white") -> void:
	## real sash window frame centred at p
	var n := d.cross(Vector3.UP); var o := p - d * w * .5 - Vector3(0, h * .5, 0)
	for e in [[0, 0, .06, h], [w - .06, 0, .06, h], [0, 0, w, .08], [0, h - .06, w, .06], [0, h * .5 - .02, w, .045], [w * .5 - .012, 0, .024, h]]: k.obox(m, o + d * e[0] + Vector3(0, e[1], 0), d, n, e[2], e[3], .03, .03)
static func box_light(w: Node3D, p: Vector3, c: Color, e: float, r: float, sh := false) -> OmniLight3D: var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = r; l.shadow_enabled = sh; l.distance_fade_enabled = true; l.distance_fade_begin = 38; l.distance_fade_length = 10; l.distance_fade_shadow = 22; w.add_child(l); l.position = p; return l
static func strip(w: Node3D, k: Kit, p: Vector3, yaw: float, on := true, e := 1.6) -> OmniLight3D:
	## fluorescent fitting
	var t := k.xf; k.xf = t * Transform3D(Basis(Vector3.UP, yaw), p); k.box("#b9bcb8:.5", Vector3(-.62, -.05, -.09), Vector3(1.24, .05, .18), 59, false); k.xf = t; var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1.16, .035, .05); m.mesh = b; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.8, .85, .82); mt.emission_enabled = true; mt.emission = Color(.82, .95, .90); mt.emission_energy_multiplier = 3.0 if on else 0.0; m.material_override = mt; m.position = p - Vector3(0, .068, 0); m.rotation.y = yaw; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.add_child(m); var l := box_light(w, p - Vector3(0, .35, 0), Color(.80, .95, .90), e if on else 0.0, 8); l.set_meta("tube", mt); l.set_meta("e", e); l.visible = on; return l
static func box3(w: Node3D, n: String, p: Vector3, yaw: float, title: String, loot: Array, id := "") -> Usables.Container3:
	var c := Usables.Container3.new(); c.title = title; c.loot = loot; c.id = id if id else "c%d_%d_%d" % [int(p.x * 10), int(p.y * 10), int(p.z * 10)]; var k := Kit.new(); var d := k.dim(n); k.free(); var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(d[2][0], d[2][1], d[2][2]); cs.shape = b; cs.position = Vector3(d[1][0], d[1][1], d[1][2]) + b.size * .5; c.top = minf(b.size.y * .75, 1.2); c.add_child(cs); c.collision_layer = 1; c.collision_mask = 0; c.set_meta("surf", "wood"); c.add_child(Kit.scene(n).instantiate()); w.add_child(c); c.position = p; c.rotation.y = yaw; c.add_to_group("nav"); return c
const MODELS := {bandage = "medical_tape", medkit = "medical_box_0", beans = "long_life_food_0", crisps = "long_life_food_2", water = "plastic_bottle_gallon", planks = "wooden_crate_01_2", radio = "vintage_radio_transceiver"}
const SCALES := {bandage = 1.8, radio = .38, medkit = .7}
## The world model of an item: also used for the inventory icons.
static func model_of(item: String) -> Node3D:
	if Items.W.has(item) or item == "torch": return Items.weapon_scene(item)
	if item == "ammo_l85" or item == "ammo_rpg":
		var g := Items.weapon_scene("l85" if item == "ammo_l85" else "rpg")
		var part: Node3D = g.find_child("mag" if item == "ammo_l85" else "rocket", true, false)
		part.owner = null
		part.get_parent().remove_child(part)
		for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, null)
		g.free()
		var c := Node3D.new()
		c.add_child(part)
		part.transform = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO)
		var bb: AABB = part.transform * part.get_aabb()
		part.position = Vector3(-bb.get_center().x, -bb.position.y, -bb.get_center().z)
		return c
	if not MODELS.has(item): return _small(item)
	var m: Node3D = Kit.scene(MODELS[item]).instantiate()
	m.scale = Vector3.ONE * SCALES.get(item, 1.0)
	if item == "medkit":
		var lid: Node3D = Kit.scene("medical_box_4").instantiate()
		lid.position.y = .066
		m.add_child(lid)
	return m
## Printed carton: the label is on the front, back and top.
static func _carton(k: Kit, img: String, side: String, s: Vector3, open := false) -> void:
	var a := Vector3(-s.x, 0, -s.z) * .5
	var b := Vector3(s.x, 0, -s.z) * .5
	var c := Vector3(s.x, 0, s.z) * .5
	var d := Vector3(-s.x, 0, s.z) * .5
	var h := Vector3(0, s.y, 0)
	var full := Rect2(0, 0, 1, 1)
	k.quad(img, d, c, c + h, d + h, full)
	k.quad(img, b, a, a + h, b + h, full)
	k.quad(side, c, b, b + h, c + h)
	k.quad(side, a, d, d + h, a + h)
	if not open: k.quad(img, d + h, c + h, b + h, a + h, full)
	else:
		var n := Vector3(0, s.y * .72, 0)
		k.quad(side, d + n, c + n, b + n, a + n)
		k.quad(side, a, b, b + h, a + h)
		k.quad(side, c, d, d + h, c + h)
		k.quad(side, b, c, c + h, b + h)
		k.quad(side, d, a, a + h, d + h)
## Items with no scanned model, built to real sizes.
static func _small(item: String) -> Node3D:
	var k := Kit.new()
	k.nocol = true
	match item:
		"fuse":
			k.lathe("#d9d4c6:.35", Vector3(0, .05, 0), [[.0, 0], [.034, 0], [.034, .15], [.0, .15]], 20, false)
			for y in [.025, .19]: k.lathe("#b08a4a:.3:.9", Vector3(0, y, 0), [[.0, 0], [.038, .002], [.038, .034], [.0, .036]], 20, false)
			for y in [-.02, .22]: k.box("#b08a4a:.35:.9", Vector3(-.011, y, -.003), Vector3(.022, .05, .006), 63, false)
		"battery":
			for i in 2:
				var p := Vector3(-.019 + i * .038, 0, i * .006)
				for s in 24:
					var u0 := s / 24.0
					var u1 := (s + 1) / 24.0
					var q0 := Vector3(cos(TAU * u0), 0, sin(TAU * u0)) * .0168
					var q1 := Vector3(cos(TAU * u1), 0, sin(TAU * u1)) * .0168
					var h := Vector3(0, .056, 0)
					k.quad("#18181a:.35" if u0 < .6 else "#a9682c:.3:.8", p + q1, p + q0, p + q0 + h, p + q1 + h)
				k.lathe("#b9b9b4:.3:.95", p + Vector3(0, .056, 0), [[.0168, 0], [.014, .0015], [.0055, .0018], [.0052, .005], [.0, .0052]], 24, false)
		"antibiotics":
			k.lathe("#8a4208:.18", Vector3.ZERO, [[.0, 0], [.021, .001], [.022, .004], [.022, .062], [.018, .067]], 24, false)
			k.lathe("#e6e6e0:.5", Vector3(0, .066, 0), [[.0225, 0], [.0225, .016], [.0205, .018], [.0, .018]], 24, false)
			for s in 12:
				var a0 := PI * .12 + PI * .76 * s / 12.0
				var a1 := PI * .12 + PI * .76 * (s + 1) / 12.0
				var q0 := Vector3(-cos(a0), 0, sin(a0)) * .0224
				var q1 := Vector3(-cos(a1), 0, sin(a1)) * .0224
				k.quad("img/lbl_antibiotics", q0 + Vector3(0, .014, 0), q1 + Vector3(0, .014, 0), q1 + Vector3(0, .052, 0), q0 + Vector3(0, .052, 0), Rect2(s / 12.0, 0, 1 / 12.0, 1))
		"painkillers": _carton(k, "img/lbl_painkillers", "#dcdcd6:.7", Vector3(.12, .055, .045))
		"ammo_pistol":
			_carton(k, "img/lbl_ammo_pistol", "#94744a:.85", Vector3(.115, .042, .062), true)
			for x in 8:
				for z in 4: k.lathe("#b8893c:.28:.95", Vector3(-.047 + x * .0134, .029, -.021 + z * .014), [[.0049, 0], [.0049, .009], [.0043, .0092], [.0, .0092]], 8, false)
		"ammo_shotgun":
			_carton(k, "img/lbl_ammo_shotgun", "#6b1512:.8", Vector3(.115, .062, .062), true)
			for x in 5:
				for z in 2: k.lathe("#b8893c:.28:.95", Vector3(-.044 + x * .022, .043, -.013 + z * .026), [[.0112, 0], [.0112, .014], [.0098, .0146], [.0, .0142]], 12, false)
			for q in 2: k.rod("#8e1612:.45", Vector3(-.03 + q * .05, .0102, .05 + q * .012), Vector3(.015 + q * .05, .0102, .062 + q * .008), .0101, 12)
		"keys":
			var last := Vector3.ZERO
			for i in 17:
				var a := TAU * i / 16.0
				var q := Vector3(cos(a) * .022, .004, sin(a) * .022)
				if i > 0: k.rod("#9a9a96:.25:.95", last, q, .0016, 6)
				last = q
			for e in [[.3, .055], [-.25, .062], [.9, .05]]:
				var d := Vector3(sin(e[0]), 0, cos(e[0]))
				var o := d * .022 + Vector3(0, .004 + e[0] * .002, 0)
				k.rod("#b9a15a:.3:.9", o, o + d * e[1], .0024, 6)
				k.lathe("#b9a15a:.3:.9", o + d * .008 - Vector3(0, .0012, 0), [[.0, 0], [.011, 0], [.011, .0026], [.0, .0026]], 14, false)
				k.box("#b9a15a:.3:.9", o + d * (e[1] - .008) + d.cross(Vector3.UP) * .004, Vector3(.007, .002, .009), 63, false)
			k.box("#7a1512:.5", Vector3(-.036, .004, -.012), Vector3(.03, .004, .05), 63, false)
		_: k.box("#8a6a44:.8", Vector3(-.1, 0, -.1), Vector3(.2, .2, .2), 63, false)
	k.finish()
	return k
static func pick(w: Node3D, item: String, p: Vector3, yaw := 0.0, n := 1, tilt := Vector3.ZERO) -> Usables.Pickup:
	var u := Usables.Pickup.new()
	u.item = item
	u.n = n
	u.id = "p_%s_%d_%d" % [item, int(p.x * 10), int(p.z * 10)]
	w.add_child(u)
	u.position = p
	u.rotation = Vector3(tilt.x, yaw, tilt.z)
	u.add_child(model_of(item))
	u.off = Vector3(0, .08, 0)
	return u
static func note(w: Node3D, img: String, title: String, text: String, p: Vector3, yaw: float, flat := false, sz := Vector2(.21, .29)) -> Usables.Note:
	var n := Usables.Note.new(); n.img = img; n.title = title; n.text = text; w.add_child(n); n.position = p; n.rotation = Vector3(-PI / 2 if flat else 0.0, yaw, 0); var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = sz; q.material = Kit.mat("img/" + img); m.mesh = q; n.add_child(m); return n
static func mov(w: Node3D, n: String, p: Vector3, yaw := 0.0, m := 12.0, surf := "wood") -> RigidBody3D: var r := Usables.Movable.new(); r.setup(n, m, surf); w.add_child(r); r.position = p + Vector3(0, .02, 0); r.rotation.y = yaw; return r
static func stairs(k: Kit, p: Vector3, dir: Vector3, w: float, run: float, rise: float, n: int, m := "i_conc", ms := "i_conc") -> void:
	## p = bottom centre of the first riser
	var d := dir.normalized()
	var s := d.cross(Vector3.UP)
	var tr := run / n
	var rh := rise / n
	for i in n:
		var a := p + d * tr * i - s * w * .5
		var y0 := Vector3(0, rh * i, 0)
		var y1 := Vector3(0, rh * (i + 1), 0)
		k.quad(m, a + y0, a + s * w + y0, a + s * w + y1, a + y1)
		k.quad(m, a + y1, a + s * w + y1, a + s * w + d * tr + y1, a + d * tr + y1) if (s.cross(d)).y > 0 else k.quad(m, a + s * w + y1, a + y1, a + d * tr + y1, a + s * w + d * tr + y1)
		var e := y1 + Vector3(0, .003, 0)
		k.quad("#6b675d:.6", a + e, a + s * w + e, a + s * w + d * .05 + e, a + d * .05 + e)
	var L := Vector2(run, rise).length()
	var X := (d * run + Vector3(0, rise, 0)).normalized()
	var Z := X.cross(Vector3.UP).normalized()
	var Y := Z.cross(X)
	k.hull_x(Transform3D(Basis(X, Y, Z), p + d * run * .5 + Vector3(0, rise * .5, 0) - Y * .15), Vector3(L + .1, .3, w), "metal" if m == "metal" else "stone")
	var top := d * run + Vector3(0, rise, 0)
	for q in [-1.0, 1.0]:
		var a = p + s * w * .5 * q
		var u := Vector3(0, -.35, 0)
		if q > 0: k.quad(ms, a + u, a + top + u, a + top, a)
		else: k.quad(ms, a + top + u, a + u, a, a + top)
	var uu := Vector3(0, -.35, 0)
	k.quad(ms, p - s * w * .5 + top + uu, p + s * w * .5 + top + uu, p + s * w * .5 + uu, p - s * w * .5 + uu)
static func handrail(k: Kit, a: Vector3, b: Vector3, posts := 5) -> void:
	k.rod("iron", a + Vector3(0, .95, 0), b + Vector3(0, .95, 0), .026, 6)
	for i in posts + 1: var p := a.lerp(b, float(i) / posts); k.rod("iron", p, p + Vector3(0, .95, 0), .013, 4)
	var c := (a + b) * .5; var d := b - a; var h := Vector3(d.x, 0, d.z); if h.length() > .1: k.hull_x(Transform3D(Basis(d.normalized(), d.normalized().cross(Vector3.UP).cross(d.normalized()).normalized(), d.normalized().cross(Vector3.UP).normalized()), c + Vector3(0, .5, 0)), Vector3(d.length(), .9, .05), "metal")

# ==================== ALBANY MANSIONS (x 163..189, z 74.5..88.5, entrance on Marsh Lane) ====================
static func albany(w: Node3D, k: Kit) -> void:
	k.xf = Transform3D(Basis(), Vector3(163, .12, 74.5)); var T := k.xf; var X := Vector3.RIGHT; var Z := Vector3.BACK; var fy := FL * 2; var n4 := 4
	# facades. south: d=+x
	var S := []; var Nn := []
	for f in n4: for b in 9:
		var u := 1.0 + b * 2.72
		var y := f * FL + .85
		if b == 4:
			if f > 0: S.append({u = 11.9, w = 1.7, y = f * FL + .2, h = 1.7, k = "fake", lintel = 2})
			continue
		var real := f == 2 and b in [6, 7, 8] or false; S.append({u = snappedf(u, .001), w = 1.15, y = y if f > 0 else .95, h = 1.75, k = "glass" if real else "fake", lintel = 2, sill = true})
		if b % 2 == 0: var rn := f == 2 and b == 8; Nn.append({u = snappedf(26 - u - 1.15, .001), w = 1.15, y = y, h = 1.5, k = "glass" if rn else "fake", lintel = 1})
	S.append({u = 11.9, w = 1.7, y = .02, h = 2.45, k = "door", sill = false}); k.wall(Vector3(0, -.12, 14), X, 26, FL * 4 + .7, .35, S, "brick_r", "i_paper", true); k.wall(Vector3(26, -.12, 0), -X, 26, FL * 4 + .7, .35, Nn, "brick_w", "i_plaster", true); k.wall(Vector3(0, -.12, 0), Z, 14, FL * 4 + .7, .3, [], "brick_r", "i_plaster"); k.wall(Vector3(26, -.12, 14), -Z, 14, FL * 4 + .7, .3, [], "brick_r", "i_paper")
	for f in 5: k.obox("trim", Vector3(0, f * FL - .24 if f > 0 else 0.0, 14), X, Z, 26, .24, .07 if f < 4 else .4, .02)
	k.obox("trim", Vector3(0, FL * 4 + .5, 14), X, Z, 26, .14, .12, .4); k.floor_("felt", 0, 0, 26, 14, FL * 4 + .02, .2); for x in [2.0, 11.0, 15.5, 24.0]: k.box("brick_r", Vector3(x, FL * 4, 5), Vector3(.8, 2.6, 2.2)); for q in 4: k.lathe("#8a4a34:.9", Vector3(x + .4, FL * 4 + 2.6, 5.3 + q * .5), [[.10, 0], [.085, .1], [.08, .42], [.105, .5]], 7, false)
	# entrance surround
	for s in [11.35, 13.6]: k.obox("stone", Vector3(s, -.12, 14), X, Z, .5, 2.95, .35, .05)
	k.obox("stone", Vector3(11.2, 2.75, 14), X, Z, 3.05, .55, .5, .05); k.quad("img/sign_albany", Vector3(11.45, 2.83, 14.51), Vector3(14.0, 2.83, 14.51), Vector3(14.0, 3.2, 14.51), Vector3(11.45, 3.2, 14.51), Rect2(0, 0, 1, 1), Color(.8, .78, .72))
	# common parts x 10.5..15.5
	for f in n4:
		var y := f * FL; k.floor_("i_ftile", 10.5, 3.9, 15.5, 13.65, y, .2) if f != 0 else k.floor_("i_ftile", 10.5, .3, 15.5, 13.65, y, .2); k.ceil_("i_ceil", 10.5, 3.9, 15.5, 13.65, y + FL - .2) if f < 3 else k.ceil_("i_ceil", 10.5, .3, 15.5, 13.65, y + FL - .1)
		var de := {u = 7.6 - .3, w = .92, y = 0, h = 2.08, k = "door", sill = false}; part(k, Vector3(15.5, y, .3), Vector3(15.5, y, 13.65), FL, [{u = 6.75, w = .92, y = 0, h = 2.08, k = "door", sill = false}], "i_paint", "i_paper", .16); part(k, Vector3(10.5, y, 13.65), Vector3(10.5, y, .3), FL, [{u = 13.65 - 7.97, w = .92, y = 0, h = 2.08, k = "door", sill = false}], "i_paint", "i_paper", .16)
		frame_(k, Vector3(15.5, y, 7.05), Z, .92, 2.08, .16); frame_(k, Vector3(10.5, y, 7.05), Z, .92, 2.08, .16)
		if f < 3:
			stairs(k, Vector3(14.35, y, 3.9), -Z, 2.1, 2.3, FL / 2, 9); k.floor_("i_conc", 10.5, .3, 15.5, 1.62, y + FL / 2, .2); k.ceil_("i_ceil", 10.5, .3, 15.5, 1.62, y + FL / 2 - .2); stairs(k, Vector3(11.65, y + FL / 2, 1.6), Z, 2.1, 2.3, FL / 2, 9); handrail(k, Vector3(13.28, y, 3.9), Vector3(13.28, y + FL / 2, 1.6)); handrail(k, Vector3(12.72, y + FL / 2, 1.6), Vector3(12.72, y + FL, 3.9)); handrail(k, Vector3(12.72, y + FL / 2, 1.6), Vector3(13.28, y + FL / 2, 1.6), 2); k.hull(Vector3(12.72, y, 1.62), Vector3(.56, FL + .95, 2.3), "metal")
		if f > 0: handrail(k, Vector3(12.75, y, 3.95), Vector3(15.4, y, 3.95), 8) if f == 3 else handrail(k, Vector3(12.72, y, 3.95), Vector3(13.28, y, 3.95), 2)
		k.wall(Vector3(12.55, y, 13.6), X, .02, .02, .02, [], "i_paint", "", false); for s in [[10.58, 1], [15.42, -1]]: k.obox("#3c4a40:.6", Vector3(s[0], y + 1.2, 8.1 if s[1] > 0 else 13.6), Z * s[1], X * s[1], 5.5, .06, .012, 0)
	# lobby
	var fd := door(w, T * Vector3(11.92, 0, 13.82), 0, {w = .83, h = 2.4, id = "front", locked = "front_open", style = "door", tint = Color(.14, .20, .17), barricadable = false, hp = 9999.0}); var fd2 := door(w, T * Vector3(13.58, 0, 13.82), PI, {w = .83, h = 2.4, id = "front2", locked = "front_open", style = "door", tint = Color(.14, .20, .17), barricadable = false, hp = 9999.0}); w.refs.front = [fd, fd2]
	for i in 12: k.box("#5a5e60:.4:.6", Vector3(10.6, .9 + (i / 4) * .32, 9.4 + (i % 4) * .36), Vector3(.16, .29, .33), 63, false)
	k.hull(Vector3(10.55, .8, 9.3), Vector3(.25, 1.1, 1.6)); papers(k, 10.8, 9, 15, 13, 0, 9); Streets.blood_floor(k, Vector3(13, 0, 10.6), 2.0); Streets.poster(k, "poster_gov", Vector3(15.41, 1.6, 10.6), -PI / 2, .6, .85); Streets.poster(k, "poster_missing_1", Vector3(15.41, 1.5, 11.5), -PI / 2); Streets.poster(k, "graf_quiet", Vector3(10.59, 1.7, 12.4), PI / 2, 1.8, .9)
	mov(w, "sofa_02", T * Vector3(12.8, 0, 12.7), PI, 38); mov(w, "painted_wooden_chair_01", T * Vector3(13.9, 0, 12.2), 2.2, 6); mov(w, "metal_trash_can_0", T * Vector3(11.6, 0, 12.2), .4, 9, "metal")
	# flats around the landings (closed) and flat 10 on the second landing (open)
	for f in n4: for s in 2: var y := f * FL; var mine := f == 2 and s == 1; var fl10 := f == 1 and s == 0; if not mine: door(w, T * (Vector3(15.5, y, 7.05) if s else Vector3(10.5, y, 7.97)), -PI / 2 if s else PI / 2, {locked = "" if fl10 else "none", tint = [Color(.35, .5, .6), Color(.6, .3, .25), Color(.4, .55, .42)][(f + s) % 3], id = "flat%d%d" % [f, s]}); if not fl10: k.box("#111:.9", Vector3(15.62 if s else 9.6, y, 6.4), Vector3(.8, FL - .1, 2.2), 63, true)
	# ----- flat 10 (first floor west): ransacked
	var y1 := FL; room(k, .3, 4.0, 10.42, 13.65, y1, FL - .2, "i_wood2"); part(k, Vector3(10.42, y1, 4.0), Vector3(.3, y1, 4.0), FL, [], "i_paper", "i_paper"); k.prop("sofa_02", Vector3(3.2, y1, 12.6), PI, 1, 1); k.prop("CoffeeTable_01", Vector3(3.4, y1, 10.8), .3); k.prop("Television_01", Vector3(3.5, y1, 7.0), .4, 1, 0); k.prop("wooden_bookshelf_worn", Vector3(7.8, y1, 4.4), 0); k.prop("dining_table", Vector3(7.6, y1, 11.4), .1); mov(w, "painted_wooden_chair_01", T * Vector3(6.3, y1, 9.8), 1.2, 6); Streets.blood_floor(k, Vector3(6.2, y1, 8.3), 2.4); papers(k, 2, 6, 9, 12, y1, 8); w.spots.flat10 = T * Vector3(5.4, y1, 8.2)
	box3(w, "painted_wooden_cabinet", T * Vector3(1.0, y1, 8.0), PI / 2, "cabinet", [["beans", 2], ["battery", 1]]); box3(w, "painted_wooden_nightstand", T * Vector3(9.6, y1, 12.9), PI, "drawer", [["painkillers", 1], ["bandage", 1]]); pick(w, "cricket_bat", T * Vector3(1.2, y1 + .42, 12.3), 0, 1, Vector3(0, 0, .25)); for p in [[2.4, 13.6], [7.8, 13.6]]: box_light(w, T * Vector3(p[0], y1 + 1.8, 12.9), Color(.45, .55, .75), .35, 5)
	# ==================== flat 9 ====================
	var y := fy; var E := Vector3(0, y, 0); k.floor_("i_wood", 15.5, .3, 25.7, 13.65, y, .2); k.ceil_("i_ceil", 15.5, .3, 25.7, 13.65, y + FL - .2)
	part(k, Vector3(15.58, y, 7.9), Vector3(21.5, y, 7.9), FL, [{u = 1.5, w = .86, y = 0, h = 2.05, k = "door", sill = false}], "i_paper", "i_paper"); part(k, Vector3(21.5, y, 13.65), Vector3(21.5, y, 6.3), FL, [{u = 6.0, w = .86, y = 0, h = 2.05, k = "door", sill = false}], "i_paper", "i_paper"); part(k, Vector3(25.7, y, 6.3), Vector3(15.58, y, 6.3), FL, [{u = 4.75, w = .86, y = 0, h = 2.05, k = "door", sill = false}, {u = 8.0, w = .8, y = 0, h = 2.05, k = "door", sill = false}], "i_paper", "i_plaster"); part(k, Vector3(19.9, y, 6.3), Vector3(19.9, y, .3), FL, [], "i_paint", "i_tile")
	frame_(k, Vector3(17.08, y, 7.9), X, .86, 2.05); frame_(k, Vector3(20.09, y, 6.3), X, .86, 2.05); frame_(k, Vector3(16.90, y, 6.3), X, .80, 2.05); frame_(k, Vector3(21.5, y, 6.79), Z, .86, 2.05)
	for s in [[Vector3(15.6, y, 7.84), Vector3(17.0, y, 7.84)], [Vector3(18.0, y, 7.84), Vector3(21.44, y, 7.84)]]: skirting(k, s[1], s[0])
	for s in [[Vector3(21.44, y, 13.3), Vector3(15.6, y, 13.3)], [Vector3(25.4, y, 13.3), Vector3(21.56, y, 13.3)]]: skirting(k, s[0], s[1])
	skirting(k, Vector3(18.0, y, 7.96), Vector3(21.44, y, 7.96)); skirting(k, Vector3(15.6, y, 7.96), Vector3(17.0, y, 7.96))
	w.refs.flatdoor = door(w, T * Vector3(15.5, y, 7.05), -PI / 2, {tint = Color(.45, .12, .10), id = "flat9"}); door(w, T * Vector3(17.10, y, 7.9), 0, {w = .84, h = 2.03, id = "liv"}); w.refs.bed = door(w, T * Vector3(21.5, y, 7.63), PI / 2, {w = .84, h = 2.03, id = "bed"}); door(w, T * Vector3(20.11, y, 6.3), 0, {w = .84, h = 2.03, id = "kit"}); door(w, T * Vector3(16.92, y, 6.3), 0, {w = .78, h = 2.03, id = "bath"})
	for b in [6, 7, 8]: var c := Vector3(1.0 + b * 2.72 + .575, y - .12 + .85 + .875, 13.83); sash(k, c, X, 1.15, 1.75); glass(w, T * c, 0, Vector2(1.05, 1.62))
	var kw := Vector3(1.0 + 8 * 2.72 + .575, y - .12 + .85 + .75, .17); sash(k, kw, -X, 1.15, 1.5); glass(w, T * kw, PI, Vector2(1.05, 1.4))
	# curtains
	for b in [6, 7, 8]:
		var cx = 1.0 + b * 2.72
		for s in [-.28, .98]: for i in 5: k.lathe("#4a3a30:.95", Vector3(cx + s + i * .09, y + .25, 13.35), [[.055, 0], [.045, 1.0], [.052, 2.35]], 6, false, Color(.8, .7, .65) if b < 8 else Color(.55, .65, .75))
		k.rod("#6a5a40:.4:.7", Vector3(cx - .5, y + 2.62, 13.35), Vector3(cx + 1.65, y + 2.62, 13.35), .016, 6)
	# bedroom
	k.prop("GothicBed_01", Vector3(24.35, y, 10.2), PI / 2 * 0 + PI, 1.0, 0); k.hull(Vector3(23.6, y, 9.2), Vector3(1.5, .62, 2.05)); k.prop("painted_wooden_nightstand", Vector3(23.2, y, 9.3), 0); k.prop("painted_wooden_cabinet_02", Vector3(24.9, y, 6.75), 0); box3(w, "painted_wooden_cabinet", T * Vector3(22.3, y, 13.1), PI, "chest of drawers", [["bandage", 1], ["battery", 1]]); k.prop("hanging_picture_frame_01", Vector3(25.36, y + 1.2, 12.2), -PI / 2, 1, 0); k.quad("i_carpet", Vector3(22.0, y + .012, 12.6), Vector3(25.2, y + .012, 12.6), Vector3(25.2, y + .012, 8.2), Vector3(22.0, y + .012, 8.2)); k.prop("vintage_suitcase_0", Vector3(22.4, y, 10.4), .5, 1, 0); k.prop("vintage_suitcase_3", Vector3(22.7, y + .02, 11.2), 1.1, 1, 0, "wood", Vector3(PI / 2, 0, 0)); papers(k, 22, 8.5, 25, 12.6, y + .012, 4)
	w.spots.wake = T * Vector3(23.05, y, 10.6); w.spots.bedlook = T * Vector3(24.3, y + .75, 10.2); pick(w, "torch", T * Vector3(23.2, y + .64, 9.32), .9).off = Vector3(0, .05, 0); var nr := Kit.scene("vintage_radio_transceiver").instantiate(); nr.scale = Vector3.ONE * .55; w.add_child(nr); nr.position = T * Vector3(22.25, y + 1.18, 13.05); nr.rotation.y = PI; w.refs.radio_pos = nr.position; note(w, "note_flat", "note", "Sam, took the car keys and Mum. Bridge on the 14th. Westminster. They said LAST ONE. Wait for the radio. Then RUN. E x", T * Vector3(21.60, y + 1.45, 9.4), PI / 2)
	# living room
	k.prop("Sofa_01", Vector3(18.4, y, 12.75), PI); k.prop("CoffeeTable_01", Vector3(18.5, y, 11.4), .06); k.prop("ArmChair_01", Vector3(16.3, y, 11.2), PI / 2 + .3); k.prop("Television_01", Vector3(18.7, y + .55, 8.35), 0, 1, 0); k.prop("WoodenTable_01", Vector3(18.8, y, 8.4), 0); k.prop("wooden_bookshelf_worn", Vector3(20.6, y, 8.4), 0); k.prop("Shelf_01", Vector3(15.8, y, 9.4), PI / 2); k.prop("fancy_picture_frame_01", Vector3(16.3, y + 1.7, 7.99), 0, 1, 0); k.prop("wall_clock", Vector3(19.8, y + 2.1, 7.99), 0, 1, 0); k.quad("i_carpet", Vector3(16.6, y + .012, 12.4), Vector3(20.4, y + .012, 12.4), Vector3(20.4, y + .012, 9.4), Vector3(16.6, y + .012, 9.4)); pick(w, "water", T * Vector3(18.2, y + .52, 11.35), .4); for i in 3: k.prop("wine_bottles_01_%d" % i, Vector3(18.8 + i * .13, y + .52, 11.2 + i * .1), i, 1, 0)
	Streets.poster(k, "poster_gov", Vector3(21.43, y + 1.6, 11.0), -PI / 2, .5, .7); for i in 4: k.box("wood", Vector3(15.9 + .12, y + .8 + i * .38, 13.22), Vector3(1.7, .15, .03), 63, false)
	# kitchen
	for x in [22.6, 23.2, 23.8]: k.box("wpaint", Vector3(x, y, .36), Vector3(.59, .86, .56), 63, true, Color(.75, .82, .78)); k.obox("#777:.3:.9", Vector3(x + .45, y + .6, .92), X, Z, .03, .16, .03, 0)
	k.box("i_ftile", Vector3(21.98, y + .87, .34), Vector3(2.45, .04, .62), 63, true, Color(.5, .5, .5)); k.prop("electric_stove", Vector3(22.27, y, .72), 0); k.box("#aeb2b2:.25:.9", Vector3(23.3, y + .885, .42), Vector3(.8, .03, .42), 63, false); k.rod("#c0c4c4:.15:.95", Vector3(23.7, y + .9, .42), Vector3(23.7, y + 1.2, .42), .012, 6); k.rod("#c0c4c4:.15:.95", Vector3(23.7, y + 1.2, .42), Vector3(23.7, y + 1.2, .62), .012, 6)
	for x in [20.3, 21.0]: k.box("wpaint", Vector3(x, y + 1.45, .34), Vector3(.68, .75, .34), 63, true, Color(.75, .82, .78))
	k.box("#d8d8d2:.35", Vector3(24.75, y, .4), Vector3(.62, 1.72, .62)); k.box("#77777a:.3:.8", Vector3(24.8, y + .9, 1.02), Vector3(.03, .5, .04), 63, false); w.refs.fridge = note(w, "note_fridge", "fridge note", "Day 6. No water now. Mr Pell upstairs won't stop knocking. It is not him knocking.", T * Vector3(25.05, y + 1.35, 1.03), 0); k.prop("round_wooden_table_01", Vector3(22.6, y, 3.7), .3); mov(w, "painted_wooden_chair_01", T * Vector3(21.6, y, 4.3), 2.0, 6); mov(w, "painted_wooden_chair_01", T * Vector3(23.4, y, 3.0), -.9, 6); k.quad("i_lino", Vector3(19.97, y + .008, 6.2), Vector3(25.4, y + .008, 6.2), Vector3(25.4, y + .008, .3), Vector3(19.97, y + .008, .3)); pick(w, "beans", T * Vector3(22.5, y + 1.0, 3.6), 0, 1); pick(w, "crisps", T * Vector3(22.9, y + 1.0, 3.9), 1); box3(w, "painted_wooden_cabinet", T * Vector3(20.4, y, 4.6), PI / 2, "cupboard", [["water", 1], ["battery", 1], ["crisps", 1]])
	pick(w, "pipe", T * Vector3(24.1, y + .93, .62), 1.2, 1, Vector3(0, 0, PI / 2 - .02)); k.prop("vintage_microwave", Vector3(22.95, y + .91, .62), 0, .52, 0); k.prop("trashbag", Vector3(25.0, y, 2.2), 1, 1, 0); k.prop("trashbag", Vector3(24.8, y, 2.7), 2, 1.1, 0)
	# bathroom
	k.quad("i_ftile", Vector3(15.6, y + .008, 6.2), Vector3(19.8, y + .008, 6.2), Vector3(19.8, y + .008, 2.5), Vector3(15.6, y + .008, 2.5)); part(k, Vector3(19.84, y, 2.5), Vector3(15.6, y, 2.5), FL, [], "i_tile", "i_tile"); k.quad("i_tile", Vector3(15.585, y, 6.24), Vector3(15.585, y, 2.5), Vector3(15.585, y + FL, 2.5), Vector3(15.585, y + FL, 6.24)); k.box("#cfcdc4:.2", Vector3(15.65, y, 2.58), Vector3(1.75, .55, .78), 59); k.quad("#3a0a08:.08", Vector3(15.75, y + .47, 3.28), Vector3(17.3, y + .47, 3.28), Vector3(17.3, y + .47, 2.66), Vector3(15.75, y + .47, 2.66)); for e in [[15.65, 2.58, 1.75, .09], [15.65, 3.27, 1.75, .09], [15.65, 2.58, .1, .78], [17.3, 2.58, .1, .78]]: k.box("#d8d6cd:.15", Vector3(e[0], y + .5, e[1]), Vector3(e[2], .09, e[3]), 63, false)
	k.lathe("#d8d6cd:.15", Vector3(18.3, y, 2.95), [[.12, 0], [.11, .2], [.2, .38], [.21, .42], [0, .42]], 14); k.box("#d8d6cd:.15", Vector3(18.07, y + .4, 2.57), Vector3(.46, .38, .18)); k.lathe("#d8d6cd:.15", Vector3(19.4, y, 3.4), [[.09, 0], [.07, .7], [.24, .82], [.25, .86], [.2, .84], [0, .78]], 14); var mir := MeshInstance3D.new(); var mq := QuadMesh.new(); mq.size = Vector2(.5, .65); var mm := StandardMaterial3D.new(); mm.metallic = 1; mm.roughness = .04; mm.albedo_color = Color(.7, .72, .72); mq.material = mm; mir.mesh = mq; w.add_child(mir); mir.position = T * Vector3(19.82, y + 1.5, 3.4); mir.rotation.y = -PI / 2; pick(w, "bandage", T * Vector3(19.42, y + .86, 3.55), .3, 2); Streets.poster(k, "handprint", Vector3(16.6, y + 1.2, 2.575), 0, .3, .36, .2); Streets.blood_floor(k, Vector3(17.2, y + .01, 4.3), 1.5)
	# hall
	k.prop("ClassicNightstand_01", Vector3(19.0, y, 6.62), 0); k.quad("i_carpet", Vector3(16.0, y + .010, 7.6), Vector3(21.2, y + .010, 7.6), Vector3(21.2, y + .010, 6.6), Vector3(16.0, y + .010, 6.6)); k.prop("hanging_picture_frame_01", Vector3(18.6, y + 1.3, 7.83), PI, .8, 0)
	w.probe(T * Vector3(18.5, y + 1.5, 10.8), Vector3(6, 3.3, 5.9), .10); w.probe(T * Vector3(23.6, y + 1.5, 10.1), Vector3(4.3, 3.3, 7.4), .10); w.probe(T * Vector3(22.8, y + 1.5, 3.2), Vector3(5.9, 3.3, 6.2), .09); w.probe(T * Vector3(18.5, y + 1.5, 7.1), Vector3(6.0, 3.3, 1.6), .03); w.probe(T * Vector3(17.7, y + 1.5, 4.4), Vector3(4.3, 3.3, 3.8), .02); w.probe(T * Vector3(13, 6.3, 7), Vector3(4.8, 13, 13.4), .025); w.probe(T * Vector3(5.3, y1 + 1.5, 8.9), Vector3(10.2, 3.2, 9.9), .05)
	k.xf = Transform3D()
static func papers(k: Kit, a: float, b: float, c: float, d: float, y: float, n: int) -> void: Streets.papers(k, a, b, c, d, y, n)

# ==================== FAIRWAY (x 112..144.5, z 62..88.5) ====================
static func fairway(w: Node3D, k: Kit) -> void:
	k.xf = Transform3D(Basis(), Vector3(112, .12, 62)); var T := k.xf; var X := Vector3.RIGHT; var Z := Vector3.BACK; var L := 32.5; var D := 26.5; var H := 4.3
	var ops := []; for i in 6: ops.append({u = .8 + i * 3.9 if i < 3 else 16.6 + (i - 3) * 3.9 + 1.0, w = 3.6, y = .5, h = 2.5, k = "glass", sill = false}); ops.append({u = 12.9, w = 3.0, y = .0, h = 2.6, k = "gap", sill = false}); k.wall(Vector3(0, 0, D), X, L, H, .3, ops, "conc", "i_wall"); k.wall(Vector3(L, 0, 0), -X, L, H + .6, .3, [{u = 4.0, w = 1.5, y = 0, h = 2.4, k = "door", sill = false}], "brick_d", "i_wall"); k.wall(Vector3(0, 0, 0), Z, D, H + .6, .3, [], "brick_d", "i_wall"); k.wall(Vector3(L, 0, D), -Z, D, H + .6, .3, [], "brick_d", "i_wall")
	k.obox("sheet", Vector3(0, 3.35, D), X, Z, L, 1.45, .45, .2, Color(.30, .55, .40)); k.quad("lit/sign_fairway" if false else "img/sign_fairway", Vector3(L * .5 - 5.2, 3.45, D + .46), Vector3(L * .5 + 5.2, 3.45, D + .46), Vector3(L * .5 + 5.2, 4.7, D + .46), Vector3(L * .5 - 5.2, 4.7, D + .46), Rect2(0, 0, 1, 1)); k.floor_("felt", 0, 0, L, D, H + .3, .3); k.floor_("i_ftile", .3, .3, L - .3, D - .3, 0, .2); k.ceil_("#6e6f6c:.9", .3, .3, L - .3, D - .3, H - .7)
	for i in 6:
		if i in [1, 4]: continue
		else: var c := Vector3(ops[i].u + 1.8, 1.75, D - .15); glass(w, T * c, 0, Vector2(3.56, 2.46), 2.0)
	for o in ops: if o.k == "glass": for e in [0.0, 1.78, 3.54]: k.obox("#2b2d2f:.4:.6", Vector3(o.u + e, .5, D - .12), X, Z, .06, 2.5, .05, .05)
	for i in 5: for j in 6: if k.rng.randf() < .75: k.box("#8b8c88:.8", Vector3(.6 + j * 5.4, H - .73, 1 + i * 5.2), Vector3(5.3, .02, .04), 63, false)
	# aisles
	var foods := ["long_life_food_0", "long_life_food_1", "long_life_food_3", "russian_food_cans_01_2", "wine_bottles_01_0", "plastic_bottle_gallon", "cardboard_box_01"]
	for a in 5: for s in 5:
		if a == 3 and s == 2: k.prop("shop_shelf", Vector3(5.5 + a * 4.6 + .9, .02, 8.6 + s * 2.2), PI / 2, 1, 1, "metal", Vector3(0, 0, .0)); continue
		var p := Vector3(5.5 + a * 4.6, 0, 8.6 + s * 2.2); k.prop("shop_shelf", p, PI / 2, 1, 1, "metal"); k.prop("shop_shelf", p + Vector3(.56, 0, 0), -PI / 2, 1, 0)
		for lv in 4: for q in 5: if k.rng.randf() < .28: k.prop(foods[k.rng.randi() % 5], p + Vector3(-.08 if k.rng.randf() < .5 else .64, .24 + lv * .44, -.9 + q * .42), k.rng.randf() * 6, 1.0, 0)
	for i in 26: k.prop(foods[k.rng.randi() % 7], Vector3(k.rng.randf_range(2, 30), .02, k.rng.randf_range(7, 23)), k.rng.randf() * 6, 1.1, 0, "wood", Vector3(PI / 2 if k.rng.randf() < .5 else 0.0, 0, 0))
	for i in 4: var p := Vector3(4 + i * 3.1, 0, 22.4); k.box("panel", p + Vector3(-.45, 0, -1.1), Vector3(.9, .86, 2.2)); k.box("#17181a:.5", p + Vector3(-.36, .86, -.9), Vector3(.5, .03, 1.3), 63, false); k.prop("CashRegister_01", p + Vector3(.05, .88, .75), PI, .72, 0)
	k.prop("trolley", Vector3(18, 0, 22), 1.1, 1, 1, "metal"); k.prop("trolley", Vector3(20.4, 0, 20.6), 2.5, 1, 1, "metal"); mov(w, "trolley", T * Vector3(14.4, 0, 20), .7, 14, "metal"); k.prop("trolley", Vector3(25, .3, 23.6), .2, 1, 0, "metal", Vector3(0, 0, PI / 2)); k.prop("WetFloorSign_01", Vector3(12, 0, 19.6), .5, 1, 0); papers(k, 2, 7, 30, 25, 0, 26); Streets.blood_floor(k, Vector3(16, 0, 17.5), 2.4); Streets.blood_floor(k, Vector3(24.5, 0, 6.4), 2.0)
	# stockroom
	part(k, Vector3(L - .3, 0, 6.0), Vector3(.3, 0, 6.0), H, [{u = 6.0, w = 1.3, y = 0, h = 2.3, k = "door", sill = false}, {u = 26.0, w = 1.3, y = 0, h = 2.3, k = "door", sill = false}], "i_wall", "i_wall"); door(w, T * Vector3(L - 7.6, 0, 6.0), 0, {w = 1.28, h = 2.26, style = "door", tint = Color(.6, .65, .65), id = "stock1"}); door(w, T * Vector3(L - 27.6, 0, 6.0), 0, {w = 1.28, h = 2.26, tint = Color(.6, .65, .65), id = "stock2"}); w.refs.stockdoor = door(w, T * Vector3(L - 5.48, 0, .15), 0, {w = 1.46, h = 2.36, style = "sheet", metal = true, locked = "keys", tint = Color(.6, .62, .65), id = "stockback", hp = 400.0})
	for i in 6: k.prop("steel_frame_shelves_01", Vector3(3 + i * 3.2, 0, .8), 0, 1, 1, "metal"); for lv in 3: k.prop("cardboard_box_01", Vector3(2.8 + i * 3.2 + k.rng.randf() * .4, .32 + lv * .62, .8), k.rng.randf() * .6, 1, 0)
	for i in 14: k.prop("cardboard_box_01" if i % 3 else "plastic_crate_01", Vector3(k.rng.randf_range(2, 24), 0, k.rng.randf_range(2.2, 5.2)), k.rng.randf() * 3, 1.15, 1)
	pick(w, "keys", T * Vector3(4.1, .95, 22.1), .4); pick(w, "medkit", T * Vector3(1.0, .05, 2.6), .4); pick(w, "planks", T * Vector3(22.8, .05, 3.0), .5, 1, Vector3(0, 0, 0)).n = 3; for q in [[2.2, 9.5, "beans"], [7.6, 16.4, "water"], [12.3, 11.2, "beans"], [16.8, 19.1, "crisps"], [21.4, 12.6, "water"], [29.4, 14, "battery"], [27.2, 20.5, "beans"]]: pick(w, q[2], T * Vector3(q[0], .02, q[1]), q[0])
	w.refs.keys = pick(w, "keys", T * Vector3(12.9, .80, 3.55), .6)
	box3(w, "metal_office_desk", T * Vector3(12.4, 0, 3.4), 0, "desk", [["battery", 1], ["ammo_pistol", 7]]); box3(w, "plastic_crate_01", T * Vector3(29.6, 0, 9), .4, "crate", [["water", 1], ["crisps", 1]]); box3(w, "plastic_crate_01", T * Vector3(1.4, 0, 16), 1.4, "crate", [["beans", 1], ["painkillers", 1]])
	w.refs.fairlight = [strip(w, k, Vector3(16, H - .75, 13), PI / 2, true, 1.2), strip(w, k, Vector3(8, H - .75, 4), 0, true, .9)]; for l in w.refs.fairlight: l.position = T * l.position; w.flicker.append(l)
	for m in w.get_children(): if m is MeshInstance3D and m.material_override and m.position.distance_to(Vector3(16, H - .82, 13)) < .1 or m is MeshInstance3D and m.position.distance_to(Vector3(8, H - .82, 4)) < .1: m.position = T * m.position
	w.probe(T * Vector3(L / 2, 1.8, 16.1), Vector3(L - .5, 3.8, 20.2), .05); w.probe(T * Vector3(L / 2, 1.8, 3.15), Vector3(L - .5, 3.8, 5.7), .015); k.xf = Transform3D()

# ==================== THE LAMPLIGHTER (x 63.5..82, z 104.5..118) ====================
static func pub(w: Node3D, k: Kit) -> void:
	k.xf = Transform3D(Basis(), Vector3(63.5, .12, 104.5)); var T := k.xf; var X := Vector3.RIGHT; var Z := Vector3.BACK; var L := 18.5; var D := 13.5; var H := 3.7
	var N := []; for u in [1.0, 4.6, 11.9, 15.4]: N.append({u = u, w = 2.1, y = 1.0, h = 1.75, k = "glass", sill = false}); N.append({u = 8.7, w = 1.15, y = 0, h = 2.45, k = "door", sill = false}); k.wall(Vector3(L, 0, 0), -X, L, H, .35, N, "wdark", "panel", true, Color(1.0, 1.9, 1.5)); k.wall(Vector3(0, 0, 0), Z, D, H, .35, [{u = 3.0, w = 2.2, y = 1.0, h = 1.75, k = "glass", sill = false}, {u = 8.0, w = 2.2, y = 1.0, h = 1.75, k = "glass", sill = false}], "wdark", "panel", true, Color(1.0, 1.9, 1.5)); k.wall(Vector3(L, 0, D), -Z, D, H, .35, [], "brick_d", "panel"); k.wall(Vector3(0, 0, D), X, L, H, .35, [{u = 14.6, w = 1.0, y = 0, h = 2.1, k = "door", sill = false}], "brick_d", "panel")
	var U := []; for f in 2: for i in 5: U.append({u = 1.2 + i * 3.6, w = 1.3, y = .7 + f * 3.1, h = 1.75, k = "fake", lintel = 2}); k.wall(Vector3(L, H, 0), -X, L, 7.4, .35, U, "brick_y", "", false); k.wall(Vector3(0, H, 0), Z, D, 7.4, .35, [{u = 3.4, w = 1.3, y = .7, h = 1.75, k = "fake", lintel = 2}, {u = 8.4, w = 1.3, y = .7, h = 1.75, k = "fake", lintel = 2}, {u = 3.4, w = 1.3, y = 3.8, h = 1.75, k = "fake", lintel = 2}, {u = 8.4, w = 1.3, y = 3.8, h = 1.75, k = "fake", lintel = 2}], "brick_y", "", false); k.quad("brick_y", Vector3(L, H, D), Vector3(L, H, 0), Vector3(L, H + 7.4, 0), Vector3(L, H + 7.4, D)); k.quad("brick_y", Vector3(0, H, D), Vector3(L, H, D), Vector3(L, H + 7.4, D), Vector3(0, H + 7.4, D)); k.hull(Vector3(0, H, 0), Vector3(L, 6.9, D)); k.quad("felt", Vector3(0, H + 6.8, D), Vector3(L, H + 6.8, D), Vector3(L, H + 6.8, 0), Vector3(0, H + 6.8, 0))
	k.obox("wdark", Vector3(L, H - .55, 0), -X, -Z, L, .75, .22, .1, Color(1.0, 1.9, 1.5)); k.obox("wdark", Vector3(0, H - .55, 0), Z, -X, D, .75, .22, .1, Color(1.0, 1.9, 1.5)); k.obox("trim", Vector3(L, H + .2, 0), -X, -Z, L, .15, .32, .1); k.obox("trim", Vector3(L, H + 7.3, 0), -X, -Z, L, .2, .35, .1); k.quad("img/sign_pub", Vector3(L * .5 + 3.4, H - .5, -.23), Vector3(L * .5 - 3.4, H - .5, -.23), Vector3(L * .5 - 3.4, H + .15, -.23), Vector3(L * .5 + 3.4, H + .15, -.23), Rect2(0, 0, 1, 1)); k.rod("iron", Vector3(9.2, 6.4, 0), Vector3(9.2, 6.4, -1.5), .03); k.box("img/sign_pub", Vector3(9.17, 5.2, -1.45), Vector3(.05, 1.0, 1.15), 63, false)
	room(k, .35, .35, L - .35, D - .35, 0, H - .1, "i_wood2", "i_ceil"); for i in 5: k.box("wood_d", Vector3(.35, H - .36, 1.6 + i * 2.4), Vector3(L - .7, .26, .2), 63, false)
	for b in N: if b.k == "glass": var c := Vector3(L - b.u - 1.05, 1.875, .17); glass(w, T * c, PI, Vector2(2.0, 1.7)); sash(k, c, -X, 2.1, 1.75, "wood_d"); w.spots.get_or_add("pubwin", []).append(T * (c + Vector3(0, -.85, .3)))
	for u in [4.1, 9.1]: var c := Vector3(.17, 1.875, u); glass(w, T * c, PI / 2, Vector2(2.1, 1.7)); sash(k, c, Z, 2.2, 1.75, "wood_d")
	w.refs.pubdoor = door(w, T * Vector3(L - 8.72, 0, .17), PI, {w = 1.12, h = 2.42, style = "door", tint = Color(.10, .20, .16), id = "pub", hp = 260.0}); w.refs.pubback = door(w, T * Vector3(14.62, 0, D - .17), 0, {w = .97, h = 2.06, id = "pubback", metal = true, style = "sheet", tint = Color(.6, .6, .6)})
	# bar
	k.prop("pub_bar", Vector3(5.2, 0, 9.6), PI, 1, 1); k.prop("pub_bar", Vector3(9.6, 0, 9.6), PI, 1, 1)
	for i in 3: k.prop("pub_wall", Vector3(4.6 + i * 3.35, .8, 12.9), PI, 1.0, 0)
	k.box("panel", Vector3(2.9, 0, 12.55), Vector3(10.1, .85, .6)); for i in 26: k.prop("wine_bottles_01_%d" % (i % 4), Vector3(3.1 + i * .38, .87, 12.75 + k.rng.randf() * .12), i, 1, 0)
	for i in 6: k.prop("bar_chair_round_01", Vector3(3.6 + i * 1.35, 0, 7.9), i * 1.1, 1, 0)
	k.prop("wine_barrel_01", Vector3(1.0, 0, 12.4), 0); k.prop("wine_barrel_01", Vector3(1.9, 0, 12.6), 1); for q in [[3.4, 3.0], [8.0, 4.4], [14.6, 3.4], [15.4, 8.4]]: k.prop("round_wooden_table_01", Vector3(q[0], 0, q[1]), q[0], .8); for a in 3: k.prop("painted_wooden_chair_01", Vector3(q[0] + cos(a * 2.1 + q[1]) * .95, 0, q[1] + sin(a * 2.1 + q[1]) * .95), -a * 2.1 - q[1] + PI / 2 + PI, 1, 1)
	k.prop("dartboard", Vector3(L - .40, 1.7, 6.4), -PI / 2, 1, 0); for q in [[2.6, "fancy_picture_frame_01"], [6.4, "hanging_picture_frame_01"], [11.0, "fancy_picture_frame_01"]]: k.prop(q[1], Vector3(L - .37, 1.5, q[0]), -PI / 2, 1, 0)
	k.prop("vintage_day_bed", Vector3(16.6, 0, 11.4), 0); k.box("wood_d", Vector3(L - 1.0, 0, 9.2), Vector3(.62, 1.3, 1.5)); for i in 3: k.quad("#3a2010:.9", Vector3(.6 + i, .02, 1.6), Vector3(1.2 + i, .02, 1.6), Vector3(1.2 + i, .02, 1.0), Vector3(.6 + i, .02, 1.0))
	note(w, "note_pub", "note on the bar", "House rules. 1: lights off after 6. 2: no one opens the cellar. 3: check everyone for bites. 4: even me. Frank", T * Vector3(7.4, 1.115, 9.0), PI, true); box3(w, "painted_wooden_cabinet", T * Vector3(17.5, 0, 1.6), -PI / 2, "cabinet", [["planks", 2], ["ammo_shotgun", 4]]); w.refs.pubgun = pick(w, "shotgun", T * Vector3(4.6, 1.14, 9.5), .3, 2, Vector3(0, 0, PI / 2 * 0 + .0)); pick(w, "planks", T * Vector3(12.4, .04, 1.4), .2).n = 4; pick(w, "water", T * Vector3(8.6, 1.12, 9.5), 1)
	for c in [[3.4, .82, 3.0], [8.0, .82, 4.4], [10.4, 1.12, 9.4], [15.4, .82, 8.4]]: w.candle(T * Vector3(c[0], c[1], c[2]))
	w.spots.pub = T * Vector3(9.2, 0, 5.8); w.spots.frank = T * Vector3(7.4, 0, 11.2); w.spots.priya = T * Vector3(14.0, 0, 9.0); w.spots.tom = T * Vector3(4.6, 0, 5.2); w.spots.pubfront = T * Vector3(9.2, 0, -3.0); w.probe(T * Vector3(L / 2, 1.8, D / 2), Vector3(L - .5, 3.7, D - .5), .06, Color(1, .8, .6)); k.xf = Transform3D()

# ==================== viaduct safehouse: arch at x 96..104, z -112..-100 ====================
static func arch_house(w: Node3D, k: Kit) -> void:
	var T := Transform3D(Basis(), Vector3(96, .02, -112)); k.xf = T; room(k, 0, 0, 8, 11.6, 0, 6.5, "i_conc", "i_brick"); k.quad("i_brick", Vector3(0, 0, 0), Vector3(8, 0, 0), Vector3(8, 6.6, 0), Vector3(0, 6.6, 0)); k.hull(Vector3(0, 0, -.4), Vector3(8, 6, .4)); k.quad("i_brick", Vector3(0, 0, 11.6), Vector3(0, 0, 0), Vector3(0, 6, 0), Vector3(0, 6, 11.6)); k.quad("i_brick", Vector3(8, 0, 0), Vector3(8, 0, 11.6), Vector3(8, 6, 11.6), Vector3(8, 6, 0))
	k.wall(Vector3(0, 0, 11.6), Vector3.RIGHT, 8, 6.2, .25, [{u = 1.2, w = 1.0, y = 0, h = 2.1, k = "door", sill = false}, {u = 3.4, w = 3.2, y = 0, h = 2.7, k = "shut", sill = false, tint = Color(.35, .5, .6)}], "brick_d", "i_brick"); w.refs.safedoor = door(w, T * Vector3(1.22, 0, 11.48), 0, {w = .97, h = 2.06, metal = true, style = "sheet", tint = Color(.35, .5, .6), id = "safe", hp = 600.0})
	k.prop("vintage_day_bed", Vector3(1.6, 0, 2.0), PI / 2 * 0); k.prop("ArmChair_01", Vector3(5.6, 0, 3.2), -1.2); k.prop("WoodenTable_01", Vector3(5.6, 0, 1.0), 0); k.prop("steel_frame_shelves_01", Vector3(7.6, 0, 6.6), -PI / 2, 1, 1, "metal"); k.prop("metal_jerrycan", Vector3(7.4, 0, 8.0), .4); k.prop("metal_jerrycan", Vector3(7.3, 0, 8.5), .1); k.prop("portable_generator", Vector3(6.8, 0, 9.8), .3); k.prop("old_tyre", Vector3(.6, .3, 8.0), PI / 2, 1, 0); k.prop("boombox", Vector3(5.3, .56, 1.0), 0, .8, 0); k.prop("wooden_crate_01_0", Vector3(.7, 0, 6.2), .1); k.quad("i_carpet", Vector3(2.4, .012, 5.4), Vector3(6.4, .012, 5.4), Vector3(6.4, .012, 2.4), Vector3(2.4, .012, 2.4))
	Streets.poster(k, "graf_sorry", Vector3(4.0, 2.4, .02), 0, 2.6, 1.3); for i in 4: Streets.poster(k, "poster_missing_%d" % i, Vector3(.02, 1.6, 4.4 + i * .55), PI / 2)
	var s := Usables.Switch.new(); s.text = "Rest and save"; s.once = false; s.hold_time = 1.0; w.add_child(s); s.position = T * Vector3(1.6, .9, 2.0); s.cb = w.rest; box3(w, "old_military_crate_0", T * Vector3(3.6, 0, .8), 0, "supply crate", [["bandage", 2], ["ammo_pistol", 13], ["water", 2], ["beans", 2]]); box3(w, "painted_wooden_cabinet", T * Vector3(.8, 0, 9.6), PI / 2, "workbench", [["planks", 4], ["battery", 2], ["molotov", 2]]); w.candle(T * Vector3(5.9, .57, 1.0)); w.candle(T * Vector3(.7, .36, 6.2)); w.spots.safehouse = T * Vector3(4, 0, 7); w.probe(T * Vector3(4, 3, 5.8), Vector3(8, 6.6, 11.4), .04, Color(1, .8, .6)); k.xf = Transform3D()
static func viaduct(k: Kit) -> void:
	var x := 32.4; var D := 11.6
	while x < 262:
		var safe := absf(x - 94.8) < .5; k.box("brick_d", Vector3(x - 1.2, 0, -112), Vector3(2.4, 7.6, D), 63, true)
		var q := 10
		for i in q:
			# arch ring
			var a0 := PI - PI * i / q; var a1 := PI - PI * (i + 1) / q; var c := x + 5.2; var r := 4.0; var A := Vector3(c + cos(a0) * r, 2.4 + sin(a0) * r, 0); var B := Vector3(c + cos(a1) * r, 2.4 + sin(a1) * r, 0)
			for z in [[-112.0 + D, 1], [-112.0, -1]]:
				var o := Vector3(0, 0, z[0])
				if z[1] > 0: k.quad("brick_d", A + o, B + o, Vector3(B.x, 7.6, z[0]), Vector3(A.x, 7.6, z[0]))
				else: k.quad("brick_d", B + o, A + o, Vector3(A.x, 7.6, z[0]), Vector3(B.x, 7.6, z[0]))
			k.quad("brick_d", Vector3(A.x, A.y, -112 + D), Vector3(A.x, A.y, -112), Vector3(B.x, B.y, -112), Vector3(B.x, B.y, -112 + D), Rect2(), Color(.7, .7, .7))
		if not safe: k.wall(Vector3(x + 1.2, 0, -112 + D - 1.2), Vector3.RIGHT, 8.0, 6.4, .3, [{u = 1.4, w = 5.2, y = 0, h = 3.0, k = "shut", sill = false, tint = [Color(.3, .4, .5), Color(.5, .3, .25), Color(.35, .42, .35)][int(x) % 3]}], "brick_d", ""); k.hull(Vector3(x + 1.2, 0, -112 + D - 1.6), Vector3(8.0, 6.4, .4))
		x += 10.4
	k.box("brick_d", Vector3(30, 7.6, -112.1), Vector3(236, 1.5, D + .2)); k.box("trim", Vector3(30, 7.5, -112.3), Vector3(236, .22, D + .6), 63, false); for i in 8: k.box("iron", Vector3(52 + i * 28, 9.1, -101.6), Vector3(.25, 5, .25), 63, false); k.rod("iron", Vector3(52 + i * 28, 13.6, -101.5), Vector3(52 + i * 28, 13.2, -107), .06); if i < 7: k.rod("iron", Vector3(52 + i * 28, 13.2, -106), Vector3(80 + i * 28, 13.2, -106), .015, 3)
