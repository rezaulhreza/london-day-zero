class_name Usables
## Small interactive objects: glass panes, containers, pickups, notes, switches, movable furniture.
class Glass extends StaticBody3D:
	var sz: Vector2; var hits := 1.0; var broken := false
	func setup(s: Vector2, h := 1.0) -> void:
		sz = s; hits = h; collision_layer = 2; collision_mask = 0; add_to_group("breakable"); set_meta("glass", 1); set_meta("surf", "glass"); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(s.x, s.y, .04); c.shape = b; add_child(c); var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = s; q.material = Kit.mat("glass"); m.mesh = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	func blocks() -> bool: return not broken
	func bang(_w: Node, _d: float) -> void: smash(Vector3.ZERO, 10)
	func smash(d: Vector3, dm := 50.0) -> void:
		if broken: return
		hits -= dm / 25.0; if hits > 0: Sfx.at("glass_hit", global_position, 0); return
		broken = true; Sfx.at("glass_break", global_position, 4); Game.make_noise(global_position, 26, self); for i in 3: Fx.burst("glass", global_position + Vector3(randf_range(-.3, .3) * sz.x, randf_range(-.4, .4) * sz.y, 0), d if d else global_basis.z)
		queue_free()
class Container3 extends StaticBody3D:
	var loot := []; var title := "Search"; var searched := false; var hold_time := .8; var use_range := 2.0; var id := ""; var top := .8
	func _ready() -> void: add_to_group("usable"); add_to_group("containers")
	func use_pos() -> Vector3: return global_transform * Vector3(0, top, 0)
	func prompt() -> String: return "" if searched else "Search " + title
	func use(p: Player) -> void:
		searched = true; Sfx.at("rummage", global_position, -2); Game.make_noise(global_position, 3.5, p); var got := []
		for l in loot: var n: int = p.add(l[0], l[1]); if n > 0: got.append(Items.name_of(l[0]) + (" x%d" % n if n > 1 else ""))
		Game.toast.emit("Found: " + ", ".join(got) if got else "Empty")
class Pickup extends Node3D:
	var item := ""; var n := 1; var hold_time := 0.0; var use_range := 2.2; var id := ""; var cb := Callable(); var off := Vector3.ZERO
	func _ready() -> void: add_to_group("usable"); add_to_group("pickups")
	func use_pos() -> Vector3: return global_position + off
	func prompt() -> String: return "Take " + ("Torch" if item == "torch" else Items.name_of(item)) + (" x%d" % n if n > 1 else "")
	func use(p: Player) -> void:
		if item == "torch": p.torch_has = true; p.torch_on = true; Game.toast.emit("Torch: press " + Game.glyph("torch"))
		else:
			var g := p.add(item, n); if g <= 0 and not (Items.W.has(item) and p.weapons.has(item)): return
			if g < n and g > 0 and not Items.W.has(item): n -= g; return
			Game.toast.emit(Items.name_of(item) + (" x%d" % g if g > 1 else ""))
		Sfx.at("pickup", global_position, -4); if cb.is_valid(): cb.call()
		queue_free()
class Note extends Node3D:
	var img := ""; var text := ""; var title := ""; var hold_time := 0.0; var use_range := 1.9; var seen := false; var cb := Callable()
	func _ready() -> void: add_to_group("usable")
	func prompt() -> String: return "Read " + title
	func use(_p: Player) -> void:
		Sfx.ui("paper", -4)
		if Game.hud: Game.hud.read(img, text, title)
		if not seen and cb.is_valid(): seen = true; cb.call()
class Switch extends Node3D:
	var text := "Use"; var hold_time := 0.0; var use_range := 2.0; var on := false; var once := true; var cb := Callable(); var need := ""; var need_text := ""; var enabled := true
	func prio() -> float: return .5
	func _ready() -> void: add_to_group("usable")
	func prompt() -> String: return "" if (on and once) or not enabled else (text if need == "" or Game.player.items.get(need, 0) > 0 else need_text)
	func use(p: Player) -> void:
		if (on and once) or not enabled: return
		if need != "" and p.items.get(need, 0) <= 0: Sfx.at("dry", global_position); return
		if need != "": p.take(need, 1)
		on = not on; Sfx.at("switch", global_position, 2); if cb.is_valid(): cb.call()
class Movable extends RigidBody3D:
	func setup(n: String, m: float, surf := "wood") -> void:
		mass = m; collision_layer = 2; collision_mask = 1 | 2 | 4 | 8 | 16; add_to_group("props"); set_meta("surf", surf); set_meta("noshoot", 1); can_sleep = true; linear_damp = .4; angular_damp = 1.4; var k := Kit.new(); var d := k.dim(n); k.free(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(d[2][0], d[2][1], d[2][2]) * .95; c.shape = b; c.position = Vector3(d[1][0], d[1][1], d[1][2]) + Vector3(d[2][0], d[2][1], d[2][2]) * .5; add_child(c); add_child(Kit.scene(n).instantiate()); var pm := PhysicsMaterial.new(); pm.friction = .65; pm.bounce = .05; physics_material_override = pm; center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = c.position * Vector3(1, .7, 1); sleeping = true
