extends Node
## Stands still at the start of a mission and logs when damage arrives. `-- --test --idle --mode=story --mission=2`
var t := 0.0; var last := -1.0; var n := 0
func _physics_process(dt: float) -> void:
	var m := get_parent(); if not m.playing or Game.player == null: return
	t += dt; var p = Game.player
	if last < 0: last = p.hp
	if p.hp < last - 2.0: n += 1; print("HIT %.1fs hp %.0f -> %.0f grabbed %s pos %s near %s" % [t, last, p.hp, p.grabber != null, p.global_position.snapped(Vector3.ONE * .1), Game.infected.filter(func(z): return is_instance_valid(z) and z.dist < 6).map(func(z): return [z.kind, z.st])])
	last = p.hp
	if not p.alive or t > 90: print("IDLE m%s %s at %.0fs, hits %d hp %.0f" % [Game.auto.get("mission", "1"), "dead" if not p.alive else "alive", t, n, p.hp]); get_tree().quit()
