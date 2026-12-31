class_name Ragdoll extends Node3D
## Eleven-body constrained ragdoll with PD muscle torques. Pooled by InfectedManager.
# bone, parent body, end bone, radius, mass, joint, limits
const DEF := [
	["pelvis", -1, "spine_01", .125, 13.0], ["spine_02", 0, "neck_01", .135, 21.0], ["head", 1, "", .098, 5.0],
	["upperarm_l", 1, "lowerarm_l", .046, 2.3], ["lowerarm_l", 3, "hand_l", .038, 1.9], ["upperarm_r", 1, "lowerarm_r", .046, 2.3], ["lowerarm_r", 5, "hand_r", .038, 1.9],
	["thigh_l", 0, "calf_l", .072, 8.0], ["calf_l", 7, "foot_l", .052, 4.6], ["thigh_r", 0, "calf_r", .072, 8.0], ["calf_r", 9, "foot_r", .052, 4.6]]
# joint limits in degrees: x flex min/max, y twist, z side
const LIM := {1: [-22, 38, 22, 20], 2: [-32, 38, 48, 26], 3: [-120, 45, 45, 80], 5: [-120, 45, 45, 80], 4: [-138, 2, 40, 3], 6: [-138, 2, 40, 3], 7: [-105, 22, 28, 38], 9: [-105, 22, 28, 38], 8: [-2, 132, 6, 3], 10: [-2, 132, 6, 3]}
var bodies: Array[RigidBody3D] = []
var joints: Array = []
var skel: Skeleton3D
var idx: PackedInt32Array
var off: Array[Transform3D] = []   # body-from-bone
var rel: Array[Quaternion] = []    # target child-in-parent orientation
var muscle := 0.0
var decay := 1.4
var owner_z: Node3D
var busy := false
var age := 0.0
var last_hit := 0.0
var _snd := 0.0

func _init() -> void:
	top_level = true
	for d in DEF:
		var b := RigidBody3D.new(); b.mass = d[4]; b.collision_layer = 16; b.collision_mask = 1 | 2 | 16; b.linear_damp = .12; b.angular_damp = 1.6; b.continuous_cd = d[0] in ["head", "pelvis"]
		b.can_sleep = true; var pm := PhysicsMaterial.new(); pm.friction = .85; pm.bounce = 0.02; b.physics_material_override = pm
		var c := CollisionShape3D.new(); c.shape = SphereShape3D.new() if d[0] == "head" else CapsuleShape3D.new(); b.add_child(c); b.freeze = true; b.process_mode = PROCESS_MODE_DISABLED
		b.set_meta("rag", self); add_child(b); bodies.append(b)
	bodies[0].contact_monitor = true; bodies[0].max_contacts_reported = 2; bodies[1].contact_monitor = true; bodies[1].max_contacts_reported = 2

func start(sk: Skeleton3D, vel: Vector3, who: Node3D, strength := 0.0, fade := 1.4) -> void:
	skel = sk; owner_z = who; busy = true; age = 0; muscle = strength; decay = fade; idx = PackedInt32Array(); off.clear(); rel.clear()
	for j in joints: j.queue_free()
	joints.clear()
	var G := skel.global_transform.orthonormalized()
	for i in DEF.size():
		var d: Array = DEF[i]; var bi := skel.find_bone(d[0]); idx.append(bi)
		var bone := skel.global_transform * skel.get_bone_global_pose(bi); bone.basis = bone.basis.orthonormalized()
		var len := .12
		if d[2] != "": len = (skel.get_bone_global_rest(skel.find_bone(d[2])).origin - skel.get_bone_global_rest(bi).origin).length()
		var sh := (bodies[i].get_child(0) as CollisionShape3D).shape
		var o := Transform3D(Basis(), Vector3(0, len * .5, 0))
		if i == 0: o.origin = Vector3(0, .03, 0); (sh as CapsuleShape3D).radius = d[3]; (sh as CapsuleShape3D).height = .32; o.basis = Basis(Vector3.BACK, PI / 2)
		elif i == 2: (sh as SphereShape3D).radius = d[3]; o.origin = Vector3(0, .085, .015)
		else: (sh as CapsuleShape3D).radius = d[3]; (sh as CapsuleShape3D).height = maxf(len + (.05 if i == 1 else .02), d[3] * 2.05)
		if i in [8, 10]: (sh as CapsuleShape3D).height = len + .10; o.origin.y = len * .5 + .035
		off.append(o); var b := bodies[i]; b.process_mode = PROCESS_MODE_INHERIT; b.freeze = false; b.sleeping = false
		b.global_transform = bone * o; b.linear_velocity = vel; b.angular_velocity = Vector3.ZERO; b.gravity_scale = 1.0; b.reset_physics_interpolation()
	for i in range(1, DEF.size()):
		var p: int = DEF[i][1]; var a := bodies[p]; var b := bodies[i]; var bone := b.global_transform * off[i].affine_inverse()
		rel.append(((a.global_transform * off[p].affine_inverse()).basis.inverse() * bone.basis).get_rotation_quaternion())
		# constraint frame is authored at the REST pose so limits stay anatomical whatever the current pose is
		var rp := skel.get_bone_global_rest(idx[p]).basis.orthonormalized(); var rc := skel.get_bone_global_rest(idx[i]).basis.orthonormalized()
		var j := Generic6DOFJoint3D.new(); add_child(j); var L: Array = LIM[i]
		var pbone := a.global_transform * off[p].affine_inverse()
		j.global_transform = Transform3D((pbone.basis * rp.inverse() * rc).orthonormalized(), bone.origin)
		for ax in ["x", "y", "z"]: j["linear_limit_%s/enabled" % ax] = true; j["linear_limit_%s/upper_distance" % ax] = 0.0; j["linear_limit_%s/lower_distance" % ax] = 0.0
		# joint is created while B is posed at rest orientation relative to A
		var keep := b.global_transform; b.global_transform = Transform3D(j.global_basis, bone.origin) * off[i]
		var sx := [deg_to_rad(L[0]), deg_to_rad(L[1])]
		j["angular_limit_x/enabled"] = true; j["angular_limit_x/lower_angle"] = -sx[1]; j["angular_limit_x/upper_angle"] = -sx[0]
		j["angular_limit_y/enabled"] = true; j["angular_limit_y/lower_angle"] = -deg_to_rad(L[2]); j["angular_limit_y/upper_angle"] = deg_to_rad(L[2])
		j["angular_limit_z/enabled"] = true; j["angular_limit_z/lower_angle"] = -deg_to_rad(L[3]); j["angular_limit_z/upper_angle"] = deg_to_rad(L[3])
		j.node_a = j.get_path_to(a); j.node_b = j.get_path_to(b); j.exclude_nodes_from_collision = true; b.global_transform = keep; b.reset_physics_interpolation(); joints.append(j)

