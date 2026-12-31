class_name Streets
## Exterior London: terraces, roads, bridge, west bank and street dressing. All functions build into a Kit.
const STY := {
	stock = {m = "brick_y", trim = 1, shop = .5}, red = {m = "brick_r", trim = 2, shop = .5}, dark = {m = "brick_d", trim = 1, shop = .5}, stucco = {m = "stucco", trim = 2, shop = .3}, london = {m = "brick_l", trim = 1, shop = .5}, stone = {m = "stone", trim = 2, office = true, shop = .8}, council = {m = "conc", trim = 0, office = true, shop = .4}}

## one terrace house or office. o = left corner of the facade (seen from outside), d = travel direction
static func bld(k: Kit, o: Vector3, d: Vector3, W: float, floors: int, sty: String, D := 10.5, shop := -1, endl := false, endr := false) -> float:
	var s: Dictionary = STY[sty]; var n := d.cross(Vector3.UP); var r := k.rng; var g := 3.7; var fh := 3.15 if not s.get("office") else 3.4; var H := g + fh * (floors - 1); var tint := Color.WHITE * r.randf_range(.82, 1.08); tint.a = 1; var ops := []; var has_shop := shop >= 0; var office: bool = s.get("office", false)
	var bays := maxi(2, roundi(W / (2.35 if not office else 2.1))); var bw := W / bays; var ww := 1.08 if not office else bw - .45
	for f in range(1, floors):
		var wh := (1.95 if f == 1 else (1.7 if f == 2 else 1.4)) if not office else 2.1; var y := g + fh * (f - 1) + (.75 if not office else .7)
		for b in bays: ops.append({u = snappedf(bw * (b + .5) - ww * .5, .001), w = ww, y = y, h = wh, k = "office" if office else "fake", lintel = (2 if f <= 2 and s.trim == 2 else 1) if s.trim > 0 else 0})
	k.wall(o + Vector3(0, g, 0), d, W, H - g + .95, .35, ops.map(func(q): var c = q.duplicate(); c.y -= g; return c), s.m, "", false, tint)
	# ground floor
	if has_shop:
		var dx := .35 if r.randf() < .5 else W - 1.35; var gops := []; var closed := r.randf() < .32; var sx := 1.55 if dx < 1 else .35
		gops.append({u = dx, w = 1.0, y = .14, h = 2.65, k = "fdoor", sill = false}); gops.append({u = sx, w = W - 1.9, y = .55 if not closed else .14, h = 2.25 if not closed else 2.66, k = "shut" if closed else "shop", sill = false, r = .22, tint = [Color(.7, .72, .75), Color(.35, .45, .40), Color(.6, .35, .3)][r.randi() % 3]})
		var pc: Color = [Color(.16, .24, .22), Color(.30, .10, .09), Color(.10, .13, .22), Color(.38, .36, .30), Color(.09, .09, .10)][r.randi() % 5]; k.wall(o, d, W, 2.95, .3, gops, "wpaint", "", false, pc * 2.2); k.obox("wpaint", o + Vector3(0, 2.95, 0), d, n, W, .75, .10, .1, pc * 2.0); var iw := minf(W - .5, 4.6); var c := o + d * (W - iw) * .5 + n * .115 + Vector3(0, 3.02, 0); k.quad("img/sign_s%d" % (shop % 10), c, c + d * iw, c + d * iw + Vector3(0, .60, 0), c + Vector3(0, .60, 0), Rect2(0, 0, 1, 1), Color(.75, .74, .72)); k.obox("trim", o + Vector3(0, 3.70, 0), d, n, W, .13, .24, .1); for e in [0.0, W - .26]: k.obox("wpaint", o + d * e, d, n, .26, 3.7, .07, .05, pc * 1.7)
	else:
		var gm: String = "stucco" if sty in ["stock", "london", "stucco"] and r.randf() < .75 else s.m
		var gops := []
		var db := r.randi() % bays
		for b in bays:
			if b == db: gops.append({u = snappedf(bw * (b + .5) - .52, .001), w = 1.04, y = .32, h = 2.7, k = "fdoor", sill = false, lintel = 2})
			else: gops.append({u = snappedf(bw * (b + .5) - ww * .5, .001), w = ww, y = 1.02, h = 1.9, k = "office" if office else "fake", lintel = 1})
		k.wall(o, d, W, g, .35, gops, gm, "", false, tint); k.obox("trim", o + Vector3(0, g - .14, 0), d, n, W, .26, .07, .05); k.obox("block", o, d, n, W, .45, .05, .02)
		var du := bw * (db + .5); for q in 2: var p := o + d * (du - .8) + n * (.34 * (2 - q)); k.obox("kerb", o + d * (du - .8) + Vector3(0, .12, 0) + n * 0, d, n, 1.6, .10 * (q + 1), .36 * (2 - q), 0)
		# area railings
		var x := .15; while x < W - .1:
			if absf(x - du) > .85: k.obox("iron", o + d * x + Vector3(0, .12, 0), d, n, .022, 1.02, .98, -.955)
			x += .15
		for y in [.22, 1.02]: for sg in [[0.0, du - .85], [du + .85, W]]: if sg[1] - sg[0] > .2: k.obox("iron", o + d * sg[0] + Vector3(0, y, 0), d, n, sg[1] - sg[0], .035, .985, -.95)
	# cornice, bands, parapet
	k.obox("trim", o + Vector3(0, H + .12, 0), d, n, W, .16, .30, .05, tint); k.obox("trim", o + Vector3(0, H - .06, 0), d, n, W, .18, .15, .05, tint); k.obox("trim", o + Vector3(0, H + .92, 0), d, n, W, .09, .08, .40)
	if sty == "red": for f in range(1, floors): k.obox("trim", o + Vector3(0, g + fh * (f - 1) + .52, 0), d, n, W, .14, .03, .05)
	if sty == "council": for f in range(1, floors): k.obox("conc", o + Vector3(0, g + fh * (f - 1) - .1, 0), d, n, W, .32, .06, .05, Color(.8, .8, .8))
	# quoins and drainpipe
	k.rod("iron", o + d * .12 + n * .08, o + d * .12 + n * .08 + Vector3(0, H + .1, 0), .045, 6); for y in [1.2, 4.4, 7.6]: if y < H: k.obox("iron", o + d * .06 + Vector3(0, y, 0), d, n, .12, .06, .13, 0)
	# roof and back
	var b0 := o - n * D; var yr := H + .35; k.quad("felt", o + Vector3(0, yr, 0) - n * .3, o + d * W + Vector3(0, yr, 0) - n * .3, b0 + d * W + Vector3(0, yr, 0), b0 + Vector3(0, yr, 0)); k.obox(s.m, o - n * .33 + d * W + Vector3(0, yr, 0), -d, -n, W, .6, .02, 0)
	var bo := []; for f in range(1, floors): for b in 2: bo.append({u = snappedf(W * (.28 + .44 * b) - .5, .001), w = 1.0, y = g + fh * (f - 1) + .8, h = 1.45, k = "fake"})
	k.wall(b0 + d * W, -d, W, H + .95, .3, bo, s.m if sty != "stucco" else "brick_y", "", false, tint * .85)
	for e in [[endl, o - n * D, n, 0], [endr, o + d * W, -n, 1]]: var a: Vector3 = e[1]; k.quad(s.m, a, a + e[2] * D, a + e[2] * D + Vector3(0, H + .95, 0), a + Vector3(0, H + .95, 0), Rect2(), tint * .9)
	k.quad(s.m, b0 + Vector3(0, H, 0) + d * .3 + n * D, b0 + Vector3(0, H, 0) + d * .3, b0 + d * .3 + Vector3(0, yr + .6, 0), b0 + d * .3 + n * D + Vector3(0, yr + .6, 0), Rect2(), tint * .8)
	if not office:
		# chimney stacks
		var cs := o - n * r.randf_range(2.5, 6.5) + d * .05; k.obox(s.m, cs + Vector3(0, yr, 0), d, n, .62, 2.1, .75, .75, tint * .8); k.obox("trim", cs + Vector3(0, yr + 2.1, 0) - d * .05, d, n, .72, .12, .8, .8); for q in 4: k.lathe("#8a4a34:.9", cs + d * .31 + n * (-.55 + q * .37) + Vector3(0, yr + 2.2, 0), [[.10, 0], [.085, .1], [.08, .42], [.105, .45], [.105, .5]], 7, false)
		if r.randf() < .5: var a := cs + d * .3 + Vector3(0, yr + 2.2, 0); k.rod("iron", a, a + Vector3(0, 1.7, 0), .018, 4); for q in 5: k.rod("iron", a + Vector3(-.3, 1.65 - q * .02, -.4 + q * .2), a + Vector3(.3, 1.65 - q * .02, -.4 + q * .2), .008, 3)
	# merged collision
	var c := o + d * W * .5 - n * D * .5 + Vector3(0, yr * .5 - .1, 0); k.hull_x(Transform3D(Basis(d, Vector3.UP, n), c), Vector3(W, yr + .2, D)); k.hull_x(Transform3D(Basis(d, Vector3.UP, n), o + d * W * .5 - n * .17 + Vector3(0, H + .5, 0)), Vector3(W, 1.0, .34))
	return H
