extends Node3D
## FPS mode. You're Ranger 6, on foot outside the wall with a rifle, and the horde is walking
## straight at you. Spectre 2-1 is overhead, flown by the AI and working the big crowds further
## out; what gets through is yours.
##
## The infected still only want the refuge: they don't chase you, they walk through you. Stand
## in the stream and they tear at you as they pass; stand at the wall and they stop all round
## you and start pounding. Small arms drop the walkers, and barely scratch a boss: for that
## there's the 40 mm, or the laser designator, which puts Spectre's 105 wherever you point it.
##
## One crate of ammunition, where you started. It refills by itself between waves.

const Arsenal = preload("res://scripts/arsenal.gd")
const Cas = preload("res://scripts/cas.gd")
const GunKit = preload("res://scripts/gun_kit.gd")
const GRAV := 15.0
const EYE := 1.68
const WALK := 4.4
const SPRINT := 7.4
const JUMP := 5.6
const HIP_FOV := 72.0
const REACH := 1.35
const DANGER_CLOSE := 35.0

var main
var spectre                      # a Cas, used only for the gunship the AI flies
var pos := Vector3.ZERO           # the feet
var hvel := Vector3.ZERO
var vel_y := 0.0
var on_ground := true
var yaw := 0.0
var pitch := 0.0
var hp := 100.0
var hurt_at := -100.0
var hurt_flash := 0.0
var hurt_snd := 0.0
var dead := false
var dead_t := 0.0
var stamina := 1.0
var sprinting := false
var bob := 0.0
var moving := 0.0
var fov := HIP_FOV
var maul_acc := 0.0

var weapons: Array = []
var cur := 0
var fire_cd := 0.0
var reload_t := -1.0
var ads := 0.0
var bloom := 0.0
var kick_p := 0.0
var swap_t := 1.0
var trig_prev := false
var grenades: Array = []
var laser_cd := 0.0
var laser_hold := 0.0
var laser_acc := 0.0
var laser_note := -100.0
var kills := 0
var headshots := 0

var crate := Vector3.ZERO
var crate_t := 0.0
var view: Node3D
var models: Array = []
var mats := {}
var mat_barrel: ShaderMaterial
var mat_hot: ShaderMaterial
var barrel_heat := 0.5

# test only (the autotest): which way to walk, x = right, y = forward
var auto_move := Vector2.ZERO
var auto_ads := false
# test only: hold the weapon out in front, side on, to look at the model
var inspect := -1.0


