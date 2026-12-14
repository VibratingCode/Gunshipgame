extends Node3D
## What the horde does about the gunship.
##
## Four large creatures that never come to the wall. Each walks in to somewhere between one and
## one and a half kilometres out, stops there, and makes one way of fighting worse for as long
## as it lives:
##
##   HURLER    throws at the aircraft. It leads a steady orbit well, so change speed or height
##             when one is in the air. Hits come off the airframe; at nothing you are shot down.
##   BULWARK   carries a dome. Anything that lands inside it bursts on the dome, which wears down
##             and comes back. A round put at its feet goes in under the edge.
##   SCREAMER  the sensor's aim wanders anywhere near it: precise fire lands wide, area fire does not care.
##   ASHMAW    eats fire. Burning ground near it goes out in a couple of seconds and feeds it.
##
## They are bosses as far as the horde is concerned (armour, a health bar, a bounty), flagged
## "hold" so they stop short, are never counted at the wall and never hold up the end of a wave:
## when the wave around them is dead they walk off.

var main
var airframe := 100.0
## How heavy the aircraft is built (Campaign.VEHICLES "airframe"): every hit is divided by it.
var armor := 1.0
var queue: Array = []        # [time, def]
var globs: Array = []        # {p0, p1, t0, T, p, node, trail}
var state := {}              # zombie index -> what that creature is up to
var prev_air := Vector3.ZERO
var air_vel := Vector3.ZERO
## 0-1: how deep the crosshair is in a Screamer's field
var jam := 0.0
var jam_glitch := 0.0
var ripple_t := 0.0
var warned_low := false
var told := {}
var glob_mesh: SphereMesh
var mat_glob: ShaderMaterial


func _ready() -> void:
	glob_mesh = SphereMesh.new()
	glob_mesh.radius = 2.6
	glob_mesh.height = 5.2
	glob_mesh.radial_segments = 12
	glob_mesh.rings = 6
	mat_glob = ShaderMaterial.new()
	mat_glob.shader = load("res://shaders/solid.gdshader")
	mat_glob.set_shader_parameter("heat", 2.0)
	mat_glob.set_shader_parameter("albedo", Vector3(0.55, 0.75, 0.2))


## Who turns up this wave. None on the first; one to learn on in the second; more, and more kinds, later.
func schedule(dur: float) -> void:
	queue.clear()
	var wave: int = main.wave
	if wave < 2:
		return
	var n := 1 if wave == 2 else int(randf() < 0.35 + 0.08 * wave)
	if wave >= 5:
		n += int(randf() < 0.6)
	if wave >= 9:
		n += 1 + (wave - 9) / 5
	var t: float = main.t
	for k in mini(n, 4):
		var pool: Array = []
		for d: Dictionary in main.horde.STALKERS:
			if wave >= int(d["min_wave"]):
				pool.append(d)
		queue.append([t + randf_range(6.0, maxf(dur * 0.4, 10.0)), pool[randi() % pool.size()]])


func spawn(def: Dictionary, at := Vector3.INF) -> void:
	var hold: Array = def["hold"]
	var hold_r := randf_range(float(hold[0]), float(hold[1]))
	var pos := at
	if pos == Vector3.INF:
		var cs: Array = main.active_corridors if not main.active_corridors.is_empty() else main.corridors
		var c: Dictionary = cs[randi() % cs.size()]
		var ang: float = c["ang"]
		if int(c["type"]) == 1:
			ang += randf_range(-0.8, 0.8) * float(c["half"])
		pos = Vector3(cos(ang), 0.0, sin(ang)) * (hold_r + 320.0)
	else:
		hold_r = maxf(Vector2(pos.x, pos.z).length() - 30.0, 200.0)
	var wave: int = main.wave
	var hp := float(def["hp"]) * (1.0 + 0.15 * maxi(0, wave - int(def["min_wave"])))
	var i: int = main.horde.spawn_boss(def, pos.x, pos.z, hold_r, hp)
	if i < 0:
		return
	state[i] = _fresh()
	var sec := String(main.SECTORS[main.horde.sector_of(pos.x, pos.z)])
	main.radio("TOC", "Spectre, %s on the %s approach, %.1f klicks, and it is not coming in. %s" % [String(def["name"]), sec.to_lower(), Vector2(pos.x, pos.z).length() / 1000.0, String(def["brief"])], true)
	main.banner = "THREAT  //  %s  //  %s" % [String(def["name"]), sec]
	main.banner_t = main.real_t
	main.sfx.play("alarm", -4.0, 0.8)
	main.time_scale = 1.0