static func row(k: Kit, o: Vector3, d: Vector3, L: float, stys: Array, fl := Vector2i(3, 4), D := 10.5, shops := .5, endl := true, endr := true) -> void:
	var x := 0.0; var i := 0; var count := maxi(1, roundi(L / 6.6)); var ws := []; var sum := 0.0
	for q in count: var w := k.rng.randf_range(5.4, 7.8); ws.append(w); sum += w
	var sty: String = stys[0]; var f := fl.x
	for q in count:
		var w: float = ws[q] * L / sum; if q % 3 == 0 or k.rng.randf() < .3: sty = stys[k.rng.randi() % stys.size()]; f = k.rng.randi_range(fl.x, fl.y)
		bld(k, o + d * x, d, w, f, sty, D, k.rng.randi() % 10 if k.rng.randf() < shops else -1, true, true); x += w; i += 1

## [x, z, road runs along x, road width]
const CROSSINGS := [[62, 0, true, 14], [46, 0, true, 14], [146, 0, true, 14], [160, 0, true, 14], [54, 9, false, 12], [54, -9, false, 12], [153, 9, false, 10], [153, -9, false, 10], [153, 90, false, 10]]
static func road(k: Kit, x0: float, z0: float, x1: float, z1: float, alongx: bool, m := "road") -> void:
	k.floor_(m, x0, z0, x1, z1, 0, .4)
	var L := x1 - x0 if alongx else z1 - z0
	var c := (z0 + z1) * .5 if alongx else (x0 + x1) * .5
	var q := func(a0: float, b0: float, a1: float, b1: float, mat: String):
		if alongx: k.quad(mat, Vector3(x0 + a0, .012, b1), Vector3(x0 + a1, .012, b1), Vector3(x0 + a1, .012, b0), Vector3(x0 + a0, .012, b0))
		else: k.quad(mat, Vector3(b0, .012, z0 + a1), Vector3(b1, .012, z0 + a1), Vector3(b1, .012, z0 + a0), Vector3(b0, .012, z0 + a0))
	var a := 1.0
	while a < L - 3:
		var mid := (x0 if alongx else z0) + a + 1.0
		var free := true
		for z in CROSSINGS: # no centre line on a crossing
			if z[2] == alongx and absf((z[1] if alongx else z[0]) - c) < 6 and absf((z[0] if alongx else z[1]) - mid) < 3.0: free = false
		if free: q.call(a, c - .05, a + 2.0, c + .05, "paint_w")
		a += 5.0
	var e0 := z0 if alongx else x0; var e1 := z1 if alongx else x1
	for o in [.28, .48]: q.call(0, e0 + o, L, e0 + o + .07, "paint_y"); q.call(0, e1 - o - .07, L, e1 - o, "paint_y")
