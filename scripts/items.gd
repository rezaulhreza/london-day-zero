class_name Items
## Item and weapon database.
const DB := {
	bandage = {n = "Bandage", d = "Stops bleeding and closes wounds.", max = 4, kind = "med", model = "medical_tape"},
	medkit = {n = "First aid kit", d = "Restores most health.", max = 2, kind = "med", model = "medical_box"},
	antibiotics = {n = "Antibiotics", d = "Slows the infection.", max = 3, kind = "med", model = "medical_box"},
	painkillers = {n = "Co-codamol", d = "Steadies the hands and dulls the pain.", max = 3, kind = "med", model = "medical_box"},
	beans = {n = "Tinned beans", d = "Cold. Still good.", max = 4, kind = "food", model = "russian_food_cans_01", food = 34},
	crisps = {n = "Tinned sardines", d = "Oily, salty, filling.", max = 4, kind = "food", model = "long_life_food", food = 24, water = -4},
	water = {n = "Bottled water", d = "Sealed. Safe to drink.", max = 3, kind = "food", model = "plastic_bottle_gallon", water = 45},
	battery = {n = "D-cell batteries", d = "For the torch.", max = 4, kind = "use", model = "cardboard_box_01"},
	planks = {n = "Timber and nails", d = "Barricade a door or window.", max = 6, kind = "use", model = "plywood"},
	ammo_pistol = {n = "9mm rounds", d = "Pistol ammunition.", max = 45, kind = "ammo", model = "old_military_crate"},
	ammo_shotgun = {n = "12-gauge shells", d = "Shotgun ammunition.", max = 24, kind = "ammo", model = "old_military_crate"},
	ammo_l85 = {n = "5.56mm rounds", d = "Rifle ammunition.", max = 90, kind = "ammo", model = "old_military_crate"},
	ammo_rpg = {n = "PG-7 rocket", d = "One rocket.", max = 2, kind = "ammo", model = "rpg"},
	m67 = {n = "M67 grenade", d = "Four-second fuse. Do not stay near it.", max = 4, kind = "weapon", model = "m67"},
	molotov = {n = "Petrol bomb", d = "Burns for a while. So do they.", max = 3, kind = "weapon", model = "molotov"},
	fuse = {n = "Substation fuse", d = "Restores traction power to Marsh Gate.", max = 1, kind = "key", model = "utility_box_01"},
	radio = {n = "Hand-held radio", d = "Tuned to the emergency channel.", max = 1, kind = "key", model = "vintage_radio_transceiver"},
	keys = {n = "Shutter keys", d = "Marked FAIRWAY.", max = 1, kind = "key", model = "medical_tape"},
}
const SLOTS := 14
## Weapon poses are camera space: hold = [origin, shaft or barrel direction, rotation axis or up].
const W := {
	fists = {n = "Hands", kind = "melee", two = true, dmg = 9.0, force = 3.0, reach = 1.35, wind = .13, hit = .09, rec = .25, sta = 7.0, dur = -1.0, wt = .3, snd = "punch"},
	pipe = {n = "Metal pipe", kind = "melee", two = false, dmg = 30.0, force = 5.2, reach = 1.75, wind = .22, hit = .11, rec = .36, sta = 11.0, dur = 90.0, wt = .9, snd = "metal"},
	crowbar = {n = "Crowbar", kind = "melee", two = false, dmg = 33.0, force = 4.6, reach = 1.65, wind = .20, hit = .10, rec = .34, sta = 10.0, dur = 160.0, wt = .8, snd = "metal"},
	cricket_bat = {n = "Cricket bat", kind = "melee", two = true, dmg = 36.0, force = 7.6, reach = 1.9, wind = .26, hit = .12, rec = .42, sta = 14.0, dur = 60.0, wt = 1.2, snd = "wood"},
	fire_axe = {n = "Fire axe", kind = "melee", two = true, dmg = 62.0, force = 7.0, reach = 1.95, wind = .34, hit = .12, rec = .52, sta = 19.0, dur = 75.0, wt = 1.6, snd = "axe"},
	pistol = {n = "Service pistol", kind = "gun", two = true, dmg = 34.0, force = 3.2, mag = 13, ammo = "ammo_pistol", cd = .16, spread = 1.5, aimspread = .22, pellets = 1, kick = 1.0, noise = 48.0, snd = "pistol", rel = 1.7, wt = .5},
	shotgun = {n = "Shotgun", kind = "gun", two = true, dmg = 17.0, force = 8.5, mag = 2, ammo = "ammo_shotgun", cd = .42, spread = 4.0, aimspread = 2.6, pellets = 9, kick = 3.0, noise = 70.0, snd = "shotgun", rel = 2.4, wt = 1.3},
	l85 = {n = "L85A2 rifle", kind = "gun", two = true, dmg = 38.0, force = 3.0, mag = 30, ammo = "ammo_l85", cd = .088, spread = 2.2, aimspread = .3, pellets = 1, kick = .75, noise = 75.0, snd = "rifle", rel = 2.3, auto = true, wt = 1.4},
	rpg = {n = "RPG-7", kind = "rpg", two = true, dmg = 260.0, force = 14.0, mag = 1, ammo = "ammo_rpg", cd = 1.0, spread = .8, aimspread = .2, pellets = 1, kick = 3.4, noise = 130.0, snd = "rocket", rel = 3.2, wt = 1.8},
	m67 = {n = "M67 grenade", kind = "throw", two = false, wt = .4},
	molotov = {n = "Petrol bomb", kind = "throw", two = false, wt = .5},
}
static func name_of(id: String) -> String: return W[id].n if W.has(id) else DB[id].n

## Loads a held or dropped weapon. The rifle has no textures of its own, so it gets worn-metal and polymer detail here.
static func weapon_scene(id: String) -> Node3D:
	var n: Node3D = load("res://assets/weapons/%s/%s.gltf" % [id, id]).instantiate()
	if id == "m67": # the source model is smaller than a real 64 mm grenade
		for m: Node3D in n.get_children(): m.scale *= 1.6
	if id != "l85": return n
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var s: StandardMaterial3D = m.mesh.surface_get_material(i).duplicate()
			var tx: Texture2D = load("res://assets/ui/wear.png")
			s.uv1_triplanar = true
			s.uv1_scale = Vector3.ONE * 7.0
			s.albedo_texture = tx
			s.albedo_color = s.albedo_color * 1.25
			s.roughness_texture = tx
			s.roughness = minf(1.0, s.roughness * 1.2)
			m.set_surface_override_material(i, s)
	return n