func begin() -> void:
	mat_barrel = _mat(0.5, Vector3(0.07, 0.07, 0.08))
	mat_hot = _mat(1.25, Vector3(0.9, 0.7, 0.3))
	# what the weapons and the hands on them are made of: on the thermal each reads by its warmth
	mats = {"metal": _mat(0.34, Vector3(0.1, 0.1, 0.11)), "poly": _mat(0.27, Vector3(0.05, 0.05, 0.055)), "dark": _mat(0.16, Vector3(0.015, 0.015, 0.015)),
		"tan": _mat(0.4, Vector3(0.42, 0.36, 0.25)), "mag": _mat(0.38, Vector3(0.16, 0.16, 0.17)), "brass": _mat(0.46, Vector3(0.72, 0.55, 0.2)),
		"shell": _mat(0.42, Vector3(0.62, 0.1, 0.08)), "lens": _mat(0.12, Vector3(0.1, 0.28, 0.4)), "glove": _mat(0.52, Vector3(0.2, 0.19, 0.16)),
		"sleeve": _mat(0.44, Vector3(0.3, 0.33, 0.23)), "barrel": mat_barrel, "hot": mat_hot}
	spectre = Cas.new()
	spectre.main = main
	add_child(spectre)
	spectre.begin_ai()
	# the ground round Ranger 6 is Ranger 6's: Spectre works further out
	spectre.avoid_r = 90.0
	weapons = [
		{"id": "m4", "name": "M4A1 CARBINE", "short": "M4", "ammo": 30, "mag": 30, "reserve": 270, "max": 270, "rpm": 780.0, "auto": true,
			"spread": 0.011, "ads_spread": 0.0016, "pellets": 1, "pen": 2, "range": 600.0, "reload": 2.0, "kick": 0.011, "ads_fov": 40.0,
			"snd": "m2", "vol": -9.0, "pitch": 1.85, "sight": 0.094, "muzzle": Vector3(0, 0.022, -0.52),
			"w": Arsenal._w({"id": "fps_m4", "name": "M4A1", "short": "M4", "kind": "auto", "r_kill": 0.3, "r_frag": 0.5, "dmg": 1.3, "fling": 2.5, "ff": 0.0})},
		{"id": "m249", "name": "M249 SAW", "short": "SAW", "ammo": 200, "mag": 200, "reserve": 600, "max": 600, "rpm": 900.0, "auto": true,
			"spread": 0.02, "ads_spread": 0.006, "pellets": 1, "pen": 2, "range": 700.0, "reload": 5.2, "kick": 0.007, "ads_fov": 48.0,
			"snd": "m2", "vol": -8.0, "pitch": 1.5, "sight": 0.093, "muzzle": Vector3(0, 0.022, -0.62),
			"w": Arsenal._w({"id": "fps_m249", "name": "M249", "short": "SAW", "kind": "auto", "r_kill": 0.3, "r_frag": 0.5, "dmg": 1.3, "fling": 3.0, "ff": 0.0})},
		{"id": "m870", "name": "M870 SHOTGUN", "short": "M870", "ammo": 8, "mag": 8, "reserve": 56, "max": 56, "rpm": 80.0, "auto": false,
			"spread": 0.05, "ads_spread": 0.035, "pellets": 10, "pen": 1, "range": 70.0, "reload": 3.4, "kick": 0.06, "ads_fov": 55.0,
			"snd": "bofors", "vol": -7.0, "pitch": 1.7, "sight": 0.04, "muzzle": Vector3(0, 0.018, -0.63),
			"w": Arsenal._w({"id": "fps_m870", "name": "M870", "short": "M870", "kind": "auto", "r_kill": 0.3, "r_frag": 0.5, "dmg": 1.6, "fling": 7.0, "ff": 0.0})},
		{"id": "m320", "name": "M320 40 MM", "short": "40MM", "ammo": 1, "mag": 1, "reserve": 17, "max": 17, "rpm": 60.0, "auto": false,
			"spread": 0.004, "ads_spread": 0.002, "pellets": 1, "pen": 0, "range": 400.0, "reload": 2.3, "kick": 0.05, "ads_fov": 50.0,
			"snd": "breech", "vol": -2.0, "pitch": 0.8, "sight": 0.082, "muzzle": Vector3(0, 0.0, -0.29),
			"w": Arsenal._w({"id": "fps_m320", "name": "M320", "short": "40MM", "kind": "shell", "r_kill": 4.5, "r_frag": 10.0, "dmg": 9.0, "fling": 9.0,
				"fx": 1, "ff": 0.2, "snd": "exp_med", "vol": -1.0})},
		{"id": "laser", "name": "LASER DESIGNATOR", "short": "LASER", "ammo": 0, "mag": 0, "reserve": 0, "max": 0, "rpm": 60.0, "auto": true,
			"spread": 0.0, "ads_spread": 0.0, "pellets": 0, "pen": 0, "range": 4000.0, "reload": 0.0, "kick": 0.0, "ads_fov": 12.0,
			"snd": "", "vol": 0.0, "pitch": 1.0, "sight": 0.0, "muzzle": Vector3(0.048, 0.008, -0.13), "w": {}},
	]
	_place()
	_build_view()
	main.cam.near = 0.08
	main.sfx.start_engine()
	# Spectre is a mile up now, not wrapped round you
	main.sfx.engine.volume_db -= 16.0


func _mat(heat: float, albedo: Vector3) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/solid.gdshader")
	m.set_shader_parameter("heat", heat)
	m.set_shader_parameter("albedo", albedo)
	return m


## Out in front of the wall on the main approach, facing the way they're coming from, with the
## ammunition a few steps behind.
func _place() -> void:
	var a: Vector3 = main.attract
	var dir := Vector3(a.x, 0.0, a.z)
	dir = dir.normalized() if dir.length() > 1.0 else Vector3.RIGHT
	var r: float = float(main.arrive.y) + 22.0
	var best := dir * r
	var best_y := INF
	for k in 24:
		var d := dir.rotated(Vector3.UP, 0.13 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		var p := d * r
		var hit: Dictionary = main.raycast(p + Vector3.UP * 80.0, p + Vector3.DOWN * 40.0)
		var gy := float((hit.get("position", Vector3.ZERO) as Vector3).y)
		if gy < best_y:
			best_y = gy
			best = Vector3(p.x, gy, p.z)
		if gy < 1.2:
			break
	pos = best
	var out := Vector3(pos.x, 0.0, pos.z).normalized()
	yaw = atan2(-out.x, -out.z)
	pitch = 0.0
	crate = pos - out * 4.0
	crate.y = _ground_at(crate)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.3, 0.7, 0.8)
	box.mesh = bm
	box.material_override = _mat(0.42, Vector3(0.24, 0.29, 0.16))
	add_child(box)
	box.global_position = crate + Vector3.UP * 0.35
	box.rotation.y = yaw + 0.4