static func pavement(k: Kit, x0: float, z0: float, x1: float, z1: float, kerb := 0) -> void:
	## kerb bits: 1 +x 2 -x 4 +z 8 -z
	k.floor_("pave", x0, z0, x1, z1, .12, .45); var t := .28
	if kerb & 1: k.box("kerb", Vector3(x1 - t, -.05, z0), Vector3(t, .175, z1 - z0), 5, false)
	if kerb & 2: k.box("kerb", Vector3(x0, -.05, z0), Vector3(t, .175, z1 - z0), 6, false)
	if kerb & 4: k.box("kerb", Vector3(x0, -.05, z1 - t), Vector3(x1 - x0, .175, t), 20, false)
	if kerb & 8: k.box("kerb", Vector3(x0, -.05, z0), Vector3(x1 - x0, .175, t), 36, false)
static func zebra(k: Kit, x: float, z: float, alongx: bool, W: float) -> void:
	## stripes across a road; W road width
	var n := int(W / 1.2); for i in n:
		var o := -W * .5 + .35 + i * 1.2; if alongx: k.quad("paint_w", Vector3(x - 1.6, .014, z + o + .6), Vector3(x + 1.6, .014, z + o + .6), Vector3(x + 1.6, .014, z + o), Vector3(x - 1.6, .014, z + o))
		else: k.quad("paint_w", Vector3(x + o, .014, z + 1.6), Vector3(x + o + .6, .014, z + 1.6), Vector3(x + o + .6, .014, z - 1.6), Vector3(x + o, .014, z - 1.6))
static func lamp(k: Kit, p: Vector3, yaw := 0.0) -> void: k.prop("lamp_v", p, yaw, 1.15, 0); k.hull(p + Vector3(-.12, 0, -.12), Vector3(.24, 4, .24), "metal")
static func traffic_light(k: Kit, p: Vector3, yaw: float) -> void:
	var t := k.xf; k.xf = t * Transform3D(Basis(Vector3.UP, yaw), p); k.lathe("#1b1c1d:.5", Vector3.ZERO, [[.10, 0], [.10, .25], [.057, .3], [.057, 3.3]], 8); k.box("#0c0d0e:.5", Vector3(-.16, 2.35, .06), Vector3(.32, .95, .20), 63, false); for i in 3: var y := 3.14 - i * .31; k.lathe("#0c0d0e:.6", Vector3(0, y, .26), [[.0, 0]], 6, false); k.quad(["#3a0806:.25", "#3a2405:.25", "#062a10:.25"][i], Vector3(-.105, y - .105, .262), Vector3(.105, y - .105, .262), Vector3(.105, y + .105, .262), Vector3(-.105, y + .105, .262)); k.box("#0c0d0e:.6", Vector3(-.12, y + .09, .26), Vector3(.24, .02, .16), 63, false)
	k.xf = t
