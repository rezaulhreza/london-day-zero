extends SceneTree
func _init():
	var r = load("res://assets/chars/player.glb").instantiate()
	var sk: Skeleton3D = r.find_children("*","Skeleton3D")[0]
	for b in ["pelvis","neck_01","head","clavicle_r","upperarm_r","lowerarm_r","hand_r","index_01_r","index_02_r","fingers_01_r","fingers_02_r","thumb_01_r","thumb_02_r","hand_l","thumb_01_l","index_01_l"]:
		var g = sk.get_bone_global_rest(sk.find_bone(b)); print(b, " o=", g.origin.snappedf(.001), " x=", g.basis.x.snappedf(.01), " y=", g.basis.y.snappedf(.01), " z=", g.basis.z.snappedf(.01))
	for m in r.find_children("*","MeshInstance3D"): print(m.name, m.mesh.get_aabb(), " surf ", m.mesh.get_surface_count(), " ", m.transform.origin)
	for w in ["cricket_bat","crowbar_01","fire_axe","service_pistol","shotgun","l85","m67","rpg","molotov","c4","vintage_flashlight"]:
		var n = load("res://assets/models/%s/%s.gltf" % [w,w]).instantiate()
		for m in n.find_children("*","MeshInstance3D",true,false): 
			var t = m.transform; var p = m.get_parent()
			while p and p != n: t = p.transform * t; p = p.get_parent()
			var names = []
			for i in m.mesh.get_surface_count(): names.append(m.mesh.surface_get_material(i).resource_name)
			print(w, " ", m.name, " ", t * m.mesh.get_aabb(), names)
	quit()