# ---------------------------------------------------------------- the gun in your hands
## One model per weapon (gun_kit.gd), hung off the camera; only the one in hand is shown.
func _build_view() -> void:
	view = Node3D.new()
	main.cam.add_child(view)
	for k in weapons.size():
		var mi := MeshInstance3D.new()
		mi.mesh = GunKit.build(String(weapons[k]["id"]), mats)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = k == cur
		view.add_child(mi)
		models.append(mi)


# ---------------------------------------------------------------- input
func on_look(rel: Vector2) -> void:
	if dead:
		return
	var k: float = 0.0022 * float(main.mouse_sens) * fov / HIP_FOV
	if main.invert_y:
		rel.y = -rel.y
	yaw -= rel.x * k
	pitch = clampf(pitch - rel.y * k, -1.5, 1.5)


func select(i: int) -> void:
	if i < 0 or i >= weapons.size() or i == cur or dead:
		return
	cur = i
	reload_t = -1.0
	swap_t = 0.0
	laser_hold = 0.0
	for k in models.size():
		(models[k] as Node3D).visible = k == cur
	main.sfx.play("switch", -4.0)


func cycle(step: int) -> void:
	select(posmod(cur + step, weapons.size()))


func reload() -> void:
	var w: Dictionary = weapons[cur]
	if dead or reload_t >= 0.0 or int(w["mag"]) <= 0 or int(w["ammo"]) >= int(w["mag"]) or int(w["reserve"]) <= 0:
		return
	reload_t = 0.0
	main.sfx.play("clip", -6.0, 0.9)


func look_dir() -> Vector3:
	var p := pitch + kick_p
	return Vector3(-sin(yaw) * cos(p), sin(p), -cos(yaw) * cos(p))


## Full pouches: between waves, and at the crate.
func resupply(quiet := false) -> void:
	for w in weapons:
		w["reserve"] = w["max"]
		w["ammo"] = w["mag"]
	reload_t = -1.0
	if not quiet:
		main.sfx.play("clip", -4.0, 0.8)
		main.sfx.play("breech", -6.0, 1.0, 0.25)


# ---------------------------------------------------------------- per frame
func update(dt: float) -> void:
	if dt <= 0.0:
		return
	spectre.avoid = pos
	spectre._ai_gunship(dt)
	_update_grenades(dt)
	hurt_flash = maxf(0.0, hurt_flash - dt * 2.5)
	hurt_snd -= dt
	if dead:
		dead_t += dt
		if dead_t > 2.6 and main.is_playing():
			main._game_over("RANGER 6 IS DOWN", "Ranger six is down. Ranger six is down. Spectre's still up there, but there's nobody left on the ground.")
		return
	_move(dt)
	_weapons(dt)
	_threat(dt)
	_crate(dt)


func _move(dt: float) -> void:
	var inp := auto_move
	var jump := false
	var run := false
	if not main.autotest and not main.tac_open:
		var ks: Dictionary = main.keys
		inp = Vector2(float(Input.is_key_pressed(ks["orbit_out"])) - float(Input.is_key_pressed(ks["orbit_in"])),
			float(Input.is_key_pressed(ks["throttle_up"])) - float(Input.is_key_pressed(ks["throttle_down"])))
		jump = Input.is_key_pressed(KEY_SPACE)
		run = Input.is_key_pressed(ks["climb"])
	sprinting = run and inp.y > 0.0 and stamina > 0.04 and on_ground
	stamina = clampf(stamina + (-dt / 9.0 if sprinting else dt / 5.0), 0.0, 1.0)
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var want := fwd * inp.y + right * inp.x
	if want.length() > 1.0:
		want = want.normalized()
	want *= SPRINT if sprinting else WALK * lerpf(1.0, 0.55, ads)
	hvel = hvel.lerp(want, 1.0 - exp(-dt * (12.0 if on_ground else 2.5)))
	var before := pos
	pos = _slide(pos, hvel * dt)
	var gh := _ground_at(pos)
	if on_ground and gh > pos.y + 0.75:
		# too high to step onto
		pos = before
		gh = _ground_at(pos)
		hvel = Vector3.ZERO
	if on_ground:
		if gh < pos.y - 0.6:
			on_ground = false
			vel_y = 0.0
		else:
			pos.y = gh
			if jump:
				vel_y = JUMP
				on_ground = false
	if not on_ground:
		vel_y -= GRAV * dt
		pos.y += vel_y * dt
		if pos.y <= gh:
			pos.y = gh
			on_ground = true
			if vel_y < -13.0:
				_hurt((-vel_y - 13.0) * 7.0)
			if vel_y < -5.0:
				main.kick(0.12)
			vel_y = 0.0
	# keep inside the AO
	var r := Vector2(pos.x, pos.z).length()
	if r > 3200.0:
		pos.x *= 3200.0 / r
		pos.z *= 3200.0 / r
	var sp := Vector2(hvel.x, hvel.z).length()
	moving = lerpf(moving, clampf(sp / WALK, 0.0, 1.6) if on_ground else 0.0, 1.0 - exp(-dt * 8.0))
	bob += sp * dt * 1.9