static func postbox(k: Kit, p: Vector3) -> void: k.lathe("#7d0d0a:.35", p, [[.0, .0], [.27, .0], [.27, .12], [.235, .15], [.235, 1.36], [.29, 1.40], [.29, 1.46], [.25, 1.54], [.12, 1.61], [0, 1.63]], 16, true); k.box("#050505:.8", p + Vector3(-.10, 1.22, .222), Vector3(.20, .035, .02), 63, false); k.box("#d9d6cc:.6", p + Vector3(-.07, .95, .225), Vector3(.14, .18, .012), 63, false); k.box("#111:.5", p + Vector3(-.25, 0, -.25), Vector3(.5, .05, .5), 63, false)
static func bollard(k: Kit, p: Vector3) -> void: k.lathe("#141516:.45", p, [[.11, 0], [.11, .12], [.075, .16], [.065, .78], [.085, .82], [.085, .88], [.04, .98], [0, 1.0]], 8)
static func street_sign(k: Kit, img: String, p: Vector3, yaw: float) -> void:
	var t := k.xf; k.xf = t * Transform3D(Basis(Vector3.UP, yaw), p); k.quad("img/" + img, Vector3(-.6, 0, .02), Vector3(.6, 0, .02), Vector3(.6, .32, .02), Vector3(-.6, .32, .02), Rect2(0, 0, 1, 1)); k.box("#0a0a0a:.5", Vector3(-.62, -.02, -.02), Vector3(1.24, .36, .035), 63, false); k.xf = t
static func poster(k: Kit, img: String, p: Vector3, yaw: float, w := .42, h := .6, tilt := 0.0) -> void:
	var t := k.xf; k.xf = t * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt), p); k.quad(("dec/" if img.begins_with("graf") or img.begins_with("blood") or img.begins_with("hand") or img.begins_with("grime") else "img/") + img, Vector3(-w * .5, -h * .5, 0), Vector3(w * .5, -h * .5, 0), Vector3(w * .5, h * .5, 0), Vector3(-w * .5, h * .5, 0), Rect2(0, 0, 1, 1), Color(.8, .79, .76)); k.xf = t
static func papers(k: Kit, x0: float, z0: float, x1: float, z1: float, y: float, n: int) -> void:
	for i in n: var t := k.xf; var a := k.rng.randf() * TAU; k.xf = t * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI / 2), Vector3(k.rng.randf_range(x0, x1), y + .016 + i * .0002, k.rng.randf_range(z0, z1))); var im: String = ["poster_gov", "poster_missing_%d" % (i % 4), "note_tube", "note_flat"][k.rng.randi() % 4]; k.quad("img/" + im, Vector3(-.11, -.15, 0), Vector3(.11, -.15, 0), Vector3(.11, .15, 0), Vector3(-.11, .15, 0), Rect2(0, 0, 1, 1), Color(.6, .58, .54)); k.xf = t
static func blood_floor(k: Kit, p: Vector3, s := 1.6) -> void: var t := k.xf; k.xf = t * Transform3D(Basis(Vector3.UP, k.rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2), p + Vector3(0, .018, 0)); k.quad("dec/blood_%d" % (k.rng.randi() % 4), Vector3(-s / 2, -s / 2, 0), Vector3(s / 2, -s / 2, 0), Vector3(s / 2, s / 2, 0), Vector3(-s / 2, s / 2, 0), Rect2(0, 0, 1, 1), Color(.35, .22, .22)); k.xf = t
static func weeds(k: Kit, a: Vector3, b: Vector3, n: int) -> void: for i in n: var p := a.lerp(b, k.rng.randf()) + Vector3(k.rng.randf_range(-.1, .1), 0, k.rng.randf_range(-.1, .1)); k.prop(["weed_plant_02_0", "weed_plant_02_1", "weed_plant_02_2", "nettle_plant_4", "shrub_03_0", "shrub_03_2"][k.rng.randi() % 6], p, k.rng.randf() * TAU, k.rng.randf_range(1.0, 2.2), 0)
static func bags(k: Kit, p: Vector3, n: int) -> void: for i in n: k.prop("trashbag", p + Vector3(k.rng.randf_range(-.8, .8), 0, k.rng.randf_range(-.5, .5)), k.rng.randf() * TAU, k.rng.randf_range(.9, 1.3), 0)