func _fresh() -> Dictionary:
	var t: float = main.t
	return {"next": t + 7.0, "shield": 100.0, "down_until": 0.0, "hit_t": -99.0, "pulse": 0.0, "puff": 0.0}


func update(dt: float) -> void:
	var t: float = main.t
	var air: Vector3 = main.air_pos
	if dt > 0.0:
		air_vel = (air - prev_air) / dt
	prev_air = air
	for k in range(queue.size() - 1, -1, -1):
		if t >= float(queue[k][0]):
			var qd: Dictionary = queue[k][1]
			queue.remove_at(k)
			spawn(qd)
	var aim: Vector3 = main.aim_point
	var wave: int = main.wave
	var jam_now := 0.0
	var live := {}
	for b: Dictionary in main.horde.bosses:
		var def: Dictionary = b["def"]
		if not def.has("hold"):
			continue
		var i: int = b["i"]
		live[i] = true
		if not state.has(i):
			state[i] = _fresh()
		var s: Dictionary = state[i]
		var pos: Vector3 = b["pos"]
		var sc: float = def["scale"]
		match String(def["id"]):
			"hurler":
				if t >= float(s["next"]):
					var dist := pos.distance_to(air)
					if dist < 3600.0:
						s["next"] = t + maxf(4.5, 8.5 - 0.25 * wave) * randf_range(0.85, 1.2)
						_lob(pos + Vector3.UP * sc * 1.7, dist)
					else:
						s["next"] = t + 2.0
			"bulwark":
				var R: float = def["ward"]
				var sh: float = s["shield"]
				if sh <= 0.0:
					if t >= float(s["down_until"]):
						s["shield"] = 50.0
						main.fx.dome(pos, R * 0.2, R, 0.7, 0.9, 1)
						main.radio("FCO", "The bulwark's dome is back up.")
				else:
					if t - float(s["hit_t"]) > 3.0:
						s["shield"] = minf(100.0, sh + 6.0 * dt)
					if t >= float(s["pulse"]):
						s["pulse"] = t + 0.45
						main.fx.dome(pos, R, R, 0.6, 0.2 + 0.4 * sh / 100.0, 1)
			"screamer":
				var Rj: float = def["jam"]
				var d := Vector2(aim.x - pos.x, aim.z - pos.z).length()
				if d < Rj:
					jam_now = maxf(jam_now, clampf(1.6 * (1.0 - d / Rj), 0.0, 1.0))
				if t >= float(s["pulse"]):
					s["pulse"] = t + 1.6
					main.fx.dome(pos, sc, Rj, 1.5, 0.3, 0)
			"ashmaw":
				var Rs: float = def["snuff"]
				var eaten := 0
				for z: Dictionary in main.arsenal.zones:
					var za: Vector3 = z["a"]
					var zb: Vector3 = z["b"]
					if za.distance_to(pos) < Rs + float(z["r"]) or zb.distance_to(pos) < Rs + float(z["r"]):
						# two seconds and it is out, whatever it was
						z["t0"] = float(z["t0"]) - dt * float(z["dur"]) * 0.5
						eaten += 1
				if eaten > 0:
					var hz: PackedFloat32Array = main.horde.z_hp
					hz[i] = minf(float(b["max_hp"]), hz[i] + 3.0 * dt * mini(eaten, 6))
					if t >= float(s["pulse"]):
						s["pulse"] = t + 0.7
						main.fx.dome(pos, Rs * 0.55, sc, 0.8, 0.5, 4)
						if not told.has("ash"):
							told["ash"] = true
							main.radio("FCO", "That thing is putting the fire out. It's feeding on it. Use something else on it.", true)
				if t >= float(s["puff"]):
					s["puff"] = t + 0.35
					main.fx.particle(false, pos + Vector3(randf_range(-4, 4), sc * 1.6, randf_range(-4, 4)), Vector3(randf_range(-1, 1), 2.5, randf_range(-1, 1)), randf_range(3.0, 5.0), 5.0, 16.0, 0.0, 2, 0.0, 0.3)
	for i in state.keys():
		if not live.has(i):
			state.erase(i)
	jam = move_toward(jam, jam_now, dt * 2.0)
	if jam > 0.4:
		jam_glitch -= dt
		if jam_glitch <= 0.0:
			jam_glitch = randf_range(1.2, 2.6)
			main.hud.glitch = maxf(float(main.hud.glitch), 0.22)
	_update_globs(dt)