## A step of d along the ground: stopped by anything solid at knee or chest height, sliding
## along it where it can. Slopes you can walk up don't count.
func _slide(p: Vector3, d: Vector3) -> Vector3:
	var l := d.length()
	if l < 0.00001:
		return p
	var n := _blocked(p, d / l, l)
	if n == Vector3.ZERO:
		return p + d
	var d2 := d - n * d.dot(n)
	var l2 := d2.length()
	if l2 < 0.00001 or _blocked(p, d2 / l2, l2) != Vector3.ZERO:
		return p
	return p + d2


func _blocked(p: Vector3, dir: Vector3, l: float) -> Vector3:
	for h: float in [0.5, 1.3]:
		var a := p + Vector3.UP * h
		var hit: Dictionary = main.raycast(a, a + dir * (l + 0.4))
		if hit.is_empty():
			continue
		var n: Vector3 = hit["normal"]
		if n.y > 0.55:
			continue
		n.y = 0.0
		return n.normalized() if n.length() > 0.01 else -dir
	return Vector3.ZERO


func _ground_at(p: Vector3) -> float:
	var hit: Dictionary = main.raycast(p + Vector3.UP * 0.95, p + Vector3.DOWN * 80.0)
	return float((hit.get("position", Vector3(p.x, 0.0, p.z)) as Vector3).y)


# ---------------------------------------------------------------- weapons
func _weapons(dt: float) -> void:
	fire_cd -= dt
	laser_cd -= dt
	swap_t = minf(1.0, swap_t + dt / 0.28)
	bloom = maxf(0.0, bloom - dt * 3.5)
	kick_p = lerpf(kick_p, 0.0, 1.0 - exp(-dt * 9.0))
	barrel_heat = lerpf(barrel_heat, 0.5, 1.0 - exp(-dt * 0.5))
	mat_barrel.set_shader_parameter("heat", barrel_heat)
	var w: Dictionary = weapons[cur]
	var trig: bool = main.cas_auto_fire
	var aim := auto_ads
	if not main.autotest:
		var live: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not main.tac_open
		trig = live and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		aim = live and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	aim = aim and reload_t < 0.0 and not sprinting
	ads = move_toward(ads, 1.0 if aim else 0.0, dt * 6.5)
	if w["id"] == "laser":
		_lase(dt, trig and swap_t >= 1.0)
	elif reload_t >= 0.0:
		reload_t += dt
		if reload_t >= float(w["reload"]):
			var take := mini(int(w["mag"]) - int(w["ammo"]), int(w["reserve"]))
			w["ammo"] = int(w["ammo"]) + take
			w["reserve"] = int(w["reserve"]) - take
			reload_t = -1.0
			main.sfx.play("breech", -7.0, 1.15)
	elif int(w["ammo"]) <= 0:
		if int(w["reserve"]) > 0:
			reload()
		elif trig and not trig_prev:
			main.sfx.play("switch", -6.0, 0.6)
	elif trig and fire_cd <= 0.0 and swap_t >= 1.0 and not sprinting and (bool(w["auto"]) or not trig_prev):
		_fire(w)
	trig_prev = trig


func _muzzle() -> Vector3:
	return view.global_transform * (weapons[cur]["muzzle"] as Vector3)


