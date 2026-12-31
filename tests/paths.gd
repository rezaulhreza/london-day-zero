extends Node3D
## Checks that every place the story needs can be reached on the navigation mesh.
func _ready() -> void:
	Kit.warm()
	while not Kit.warm_done(): await get_tree().process_frame
	var w := LondonWorld.new()
	add_child(w)
	w.infected.enabled = false
	await w.nav_ready()
	var m := get_world_3d().navigation_map
	var s: Dictionary = w.spots
	var bad := 0
	var legs := [["wake", "kitchen", Vector3(187.1, 6.5, 75.9)], ["wake", "bath", Vector3(181.5, 6.5, 78.5)], ["wake", "living", Vector3(181.5, 6.5, 85.5)], ["wake", "lobby", Vector3(175.4, .2, 84)], ["wake", "flat10", s.flat10], ["street", "shop", Vector3(126.4, .2, 84)], ["street", "stock", Vector3(125, .2, 65)], ["street", "alley", s.alley], ["street", "bridge_road", s.bridge_road], ["bridge_road", "hall", s.hall], ["hall", "esc_top", s.esc_top], ["esc_top", "concourse", Vector3(78, -14, -57)], ["esc_top", "staff", Vector3(95.4, -14, -61)], ["esc_top", "power", Vector3(42.5, -14, -69)], ["esc_top", "tunnel", Vector3(150, -15, -72)], ["esc_top", "shaft base", Vector3(163.4, -15, -72.3)], ["esc_top", "shaft top", Vector3(166.8, -4.4, -66)], ["ramp_top", "carpark", Vector3(190, -4.4, -45)], ["ramp_top", "pubfront", s.pubfront], ["pubfront", "pub", s.pub], ["pub", "yard", Vector3(76, .1, 121)], ["pubfront", "yard", Vector3(76, .1, 121)], ["esc_top", "platform", Vector3(100, -14, -69)], ["esc_top", "track", Vector3(128, -15, -72)], ["pubfront", "camp meds", Vector3(32, .1, -50.4)], ["street", "safehouse", s.safehouse], ["safehouse", "bridge_east", s.bridge_east], ["bridge_east", "bridge_west", s.bridge_west], ["bridge_east", "board", s.board]]
	for l in legs:
		var a := NavigationServer3D.map_get_closest_point(m, s[l[0]])
		var p := NavigationServer3D.map_get_path(m, a, l[2], true)
		var e: Vector3 = p[p.size() - 1] if p.size() else Vector3.INF
		var d := e.distance_to(l[2])
		var ln := 0.0
		for i in range(1, p.size()): ln += p[i].distance_to(p[i - 1])
		if d > 1.3: bad += 1
		print("%s %s -> %s  len %.0f m  end gap %.1f  end (%.1f, %.1f, %.1f)" % ["ok  " if d <= 1.3 else "FAIL", l[0], l[1], ln, d, e.x, e.y, e.z])
	print("PATHS ", "PASS" if bad == 0 else "%d failed" % bad)
	get_tree().quit()