# ---------- vehicles ----------
const PAINT := [Color(.10, .105, .115), Color(.33, .34, .35), Color(.42, .42, .41), Color(.04, .07, .14), Color(.20, .02, .018), Color(.03, .03, .032), Color(.12, .14, .11), Color(.30, .27, .22)]
static func car(w: Node, k: Kit, n: String, p: Vector3, yaw: float, roll := 0.0) -> Node3D:
	var i := k.inst(n, p, yaw); if roll != 0: i.transform = k.xf * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll), p)
	var c: Color = PAINT[k.rng.randi() % PAINT.size()]; var d := k.dim(n); var s := Vector3(d[2][0], d[2][1], d[2][2])
	for m: MeshInstance3D in i.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 190; for q in m.mesh.get_surface_count():
			var mt: BaseMaterial3D = m.mesh.surface_get_material(q); var nm := mt.resource_name; var key := n + nm + str(c)
			if not Kit.M.has(key):
				var u: BaseMaterial3D = mt.duplicate()
				if n.begins_with("car_") and nm.begins_with("Body"): u.albedo_color = c; u.metallic = .55; u.roughness = .34; u.clearcoat_enabled = true; u.clearcoat = .5; u.clearcoat_roughness = .15
				elif "lass" in nm: u.albedo_color = Color(.015, .018, .02, .88); u.roughness = .06; u.metallic = .2
				elif n.begins_with("burnt"): u.albedo_color = Color(.30, .26, .24); u.roughness = .95; u.metallic = .1
				else: u.roughness = minf(u.roughness, .62)
				Kit.M[key] = u
			m.set_surface_override_material(q, Kit.M[key])
	var B := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll); var big := n in ["bus", "ambulance", "van", "tube_59", "tube_s"] or n.begins_with("burnt"); var cy := s.y * .5 + float(d[1][1])
	if big: k.hull_x(Transform3D(B, p + B * Vector3(0, cy, 0)), s * Vector3(.96, 1, .98), "metal")
	else: k.hull_x(Transform3D(B, p + B * Vector3(0, s.y * .32, 0)), Vector3(s.x * .93, s.y * .56, s.z * .97), "metal"); k.hull_x(Transform3D(B, p + B * Vector3(0, s.y * .76, -s.z * .06)), Vector3(s.x * .74, s.y * .46, s.z * .46), "metal")
	return i

# ---------- bridge ----------
static func deck_y(x: float) -> float: return 2.4 * (1.0 - pow((x + 75.0) / 75.0, 2)) if x < 0 and x > -150 else 0.0
static func bridge(k: Kit) -> void:
	var N := 30; var S := 150.0 / N
	for i in N:
		var x0 := -150 + i * S; var x1 := x0 + S; var y0 := deck_y(x0); var y1 := deck_y(x1); var m := Vector3((x0 + x1) / 2, (y0 + y1) / 2, 0); var a := atan2(y1 - y0, S); var L := Vector2(S, y1 - y0).length()
		k.quad("road", Vector3(x0, y0, 7.2), Vector3(x1, y1, 7.2), Vector3(x1, y1, -7.2), Vector3(x0, y0, -7.2)); k.hull_x(Transform3D(Basis(Vector3.BACK, a), m - Vector3(0, .3, 0)), Vector3(L + .05, .6, 26), "stone")
		for s in [1.0, -1.0]:
			var z0: float = 7.2 * s; var z1: float = 12.4 * s; var lo := minf(z0, z1); var hi := maxf(z0, z1); k.quad("pave", Vector3(x0, y0 + .14, hi), Vector3(x1, y1 + .14, hi), Vector3(x1, y1 + .14, lo), Vector3(x0, y0 + .14, lo)); k.hull_x(Transform3D(Basis(Vector3.BACK, a), m + Vector3(0, .04, (z0 + z1) / 2)), Vector3(L + .05, .2, 5.2), "stone")
			if s > 0: k.quad("kerb", Vector3(x1, y1 - .02, z0), Vector3(x0, y0 - .02, z0), Vector3(x0, y0 + .15, z0), Vector3(x1, y1 + .15, z0))
			else: k.quad("kerb", Vector3(x0, y0 - .02, z0), Vector3(x1, y1 - .02, z0), Vector3(x1, y1 + .15, z0), Vector3(x0, y0 + .15, z0))
			if i % 2 == 0: k.quad("paint_w", Vector3(x0, y0 + .015, .06 + 0 * s), Vector3(x0 + 2.4, lerpf(y0, y1, .48) + .015, .06), Vector3(x0 + 2.4, lerpf(y0, y1, .48) + .015, -.06), Vector3(x0, y0 + .015, -.06)) if s > 0 else null
			# cast iron parapet with trefoil openings
			var zp: float = 12.4 * s; var dr := Vector3(S, y1 - y0, 0).normalized(); var up := Vector3.UP; var P := func(u: float, y: float, z: float) -> Vector3: return Vector3(x0 + u, lerpf(y0, y1, u / S) + y, z)
			for q in [[.10, .34, .24], [1.02, 1.14, .30]]:
				# rails
				var zz: float = q[2] * .5
				for e in [[zp + zz, 1], [zp - zz, -1]]:
					if e[1] > 0: k.quad("iron_g", P.call(0, q[0], e[0]), P.call(S, q[0], e[0]), P.call(S, q[1], e[0]), P.call(0, q[1], e[0]))
					else: k.quad("iron_g", P.call(S, q[0], e[0]), P.call(0, q[0], e[0]), P.call(0, q[1], e[0]), P.call(S, q[1], e[0]))
				k.quad("iron_g", P.call(0, q[1], zp + zz), P.call(S, q[1], zp + zz), P.call(S, q[1], zp - zz), P.call(0, q[1], zp - zz))
			var u := 0.0; while u < S - .01:
				var uu := u + .28; k.quad("iron_g", P.call(u, .34, zp + .05), P.call(u + .11, .34, zp + .05), P.call(u + .11, 1.02, zp + .05), P.call(u, 1.02, zp + .05)); k.quad("iron_g", P.call(u + .11, .34, zp - .05), P.call(u, .34, zp - .05), P.call(u, 1.02, zp - .05), P.call(u + .11, 1.02, zp - .05)); k.quad("iron_g", P.call(u + .11, .34, zp + .05), P.call(u + .11, .34, zp - .05), P.call(u + .11, 1.02, zp - .05), P.call(u + .11, 1.02, zp + .05)); k.quad("iron_g", P.call(u, .34, zp - .05), P.call(u, .34, zp + .05), P.call(u, 1.02, zp + .05), P.call(u, 1.02, zp - .05))
				for h in [.80, .92]: k.quad("iron_g", P.call(u, h, zp + .04), P.call(u + .5, h, zp + .04), P.call(u + .5, h + .10, zp + .04), P.call(u, h + .10, zp + .04)); k.quad("iron_g", P.call(u + .5, h, zp - .04), P.call(u, h, zp - .04), P.call(u, h + .10, zp - .04), P.call(u + .5, h + .10, zp - .04))
				u += .5
			k.hull_x(Transform3D(Basis(Vector3.BACK, a), Vector3(m.x, m.y + .6, zp)), Vector3(L + .05, 1.25, .3), "metal")
	# spans, piers and lamps
	for i in 8:
		var x := -150.0 + i * 150.0 / 7; if i > 0 and i < 7: k.box("block", Vector3(x - 1.7, -9, -14.6), Vector3(3.4, 9 + deck_y(x) - .2, 29.2), 63, false); for s in [1.0, -1.0]: k.lathe("block", Vector3(x, 0, 13.6 * s), [[2.0, -9], [2.0, -3.2], [1.5, -2.8], [1.5, deck_y(x) + .1]], 8, false)
		for s in [1.0, -1.0]:
			var p := Vector3(x, deck_y(x), 12.4 * s); k.box("block", p + Vector3(-.75, -.1, -.45), Vector3(1.5, 1.5, .9)); triple_lamp(k, p + Vector3(0, 1.4, 0))
		if i < 7:
			var x1 := x + 150.0 / 7; var q := 14
			for s in [1.0, -1.0]:
				var z: float = 13.0 * s
				for j in q:
					var a0 := x + (x1 - x) * j / q
					var a1 := x + (x1 - x) * (j + 1) / q
					var A := Vector3(a0, _arc(a0, x, x1), z); var B := Vector3(a1, _arc(a1, x, x1), z); var C := Vector3(a1, deck_y(a1) + .16, z); var D := Vector3(a0, deck_y(a0) + .16, z); if s > 0: k.quad("iron_g", A, B, C, D)
					else: k.quad("iron_g", B, A, D, C)
					if s > 0: k.quad("iron_g", Vector3(a0, A.y, -13), Vector3(a1, B.y, -13), B, A, Rect2(), Color(.6, .6, .6))
