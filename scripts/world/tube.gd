class_name Tube
## Marsh Gate station, platform, running tunnel, escape shaft and the underground car park.
static func entrance(w: Node3D, k: Kit) -> void:
	# x 64..90, z -30..-10.5, front on Bridge Road
	var I = Interiors; k.xf = Transform3D(Basis(), Vector3(64, .12, -30)); var T := k.xf; var X := Vector3.RIGHT; var Z := Vector3.BACK; var L := 26.0; var D := 19.5; var H := 6.2; var red := Color(1.0, .30, .22)
	k.wall(Vector3(0, 0, D), X, L, H, .4, [{u = 1.4, w = 4.6, y = .5, h = 3.4, k = "shop", sill = false}, {u = 8.6, w = 3.4, y = 0, h = 3.6, k = "gap", sill = false}, {u = 14.0, w = 3.4, y = 0, h = 3.6, k = "gap", sill = false}, {u = 20.0, w = 4.6, y = .5, h = 3.4, k = "shop", sill = false}], "tube_tile", "tube_tile", true, red)
	for u in [0.4, 7.2, 12.4, 18.0, 24.9]: k.obox("tube_tile", Vector3(u, 0, D), X, Z, .8, H, .18, .05, red * .9)
	k.obox("trim", Vector3(0, H, D), X, Z, L, .35, .45, .1); k.box("#0b1c4a:.35", Vector3(5.5, 3.95, D + .02), Vector3(15, .82, .16), 63, false); k.quad("lit/sign_station", Vector3(8.4, 4.0, D + .19), Vector3(17.6, 4.0, D + .19), Vector3(17.6, 4.72, D + .19), Vector3(8.4, 4.72, D + .19), Rect2(0, 0, 1, 1)); k.quad("dec/emblem", Vector3(11.9, 4.85, D + .22), Vector3(14.1, 4.85, D + .22), Vector3(14.1, 6.5, D + .22), Vector3(11.9, 6.5, D + .22), Rect2(0, 0, 1, 1))
	# upper storeys
	k.xf = Transform3D(Basis(), Vector3(64, 6.3, -10.5)); var ops := []; for f in 2: for b in 9: ops.append({u = .9 + b * 2.75, w = 1.5, y = .8 + f * 3.2, h = 2.0, k = "office", lintel = 1})
	k.wall(Vector3.ZERO, X, L, 7.4, .35, ops, "brick_r", "", false); k.obox("trim", Vector3(0, 7.2, 0), X, Z, L, .3, .4, .1); k.hull(Vector3(0, 0, -D), Vector3(L, 7.0, D)); k.quad("felt", Vector3(0, 7, 0), Vector3(L, 7, 0), Vector3(L, 7, -D), Vector3(0, 7, -D)); k.quad("brick_r", Vector3(0, -6.2, -D), Vector3(0, -6.2, 0), Vector3(0, 7.4, 0), Vector3(0, 7.4, -D)); k.quad("brick_r", Vector3(L, -6.2, 0), Vector3(L, -6.2, -D), Vector3(L, 7.4, -D), Vector3(L, 7.4, 0)); k.xf = T
	k.wall(Vector3(0, 0, 0), Z, D, H, .3, [], "", "tube_tile"); k.wall(Vector3(L, 0, D), -Z, D, H, .3, [], "", "tube_tile"); k.wall(Vector3(L, 0, 0), -X, L, H, .3, [{u = L - 16.4, w = 7.8, y = 0, h = 4.0, k = "gap", sill = false}], "", "tube_tile"); k.floor_("tube_floor", .3, .3, L - .3, D, 0, .25); k.ceil_("#5e605c:.9", .3, .3, L - .3, D - .4, 4.7)
	for g in 4: k.prop("gates", Vector3(6.0 + g * 4.2, 0, 7.2), 0, .98, 1, "metal")
	k.hull(Vector3(.3, 0, 6.6), Vector3(3.8, 1.0, 1.2), "metal"); k.box("metal", Vector3(.3, 0, 7.0), Vector3(3.6, 1.0, .1)); k.hull(Vector3(21.5, 0, 6.6), Vector3(.1, .1, .1))
	for i in 3: k.box("#23272b:.35:.3", Vector3(.35, 0, 10.6 + i * 1.7), Vector3(.7, 2.1, 1.3)); k.quad("#1a2c55:.2:0", Vector3(1.06, 1.1, 11.75 + i * 1.7), Vector3(1.06, 1.1, 10.75 + i * 1.7), Vector3(1.06, 1.7, 10.75 + i * 1.7), Vector3(1.06, 1.7, 11.75 + i * 1.7))
	k.box("#16323f:.4", Vector3(L - 3.2, 0, 11), Vector3(2.9, 2.9, 5.5)); k.quad("window", Vector3(L - 3.21, 1.0, 11.3), Vector3(L - 3.21, 1.0, 16.2), Vector3(L - 3.21, 2.5, 16.2), Vector3(L - 3.21, 2.5, 11.3), Rect2(0, 0, 1, 1), Color(.3, .6, .19, .3)); Streets.poster(k, "poster_gov", Vector3(L - .32, 1.7, 5), -PI / 2, .9, 1.2); Streets.papers(k, 2, 8, 24, 18, 0, 24); Streets.blood_floor(k, Vector3(15, 0, 9.4), 2.2); Streets.poster(k, "graf_dead", Vector3(5.2, 2.2, .315), 0, 3.6, 1.8)
	for q in [[7, 13, .3], [17, 15.5, 1.1], [19.4, 10.8, 2.0], [12, 16, .8]]: k.prop("vintage_suitcase_0", Vector3(q[0], .02, q[1]), q[2], 1, 0, "wood", Vector3(PI / 2 if q[2] > 1 else 0.0, 0, 0))
	w.refs.halllight = [I.strip(w, k, Vector3(8, 4.6, 11), 0, true, 1.4), I.strip(w, k, Vector3(18, 4.6, 11), 0, true, 1.4), I.strip(w, k, Vector3(13, 4.6, 4), 0, true, 1.1)]; _fix(w, T); w.flicker.append(w.refs.halllight[1]); w.refs.gate_in = w.shutter(T * Vector3(13.5, 0, D - .2), 3.6, true); w.probe(T * Vector3(L / 2, 2.4, D / 2), Vector3(L - .6, 5.0, D - .6), .04); w.spots.hall = T * Vector3(13, 0, 12); k.xf = Transform3D()