## Where the crosshair really is while a Screamer has the sensor: it wanders, up to 18 m.
func aim_offset() -> Vector3:
	if jam <= 0.001:
		return Vector3.ZERO
	var t: float = main.real_t
	return Vector3(sin(t * 1.7) + sin(t * 0.63 + 1.0), 0.0, cos(t * 1.3) + sin(t * 0.91 + 2.0)) * 9.0 * jam


## True if this round landed inside a Bulwark's dome and burst on it instead.
func ward_block(ip: Vector3, w: Dictionary) -> bool:
	# the very big ones do not notice it
	if float(w.get("r_kill", 0.0)) > 60.0:
		return false
	var t: float = main.t
	for b: Dictionary in main.horde.bosses:
		var def: Dictionary = b["def"]
		if not def.has("ward"):
			continue
		var s: Dictionary = state.get(int(b["i"]), {})
		if s.is_empty() or float(s["shield"]) <= 0.0:
			continue
		var pos: Vector3 = b["pos"]
		var d := Vector2(ip.x - pos.x, ip.z - pos.z).length()
		var R: float = def["ward"]
		# the dome stands off the ground around its own feet: a round put right on it goes under
		if d > R or d < float(def["scale"]) * 1.6:
			continue
		s["shield"] = float(s["shield"]) - clampf(float(w.get("dmg", 1.0)) * float(w.get("r_kill", 1.0)) * 0.05, 0.25, 45.0)
		s["hit_t"] = t
		main.fx.particle(true, Vector3(ip.x, sqrt(maxf(R * R - d * d, 0.0)), ip.z), Vector3.ZERO, 0.18, 2.0, 7.0, 1.6, 0, 0.0, 0.0)
		if t >= ripple_t:
			ripple_t = t + 0.12
			main.fx.dome(pos, R, R * 1.04, 0.3, 1.0, 1)
		if not told.has("ward"):
			told["ward"] = true
			main.radio("FCO", "No effect, it's bursting on that dome. Put one right at its feet, or keep hitting the dome until it gives.", true)
		if float(s["shield"]) <= 0.0:
			s["down_until"] = t + 14.0
			main.fx.dome(pos, R, R * 1.7, 0.9, 1.4, 1)
			main.sfx.play_at("exp_large", pos, main.cam.global_position, 2.0, 1.5)
			main.radio("FCO", "Dome's down! Fourteen seconds, hit everything under it!", true)
			if main.autotest:
				print("THREAT dome down t=%.1f" % t)
		return true
	return false


## One glob, thrown to where the aircraft will be if it flies on exactly as it is flying now.
func _lob(from: Vector3, dist: float) -> void:
	var T := clampf(dist / 190.0, 5.0, 10.0)
	var air: Vector3 = main.air_pos
	var oc: Vector3 = main.orbit_center
	var rx := air.x - oc.x
	var rz := air.z - oc.z
	var om := (rx * air_vel.z - rz * air_vel.x) / maxf(rx * rx + rz * rz, 1.0)
	var th := om * T
	var sig := 10.0 + dist * 0.006
	var p1 := Vector3(oc.x + rx * cos(th) - rz * sin(th), air.y + air_vel.y * T, oc.z + rx * sin(th) + rz * cos(th))
	p1 += Vector3(randfn(0.0, sig), randfn(0.0, sig * 0.5), randfn(0.0, sig))
	var n := MeshInstance3D.new()
	n.mesh = glob_mesh
	n.material_override = mat_glob
	add_child(n)
	n.global_position = from
	globs.append({"p0": from, "p1": p1, "t0": float(main.t), "T": T, "p": from, "node": n, "trail": 0.0})
	main.fx.particle(true, from, Vector3.UP * 6.0, 0.35, 4.0, 14.0, 1.6, 0, 0.0, 0.0)
	for j in 6:
		main.fx.particle(false, from, Vector3(randf_range(-6, 6), randf_range(4, 12), randf_range(-6, 6)), randf_range(2.0, 3.5), 4.0, 14.0, 0.7, 2, 0.0, 0.4)
	main.sfx.play("lock", -5.0, 0.7)
	if not told.has("lob"):
		told["lob"] = true
		main.radio("PILOT", "It's throwing at us! That one's leading the orbit. Changing speed, hang on.", true)