static func _arc(xx: float, x: float, x1: float) -> float:
	var t := (xx - x) / (x1 - x) * 2 - 1
	return -4.6 + 4.6 * sqrt(maxf(0, 1 - t * t * .93)) + deck_y(xx) * .8 - .75
static func triple_lamp(k: Kit, p: Vector3) -> void:
	k.lathe("iron_g", p, [[.34, 0], [.34, .25], [.22, .35], [.24, .8], [.12, .95], [.085, 2.6], [.13, 2.7], [.06, 2.85], [.05, 3.5]], 8, false)
	for a in [0.0, TAU / 3, TAU * 2 / 3]: var o := Vector3(cos(a), 0, sin(a)); k.rod("iron_g", p + Vector3(0, 2.55, 0), p + o * .5 + Vector3(0, 2.72, 0), .03, 5); lantern(k, p + o * .5 + Vector3(0, 2.72, 0), .8)
	lantern(k, p + Vector3(0, 3.5, 0), 1.0)
static func lantern(k: Kit, p: Vector3, s: float) -> void: k.lathe("#c9c4b0:.25", p, [[.09 * s, .04], [.17 * s, .42 * s]], 6, false); k.lathe("iron_g", p, [[.03, 0], [.10 * s, .03], [.10 * s, .05]], 6, false); k.lathe("iron_g", p + Vector3(0, .42 * s, 0), [[.20 * s, 0], [.18 * s, .05], [.05 * s, .18 * s], [.02, .30 * s]], 6, false)

