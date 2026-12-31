extends SceneTree
func _init():
	var out := {}
	for d in DirAccess.get_directories_at("res://assets/models"):
		for f in DirAccess.get_files_at("res://assets/models/"+d):
			if not f.ends_with(".gltf"): continue
			var n = load("res://assets/models/%s/%s" % [d,f]).instantiate(); var bb = null; var tris := 0; var surf := 0
			for m in n.find_children("*","MeshInstance3D",true,false):
				var t = m.transform; var p = m.get_parent()
				while p and p != n: t = p.transform * t; p = p.get_parent()
				var a = t * m.mesh.get_aabb(); bb = a if bb == null else bb.merge(a); surf += m.mesh.get_surface_count()
				for i in m.mesh.get_surface_count(): tris += m.mesh.surface_get_array_index_len(i)/3
			if bb: out[f.get_basename()] = [d, [snappedf(bb.position.x,.01),snappedf(bb.position.y,.01),snappedf(bb.position.z,.01)],[snappedf(bb.size.x,.01),snappedf(bb.size.y,.01),snappedf(bb.size.z,.01)],tris,surf]
			n.free()
	var fa = FileAccess.open("res://assets/models/dims.json", FileAccess.WRITE); fa.store_string(JSON.stringify(out)); fa.close(); quit()