static func _fix(w: Node3D, T: Transform3D) -> void:
	## strips are added in local space; move the ones not yet placed
	for l in w.get_children():
		if l.has_meta("placed"): continue
		elif l is OmniLight3D and l.has_meta("tube") or l is MeshInstance3D and l.material_override is StandardMaterial3D and l.material_override.emission_enabled: l.transform = T * l.transform; l.set_meta("placed", 1)
static func lights(w: Node3D, k: Kit, T: Transform3D, L: Array, on := true, e := 1.4) -> Array:
	var o := []; for q in L: o.append(Interiors.strip(w, k, q[0], q[1], on, e))
	_fix(w, T); return o
const YB := -14.0
static func below(w: Node3D, k: Kit) -> void:
	var I = Interiors; var X := Vector3.RIGHT; var Z := Vector3.BACK
	# ---- escalator shaft: x 73.7..81.4, z -30 -> -54.2, y .12 -> -14
	var x0 := 73.7; var x1 := 81.4; var z0 := -30.0; var z1 := -54.2; var A := Vector3(0, .12, z0); var B := Vector3(0, YB, z1); var hh := Vector3(0, 4.05, 0)
	k.quad("tube_tile", Vector3(x0, A.y, z0), Vector3(x0, B.y, z1), Vector3(x0, B.y, z1) + hh, Vector3(x0, A.y, z0) + hh); k.quad("tube_tile", Vector3(x1, B.y, z1), Vector3(x1, A.y, z0), Vector3(x1, A.y, z0) + hh, Vector3(x1, B.y, z1) + hh); k.quad("i_ceil", Vector3(x1, A.y, z0) + hh, Vector3(x0, A.y, z0) + hh, Vector3(x0, B.y, z1) + hh, Vector3(x1, B.y, z1) + hh); k.quad("metal", Vector3(x1, B.y - .25, z1), Vector3(x0, B.y - .25, z1), Vector3(x0, A.y - .25, z0), Vector3(x1, A.y - .25, z0))
	for e in 3:
		var c := x0 + 1.35 + e * 2.5; I.stairs(k, Vector3(c, YB, z1), -Vector3(0, 0, -1), 1.12, absf(z1 - z0), 14.12, 70, "metal", "metal")
		for s in [-1.0, 1.0]:
			var u = c + s * .78
			var h := Vector3(0, .92, 0)
			var a := Vector3(u, YB, z1 - .6)
			var b := Vector3(u, .12, z0 + .3)
			var w2 := Vector3(.2, 0, 0)
			var dn := b - a
			for sd in [-1.0, 1.0]:
				var p = a + w2 * .5 * sd
				if sd > 0: k.quad("sheet" if false else "metal", p + dn, p, p + h, p + dn + h, Rect2(), Color(.8, .8, .8))
				else: k.quad("metal", p, p + dn, p + dn + h, p + h, Rect2(), Color(.8, .8, .8))
			k.quad("#0a0a0a:.5", a - w2 * .5 + h, a + w2 * .5 + h, b + w2 * .5 + h, b - w2 * .5 + h); k.rod("#0a0a0a:.45", a + h, b + h, .05, 6); var m := (a + b) * .5; var dir := dn.normalized(); k.hull_x(Transform3D(Basis(X, dir.cross(X).normalized() * -1 if dir.cross(X).y < 0 else dir.cross(X).normalized(), dir), m + Vector3(0, .45, 0)), Vector3(.2, .9, dn.length()), "metal")
	k.hull(Vector3(x0 - .3, -16, z1), Vector3(.3, 22, 24.4)); k.hull(Vector3(x1, -16, z1), Vector3(.3, 22, 24.4)); w.spots.esc_top = Vector3(75.05, .12, -29.4); lights(w, k, Transform3D(), [[Vector3(77.5, -2.6, -36.5), 0], [Vector3(77.5, -9.4, -48), 0]], false)
	# ---- lower concourse x 64..90, z -66..-54.2
	var cx0 := 64.0; var cx1 := 90.0; var cz0 := -66.0; var cz1 := -54.2; I.room(k, cx0, cz0, cx1, cz1, YB, 3.7, "tube_floor", "i_ceil"); k.wall(Vector3(cx1, YB, cz1), -X, 26, 3.7, .3, [{u = cx1 - x1, w = x1 - x0, y = 0, h = 3.7, k = "gap", sill = false}], "tube_tile", "") ; k.wall(Vector3(cx0, YB, cz1), -Z * 1, 11.8, 3.7, .3, [], "tube_tile", ""); k.wall(Vector3(cx1, YB, cz0), Z, 11.8, 3.7, .3, [{u = 5.4, w = 1.0, y = 0, h = 2.1, k = "door", sill = false}], "tube_tile", "")
	for px in [68.0, 82.6]: k.floor_("tube_floor", px, -66.52, px + 3.4, -65.98, YB, .3)
	k.wall(Vector3(cx0, YB, cz0), X, 26, 3.7, .5, [{u = 4.0, w = 3.4, y = 0, h = 2.9, k = "gap", sill = false}, {u = 18.6, w = 3.4, y = 0, h = 2.9, k = "gap", sill = false}], "tube_tile", "tube_tile"); for q in [70.5, 77, 83.5]: k.box("tube_tile", Vector3(q - .35, YB, -60.8), Vector3(.7, 3.7, .7), 51); k.prop("painted_wooden_bench", Vector3(q, YB, -61.4), PI, 1.2, 1)
	k.quad("lit/sign_platform", Vector3(74, YB + 2.75, -65.69), Vector3(80, YB + 2.75, -65.69), Vector3(80, YB + 3.3, -65.69), Vector3(74, YB + 3.3, -65.69), Rect2(0, 0, 1, 1)); Streets.papers(k, 65, -65, 89, -55, YB, 18); Streets.blood_floor(k, Vector3(82, YB, -58), 2.6); Streets.poster(k, "graf_god", Vector3(64.02, YB + 1.8, -60), PI / 2, 3.4, 1.6)
	# staff room x 90.3..97, z -63..-56 with the fuse
	I.room(k, 90.3, -63.5, 98, -56.5, YB, 2.9, "i_lino", "i_ceil"); I.part(k, Vector3(98, YB, -56.5), Vector3(90.3, YB, -56.5), 2.9, [], "i_paint", "i_paint"); I.part(k, Vector3(90.3, YB, -63.5), Vector3(98, YB, -63.5), 2.9, [], "i_paint", "i_paint"); I.part(k, Vector3(98, YB, -63.5), Vector3(98, YB, -56.5), 2.9, [], "i_paint", "i_paint"); k.quad("i_paint", Vector3(90.31, YB, -56.5), Vector3(90.31, YB, -59.6), Vector3(90.31, YB + 2.9, -59.6), Vector3(90.31, YB + 2.9, -56.5)); k.quad("i_paint", Vector3(90.31, YB, -60.6), Vector3(90.31, YB, -63.5), Vector3(90.31, YB + 2.9, -63.5), Vector3(90.31, YB + 2.9, -60.6)); w.refs.staff = I.door(w, Vector3(90.15, YB, -59.61), PI / 2, {w = .97, h = 2.06, metal = true, style = "door", tint = Color(.3, .42, .6) * 1.6, id = "staff"})
	k.prop("metal_office_desk", Vector3(96, YB, -58), 0, 1, 1, "metal"); k.prop("SchoolChair_01", Vector3(95.6, YB, -59.3), 2.6, 1, 0); k.prop("steel_frame_shelves_01", Vector3(94, YB, -63.1), 0, 1, 1, "metal"); k.prop("steel_frame_shelves_01", Vector3(95.4, YB, -63.1), 0, 1, 1, "metal"); w.refs.fuse = I.pick(w, "fuse", Vector3(96.2, YB + .80, -58), .4); I.note(w, "note_log", "shift log", "Night shift, day 11. Traction fuse pulled 03:40. It is in the staff room. Fit it on the platform, west end. The tunnel gate opens on power. The noise will wake them.", Vector3(95.5, YB + .805, -57.9), .2, true); I.box3(w, "painted_wooden_cabinet", Vector3(91.2, YB, -62.9), 0, "locker", [["bandage", 1], ["battery", 2], ["ammo_pistol", 9]]); I.pick(w, "crowbar", Vector3(94.2, YB + 1.02, -63.1), .3, 1, Vector3(0, 0, PI / 2))
	# ---- platform tunnel x 40..132: platform z -70.2..-66.5, track z -74.2..-70.2
	var px0 := 40.0; var px1 := 132.0; k.floor_("tube_floor", px0, -70.2, px1, -66.5, YB, .4); k.quad("#d8b51a:.6", Vector3(px0, YB + .006, -69.65), Vector3(px1, YB + .006, -69.65), Vector3(px1, YB + .006, -69.75), Vector3(px0, YB + .006, -69.75)); k.quad("trim", Vector3(px1, YB - 1.1, -70.2), Vector3(px0, YB - 1.1, -70.2), Vector3(px0, YB, -70.2), Vector3(px1, YB, -70.2)); k.floor_("i_conc", px0, -74.4, px1, -70.2, YB - 1.1, .3)
	k.wall(Vector3(px1, YB, -66.5), -X, px1 - px0, 3.6, .02, [{u = px1 - 86, w = 3.4, y = 0, h = 2.9, k = "gap", sill = false}, {u = px1 - 71.4, w = 3.4, y = 0, h = 2.9, k = "gap", sill = false}], "tube_tile", "", true); k.quad("tube_tile", Vector3(px0, YB - 1.1, -74.4), Vector3(px1, YB - 1.1, -74.4), Vector3(px1, YB + 2.2, -74.4), Vector3(px0, YB + 2.2, -74.4)); k.hull(Vector3(px0, YB - 1.1, -74.8), Vector3(px1 - px0, 5, .4)); var q := 8
	for i in q:
		var a0 := PI * i / q
		var a1 := PI * (i + 1) / q
		var c := Vector3(0, YB + 2.2, -70.45)
		var P := func(a: float) -> Vector3: return c + Vector3(0, sin(a) * 2.6, -cos(a) * 3.95)
		var p0: Vector3 = P.call(a0); var p1: Vector3 = P.call(a1); k.quad("i_ceil" if i in [2, 3, 4, 5] else "tube_tile", p0 + X * px0, p0 + X * px1, p1 + X * px1, p1 + X * px0)
	for x in range(44, 130, 9): Streets.poster(k, ["poster_gov", "poster_missing_0", "poster_missing_2", "sign_evac"][x % 4], Vector3(x, YB + 1.4, -74.38), 0, 1.5, 1.1); k.quad("dec/emblem", Vector3(x + 5.3, YB + 1.15, -66.53), Vector3(x + 4.0, YB + 1.15, -66.53), Vector3(x + 4.0, YB + 2.15, -66.53), Vector3(x + 5.3, YB + 2.15, -66.53), Rect2(0, 0, 1, 1)); if x % 2: k.prop("painted_wooden_bench", Vector3(x + 1.5, YB, -67.0), PI, 1.2, 1)
	_rails(k, px0, 160, YB - 1.1, -72.3); for x in [57.0, 73.6]: Streets.car(w, k, "tube_59", Vector3(x, YB - 1.1, -72.3), PI / 2)
	Streets.papers(k, 45, -70, 128, -67, YB, 40); Streets.blood_floor(k, Vector3(88, YB, -68.4), 2.8); Streets.blood_floor(k, Vector3(104, YB, -68), 2.0)
	for v in [[92, -67.4, .3], [99, -68.4, 1.4], [111, -67.6, 2.2], [120, -69, .9]]: k.prop("vintage_suitcase_%d" % (0 if v[2] < 1 else 3), Vector3(v[0], YB + .02, v[1]), v[2], 1, 0, "wood", Vector3(PI / 2, 0, 0))
	k.prop("wheelchair_01", Vector3(107, YB, -67.6), 2.2, 1, 1, "metal")
	k.quad("i_brick", Vector3(px0, YB - 1.1, -66.5), Vector3(px0, YB - 1.1, -74.4), Vector3(px0, YB + 5, -74.4), Vector3(px0, YB + 5, -66.5)); k.hull(Vector3(px0 - .4, YB - 1.1, -74.4), Vector3(.4, 6, 8)); I.stairs(k, Vector3(126.5, YB - 1.1, -70.75), -X, 1.0, 1.9, 1.1, 6); k.box("i_conc", Vector3(123.3, YB - 1.1, -71.25), Vector3(1.35, 1.1, 1.06))
	# end wall of the platform tunnel with the bore
	var bz := -72.3; var by := YB + .75; _ring_wall(k, px1, by, bz, 2.05); k.hull(Vector3(px1, YB - .05, -70.2), Vector3(.5, 5, 3.8)); k.hull(Vector3(px1, YB - 1.1, -74.4), Vector3(.5, 5, .1))
	# substation: switch on the platform, west end
	k.box("iron_g", Vector3(41, YB, -67.35), Vector3(2.4, 2.0, .8), 63, true, Color(.7, .8, .75)); k.box("#101214:.4", Vector3(41.4, YB + .9, -68.16), Vector3(.7, .7, .03), 63, false); k.prop("utility_box_01", Vector3(44.4, YB, -67.0), PI, 1.2, 1, "metal"); var s := Usables.Switch.new(); s.text = "Fit the fuse"; s.need = "fuse"; s.need_text = "Fuse missing"; s.hold_time = 1.5; w.add_child(s); s.position = Vector3(41.75, YB + 1.25, -68.2); w.refs.power = s
	w.refs.platlight = lights(w, k, Transform3D(), [[Vector3(52, YB + 3.55, -68.3), PI / 2 * 0], [Vector3(66, YB + 3.55, -68.3), 0], [Vector3(80, YB + 3.55, -68.3), 0], [Vector3(94, YB + 3.55, -68.3), 0], [Vector3(108, YB + 3.55, -68.3), 0], [Vector3(122, YB + 3.55, -68.3), 0], [Vector3(70, YB + 3.6, -57), 0], [Vector3(84, YB + 3.6, -57), 0], [Vector3(94, YB + 2.85, -60), 0]], false); w.refs.emerg = []; for v in [[77.5, -58], [58, -67.2], [100, -67.2], [94, -60.4]]: var l = I.box_light(w, Vector3(v[0], YB + 2.5, v[1]), Color(1, .10, .05), .8, 8); w.refs.emerg.append(l)
	# ---- running tunnel x 132..162
	var seg := 14; var R := 2.05; var x := 132.0; while x < 161.9:
		for i in seg: var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg; var p0 := Vector3(0, by + sin(a0) * R, bz + cos(a0) * R); var p1 := Vector3(0, by + sin(a1) * R, bz + cos(a1) * R); k.quad("iron" if false else "rust", p1 + X * (x + .12), p1 + X * (x + 1.38), p0 + X * (x + 1.38), p0 + X * (x + .12), Rect2(), Color(.45, .45, .45)); var r0 := 1 - .07; k.quad("rust", p1.lerp(Vector3(0, by, bz), .06) + X * (x - .12), p1.lerp(Vector3(0, by, bz), .06) + X * (x + .12), p0.lerp(Vector3(0, by, bz), .06) + X * (x + .12), p0.lerp(Vector3(0, by, bz), .06) + X * (x - .12), Rect2(), Color(.6, .58, .56))
		x += 1.5
	k.floor_("gravel", 132, bz - 1.5, 162, bz + 1.5, YB - 1.1, .3)
	for z in [bz - 1.95, bz + 1.55]: k.hull(Vector3(132, YB - 1.2, z), Vector3(30, 4, .4))
	for i in 3: k.rod("#111:.7", Vector3(132, by + .4 + i * .13, bz + 1.93), Vector3(162, by + .4 + i * .13, bz + 1.93), .03, 5)
	w.refs.tunlight = lights(w, k, Transform3D(), [[Vector3(138, by + 1.9, bz), 0], [Vector3(147, by + 1.9, bz), 0], [Vector3(156, by + 1.9, bz), 0]], false, 1.1); w.flicker.append(w.refs.tunlight[1]); var wp := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 3.2); wp.mesh = pm; wp.material_override = Kit.mat("water"); w.add_child(wp); wp.position = Vector3(147, YB - .82, bz); w.refs.gate_tun = w.shutter(Vector3(133.2, YB - 1.1, bz), 3.6, false, PI / 2)
	# ---- escape shaft x 162..169, z -77..-67.6, up to y -4.4
	var sx0 := 162.0; var sx1 := 168.0; var sz0 := -77.0; var sz1 := -67.5; k.floor_("i_conc", sx0, sz0, sx1, sz1, YB - 1.1, .3); k.ceil_("i_conc", sx0, sz0, sx1, sz1, -.9); k.wall(Vector3(sx1, YB - 1.1, sz0), Z, sz1 - sz0, 14.2, .3, [], "i_brick", ""); k.wall(Vector3(sx0, YB - 1.1, sz0), X, 6, 14.2, .3, [], "i_brick", ""); k.wall(Vector3(sx0, YB - 1.1, sz1), -Z, sz1 - sz0, 14.2, .3, [{u = sz1 - bz - 1.45, w = 2.9, y = 0, h = 3.6, k = "gap", sill = false}], "i_brick", "rust"); k.wall(Vector3(sx1, YB - 1.1, sz1), -X, 6, 14.2, .3, [{u = 1.2, w = 1.1, y = 10.7, h = 2.15, k = "door", sill = false}], "i_brick", "i_conc")
	var y := YB - 1.1
	var rise := 10.7 / 4
	for i in 4:
		# four flights
		var up := i % 2 == 0; var fx := 166.6 if up else 163.4; I.stairs(k, Vector3(fx, y, -73.9 if not up else -70.5) if false else Vector3(fx, y, -70.2 if up else -74.6), Vector3(0, 0, -1) if up else Vector3(0, 0, 1), 2.6, 4.4, rise, 14); y += rise; if up: k.floor_("i_conc", sx0, sz0, sx1, -74.6, y, .2); k.ceil_("i_conc", sx0, sz0, sx1, -74.6, y - .2)
		else: k.floor_("i_conc", sx0 if i == 3 else 162.0, -70.2, sx1, sz1, y, .2); k.ceil_("i_conc", sx0, -70.2, sx1, sz1, y - .2)
	k.box("metal", Vector3(164.95, YB - 1.1, -74.4), Vector3(.1, 11.6, 4.0), 51); lights(w, k, Transform3D(), [[Vector3(165, -1.0, -72), PI / 2]], true, .9); w.refs.shaftdoor = I.door(w, Vector3(166.78, -4.4, -67.65), PI, {w = 1.06, h = 2.1, metal = true, style = "sheet", tint = Color(.5, .55, .5), id = "shaft"})
	for v in [[Vector3(77.5, -8, -42), Vector3(7.8, 18, 24.4), .02], [Vector3(77, YB + 1.8, -60), Vector3(26, 3.9, 12), .02], [Vector3(94, YB + 1.4, -60), Vector3(7.8, 3, 7.2), .02], [Vector3(86, YB + 1.5, -70.4), Vector3(92.6, 7, 9), .02], [Vector3(147, YB + .8, bz), Vector3(30, 4.4, 4.4), .008], [Vector3(165, -8, -72.3), Vector3(6.2, 15, 9.6), .02]]: w.probe(v[0], v[1], v[2])