func _fire(w: Dictionary) -> void:
	w["ammo"] = int(w["ammo"]) - 1
	fire_cd = 60.0 / float(w["rpm"])
	var o: Vector3 = main.cam.global_position
	var base := look_dir()
	var spread: float = lerpf(float(w["spread"]), float(w["ads_spread"]), ads) * (1.0 + bloom) * (1.0 + 0.5 * moving)
	var muzzle := _muzzle()
	main.sfx.play(String(w["snd"]), float(w["vol"]), float(w["pitch"]) * randf_range(0.96, 1.04))
	main.fx.particle(true, muzzle + base * 0.3, base * 2.0, 0.05, 0.12, 0.5, 1.6, 0)
	main.shots_fired += 1
	kick_p += float(w["kick"])
	yaw += randf_range(-0.35, 0.35) * float(w["kick"])
	bloom = minf(bloom + 0.3, 2.2)
	barrel_heat = minf(barrel_heat + 0.03, 1.5)
	main.kick(float(w["kick"]) * 2.0)
	if w["id"] == "m320":
		var d0 := (base + Vector3(randfn(0.0, spread), randfn(0.0, spread), randfn(0.0, spread))).normalized()
		var n := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.05
		sm.height = 0.14
		sm.radial_segments = 8
		sm.rings = 4
		n.mesh = sm
		n.material_override = mat_hot
		add_child(n)
		n.global_position = muzzle
		grenades.append({"pos": muzzle, "vel": d0 * 78.0 + hvel, "t": 0.0, "node": n, "w": w["w"]})
		return
	var horde = main.horde
	var killed := 0
	var heads := 0
	var hit_any := false
	var kpos := Vector3.ZERO
	for pl in int(w["pellets"]):
		var d := (base + Vector3(randfn(0.0, spread), randfn(0.0, spread), randfn(0.0, spread))).normalized()
		var max_t: float = w["range"]
		var wh: Dictionary = main.raycast(o, o + d * max_t)
		if not wh.is_empty():
			max_t = o.distance_to(wh["position"])
		var end_t := max_t
		var rem: int = w["pen"]
		var dmg: float = (w["w"] as Dictionary)["dmg"]
		var skip: Array = []
		while rem > 0:
			var h: Dictionary = horde.ray_hit(o, d, max_t, skip)
			if h.is_empty():
				break
			var i: int = h["i"]
			skip.append(i)
			rem -= 1
			hit_any = true
			var zp: Vector2 = horde.pos_of(i)
			if horde.hurt(i, dmg * (2.5 if bool(h["head"]) else 1.0), o, float((w["w"] as Dictionary)["fling"])):
				killed += 1
				kpos = Vector3(zp.x, 1.0, zp.y)
				if bool(h["head"]):
					heads += 1
			else:
				# what it doesn't kill, it stops in
				rem = 0
				main.fx.particle(true, o + d * float(h["t"]), -d * 1.5, 0.07, 0.1, 0.4, 1.3, 0)
			if rem == 0:
				end_t = float(h["t"])
			dmg *= 0.75
		var ip := o + d * end_t
		var tf := maxf(muzzle.distance_to(ip) / 900.0, 0.012)
		if end_t > 4.0:
			main.fx.tracer(muzzle, (ip - muzzle) / tf, tf, 1.25, 0.05, 0.03)
		if end_t >= max_t and not wh.is_empty():
			main.fx.particle(true, ip, (wh["normal"] as Vector3) * 1.5, 0.08, 0.08, 0.45, 1.25, 0)
	if killed > 0:
		kills += killed
		headshots += heads
		main.on_impact(kpos, w["w"], killed, false)
	elif hit_any:
		main.hit_t = main.real_t
		main.hit_k = 1


## The 40 mm in flight: an arc, and it goes off on whatever it meets, the infected included.
func _update_grenades(dt: float) -> void:
	for k in range(grenades.size() - 1, -1, -1):
		var g: Dictionary = grenades[k]
		g["t"] = float(g["t"]) + dt
		var p: Vector3 = g["pos"]
		var v: Vector3 = g["vel"]
		v += Vector3.DOWN * 9.8 * dt
		var np := p + v * dt
		var n: MeshInstance3D = g["node"]
		var hit: Dictionary = main.raycast(p, np)
		var body: bool = float(g["t"]) > 0.12 and np.y < 2.4 and main.horde.nearest(np, 0.9) >= 0
		if not hit.is_empty() or body or float(g["t"]) > 9.0:
			var ip: Vector3 = hit.get("position", np)
			n.queue_free()
			grenades.remove_at(k)
			main.arsenal._impact(ip, g["w"], false, Vector3(v.x, 0.0, v.z).normalized(), "")
			continue
		g["pos"] = np
		g["vel"] = v
		n.global_position = np
		main.fx.particle(false, np, Vector3.ZERO, 0.5, 0.08, 0.5, 0.5, 2, -0.01, 0.5)