# ---------- west bank ----------
static func pinnacle(k: Kit, p: Vector3, w: float, h: float) -> void: k.box("stone", p - Vector3(w / 2, 0, w / 2), Vector3(w, h * .45, w), 63, false); var t := h * .45; for a in 4: var r := Basis(Vector3.UP, a * PI / 2); k.quad("stone", p + r * Vector3(-w * .62, t, w * .62), p + r * Vector3(w * .62, t, w * .62), p + r * Vector3(.03, h, .03), p + r * Vector3(-.03, h, .03))
static func gothic(k: Kit, o: Vector3, d: Vector3, L: float, H: float, D := 14.0, roof := true) -> void:
	var n := d.cross(Vector3.UP); var bay := 5.0; var c := roundi(L / bay); bay = L / c; var ops := []; var fl := int((H - 2) / 5.6)
	for b in c: for f in fl: ops.append({u = snappedf(b * bay + 1.05, .001), w = bay - 2.1, y = 1.6 + f * 5.6, h = 4.2, k = "gothic", r = .4, sill = true})
	k.wall(o, d, L, H, .5, ops, "stone", "", false)
	for b in c + 1: var p := o + d * b * bay; k.obox("stone", p - d * .42, d, n, .84, H + .6, .62, .1, Color(1.05, 1.03, 1)); pinnacle(k, p + n * .25 + Vector3(0, H + .6, 0), .8, 3.6)
	for f in fl + 1: k.obox("stone", o + Vector3(0, 1.0 + f * 5.6, 0), d, n, L, .22, .28, .1); if f < fl: for b in c: k.obox("stone", o + d * (b * bay + .75) + Vector3(0, .42 + f * 5.6 + 5.55, 0), d, n, bay - 1.5, .36, .12, .1, Color(.8, .78, .75))
	k.obox("stone", o + Vector3(0, H, 0), d, n, L, .5, .35, .4); var m := 0.0; while m < L: k.obox("stone", o + d * m + Vector3(0, H + .5, 0), d, n, .5, .55, .30, .1); m += 1.0
	if roof: var a := o - n * .6 + Vector3(0, H + .3, 0); var r := o - n * D * .5 + Vector3(0, H + 6.0, 0); k.quad("slate", a, a + d * L, r + d * L, r); var bk := o - n * (D - .6) + Vector3(0, H + .3, 0); k.quad("slate", bk + d * L, bk, r, r + d * L)
	var bo := []; k.wall(o - n * D + d * L, -d, L, H, .4, bo, "stone", "", false); for e in [[o - n * D, n], [o + d * L, -n]]: k.quad("stone", e[0], e[0] + e[1] * D, e[0] + e[1] * D + Vector3(0, H + .5, 0), e[0] + Vector3(0, H + .5, 0))
	k.hull_x(Transform3D(Basis(d, Vector3.UP, n), o + d * L * .5 - n * D * .5 + Vector3(0, H * .5, 0)), Vector3(L, H, D + .8))
static func west(k: Kit) -> void:
	# river terrace and front of the palace
	gothic(k, Vector3(-160, 0, 190), Vector3(0, 0, -1), 146, 21, 16); gothic(k, Vector3(-162, 0, 44), Vector3(-1, 0, 0), 34, 19, 14); gothic(k, Vector3(-196, 0, 44), Vector3(0, 0, 1), 146, 19, 14)
	for t in [[Vector3(-168, 0, 60), 7.0, 34.0], [Vector3(-168, 0, 176), 7.0, 34.0], [Vector3(-186, 0, 184), 15.0, 84.0], [Vector3(-180, 0, 112), 8.0, 58.0]]:
		var p: Vector3 = t[0]
		var w: float = t[1]
		var h: float = t[2]
		for s in 4:
			var B := Basis(Vector3.UP, s * PI / 2)
			var o := p + B * Vector3(-w / 2, 0, w / 2)
			var ops := []
			var y := 8.0
			while y < h - 7: ops.append({u = w * .28, w = w * .44, y = y, h = 6.0, k = "gothic", r = .5}); y += 8.5
			k.wall(o, B * Vector3.RIGHT, w, h, .6, ops, "stone", "", false); pinnacle(k, p + B * Vector3(-w / 2, h, w / 2), w * .2, w * 1.0); k.obox("stone", o + Vector3(0, h - 1, 0), B * Vector3.RIGHT, B * Vector3.BACK, w, .6, .4, .1); k.obox("stone", o - B * Vector3.RIGHT * w * .06, B * Vector3.RIGHT, B * Vector3.BACK, w * .14, h, .4, .1)
	var bb := k.inst("bigben", Vector3(-174, 0, 26), 0); k.hull(Vector3(-181, 0, 19), Vector3(14, 60, 14)); for m: MeshInstance3D in bb.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 0
	# opposite corner, whitehall side, closing blocks
	row(k, Vector3(-206, 0, -14.5), Vector3(1, 0, 0), 46, ["stone"], Vector2i(5, 6), 14, .1); row(k, Vector3(-160, 0, -14.5), Vector3(0, 0, -1), 50, ["stone", "red"], Vector2i(5, 6), 12, 0); 
	row(k, Vector3(-266, 0, 70), Vector3(0, 0, -1), 140, ["stone", "stucco"], Vector2i(4, 6), 12, .0); row(k, Vector3(-262, 0, -46), Vector3(1, 0, 0), 56, ["stone", "red"], Vector2i(4, 5), 12, 0); row(k, Vector3(-206, 0, 62), Vector3(-1, 0, 0), 60, ["stone"], Vector2i(4, 5), 12, 0)
	k.floor_("road", -266, -46, -150, 62, 0); pavement(k, -206, -14.5, -150, -9.5, 4); pavement(k, -198, 9.5, -150, 44, 8 + 2); pavement(k, -160, -64, -150, -14.5, 0)
	k.floor_("mud", -252, 14, -214, 48, .10); for i in 9: k.prop("trees_%d" % (i % 6), Vector3(-250 + i * 4.4, .1, 40 + (i % 3) * 3), i * 1.3, k.rng.randf_range(1.2, 1.7), 0)
	for x in [-156, -176, -196]: lamp(k, Vector3(x, .12, 11)); lamp(k, Vector3(x, .12, -11), PI)