static func _rails(k: Kit, x0: float, x1: float, y: float, z: float) -> void:
	for o in [-.72, .72]: k.box("#4a3a30:.45:.8", Vector3(x0, y + .1, z + o - .035), Vector3(x1 - x0, .14, .07), 55, false); k.quad("#8a8a8a:.2:.95", Vector3(x0, y + .242, z + o + .035), Vector3(x1, y + .242, z + o + .035), Vector3(x1, y + .242, z + o - .035), Vector3(x0, y + .242, z + o - .035))
	for o in [0.0, 1.15]: k.box("#5a4a40:.5:.6", Vector3(x0, y + .12, z + o - .04), Vector3(x1 - x0, .13, .08), 55, false)
	var x := x0; while x < x1: k.box("wood_d", Vector3(x, y, z - 1.2), Vector3(.24, .11, 2.4), 55, false); x += .75
static func _ring_wall(k: Kit, x: float, by: float, bz: float, R: float) -> void:
	## end wall with a circular bore, seen from the west
	var n := 14; for i in n:
		var a0 := TAU * i / n; var a1 := TAU * (i + 1) / n; var q := func(a: float) -> Vector3: var d := Vector2(cos(a), sin(a)); var s := 1e9; s = minf(s, (5.9 / absf(d.x)) if absf(d.x) > .01 else 1e9); s = minf(s, (4.4 / absf(d.y)) if absf(d.y) > .01 else 1e9); return Vector3(x, by + d.y * s, bz + d.x * s)
		var p0 := Vector3(x, by + sin(a0) * R, bz + cos(a0) * R); var p1 := Vector3(x, by + sin(a1) * R, bz + cos(a1) * R); k.quad("i_brick", p0, p1, q.call(a1), q.call(a0)); k.quad("i_brick", p1, p0, q.call(a0), q.call(a1))

