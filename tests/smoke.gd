extends Node
## Whole-app test: title, menus, saves, death, every mode and every ending.
## godot --path . -- --test --smoke [--shots]
var bad := 0
var n := 0
func _ready() -> void:
	name = "Smoke"
	process_mode = PROCESS_MODE_ALWAYS
	Engine.time_scale = 2.0
	run()
func m() -> Node: return get_tree().current_scene
func ok(what: String, c: bool) -> void:
	print(("  ok   " if c else "  FAIL ") + what)
	if not c: bad += 1
func sec(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout
func till(c: Callable, t := 60.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < t * 1000:
		if c.call(): return true
		await get_tree().process_frame
	return false
func snap(id: String) -> void:
	n += 1
	if not Game.auto.has("shots") or DisplayServer.get_name() == "headless": return
	await sec(.6)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir() + "/shots")
	get_viewport().get_texture().get_image().save_png("user://shots/smoke_%02d_%s.png" % [n, id])
func press(text: String) -> bool:
	for b in m().menus.root.find_children("*", "Button", true, false):
		if b.text == text and not b.disabled: b.pressed.emit(); await get_tree().process_frame; await get_tree().process_frame; return true
	print("  no button ", text, " on ", m().menus.screen)
	return false
func ready_title() -> bool: return await till(func(): return m() and m().menus and m().menus.screen == "title", 120)
func ready_play() -> bool: return await till(func(): return m() and m().get("playing") and is_instance_valid(Game.player) and m().menus.screen == "" and m().missions, 120)

func run() -> void:
	for s in ["story", "survival", "explore"]: Game.wipe_save(s)
	ok("title opens", await ready_title())
	await sec(2.0)
	await snap("title")
	ok("no Continue without a save", not await press("Continue"))
	await press("Settings"); ok("settings", m().menus.screen == "settings"); await snap("settings")
	await press("Back"); await press("Controls"); ok("controls", m().menus.screen == "controls"); await snap("controls")
	Game.using_pad = true; Game.pad_changed.emit(); await snap("controls_pad"); Game.using_pad = false; Game.pad_changed.emit()
	await press("Back"); await press("Other modes"); ok("modes", m().menus.screen == "modes"); await snap("modes")
	await press("Back"); await press("New story")
	ok("story starts", await ready_play())
	ok("mission 1 objective", await till(func(): return Game.hud and Game.hud.obj != "", 40))
	var p := Game.player
	m().missions.checkpoint(2)
	ok("checkpoint written", Game.has_save("story"))
	# change the world, save, reload and compare
	p.add("crowbar"); p.add("beans", 2); p.add("bandage", 1); p.hp = 61.0; p.hunger = 44.0; Game.stats.kills = 7
	var door: Node = null
	for q in Game.world.get_children(): if q is Door and not q.broken and q.id == "flat2": door = q
	if door == null:
		for q in Game.world.get_children(): if q is Door and not q.broken: door = q; break
	var did: String = Game.world.pid(door)
	door.smash(Vector3.FORWARD)
	var beans: int = p.items.get("beans", 0)
	await sec(.5)
	Game.save_game()
	m().menus.pause(); ok("pause", get_tree().paused); await snap("pause")
	await press("Load last checkpoint")
	await sec(.5)
	ok("save loads", await ready_play())
	p = Game.player
	ok("health kept (%.0f)" % p.hp, absf(p.hp - 61) < 3)
	ok("items kept", p.items.get("beans", 0) == beans and p.weapons.has("crowbar"))
	ok("kills kept", int(Game.stats.kills) == 7)
	var broken := false
	for q in Game.world.get_children(): if q is Door and Game.world.pid(q) == did: broken = q.broken
	ok("broken door stays broken", broken)
	await sec(1.5)
	m().menus.inventory(); await snap("bag")
	m().menus.inventory(true); await snap("map")
	m().menus.close()
	# death and continue
	p.hurt(9999, p.global_position + Vector3(1, 0, 0))
	ok("death screen", await till(func(): return m().menus.screen == "dead", 30)); await snap("dead")
	await press("Load last checkpoint"); await sec(.5)
	ok("continue after death", await ready_play() and Game.player.alive)
	m().menus.pause(); await press("Quit to title"); await sec(.5)
	ok("back at the title", await ready_title()); await snap("title_save")
	await press("New story"); ok("asks before replacing a save", m().menus.screen == "confirm"); await snap("confirm")
	await press("Keep my save"); ok("keeps the save", Game.has_save("story") and m().menus.screen == "title")
	# other modes
	for md in [["survival", "Endless survival"], ["horde", "Horde"], ["explore", "Free exploration"], ["hardcore", "Hardcore story"]]:
		await press("Other modes"); await press(md[1])
		if m().menus.screen == "confirm": await press("Start a new run")
		ok(md[0] + " starts", await ready_play())
		Game.player.god = md[0] != "hardcore"
		await sec(14.0)
		print("    objective: ", Game.hud.obj, " | info: ", Game.hud.get("info"), " | active infected: ", Game.world.infected.active(), " | fps ", Engine.get_frames_per_second())
		ok(md[0] + " has an objective or is free", Game.hud.obj != "" or md[0] == "explore")
		await snap(md[0])
		if md[0] == "hardcore":
			m().missions.checkpoint(2)
			ok("hardcore saves", Game.has_save("hardcore"))
			Game.player.hurt(9999, Game.player.global_position + Vector3(1, 0, 0))
			ok("hardcore death", await till(func(): return m().menus.screen == "dead", 30)); await snap("dead_hardcore")
			ok("hardcore save removed", not Game.has_save("hardcore"))
			await press("Quit to title")
		else: m().menus.pause(); await press("Quit to title")
		await sec(.5)
		ok("title after " + md[0], await ready_title())
	# endings
	for e in [["all", ["nia", "frank", "priya", "tom"], 10.0], ["some", ["nia", "priya"], 10.0], ["alone", [], 10.0], ["left", ["nia"], 90.0]]:
		m()._begin({mode = "story", mission = 5}); await ready_play()
		await sec(1.0)
		Game.player.infection = e[2]
		m().missions._board(e[1], [])
		ok("ending " + e[0], await till(func(): return m().menus.screen == "ending", 40) and Game.flags.get("ending", "") == e[0]); await snap("end_" + e[0])
		await press("Quit to title"); await sec(.5); await ready_title()
	print("SMOKE ", "PASS" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(bad)
