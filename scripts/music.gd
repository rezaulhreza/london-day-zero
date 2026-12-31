class_name Music
extends Node
## Score: cross-fades between layers. "auto" follows the threat around the player, or a cue holds until released.
var pl := {}
var cue := "auto"
var level := 0.0
var held := 0.0
const DB := {title = -6.0, calm = -13.0, tense = -10.0, chase = -7.0, final = -5.0, end = -6.0}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in DB:
		var s := Sfx.get_stream("mus_" + n)
		if not s: continue
		if s is AudioStreamOggVorbis: s.loop = n != "end"
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Music"
		p.volume_db = -60
		add_child(p)
		pl[n] = p

func set_cue(n: String) -> void:
	if n == cue: return
	cue = n
	if n == "end" and pl.has(n): pl[n].play()

func sting() -> void: Sfx.ui("sting", -6, randf_range(.9, 1.05), "Music")

func _process(dt: float) -> void:
	var want := cue
	if cue == "auto":
		var chase := 0
		var near := 0
		if Game.player and is_instance_valid(Game.player) and Game.player.alive:
			for z in Game.infected:
				if not is_instance_valid(z): continue
				if z.target == Game.player and z.st in [Infected.S.CHASE, Infected.S.ATTACK, Infected.S.GRAB, Infected.S.DOOR] and z.dist < 24: chase += 1
				elif z.dist < 16 and z.st != Infected.S.DORMANT: near += 1
		var l := 2.0 if chase >= 2 else (1.0 if chase == 1 or near >= 3 else 0.0)
		if l >= level: level = l; held = 5.0
		else:
			held -= dt
			if held <= 0: level = l
		want = ["calm", "tense", "chase"][int(level)]
	for n in pl:
		var p: AudioStreamPlayer = pl[n]
		var on: bool = n == want
		if on and not p.playing and n != "end": p.play()
		var tgt: float = DB[n] if on else -60.0
		p.volume_db = move_toward(p.volume_db, tgt, dt * (38.0 if on else 16.0))
		if not on and p.volume_db <= -59 and p.playing: p.stop()