# ==================== car park x 160..214, z -66..-20, y -4.4 ====================
static func carpark(w: Node3D, k: Kit) -> void:
	var I = Interiors; var X := Vector3.RIGHT; var Z := Vector3.BACK; var y := -4.4; var x0 := 162.0; var x1 := 212.0; var z0 := -67.2; var z1 := -20.0; k.floor_("i_garage", x0, z0, x1, z1, y, .3); k.ceil_("i_conc", x0, z0, x1, -44.0, -1.0); k.ceil_("i_conc", x0, -38.0, x1, z1, -1.0); k.ceil_("i_conc", 184.0, -44.0, x1, -38.0, -1.0)
	k.wall(Vector3(x0, y, z0), X, x1 - x0, 3.4, .3, [{u = 3.7, w = 1.1, y = 0, h = 2.15, k = "door", sill = false}], "i_conc", ""); k.wall(Vector3(x1, y, z0), Z, z1 - z0, 3.4, .3, [], "i_conc", ""); k.wall(Vector3(x1, y, z1), -X, x1 - x0, 3.4, .3, [], "i_conc", "")
	for s in [[z0, -44.0], [-38.0, z1]]: k.quad("i_conc", Vector3(x0, y, s[1]), Vector3(x0, y, s[0]), Vector3(x0, -1.0, s[0]), Vector3(x0, -1.0, s[1])); k.hull(Vector3(x0 - .3, y, s[0]), Vector3(.3, 3.6, s[1] - s[0]))
	for i in 5:
		for j in 4:
			var p := Vector3(x0 + 8 + i * 9.0, y, z0 + 8 + j * 11.2)
			if p.z > -45.5 and p.z < -36.5 and p.x < 186: continue
			k.box("i_conc", p - Vector3(.35, 0, .35), Vector3(.7, 3.4, .7), 51)
			k.box("#b8a018:.6", p - Vector3(.36, 0, .36), Vector3(.72, 1.0, .72), 51, false)
	for j in 2: for i in 15: k.quad("paint_w", Vector3(x0 + 5 + i * 2.7, y + .012, z0 + 6 + j * 33.0), Vector3(x0 + 5.1 + i * 2.7, y + .012, z0 + 6 + j * 33.0), Vector3(x0 + 5.1 + i * 2.7, y + .012, z0 + 1 + j * 33.0), Vector3(x0 + 5 + i * 2.7, y + .012, z0 + 1 + j * 33.0))
	# ramp: (184,-4.4) up to (161.5, .1), z -44..-38
	var a := Vector3(184, y, -38)
	var b := Vector3(161.4, .1, -38)
	var o := Vector3(0, 0, -6)
	k.quad("road_b", b, a, a + o, b + o)
	var m := (a + b) * .5 + o * .5
	var d := (a - b)
	k.hull_x(Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)), m - Vector3(0, .16, 0)), Vector3(d.length() + .3, .3, 6))
	for z in [-38.0, -44.0]:
		var s := -1.0 if z == -38.0 else 1.0
		var u0 := Vector3(161.5, -.2, z)
		var u1 := Vector3(184, y - .1, z)
		if s < 0: k.quad("i_conc", u1, u0, Vector3(161.5, 3.4, z), Vector3(184, 3.4, z))
		else: k.quad("i_conc", u0, u1, Vector3(184, 3.4, z), Vector3(161.5, 3.4, z))
	k.hull(Vector3(161.5, -4.6, -44.3), Vector3(22.5, 8, .3)); k.hull(Vector3(161.5, -4.6, -38), Vector3(22.5, 8, .3)); k.ceil_("i_conc", 161.4, -44, 184, -38, 3.4); k.quad("i_conc", Vector3(184, -1.0, -44), Vector3(184, -1.0, -38), Vector3(184, 3.4, -38), Vector3(184, 3.4, -44)) ; k.hull(Vector3(184, -1.0, -44), Vector3(.3, 5, 6))
	var C := [["car_hatchback", 171, -64.6, 0.05], ["car_sedan", 176.6, -64.2, PI], ["cab", 182, -64.4, .02], ["car_suv", 190, -64.2, PI + .06], ["car_minivan", 195.4, -64.4, 0], ["car_wagon", 203.6, -63.8, .5], ["covered_car", 206.6, -31.4, 0], ["car_compact", 198.4, -31.2, PI], ["car_sport", 193, -31.4, 0], ["van", 200.6, -47, 1.2], ["car_coupe", 187.6, -31.0, PI], ["burnt_0", 178, -51.0, 1.9]]
	for c in C: Streets.car(w, k, c[0], Vector3(c[1], y, c[2]), c[3])
	k.prop("trolley", Vector3(188, y, -55), 1.2, 1, 1, "metal"); k.prop("old_tyre", Vector3(209, y, -40), .3, 1, 0, "wood", Vector3(PI / 2, 0, 0)); Streets.papers(k, 164, -60, 210, -24, y, 22); Streets.blood_floor(k, Vector3(190, y, -52), 3.0); Streets.blood_floor(k, Vector3(173, y, -47), 2.2); I.box3(w, "wooden_crate_01_0", Vector3(210.8, y, -58), PI / 2, "crate", [["water", 1], ["beans", 1], ["ammo_pistol", 8]]); I.box3(w, "painted_wooden_cabinet", Vector3(163.0, y, -30), PI / 2, "tool cabinet", [["planks", 2], ["battery", 1], ["molotov", 1]]); I.pick(w, "fire_axe", Vector3(168.2, y + 1.0, -66.98), 0, 1, Vector3(0, 0, .5)); k.box("#7a0f0c:.4", Vector3(167.8, y + .7, -67.18), Vector3(1.0, 1.2, .1), 63, false)
	w.refs.parklight = Tube.lights(w, k, Transform3D(), [[Vector3(172, -1.08, -59), 0], [Vector3(190, -1.08, -59), 0], [Vector3(205, -1.08, -44), 0], [Vector3(174, -1.08, -28), 0], [Vector3(194, -1.08, -28), 0]], true, 1.5); for i in [2, 3]: w.flicker.append(w.refs.parklight[i])
	w.probe(Vector3(187, y + 1.7, -43.6), Vector3(51, 3.6, 48), .035); I.box_light(w, Vector3(166, 1.6, -41), Color(.6, .7, .85), 1.6, 12); k.quad("lit/sign_exit", Vector3(184.02 + .0, -1.0 - .75, -39.6), Vector3(184.02, -1.75, -42.4), Vector3(184.02, -1.05, -42.4), Vector3(184.02, -1.05, -39.6), Rect2(0, 0, 1, 1)); k.box("img/sign_exit", Vector3(164.2, y + 2.2, -67.18), Vector3(.01, .01, .01), 1, false)
