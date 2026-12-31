class_name ProcPose extends SkeletonModifier3D
## Procedural layer over animation: hit flinch springs, head look-at, ragdoll-to-animation blending, broken-limb sag.
var springs := {}        # bone -> [angle(Vector3), velocity(Vector3)]
var blend_pose := {}     # bone index -> [Quaternion, Vector3]
var blend_w := 0.0
var blend_t := 0.5
var look := Vector3.INF  # global point the head follows
var look_w := 0.0
var limp := {}           # bone -> Quaternion offset kept permanently
var active_now := false
const K := 130.0
const D := 13.0

func kick(bone: String, axis_vel: Vector3) -> void:
	if not springs.has(bone): springs[bone] = [Vector3.ZERO, Vector3.ZERO]
	springs[bone][1] += axis_vel

func capture() -> void:
	var s := get_skeleton(); blend_pose.clear()
	for i in s.get_bone_count(): blend_pose[i] = [s.get_bone_pose_rotation(i), s.get_bone_pose_position(i)]

func _process_modification_with_delta(dt: float) -> void:
	var s := get_skeleton(); dt = minf(dt, 0.033)
	if blend_w > 0.0:
		blend_w = maxf(0.0, blend_w - dt / blend_t); var w := smoothstep(0.0, 1.0, blend_w)
		for i in blend_pose:
			s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i).slerp(blend_pose[i][0], w))
			if i == 0: s.set_bone_pose_position(0, s.get_bone_pose_position(0).lerp(blend_pose[i][1], w))
	for b in springs.keys():
		var q: Array = springs[b]; q[1] += (-q[0] * K - q[1] * D) * dt; q[0] = (q[0] + q[1] * dt).limit_length(0.95)
		if q[0].length() < .003 and q[1].length() < .03: springs.erase(b); continue
		_rot_model(s, s.find_bone(b), q[0])
	for b in limp: var i := s.find_bone(b); s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i) * limp[b])
	if look != Vector3.INF or look_w > 0.01:
		look_w = move_toward(look_w, 1.0 if look != Vector3.INF else 0.0, dt * 2.5)
		if look != Vector3.INF:
			var h := s.find_bone("head"); var to := (s.global_transform.affine_inverse() * look) - s.get_bone_global_pose(h).origin
			var yaw := clampf(atan2(to.x, to.z), -1.1, 1.1); var pit := clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -.6, .6)
			_rot_model(s, s.find_bone("neck_01"), Vector3(pit * .4, yaw * .45, 0) * look_w); _rot_model(s, h, Vector3(pit * .5, yaw * .45, 0) * look_w)

## apply a rotation vector expressed in skeleton space to a bone (and therefore its children)
func _rot_model(s: Skeleton3D, i: int, v: Vector3) -> void:
	var a := v.length()
	if a < .0005: return
	var g := s.get_bone_global_pose(i).basis.orthonormalized(); var ax := (g.inverse() * (v / a)).normalized()
	s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i) * Quaternion(ax, a))
