class_name Barricade
extends StaticBody3D
## Boards across a window. The player adds timber, the infected tear it off.
var planks := 0
var hp := 0.0
var width := 2.0
var use_range := 2.4
var hold_time := 1.0
var boards: Array[Node3D] = []
var cs: CollisionShape3D

func setup(w: float) -> void:
	width = w
	collision_layer = 0
	collision_mask = 0
	set_meta("surf", "wood")
	add_to_group("usable")
	add_to_group("breakable")
	cs = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(w, 1.7, .1)
	cs.shape = b
	cs.position.y = .85
	add_child(cs)

func use_pos() -> Vector3: return global_position + Vector3(0, .8, 0)
func blocks() -> bool: return planks > 0
func prompt() -> String:
	if planks >= 3: return ""
	return "Board the window" if Game.player.items.get("planks", 0) > 0 else "Board the window (needs timber)"

func use(p: Player) -> void:
	if planks >= 3 or p.items.get("planks", 0) <= 0: return
	p.take("planks", 1)
	add_plank()
	Sfx.at("hammer", use_pos(), 0)
	Game.make_noise(use_pos(), 12, p)
	Game.rumble(.2, .3, .12)

func add_plank() -> void:
	planks += 1
	hp += 65
	collision_layer = 1
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(width + .3, .19, .035)
	m.mesh = b
	m.material_override = Kit.mat("wood")
	m.position = Vector3(0, .28 + (planks - 1) * .52, .05)
	m.rotation.z = randf_range(-.07, .07)
	add_child(m)
	boards.append(m)

func bang(_who: Node, d: float) -> void: smash(Vector3.ZERO, d)
func smash(_d: Vector3, dm := 20.0) -> void:
	if planks == 0: return
	Sfx.at("hit_wood", use_pos(), 3)
	Game.make_noise(use_pos(), 10, self)
	hp -= dm
	if Game.player and Game.player.global_position.distance_to(global_position) < 5: Game.shake(.06)
	while planks > 0 and hp <= (planks - 1) * 65.0:
		planks -= 1
		boards.pop_back().queue_free()
		Sfx.at("break_wood", use_pos(), 4)
		Fx.burst("wood", use_pos())
	if planks == 0: hp = 0; collision_layer = 0
