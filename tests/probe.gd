extends Node3D
## Casts rays down along lines and prints floor height and clearance.
func _ready() -> void:
	Kit.warm()
	while not Kit.warm_done(): await get_tree().process_frame
	var w := LondonWorld.new()
	add_child(w)
	for i in 6: await get_tree().physics_frame
	var sp := get_world_3d().direct_space_state
	for ln in [["z126", Vector3(126.4, 1.9, 91), Vector3(126.4, 1.9, 83)], ["x low", Vector3(122, 1.9, 88.3), Vector3(130, 1.9, 88.3)], ["x low2", Vector3(122, 1.9, 87.6), Vector3(130, 1.9, 87.6)]]:
		var s := ""
		for i in 26:
			var p: Vector3 = ln[1].lerp(ln[2], i / 25.0)
			var q := PhysicsRayQueryParameters3D.create(p, p + Vector3(0, -14, 0), 1)
			var h := sp.intersect_ray(q)
			var up := "?"
			if h:
				var o: Vector3 = h.position + Vector3(0, .05, 0)
				var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + Vector3(0, 4, 0), 1))
				up = "%.1f" % (h2.position.y - o.y) if h2 else "-"
			s += "%.2f/%s " % [h.position.y if h else INF, up]
		print("P ", ln[0], ": ", s)
	get_tree().quit()
