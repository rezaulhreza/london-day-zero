extends Node3D
## Prints a text map of the walkable area. args: --at=x0,z0,x1,z1,y[,step]
func _ready() -> void:
	Kit.warm()
	while not Kit.warm_done(): await get_tree().process_frame
	var w := LondonWorld.new()
	add_child(w)
	await w.nav_ready()
	var m := get_world_3d().navigation_map
	for a in Game.auto.at.split(";"):
		var v := Array(a.split(",")).map(func(s): return float(s))
		var st: float = v[5] if v.size() > 5 else .4
		print("--- ", a)
		var z: float = v[1]
		while z <= v[3]:
			var s := "%7.1f " % z
			var x: float = v[0]
			while x <= v[2]:
				var c := NavigationServer3D.map_get_closest_point(m, Vector3(x, v[4], z))
				s += "#" if Vector2(c.x - x, c.z - z).length() < .08 and absf(c.y - v[4]) < 1.0 else "."
				x += st
			print(s)
			z += st
	get_tree().quit()