## The designator: a click is one round of 105 from Spectre on the spot; hold it and the 40 mm
## walks onto it for as long as you keep the spot painted.
func _lase(dt: float, trig: bool) -> void:
	if not trig:
		laser_hold = 0.0
		return
	var tp: Vector3 = main.aim_point
	var gp: Vector3 = main.air_pos
	var near := Vector2(tp.x - pos.x, tp.z - pos.z).length() < DANGER_CLOSE
	var masked: bool = main.los_blocked(gp, tp + Vector3.UP) != Vector3.INF
	if not trig_prev:
		if near:
			_note("Negative, Ranger, that's danger close. I'm not putting a one-oh-five on your head.")
		elif masked:
			_note("Ranger, I'm masked on that spot. Wait for the orbit to bring me round.")
		elif laser_cd > 0.0:
			main.sfx.play("switch", -8.0, 0.6)
		else:
			laser_cd = 6.0
			spectre._ai_shot(gp, tp, main.arsenal.by_id("m102"), 0.0004)
			main.sfx.play_at("howitzer", gp, main.cam.global_position, -2.0, 0.95)
			main.sfx.play("lock", -6.0, 1.2)
			if randf() < 0.35:
				main.radio("SPECTRE 2-1", ["Spot. Shot, over.", "Tally your spot. Rounds away.", "Good spot, Ranger. One-oh-five on the way."].pick_random())
	laser_hold += dt
	if laser_hold > 0.5 and not near and not masked:
		laser_acc += dt
		if laser_acc >= 0.4:
			laser_acc = 0.0
			spectre._ai_shot(gp, tp, main.arsenal.by_id("bofors"), 0.0012)


func _note(line: String) -> void:
	main.sfx.play("switch", -6.0, 0.6)
	if float(main.real_t) - laser_note > 6.0:
		laser_note = main.real_t
		main.radio("SPECTRE 2-1", line, true)


# ---------------------------------------------------------------- staying alive
## They don't hunt you, but anything in arm's reach has a go as it passes.
func _threat(dt: float) -> void:
	maul_acc += dt
	if maul_acc >= 0.1:
		var m: float = main.horde.mauling(pos, REACH) if pos.y < 2.4 else 0.0
		if m > 0.0:
			_hurt(minf(m, 5.0) * 7.5 * maul_acc)
		maul_acc = 0.0
	if hp > 0.0 and float(main.t) - hurt_at > 4.5:
		hp = minf(100.0, hp + 11.0 * dt)


func _hurt(d: float) -> void:
	if dead or d <= 0.0:
		return
	hp -= d
	hurt_at = main.t
	hurt_flash = minf(1.0, hurt_flash + 0.25 + d * 0.03)
	main.kick(clampf(d * 0.02, 0.05, 0.5))
	if hurt_snd <= 0.0:
		hurt_snd = 0.35
		main.sfx.play("casing", -4.0, 0.55)
	if hp <= 0.0 and not main.autotest:
		hp = 0.0
		dead = true
		dead_t = 0.0
		view.visible = false
		main.sfx.play("alarm", -8.0, 0.7)
		main.radio("SPECTRE 2-1", "Ranger six, Spectre, say status. Ranger six, respond!", true)
	hp = maxf(hp, 0.0)


## Every detonation, ours and Spectre's: the ground jumps, and our own 40 mm hurts if it's close.
func on_blast(p: Vector3, w: Dictionary, support: bool) -> void:
	var d := p.distance_to(pos + Vector3.UP)
	var rf: float = w["r_frag"]
	if d < rf * 6.0:
		main.kick(clampf(rf / maxf(d, 4.0) * 0.12, 0.0, 1.4))
	if not support and d < rf * 0.7:
		_hurt(70.0 * (1.0 - d / (rf * 0.7)))


func _crate(dt: float) -> void:
	crate_t -= dt
	if crate_t > 0.0 or Vector2(pos.x - crate.x, pos.z - crate.z).length() > 3.0:
		return
	var short := false
	for w in weapons:
		if int(w["reserve"]) < int(w["max"]):
			short = true
	if short:
		crate_t = 1.0
		for w in weapons:
			w["reserve"] = w["max"]
		main.sfx.play("clip", -4.0, 0.8)
		main._feed("AMMUNITION RESUPPLIED")