static func skyline(k: Kit) -> void:
	k.nocol = true; var r := k.rng
	for i in 90:
		# distant blocks on both banks, dissolved by fog
		var a := r.randf() * TAU; var d := r.randf_range(330, 560); var p := Vector3(cos(a) * d * 1.05 - 5, 0, sin(a) * d); if absf(p.x + 75) < 95: continue
		var w := r.randf_range(18, 46); var h := r.randf_range(16, 44); if r.randf() < .10: h = r.randf_range(80, 170); w *= .7
		tower(k, p, w, w * r.randf_range(.6, 1.2), h, r.randf() * 1.5, ["conc", "brick_y", "stone", "brick_d"][r.randi() % 4])
	for z in [-240.0, 270.0]:
		for i in 7:
			# other bridges and river edges
			k.box("block", Vector3(-150 + i * 25, -8, z), Vector3(3, 12, 14), 63, false); k.box("trim", Vector3(-150 + i * 25, 3, z), Vector3(25, 2.0, 14), 63, false)
	for s in [[0.0, -500.0, -112.0], [0.0, 206.0, 500.0], [-166.0, -500.0, -64.0], [-166.0, 190.0, 500.0]]: k.box("block", Vector3(s[0], -8, s[1]), Vector3(16, 9, s[2] - s[1]), 63, false); var z: float = s[1]; while z < s[2] - 8: var w := r.randf_range(14, 26); tower(k, Vector3(s[0] + (30 if s[0] > -1 else -14), 0, z + w * .5), 18, w, r.randf_range(14, 34), 0, ["stone", "brick_y", "brick_r", "conc"][r.randi() % 4]); z += w + r.randf_range(1, 7)
	# observation wheel on the south bank
	var c := Vector3(10, 68, -190); var R := 60.0; for i in 32:
		var a := TAU * i / 32; var b := TAU * (i + 1) / 32; var A := c + Vector3(0, sin(a), cos(a)) * R; var B := c + Vector3(0, sin(b), cos(b)) * R; for off in [-2.2, 2.2]: k.rod("#9aa0a4:.4:.3", A + Vector3(off, 0, 0), B + Vector3(off, 0, 0), .42, 5)
		k.rod("#9aa0a4:.4:.3", A + Vector3(2.2, 0, 0), B + Vector3(-2.2, 0, 0), .2, 4); k.rod("#8a9094:.5", c, A, .07, 3); var P := c + Vector3(0, sin(a), cos(a)) * (R + 3.0); k.lathe("#33424a:.15:.2", P + Vector3(0, -1.9, 0), [[.3, 0], [1.7, .7], [2.0, 1.9], [1.7, 3.1], [.3, 3.8]], 8, false)
	k.rod("#a8adb0:.4:.3", c + Vector3(-9, 0, 0), c + Vector3(9, 0, 0), 1.6, 10); for s in [-1.0, 1.0]: k.rod("#a8adb0:.4:.3", c + Vector3(9, 0, 0), Vector3(32, 0, -190 + s * 20), 1.3, 8)
	k.nocol = false
static func tower(k: Kit, p: Vector3, w: float, d: float, h: float, yaw: float, m: String) -> void:
	for s in 4: var B := Basis(Vector3.UP, yaw + s * PI / 2); var ww := w if s % 2 == 0 else d; var dd := d if s % 2 == 0 else w; var o := p + B * Vector3(-ww / 2, 0, dd / 2); var D := B * Vector3.RIGHT; k.quad(m, o, o + D * ww, o + D * ww + Vector3(0, h, 0), o + Vector3(0, h, 0)); var y := 3.0; while y < h - 3: k.quad("#0c0e10:.2", o + D * 1.2 + B * Vector3(0, 0, .06) + Vector3(0, y, 0), o + D * (ww - 1.2) + B * Vector3(0, 0, .06) + Vector3(0, y, 0), o + D * (ww - 1.2) + B * Vector3(0, 0, .06) + Vector3(0, y + 1.5, 0), o + D * 1.2 + B * Vector3(0, 0, .06) + Vector3(0, y + 1.5, 0)); y += 3.3
	k.xf = Transform3D(Basis(Vector3.UP, yaw), p); k.quad("lead", Vector3(-w / 2, h, d / 2), Vector3(w / 2, h, d / 2), Vector3(w / 2, h, -d / 2), Vector3(-w / 2, h, -d / 2)); k.xf = Transform3D()