func hit(point: Vector3, impulse: Vector3) -> void:
	var best := 0; var bd := 9e9
	for i in bodies.size(): var d := bodies[i].global_position.distance_squared_to(point); if d < bd: bd = d; best = i
	var b := bodies[best]; var m := b.mass
	b.apply_impulse(impulse * clampf(m / 9.0, .35, 1.2), (point - b.global_position).limit_length(.15))
	bodies[1 if best != 1 else 0].apply_central_impulse(impulse * .8); bodies[0].apply_central_impulse(impulse * .45); last_hit = age

func pelvis() -> RigidBody3D: return bodies[0]
func speed() -> float: return maxf(bodies[0].linear_velocity.length(), bodies[1].linear_velocity.length())

func _physics_process(dt: float) -> void:
	if not busy: return
	age += dt; muscle = maxf(0.0, muscle - dt / decay)
	if muscle > 0.02:
		for i in range(1, DEF.size()):
			var a := bodies[DEF[i][1]]; var b := bodies[i]
			var pq := (a.global_transform * off[DEF[i][1]].affine_inverse()).basis.get_rotation_quaternion(); var cq := (b.global_transform * off[i].affine_inverse()).basis.get_rotation_quaternion()
			var e := (pq * rel[i - 1]) * cq.inverse(); if e.w < 0: e = -e
			var ang := 2.0 * acos(clampf(e.w, -1, 1)); if ang < .01: continue
			var t := Vector3(e.x, e.y, e.z).normalized() * ang * 16.0 * muscle * b.mass * .12 - (b.angular_velocity - a.angular_velocity) * .05 * b.mass * muscle
			t = t.limit_length(14.0 * muscle); b.apply_torque(t); a.apply_torque(-t)
	for b in bodies:
		if b.angular_velocity.length() > 16: b.angular_velocity = b.angular_velocity.limit_length(16)
		if b.linear_velocity.length() > 13: b.linear_velocity = b.linear_velocity.limit_length(13)
	_snd -= dt
	if _snd < 0 and bodies[1].get_contact_count() > 0 and age > .1 and bodies[1].linear_velocity.length() > 1.2: _snd = .5; Sfx.at("body_fall", bodies[1].global_position, 0, .9); if owner_z: Game.make_noise(bodies[1].global_position, 5, owner_z)

func _process(_dt: float) -> void:
	if not busy or not is_instance_valid(skel): return
	var inv := skel.global_transform.affine_inverse(); var g := {}
	for i in DEF.size():
		var bt := bodies[i].get_global_transform_interpolated() * off[i].affine_inverse(); var m := inv * bt; m.basis = m.basis.orthonormalized(); g[idx[i]] = m
		var par := skel.get_bone_parent(idx[i])
		if par < 0: skel.set_bone_pose_position(idx[i], m.origin); skel.set_bone_pose_rotation(idx[i], m.basis.get_rotation_quaternion())
		else: skel.set_bone_pose_rotation(idx[i], (skel.get_bone_global_pose(par).basis.orthonormalized().inverse() * m.basis).get_rotation_quaternion())

func release() -> void:
	busy = false; skel = null; owner_z = null
	for j in joints: j.queue_free()
	joints.clear()
	for b in bodies: b.freeze = true; b.process_mode = PROCESS_MODE_DISABLED; b.global_position = Vector3(0, -200, 0)
