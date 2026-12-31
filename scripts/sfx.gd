extends Node
## Audio manager: buses, pooled 3D voices with geometric occlusion, loops, speech and subtitles.
signal subtitle(who: String, text: String, dur: float)
var cache := {}
var pool: Array[AudioStreamPlayer3D] = []
var pool2: Array[AudioStreamPlayer] = []
var groups := {}
var voice3: AudioStreamPlayer3D
var voice2: AudioStreamPlayer
var reverb: AudioEffectReverb
var speaking := false
var lines := {}

func _enter_tree() -> void:
	for b in [["World", "Master"], ["Amb", "Master"], ["Music", "Master"], ["Voice", "Master"], ["Radio", "Voice"], ["UI", "Master"]]:
		if AudioServer.get_bus_index(b[0]) < 0:
			AudioServer.add_bus(); var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b[0]); AudioServer.set_bus_send(i, b[1])
	reverb = AudioEffectReverb.new(); reverb.room_size = 0.4; reverb.wet = 0.08; reverb.damping = 0.6; reverb.hipass = 0.1
	AudioServer.add_bus_effect(AudioServer.get_bus_index("World"), reverb)
	var ri := AudioServer.get_bus_index("Radio")
	var bp := AudioEffectBandPassFilter.new(); bp.cutoff_hz = 1500; bp.resonance = 0.35; AudioServer.add_bus_effect(ri, bp)
	var ds := AudioEffectDistortion.new(); ds.mode = AudioEffectDistortion.MODE_OVERDRIVE; ds.drive = 0.28; ds.post_gain = 4; AudioServer.add_bus_effect(ri, ds)
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -1.0; AudioServer.add_bus_effect(0, lim)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 40:
		var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.max_polyphony = 1; p.process_mode = PROCESS_MODE_PAUSABLE; add_child(p); pool.append(p)
	for i in 10:
		var p := AudioStreamPlayer.new(); add_child(p); pool2.append(p)
	voice3 = AudioStreamPlayer3D.new(); voice3.bus = "Voice"; voice3.unit_size = 6; add_child(voice3)
	voice2 = AudioStreamPlayer.new(); add_child(voice2)
	var d := DirAccess.open("res://assets/snd")
	if d:
		for f in d.get_files():
			f = f.trim_suffix(".import")
			if not f.ends_with(".ogg") and not f.ends_with(".wav"): continue
			var n := f.get_basename(); var g := n.rstrip("0123456789").trim_suffix("_")
			if not groups.has(g): groups[g] = []
			if not groups[g].has(f): groups[g].append(f)
	if FileAccess.file_exists("res://assets/voice/lines.json"): lines = JSON.parse_string(FileAccess.get_file_as_string("res://assets/voice/lines.json"))

func get_stream(n: String) -> AudioStream:
	if not groups.has(n): return null
	var f: String = groups[n].pick_random()
	if not cache.has(f): cache[f] = load("res://assets/snd/" + f)
	return cache[f]

## Occlusion: rays from the listener to the source; walls muffle and quieten.
func occlusion(pos: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	if not cam: return 0.0
	var a := cam.global_position; var ss := cam.get_world_3d().direct_space_state; var o := 0.0
	for off in [Vector3.ZERO, Vector3(0, 1.4, 0)]:
		var q := PhysicsRayQueryParameters3D.create(a, pos + off + Vector3(0, .3, 0), 1)
		var h := ss.intersect_ray(q)
		if h and h.position.distance_to(pos + off) > 0.6: o += 0.5
	return o

func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0, unit := 5.0, maxd := 60.0) -> AudioStreamPlayer3D:
	var s := get_stream(n)
	var cam := get_viewport().get_camera_3d()
	if not s or not cam or cam.global_position.distance_to(pos) > maxd: return null
	var p: AudioStreamPlayer3D = null
	for q in pool:
		if not q.playing: p = q; break
	if not p: p = pool[randi() % pool.size()]
	var o := occlusion(pos)
	p.stream = s; p.global_position = pos; p.volume_db = db - o * 9.0; p.pitch_scale = pitch * randf_range(0.94, 1.06); p.unit_size = unit; p.max_distance = maxd
	p.attenuation_filter_cutoff_hz = lerpf(9000.0, 900.0, o); p.attenuation_filter_db = lerpf(-14.0, -30.0, o)
	p.play(); return p

func ui(n: String, db := 0.0, pitch := 1.0, bus := "UI") -> AudioStreamPlayer:
	var s := get_stream(n)
	if not s: return null
	for p in pool2:
		if not p.playing: p.stream = s; p.volume_db = db; p.pitch_scale = pitch; p.bus = bus; p.play(); return p
	return null

func loop3d(parent: Node3D, n: String, db := 0.0, unit := 5.0, maxd := 40.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var s := get_stream(n)
	if not s: return null
	s = s.duplicate(); if s is AudioStreamOggVorbis: s.loop = true
	elif s is AudioStreamWAV: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer3D.new(); p.stream = s; p.bus = "World"; p.volume_db = db; p.unit_size = unit; p.max_distance = maxd; p.pitch_scale = pitch; p.process_mode = PROCESS_MODE_PAUSABLE
	parent.add_child(p); p.play(randf() * s.get_length()); return p
func loop2d(parent: Node, n: String, db := 0.0, bus := "Amb") -> AudioStreamPlayer:
	var s := get_stream(n)
	if not s: return null
	s = s.duplicate(); if s is AudioStreamOggVorbis: s.loop = true
	elif s is AudioStreamWAV: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer.new(); p.stream = s; p.bus = bus; p.volume_db = db; p.process_mode = PROCESS_MODE_PAUSABLE; parent.add_child(p); p.play(randf() * s.get_length()); return p

## Speak a scripted line. id looks up text, speaker and the rendered voice file.
func say(id: String, src: Node3D = null) -> void:
	if not lines.has(id): push_warning("no line " + id); return
	var l: Dictionary = lines[id]; var path := "res://assets/voice/%s.ogg" % id; var dur: float = maxf(1.6, l.text.length() * 0.062)
	var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if st: dur = st.get_length()
	var radio: bool = l.get("radio", false)
	if Game.auto.has("fast"): dur = 0.15; st = null
	speaking = true
	if st:
		if src and not radio: voice3.reparent(src, false); voice3.position = Vector3(0, 1.6, 0); voice3.stream = st; voice3.play()
		else:
			voice2.bus = "Radio" if radio else "Voice"; voice2.stream = st; voice2.volume_db = 3.0 if radio else 0.0; voice2.play()
			if radio: ui("radio_click", -8)
	if Game.cfg.subs: subtitle.emit(l.who, l.text, dur + 0.35)
	await get_tree().create_timer(dur + 0.3, false).timeout
	speaking = false
func hush() -> void: voice2.stop(); voice3.stop(); if voice3.get_parent() != self: voice3.reparent(self, false)
func set_space(room: float, wet: float) -> void:
	var t := create_tween(); t.set_parallel(); t.tween_property(reverb, "room_size", room, 0.8); t.tween_property(reverb, "wet", wet, 0.8)