# ---------------------------------------------------------------- camera
func update_camera(cam: Camera3D, delta: float) -> void:
	var w: Dictionary = weapons[cur]
	var a := smoothstep(0.0, 1.0, ads)
	fov = lerpf(HIP_FOV, float(w["ads_fov"]), a) * (1.06 if sprinting else 1.0)
	var eye := EYE + sin(bob * 2.0) * 0.03 * moving
	var roll := 0.0
	if dead:
		var f := clampf(dead_t / 0.7, 0.0, 1.0)
		eye = lerpf(EYE, 0.3, f * f)
		roll = 1.1 * f
	var j: float = 0.0002 + float(main.shake) * 0.012
	cam.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch + kick_p) * Basis(Vector3.FORWARD, roll), pos + Vector3.UP * eye)
	cam.rotate_object_local(Vector3.RIGHT, randf_range(-j, j))
	cam.rotate_object_local(Vector3.UP, randf_range(-j, j))
	main.shake = float(main.shake) * exp(-delta * 5.0)
	main._apply_fov(cam, fov)
	# the weapon: at the hip, up to the eye, dipping out of sight to reload or change
	var hip := Vector3(0.17, -0.175, -0.46) if w["id"] != "laser" else Vector3(0.06, -0.17, -0.34)
	var eye_p := Vector3(0.0, -float(w["sight"]), -0.3) if w["id"] != "laser" else Vector3(0.0, -0.3, -0.3)
	var p := hip.lerp(eye_p, a)
	p += Vector3(sin(bob) * 0.008, -absf(cos(bob)) * 0.008, 0.0) * moving * (1.0 - a * 0.85)
	p.z += kick_p * 1.5
	var dip := 1.0 - swap_t
	if reload_t >= 0.0:
		dip = maxf(dip, sin(PI * clampf(reload_t / maxf(float(w["reload"]), 0.1), 0.0, 1.0)))
	if sprinting:
		dip = maxf(dip, 0.35)
	p.y -= dip * 0.2
	view.position = p
	if inspect >= 0.0:
		view.position = Vector3(0.0, -0.01, -0.82)
		view.rotation = Vector3(0.12, -PI * 0.5 + inspect, 0.0)
		return
	view.rotation = Vector3(kick_p * 0.9 - dip * 0.7, dip * 0.35 + 0.07 * (1.0 - a), -0.06 * (1.0 - a))