func _update_globs(dt: float) -> void:
	var t: float = main.t
	var air: Vector3 = main.air_pos
	var wave: int = main.wave
	for k in range(globs.size() - 1, -1, -1):
		var g: Dictionary = globs[k]
		var s := (t - float(g["t0"])) / float(g["T"])
		var p0: Vector3 = g["p0"]
		var p1: Vector3 = g["p1"]
		var p := p0.lerp(p1, s) + Vector3.UP * 240.0 * s * (1.0 - s)
		g["p"] = p
		var n: MeshInstance3D = g["node"]
		n.global_position = p
		g["trail"] = float(g["trail"]) - dt
		if float(g["trail"]) <= 0.0:
			g["trail"] = 0.05
			main.fx.particle(true, p, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), 0.7, 4.0, 1.0, 1.1, 1, 0.0, 0.0)
		var d := p.distance_to(air)
		if d < 35.0 or s >= 1.0:
			n.queue_free()
			globs.remove_at(k)
			main.fx.particle(true, p, Vector3.ZERO, 0.3, 10.0, 60.0, 2.0, 0, 0.0, 0.0)
			for j in 14:
				var v := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
				main.fx.particle(true, p, v * randf_range(15, 45), randf_range(0.8, 1.6), 6.0, 20.0, 1.3, 1, 0.3, 1.5)
				main.fx.particle(false, p + v * 6.0, v * randf_range(6, 16), randf_range(3.0, 5.0), 8.0, 30.0, 0.6, 2, 0.05, 0.6)
			main.sfx.play_at("exp_med", p, main.cam.global_position, 4.0, 0.8)
			if d < 70.0:
				hurt(lerpf(18.0, 5.0, d / 70.0) * minf(1.0 + 0.04 * wave, 1.6))
			elif main.autotest:
				print("THREAT glob missed by %.0f m" % d)


## The airframe takes a hit.
func hurt(amount: float) -> void:
	amount /= maxf(armor, 0.1)
	airframe = maxf(0.0, airframe - amount)
	main.kick(1.6)
	main.flash = maxf(float(main.flash), 0.45)
	main.hud.glitch = maxf(float(main.hud.glitch), 0.8)
	main.sfx.play("exp_large", -2.0, 1.3)
	main.sfx.play("alarm", -6.0, 1.3)
	main._feed("AIRFRAME HIT  -%d%%" % int(round(amount)))
	if main.autotest:
		print("THREAT airframe hit -%.1f now %.1f" % [amount, airframe])
	if airframe <= 0.0:
		main._game_over("SPECTRE 2-1 SHOT DOWN", "Spectre two-one is hit and going in... Overwatch, we have lost the gunship.")
	elif airframe < 35.0 and not warned_low:
		warned_low = true
		main.radio("PILOT", "We're losing hydraulics. One or two more of those and we are not going home.", true)
	elif randf() < 0.5:
		main.radio("PILOT", "We're hit! Still flying. Don't sit steady while it's throwing.")


## The wave is dead. They leave, and the crew patch what they can.
func withdraw() -> void:
	queue.clear()
	var gone := 0
	for b: Dictionary in main.horde.bosses.duplicate():
		var def: Dictionary = b["def"]
		if def.has("hold"):
			main.horde._remove(int(b["i"]))
			gone += 1
	state.clear()
	jam = 0.0
	if gone > 0:
		main.radio("TOC", "The big ones out at range are pulling back. No bounty for those.")
	if airframe < 100.0:
		var day_end: bool = int(main.wave) % int(main.DAY_LEN) == 0
		# how much the crew can patch between waves is the difficulty's call (none at all on Nightmare)
		var patch := float(main.difficulty["patch"])
		airframe = 100.0 if (day_end and patch > 0.0) else minf(100.0, airframe + patch)
		warned_low = airframe < 35.0
