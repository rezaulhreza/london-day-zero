extends Node3D
## Shows where chosen points land on the navigation mesh and whether the start can reach them.
func _ready() -> void:
	Kit.warm()
	while not Kit.warm_done(): await get_tree().process_frame
	var w := LondonWorld.new()
	add_child(w)
	await w.nav_ready()
	var m := get_world_3d().navigation_map
	for q in [[Vector3(142, -15, -72), Vector3(165, -13, -72), "shaft goal"], [Vector3(142, -15, -72), Vector3(164.7, -15, -72), "shaft floor"], [Vector3(142, -15, -72), Vector3(158, -15, -72), "tunnel end"], [Vector3(142, -15, -72), Vector3(166.8, -4.4, -66), "shaft top"], [Vector3(142, -15, -72), Vector3(161.5, -15, -72), "tunnel mouth"]]:
		var c := NavigationServer3D.map_get_closest_point(m, q[1])
		var p := NavigationServer3D.map_get_path(m, NavigationServer3D.map_get_closest_point(m, q[0]), q[1], true)
		print("Q %-11s want %v  snaps %.1v  path ends %.1v" % [q[2], q[1], c, p[p.size() - 1] if p.size() else Vector3.INF], " n=", p.size(), " x range ", Array(p).map(func(v): return snappedf(v.x, .1)).min() if p.size() else 0, " ", Array(p).slice(0, 14))
	get_tree().quit()