# ---------------------------------------------------------------- HUD
func draw_hud(h, sz: Vector2, c: Vector2) -> void:
	var cam: Camera3D = main.cam
	var FG: Color = h.FG
	var WARN: Color = h.WARN
	var GOOD: Color = h.GOOD
	var DIM: Color = h.DIM
	var amber := Color(1.0, 0.72, 0.26)
	var w: Dictionary = weapons[cur]
	# hurt: the edges of the picture close in
	var low := clampf(1.0 - hp / 45.0, 0.0, 1.0)
	var red := clampf(hurt_flash * 0.3 + low * (0.16 + 0.06 * sin(float(main.real_t) * 6.0)), 0.0, 0.55)
	if red > 0.005:
		for k in 5:
			var inset := float(k) * 26.0
			var col := Color(0.85, 0.05, 0.03, red * 0.34)
			h.draw_rect(Rect2(0, 0, sz.x, 60.0 - inset * 0.5), col)
			h.draw_rect(Rect2(0, sz.y - 60.0 + inset * 0.5, sz.x, 60.0 - inset * 0.5), col)
			h.draw_rect(Rect2(0, 0, 80.0 - inset * 0.6, sz.y), col)
			h.draw_rect(Rect2(sz.x - 80.0 + inset * 0.6, 0, 80.0 - inset * 0.6, sz.y), col)
	if dead:
		h.txt(Vector2(c.x, c.y), "RANGER 6 IS DOWN", WARN, 40, 1, h.font_b)
		return
	# the crosshair opens with the spread
	if w["id"] == "laser":
		var dia := PackedVector2Array([c + Vector2(0, -10), c + Vector2(10, 0), c + Vector2(0, 10), c + Vector2(-10, 0), c + Vector2(0, -10)])
		var near: bool = Vector2(main.aim_point.x - pos.x, main.aim_point.z - pos.z).length() < DANGER_CLOSE
		var lcol := WARN if near else (amber if laser_cd > 0.0 else GOOD)
		h.draw_polyline(dia, Color(0, 0, 0, 0.6), 3.5)
		h.draw_polyline(dia, lcol, 1.5)
		h.draw_circle(c, 1.5, lcol)
		h.txt(c + Vector2(18, -6), "%d M" % int(main.aim_range), lcol, 13, 0, h.font_b)
		var line := "DANGER CLOSE" if near else ("105 READY  //  CLICK: ONE ROUND   HOLD: 40 MM" if laser_cd <= 0.0 else "105 RELOADING  %.0f" % ceilf(laser_cd))
		h.txt(c + Vector2(0, 42), line, lcol, 12, 1, h.font_b)
	else:
		var px: float = lerpf(float(w["spread"]), float(w["ads_spread"]), ads) * (1.0 + bloom) * (1.0 + 0.5 * moving) / deg_to_rad(fov) * sz.y * 1.6
		var gap := 4.0 + px
		var a := 1.0 - 0.75 * smoothstep(0.5, 1.0, ads)
		var col := Color(FG, a)
		h.ln(c + Vector2(gap, 0), c + Vector2(gap + 8, 0), col, 1.5)
		h.ln(c - Vector2(gap, 0), c - Vector2(gap + 8, 0), col, 1.5)
		h.ln(c + Vector2(0, gap), c + Vector2(0, gap + 8), col, 1.5)
		h.ln(c - Vector2(0, gap), c - Vector2(0, gap + 8), col, 1.5)
		h.draw_circle(c, 1.3, FG)
		if reload_t >= 0.0:
			h.txt(c + Vector2(0, 46), "RELOADING", amber, 13, 1, h.font_b)
			h.bar(Rect2(c + Vector2(-60, 54), Vector2(120, 5)), reload_t / maxf(float(w["reload"]), 0.1), amber)
		elif int(w["ammo"]) <= 0 and int(w["reserve"]) <= 0:
			h.txt(c + Vector2(0, 46), "EMPTY  //  BACK TO THE CRATE", WARN, 13, 1, h.font_b)
		elif int(w["ammo"]) <= int(w["mag"]) / 5 and int(w["mag"]) > 4:
			h.txt(c + Vector2(0, 46), "%s  RELOAD" % main.bound_key("reload"), DIM, 12, 1, h.font_b)
	# heading
	var hdg := fposmod(rad_to_deg(atan2(-sin(yaw), cos(yaw))), 360.0)
	h.txt(Vector2(c.x, 52), "%03d  %s" % [int(hdg), String(main.SECTORS[int(round(hdg / 45.0)) % 8])], FG, 16, 1, h.font_b)
	# the weapon in hand, and the rest of the kit
	var xr := sz.x - 60.0
	var yb := sz.y - 120.0
	if w["id"] == "laser":
		h.txt(Vector2(xr, yb), "SPECTRE ON CALL", GOOD if laser_cd <= 0.0 else amber, 26, 2, h.font_b)
	else:
		h.txt(Vector2(xr, yb), "%d  /  %d" % [int(w["ammo"]), int(w["reserve"])], WARN if int(w["ammo"]) <= 0 else FG, 34, 2, h.font_b)
	h.txt(Vector2(xr, yb + 24), String(w["name"]), DIM, 14, 2, h.font_b)
	for i in weapons.size():
		var ww: Dictionary = weapons[i]
		var sel: bool = i == cur
		var out_of: bool = int(ww["mag"]) > 0 and int(ww["ammo"]) + int(ww["reserve"]) <= 0
		var tail := "" if int(ww["mag"]) <= 0 else "  %4d" % (int(ww["ammo"]) + int(ww["reserve"]))
		h.txt(Vector2(xr, yb - 150.0 + i * 20.0), "%d  %s%s" % [i + 1, String(ww["short"]), tail], WARN if out_of else (FG if sel else DIM), 13, 2, h.font_b if sel else h.font)
	# you
	var x := 60.0
	var hcol := WARN if hp < 35.0 else FG
	h.txt(Vector2(x, sz.y - 128), "RANGER 6  //  %d" % int(ceil(hp)), hcol, 18, 0, h.font_b)
	h.bar(Rect2(Vector2(x, sz.y - 120), Vector2(240, 8)), hp / 100.0, hcol)
	h.bar(Rect2(Vector2(x, sz.y - 108), Vector2(240, 3)), stamina, Color(FG, 0.55))
	h.txt(Vector2(x, sz.y - 86), "KILLS %s   HEADSHOTS %s" % [h.commas(kills), h.commas(headshots)], DIM, 12)
	# the refuge and the wave
	h.txt(Vector2(x, sz.y - 62), "%s %d%%  //  DAY %d WAVE %d  //  CONTACTS %s  //  REQ %s" % [String(main.refuge_name), int(ceil(float(main.integrity))), main.day(), int(main.wave), h.commas(int(main.horde.alive_count) + int(main.to_spawn)), h.commas(int(main.rp))], FG, 14, 0, h.font_b)
	h.bar(Rect2(Vector2(x, sz.y - 54), Vector2(240, 6)), float(main.integrity) / 100.0, FG if float(main.integrity) > 35.0 else WARN)
	if not main.wave_active and float(main.intermission) > 0.0 and int(main.horde.alive_count) == 0:
		h.txt(Vector2(c.x, 112), "NEXT WAVE IN %d" % int(ceil(float(main.intermission))), amber, 15, 1, h.font_b)
	# where things are
	h._mark(cam, main.air_pos, "SPECTRE 2-1", sz, c, false, Color(GOOD, 0.7))
	if Vector2(pos.x - crate.x, pos.z - crate.z).length() > 6.0:
		h._mark(cam, crate + Vector3.UP * 1.2, "AMMO", sz, c, true, GOOD)
	if Vector2(pos.x, pos.z).length() > float(main.wall_r) + 60.0:
		h._mark(cam, Vector3(0, 12, 0), String(main.refuge_name), sz, c, true, Color(FG, 0.7))
