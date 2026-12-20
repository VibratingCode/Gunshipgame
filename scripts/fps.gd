extends Node3D
## FPS mode. You're Ranger 6, on foot out on the approach with a rifle, a few hundred metres in
## front of the wall and not much further than that from the horde. Spectre 2-1 is overhead,
## flown by the AI and working the big crowds; what gets through is yours.
##
## This is the hard seat. Anything that sees or hears you turns off its line and comes for you,
## and keeps coming until you break its line of sight for a few seconds. A walker takes two or
## three rifle rounds in the body, or one in the head. You don't heal past a third on your own.
## Nothing is free: ammunition, medkits, plates, weapons and fire missions all cost field
## requisition, which every kill pays, and you buy them at the Humvee or the supply crate.
##
## The Humvee is how you cover ground: get in, drive, run them down. It gets torn apart if you
## sit still in a crowd.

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
const HUNT_CAP := 240
const REGEN_TO := 35.0
const V_TOP := 24.0
const V_REV := 8.0
const V_HP := 260.0
# what the store sells. "need": a weapon you must own first; "wpn": unlocks one; "ammo": [weapon, rounds]
const STORE := [
	{"id": "a_m4", "name": "5.56 MM  //  4 MAGAZINES", "cost": 25, "ammo": ["m4", 120]},
	{"id": "a_m870", "name": "12 GAUGE  //  16 SHELLS", "cost": 20, "ammo": ["m870", 16], "need": "m870"},
	{"id": "a_m249", "name": "5.56 LINK  //  200 ROUND BELT", "cost": 45, "ammo": ["m249", 200], "need": "m249"},
	{"id": "a_m320", "name": "40 MM HE  //  4 ROUNDS", "cost": 60, "ammo": ["m320", 4], "need": "m320"},
	{"id": "med", "name": "MEDKIT  (carry 3)", "cost": 60},
	{"id": "plate", "name": "PLATE CARRIER  //  NEW PLATES", "cost": 120},
	{"id": "fm", "name": "FIRE MISSION  //  SPECTRE 105", "cost": 80},
	{"id": "w_m870", "name": "M870 SHOTGUN", "cost": 150, "wpn": "m870"},
	{"id": "w_m320", "name": "M320 GRENADE LAUNCHER", "cost": 300, "wpn": "m320"},
	{"id": "w_m249", "name": "M249 SAW", "cost": 350, "wpn": "m249"},
	{"id": "truck", "name": "HUMVEE  //  REPAIR AND BRING UP", "cost": 90},
]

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

# who has noticed you: zombie index -> [its own walking speed, when it last had eyes on you]
var hunters := {}
var hunt_acc := 0.0
var hunt_phase := 0
var noise_t := -100.0            # when you last fired
var hurt_dir := Vector3.ZERO     # where the last bite came from
var armor := 0.0
var medkits := 1
var missions := 2
var heal_t := -1.0
var step_acc := 0.0
var sway_t := 0.0
var store_open := false
var store_note := ""
var store_note_t := -100.0

# the Humvee
var veh: Node3D
var cab: Array = []              # the parts of it you would be sitting inside
var vpos := Vector3.ZERO
var vyaw := 0.0
var vspeed := 0.0
var vsteer := 0.0
var vhp := V_HP
var driving := false
var veh_fire_t := 0.0
var ram_w := {}
var engine_base_db := 0.0
var auto_drive := Vector2.ZERO   # test only: x = steer, y = throttle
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
		{"id": "m4", "name": "M4A1 CARBINE", "short": "M4", "ammo": 30, "mag": 30, "reserve": 180, "max": 420, "rpm": 780.0, "auto": true,
			"spread": 0.011, "ads_spread": 0.0016, "pellets": 1, "pen": 2, "range": 600.0, "reload": 2.0, "kick": 0.011, "ads_fov": 40.0,
			"snd": "m2", "vol": -9.0, "pitch": 1.85, "sight": 0.094, "muzzle": Vector3(0, 0.022, -0.52),
			"w": Arsenal._w({"id": "fps_m4", "name": "M4A1", "short": "M4", "kind": "auto", "r_kill": 0.3, "r_frag": 0.5, "dmg": 0.46, "fling": 2.5, "ff": 0.0})},
		{"id": "m249", "name": "M249 SAW", "short": "SAW", "ammo": 200, "mag": 200, "reserve": 200, "max": 800, "rpm": 900.0, "auto": true,
			"spread": 0.02, "ads_spread": 0.006, "pellets": 1, "pen": 2, "range": 700.0, "reload": 5.2, "kick": 0.007, "ads_fov": 48.0,
			"snd": "m2", "vol": -8.0, "pitch": 1.5, "sight": 0.093, "muzzle": Vector3(0, 0.022, -0.62),
			"w": Arsenal._w({"id": "fps_m249", "name": "M249", "short": "SAW", "kind": "auto", "r_kill": 0.3, "r_frag": 0.5, "dmg": 0.5, "fling": 3.0, "ff": 0.0})},
		{"id": "m870", "name": "M870 SHOTGUN", "short": "M870", "ammo": 8, "mag": 8, "reserve": 24, "max": 64, "rpm": 80.0, "auto": false,
			"spread": 0.05, "ads_spread": 0.035, "pellets": 10, "pen": 1, "range": 70.0, "reload": 3.4, "kick": 0.06, "ads_fov": 55.0,
			"snd": "bofors", "vol": -7.0, "pitch": 1.7, "sight": 0.04, "muzzle": Vector3(0, 0.018, -0.63),
			"w": Arsenal._w({"id": "fps_m870", "name": "M870", "short": "M870", "kind": "auto", "r_kill": 0.3, "r_frag": 0.5, "dmg": 0.42, "fling": 7.0, "ff": 0.0})},
		{"id": "m320", "name": "M320 40 MM", "short": "40MM", "ammo": 1, "mag": 1, "reserve": 5, "max": 17, "rpm": 60.0, "auto": false,
			"spread": 0.004, "ads_spread": 0.002, "pellets": 1, "pen": 0, "range": 400.0, "reload": 2.3, "kick": 0.05, "ads_fov": 50.0,
			"snd": "breech", "vol": -2.0, "pitch": 0.8, "sight": 0.082, "muzzle": Vector3(0, 0.0, -0.29),
			"w": Arsenal._w({"id": "fps_m320", "name": "M320", "short": "40MM", "kind": "shell", "r_kill": 4.5, "r_frag": 10.0, "dmg": 9.0, "fling": 9.0,
				"fx": 1, "ff": 0.2, "snd": "exp_med", "vol": -1.0})},
		{"id": "laser", "name": "LASER DESIGNATOR", "short": "LASER", "ammo": 0, "mag": 0, "reserve": 0, "max": 0, "rpm": 60.0, "auto": true,
			"spread": 0.0, "ads_spread": 0.0, "pellets": 0, "pen": 0, "range": 4000.0, "reload": 0.0, "kick": 0.0, "ads_fov": 12.0,
			"snd": "", "vol": 0.0, "pitch": 1.0, "sight": 0.0, "muzzle": Vector3(0.048, 0.008, -0.13), "w": {}},
	]
	# you walk out with a rifle and a designator; the rest is bought
	for w in weapons:
		w["own"] = main.autotest or w["id"] == "m4" or w["id"] == "laser"
	ram_w = Arsenal._w({"id": "fps_ram", "name": "HUMVEE", "short": "HMMWV", "kind": "auto", "r_kill": 0.5, "r_frag": 1.0, "dmg": 50.0, "fling": 9.0, "ff": 0.0})
	if not main.world.has("spawn_r"):
		# an AO built for the gunship: bring the horde's start line in to rifle distances, and
		# cut it down to what one rifle and a gunship can hold
		main.world["spawn_r"] = Vector2(360.0, 760.0)
		main.world["horde_mult"] = float(main.world.get("horde_mult", 1.0)) * 0.35
	main.rp = int(main.rp) + 150
	_place()
	_build_vehicle()
	_build_view()
	main.cam.near = 0.08
	main.sfx.start_engine()
	# Spectre is a mile up now, not wrapped round you
	main.sfx.engine.volume_db -= 16.0
	engine_base_db = main.sfx.engine.volume_db


func _mat(heat: float, albedo: Vector3) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/solid.gdshader")
	m.set_shader_parameter("heat", heat)
	m.set_shader_parameter("albedo", albedo)
	return m


## Forward: out on the main approach, about half way to where they mass, facing them. The
## Humvee is parked just behind you and the supply crate is beside it.
func _place() -> void:
	var c0: Dictionary = main.corridors[0]
	var ang: float = c0["ang"]
	var dir := Vector3(cos(ang), 0.0, sin(ang))
	var side := Vector3(-dir.z, 0.0, dir.x)
	var sr: Vector2 = main.world["spawn_r"]
	var r: float = maxf(sr.x * 0.58, float(main.arrive.y) + 40.0)
	pos = _clear_spot(dir * r, dir, side)
	yaw = atan2(-dir.x, -dir.z)
	pitch = 0.0
	vpos = _clear_spot(pos - dir * 3.0 + side * 3.2, dir, side)
	vyaw = yaw
	crate = _clear_spot(pos - dir * 4.0 - side * 3.0, dir, side)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.3, 0.7, 0.8)
	box.mesh = bm
	box.material_override = _mat(0.42, Vector3(0.24, 0.29, 0.16))
	add_child(box)
	box.global_position = crate + Vector3.UP * 0.35
	box.rotation.y = yaw + 0.4


## The nearest bit of open ground to p, looking back down the approach and to either side.
func _clear_spot(p: Vector3, dir: Vector3, side: Vector3) -> Vector3:
	for k in 40:
		var q := p - dir * (4.0 * float(k / 8)) + side * (2.5 * float((k % 8 + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		var hit: Dictionary = main.raycast(q + Vector3.UP * 80.0, q + Vector3.DOWN * 40.0)
		var gy := float((hit.get("position", Vector3.ZERO) as Vector3).y)
		if gy < 0.6:
			return Vector3(q.x, gy, q.z)
	return Vector3(p.x, _ground_at(p + Vector3.UP * 60.0), p.z)


# ---------------------------------------------------------------- the Humvee
func _build_vehicle() -> void:
	veh = Node3D.new()
	add_child(veh)
	var tan := _mat(0.4, Vector3(0.36, 0.33, 0.24))
	var dark := _mat(0.3, Vector3(0.04, 0.04, 0.045))
	var hot := _mat(0.5, Vector3(0.3, 0.28, 0.2))
	var glass := _mat(0.2, Vector3(0.1, 0.16, 0.2))
	# forward is -Z. [centre, size, material]
	for b: Array in [
			[Vector3(0, 0.95, 0.2), Vector3(2.2, 0.7, 4.6), tan],          # tub
			[Vector3(0, 1.3, -1.75), Vector3(2.0, 0.22, 1.5), hot],       # bonnet, warm over the engine
			[Vector3(0, 0.75, -2.45), Vector3(2.1, 0.5, 0.25), dark],      # bumper
			[Vector3(0, 2.12, 0.55), Vector3(2.1, 0.12, 2.5), tan],        # roof
			[Vector3(-1.0, 1.72, -0.72), Vector3(0.1, 0.72, 0.1), tan],    # A pillars
			[Vector3(1.0, 1.72, -0.72), Vector3(0.1, 0.72, 0.1), tan],
			[Vector3(0, 1.72, -0.72), Vector3(0.07, 0.72, 0.07), tan],
			[Vector3(0, 1.36, -0.72), Vector3(2.1, 0.1, 0.12), tan],       # scuttle
			[Vector3(-1.06, 1.6, 0.55), Vector3(0.08, 0.95, 2.5), tan],    # doors and sides
			[Vector3(1.06, 1.6, 0.55), Vector3(0.08, 0.95, 2.5), tan],
			[Vector3(0, 1.6, 1.8), Vector3(2.1, 0.95, 0.08), tan],         # back of the cab
			[Vector3(0, 1.25, 2.2), Vector3(2.1, 0.5, 0.9), tan],          # load bed
			[Vector3(0, 2.3, 0.6), Vector3(0.9, 0.25, 0.9), dark],         # turret ring
			[Vector3(-0.45, 1.25, -0.3), Vector3(0.36, 0.05, 0.36), dark], # wheel, seen from the seat
			[Vector3(-0.6, 1.55, 1.3), Vector3(0.5, 0.5, 0.3), glass]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[1]
		mi.mesh = bm
		mi.position = b[0]
		mi.material_override = b[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veh.add_child(mi)
		if veh.get_child_count() - 1 in [3, 6, 8, 9, 10, 12, 14]:
			cab.append(mi)
	for wx: float in [-1.05, 1.05]:
		for wz: float in [-1.55, 1.7]:
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.47
			cm.bottom_radius = 0.47
			cm.height = 0.34
			cm.radial_segments = 14
			mi.mesh = cm
			mi.rotation.z = PI * 0.5
			mi.position = Vector3(wx, 0.47, wz)
			mi.material_override = dark
			veh.add_child(mi)
	_sync_vehicle()


func _sync_vehicle() -> void:
	veh.global_transform = Transform3D(Basis(Vector3.UP, vyaw), vpos)
	for m in cab:
		(m as Node3D).visible = not driving


## F: in if you're beside it, out if you're in it.
func toggle_vehicle() -> void:
	if dead or store_open:
		return
	if driving:
		var b := Basis(Vector3.UP, vyaw)
		for off: Vector3 in [Vector3(-2.0, 0, 0), Vector3(2.0, 0, 0), Vector3(0, 0, 3.6), Vector3(0, 0, -3.6)]:
			var q := vpos + b * off
			if main.raycast(vpos + Vector3.UP * 1.2, q + Vector3.UP * 1.2).is_empty():
				driving = false
				pos = Vector3(q.x, _ground_at(q + Vector3.UP), q.z)
				hvel = Vector3.ZERO
				on_ground = true
				view.visible = true
				swap_t = 0.0
				main.sfx.play("breech", -8.0, 0.7)
				return
		return
	if Vector2(pos.x - vpos.x, pos.z - vpos.z).length() > 5.0:
		return
	if vhp <= 0.0:
		_say("THE HUMVEE IS WRECKED  //  REPAIR IT AT THE CRATE")
		return
	driving = true
	reload_t = -1.0
	ads = 0.0
	view.visible = false
	main.sfx.play("breech", -8.0, 0.6)
	main.sfx.play("switch", -6.0, 0.8, 0.2)


func _drive(dt: float) -> void:
	var inp := auto_drive
	var brake := false
	if not main.autotest and not main.tac_open and not store_open:
		var ks: Dictionary = main.keys
		inp = Vector2(float(Input.is_key_pressed(ks["orbit_out"])) - float(Input.is_key_pressed(ks["orbit_in"])),
			float(Input.is_key_pressed(ks["throttle_up"])) - float(Input.is_key_pressed(ks["throttle_down"])))
		brake = Input.is_key_pressed(KEY_SPACE)
	if not driving or vhp <= 0.0:
		inp = Vector2.ZERO
		brake = not driving
	# engine, brakes, drag
	if inp.y > 0.0:
		vspeed += (9.0 if vspeed >= 0.0 else 18.0) * dt * inp.y
	elif inp.y < 0.0:
		vspeed += (18.0 if vspeed > 0.0 else 6.0) * dt * inp.y
	else:
		vspeed = move_toward(vspeed, 0.0, 2.5 * dt)
	if brake:
		vspeed = move_toward(vspeed, 0.0, 22.0 * dt)
	vspeed = clampf(vspeed, -V_REV, V_TOP)
	vsteer = move_toward(vsteer, inp.x, dt * 3.5)
	# it turns as it rolls, and less sharply the faster it's going
	var turn := -vsteer * clampf(vspeed / 5.0, -1.0, 1.0) * lerpf(1.25, 0.5, clampf(absf(vspeed) / V_TOP, 0.0, 1.0)) * dt
	vyaw += turn
	if driving:
		yaw += turn
	if absf(vspeed) > 0.02:
		var fwd := Vector3(-sin(vyaw), 0.0, -cos(vyaw))
		var right := Vector3(cos(vyaw), 0.0, -sin(vyaw))
		var sgn := signf(vspeed)
		var step := absf(vspeed) * dt
		var hit_n := Vector3.ZERO
		for lat: float in [-0.95, 0.0, 0.95]:
			var a := vpos + right * lat + Vector3.UP * 0.9
			var hit: Dictionary = main.raycast(a, a + fwd * sgn * (2.6 + step))
			if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.55:
				hit_n = hit["normal"]
				break
		var np := vpos + fwd * vspeed * dt
		var gy := _ground_at(np + Vector3.UP * 0.6)
		if hit_n != Vector3.ZERO or gy > vpos.y + 0.9:
			# into something solid
			var sp := absf(vspeed)
			if sp > 6.0:
				_veh_hurt((sp - 6.0) * 4.0)
				main.sfx.play("casing", -2.0, 0.4)
				if driving:
					main.kick(clampf(sp * 0.05, 0.1, 0.9))
					if sp > 14.0:
						_hurt((sp - 14.0) * 3.0)
			vspeed = -vspeed * 0.2
		else:
			vpos = Vector3(np.x, lerpf(vpos.y, gy, 1.0 - exp(-dt * 12.0)), np.z)
			_ram(fwd * sgn, absf(vspeed))
		var r := Vector2(vpos.x, vpos.z).length()
		if r > 3200.0:
			vpos.x *= 3200.0 / r
			vpos.z *= 3200.0 / r
	# what's round it tears at it; once it's dead it burns
	veh_fire_t -= dt
	if vhp > 0.0 and absf(vspeed) < 6.0:
		var m: float = main.horde.mauling(vpos, 2.7)
		if m > 0.0 and (driving or m > 3.0):
			_veh_hurt(minf(m, 12.0) * 1.6 * dt)
	if vhp <= 0.0 and veh_fire_t <= 0.0:
		veh_fire_t = 0.08
		main.fx.particle(true, vpos + Vector3(randf_range(-0.6, 0.6), 1.5, -1.6).rotated(Vector3.UP, vyaw), Vector3(0, 2.5, 0), 0.6, 0.5, 1.6, 1.4, 0)
	if driving:
		pos = vpos
		hvel = Vector3(-sin(vyaw), 0.0, -cos(vyaw)) * vspeed
	_sync_vehicle()


## Whatever is in front of the bumper goes under it. Each one costs speed and a little Humvee.
func _ram(dir: Vector3, sp: float) -> void:
	if sp < 3.0:
		return
	var horde = main.horde
	var front := vpos + dir * 2.4
	var killed := 0
	for i in horde.near_list(front, 1.7, 10, {}):
		var brute: bool = horde.z_type[i] == 2
		if horde.hurt(i, 50.0 if sp > 7.0 or not brute else 2.0, vpos, 9.0):
			killed += 1
		vspeed *= 0.86 if brute else 0.965
		_veh_hurt(7.0 if brute else 1.2)
	for b in horde.bosses:
		var bp: Vector3 = b["pos"]
		if Vector2(bp.x - front.x, bp.z - front.z).length() < 3.5:
			# that one doesn't go under anything
			_veh_hurt(sp * 5.0)
			if driving:
				_hurt(sp * 1.5)
				main.kick(0.9)
			vspeed = -vspeed * 0.3
			main.sfx.play("exp_small", -4.0, 0.7)
	if killed > 0:
		kills += killed
		main.on_impact(front + Vector3.UP, ram_w, killed, false)
		if driving:
			main.kick(0.12)


func _veh_hurt(d: float) -> void:
	if vhp <= 0.0:
		return
	vhp -= d
	if vhp <= 0.0:
		vhp = 0.0
		vspeed *= 0.3
		main.sfx.play("exp_small", -3.0, 0.8)
		main.radio("SPECTRE 2-1", "Ranger, your vehicle's burning. Get out of it!", true)
		if driving:
			toggle_vehicle()
			if driving:
				# boxed in on every side: out through the roof
				driving = false
				view.visible = true
				pos = vpos + Vector3.UP * 0.2


## The engine note main plays: Spectre far overhead, or the Humvee you're sitting in.
func engine_pitch(air: float) -> float:
	var near := driving or (vhp > 0.0 and absf(vspeed) > 0.5 and pos.distance_to(vpos) < 30.0)
	main.sfx.engine.volume_db = engine_base_db + (15.0 if driving else (8.0 if near else 0.0))
	return 0.45 + 0.75 * absf(vspeed) / V_TOP if near else air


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
	if i < 0 or i >= weapons.size() or i == cur or dead or driving:
		return
	if not bool(weapons[i]["own"]):
		_say("%s  //  NOT ISSUED: BUY IT AT THE HUMVEE [%s]" % [String(weapons[i]["name"]), main.bound_key("armory")])
		return
	cur = i
	reload_t = -1.0
	swap_t = 0.0
	laser_hold = 0.0
	for k in models.size():
		(models[k] as Node3D).visible = k == cur
	main.sfx.play("switch", -4.0)


func cycle(step: int) -> void:
	var i := cur
	for k in weapons.size():
		i = posmod(i + step, weapons.size())
		if bool(weapons[i]["own"]):
			break
	select(i)


func _say(line: String) -> void:
	store_note = line
	store_note_t = main.real_t
	main.sfx.play("switch", -7.0, 0.7)


func use_medkit() -> void:
	if dead or heal_t >= 0.0 or hp >= 99.0:
		return
	if medkits <= 0:
		_say("NO MEDKITS")
		return
	medkits -= 1
	heal_t = 0.0
	reload_t = -1.0
	main.sfx.play("clip", -6.0, 0.6)


func reload() -> void:
	var w: Dictionary = weapons[cur]
	if dead or driving or heal_t >= 0.0 or reload_t >= 0.0 or int(w["mag"]) <= 0 or int(w["ammo"]) >= int(w["mag"]) or int(w["reserve"]) <= 0:
		return
	reload_t = 0.0
	main.sfx.play("clip", -6.0, 0.9)


func look_dir() -> Vector3:
	var sw := _sway()
	var p := pitch + kick_p + sw.y
	var y := yaw + sw.x
	return Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))


## The muzzle wanders when you're winded or hurt: catch your breath before the long shots.
func _sway() -> Vector2:
	var k := (0.0012 + 0.011 * (1.0 - stamina) + 0.006 * clampf(1.0 - hp / 50.0, 0.0, 1.0)) * (0.35 + 0.65 * ads)
	return Vector2(sin(sway_t * 1.3) + 0.5 * sin(sway_t * 2.9), sin(sway_t * 1.7 + 1.0) + 0.4 * sin(sway_t * 3.7)) * k


# ---------------------------------------------------------------- the store
func near_supply() -> bool:
	return driving or Vector2(pos.x - crate.x, pos.z - crate.z).length() < 4.0 or (vhp > 0.0 and Vector2(pos.x - vpos.x, pos.z - vpos.z).length() < 5.0)


func set_store(on: bool) -> void:
	if on and (dead or not near_supply()):
		_say("SUPPLY IS AT THE HUMVEE AND THE CRATE")
		return
	store_open = on
	main.sfx.play("switch", -5.0, 1.0 if on else 0.8)
	if not main.autotest:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func _weapon(id: String) -> Dictionary:
	for w in weapons:
		if w["id"] == id:
			return w
	return {}


## Why a row can't be bought right now, or "" if it can.
func store_block(item: Dictionary) -> String:
	if item.has("need") and not bool(_weapon(String(item["need"]))["own"]):
		return "NOT ISSUED"
	if item.has("wpn") and bool(_weapon(String(item["wpn"]))["own"]):
		return "OWNED"
	if item.has("ammo"):
		var w := _weapon(String(item["ammo"][0]))
		if int(w["reserve"]) >= int(w["max"]):
			return "FULL"
	match String(item["id"]):
		"med":
			if medkits >= 3:
				return "FULL"
		"plate":
			if armor >= 99.0:
				return "FULL"
		"fm":
			if missions >= 6:
				return "FULL"
		"truck":
			if driving:
				return "GET OUT FIRST"
			if vhp >= V_HP - 1.0 and Vector2(pos.x - vpos.x, pos.z - vpos.z).length() < 25.0:
				return "IT'S HERE"
	if int(main.rp) < int(item["cost"]):
		return "NEED %d" % int(item["cost"])
	return ""


func store_buy_row(k: int) -> void:
	if k < 0 or k >= STORE.size():
		return
	var item: Dictionary = STORE[k]
	var why := store_block(item)
	if why != "":
		_say("%s  //  %s" % [String(item["name"]), why])
		return
	main.rp = int(main.rp) - int(item["cost"])
	if item.has("ammo"):
		var w := _weapon(String(item["ammo"][0]))
		w["reserve"] = mini(int(w["max"]), int(w["reserve"]) + int(item["ammo"][1]))
	elif item.has("wpn"):
		var w := _weapon(String(item["wpn"]))
		w["own"] = true
		w["ammo"] = w["mag"]
	else:
		match String(item["id"]):
			"med":
				medkits += 1
			"plate":
				armor = 100.0
			"fm":
				missions += 1
			"truck":
				vhp = V_HP
				vspeed = 0.0
				var out := Vector3(pos.x, 0.0, pos.z).normalized()
				vpos = _clear_spot(pos - out * 6.0, out, Vector3(-out.z, 0.0, out.x))
				vyaw = atan2(-out.x, -out.z)
				_sync_vehicle()
	main.sfx.play("clip", -4.0, 0.8)
	main.sfx.play("breech", -7.0, 1.0, 0.2)
	store_note = "BOUGHT  //  %s" % String(item["name"])
	store_note_t = main.real_t


func store_click(act: String) -> void:
	if act.begins_with("fbuy:"):
		store_buy_row(int(act.substr(5)))
	elif act == "fstore:close":
		set_store(false)


## A wave is down: a bounty for it, and time to get to the supply.
func on_wave_clear() -> void:
	var bonus := 120 + 40 * int(main.wave)
	main.rp = int(main.rp) + bonus
	main.rp_total = int(main.rp_total) + bonus
	main._feed("WAVE %d DOWN  //  +%d REQ  //  SUPPLY [%s] AT THE HUMVEE" % [int(main.wave), bonus, main.bound_key("armory")])
	main.radio("TOC", ["Good work, Ranger. Rearm while it's quiet: there's more of them forming up.", "That's that lot. Get to your supply, you've got less than a minute.", "Line's holding. Restock and pick your ground before the next push."].pick_random())


## Full pouches (the autotest; in play you buy what you carry).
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
	sway_t += dt
	if store_open and not near_supply():
		set_store(false)
	_drive(dt)
	if driving:
		fire_cd -= dt
		laser_cd -= dt
		kick_p = lerpf(kick_p, 0.0, 1.0 - exp(-dt * 9.0))
	else:
		_move(dt)
		_weapons(dt)
	_hunt(dt)
	_threat(dt)


func _move(dt: float) -> void:
	var inp := auto_move
	var jump := false
	var run := false
	if not main.autotest and not main.tac_open and not store_open:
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
	if heal_t >= 0.0:
		want *= 0.45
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
			if jump and stamina > 0.12:
				vel_y = JUMP
				on_ground = false
				stamina -= 0.12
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
	# boots
	if on_ground:
		step_acc += sp * dt
		if step_acc > (2.3 if sprinting else 1.7):
			step_acc = 0.0
			main.sfx.play("casing", -21.0 if sprinting else -25.0, randf_range(0.3, 0.38))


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
		var live: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not main.tac_open and not store_open
		trig = live and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		aim = live and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	aim = aim and reload_t < 0.0 and not sprinting and heal_t < 0.0
	ads = move_toward(ads, 1.0 if aim else 0.0, dt * 6.5)
	if heal_t >= 0.0:
		# hands full: nothing fires until the dressing's on
		heal_t += dt
		if heal_t >= 2.4:
			heal_t = -1.0
			hp = minf(100.0, hp + 65.0)
			main.sfx.play("breech", -8.0, 1.3)
		trig_prev = trig
		return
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
	noise_t = main.t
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
			# a body takes two or three; a head takes one
			if horde.hurt(i, dmg * randf_range(0.8, 1.22) * (3.0 if bool(h["head"]) else 1.0), o, float((w["w"] as Dictionary)["fling"])):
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
		elif missions <= 0:
			_say("NO FIRE MISSIONS LEFT  //  BUY MORE AT THE HUMVEE")
		elif laser_cd > 0.0:
			main.sfx.play("switch", -8.0, 0.6)
		else:
			laser_cd = 10.0
			missions -= 1
			noise_t = main.t
			spectre._ai_shot(gp, tp, main.arsenal.by_id("m102"), 0.0004)
			main.sfx.play_at("howitzer", gp, main.cam.global_position, -2.0, 0.95)
			main.sfx.play("lock", -6.0, 1.2)
			if randf() < 0.35:
				main.radio("SPECTRE 2-1", ["Spot. Shot, over.", "Tally your spot. Rounds away.", "Good spot, Ranger. One-oh-five on the way."].pick_random())
	laser_hold += dt
	# keep the spot painted after the 105 and the 40 mm follows it in for a few seconds
	if laser_hold > 0.5 and laser_cd > 5.0 and not near and not masked:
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
## How far away they notice you: further when you're shooting, running or driving.
func _notice_r() -> float:
	if float(main.t) - noise_t < 3.0:
		return 95.0
	if driving and absf(vspeed) > 2.0:
		return 75.0
	return 58.0 if sprinting else 42.0


## The ones that have seen you leave their line and come for you. Four times a second: a few
## more notice, a third of the pack is re-aimed at where you are now, and any that haven't had
## eyes on you for a while give up and go back to walking on the wall.
func _hunt(dt: float) -> void:
	hunt_acc += dt
	if hunt_acc < 0.25 or dead:
		return
	hunt_acc = 0.0
	hunt_phase = (hunt_phase + 1) % 3
	var horde = main.horde
	var eye := pos + Vector3.UP * 1.5
	var now: float = main.t
	if hunters.size() < HUNT_CAP:
		var checked := 0
		for i in horde.near_list(pos, _notice_r(), 48, hunters):
			var zp: Vector2 = horde.pos_of(i)
			checked += 1
			if checked > 28 or hunters.size() >= HUNT_CAP:
				break
			if main.raycast(Vector3(zp.x, 1.5, zp.y), eye).is_empty():
				hunters[i] = [float(horde.z_v[i]), now]
	var k := 0
	var ar: Vector2 = main.arrive
	for i in hunters.keys():
		k += 1
		if horde.z_alive[i] == 0:
			hunters.erase(i)
			continue
		if k % 3 != hunt_phase:
			continue
		var h: Array = hunters[i]
		var zp: Vector2 = horde.pos_of(i)
		var d := Vector2(zp.x - pos.x, zp.y - pos.z).length()
		if d < 60.0 and main.raycast(Vector3(zp.x, 1.5, zp.y), eye).is_empty():
			h[1] = now
		if d > 150.0 or now - float(h[1]) > 5.0:
			# lost you: back to the wall
			hunters.erase(i)
			horde.retarget(i, 0.0, 0.0, randf_range(ar.x, ar.y), float(h[0]))
			continue
		if d > 0.8:
			# worked up: a shambler manages a jog, a runner a sprint
			var v := clampf(float(h[0]) * 1.7, 2.3, 5.4)
			horde.retarget(i, pos.x + randf_range(-0.5, 0.5), pos.z + randf_range(-0.5, 0.5), -1.0, v)


## Anything in arm's reach is on you.
func _threat(dt: float) -> void:
	maul_acc += dt
	if maul_acc >= 0.1:
		var m: float = main.horde.mauling(pos, REACH) if (pos.y < 2.4 and not driving) else 0.0
		if m > 0.0:
			var i: int = main.horde.nearest(pos, 3.0)
			if i >= 0:
				var zp: Vector2 = main.horde.pos_of(i)
				hurt_dir = Vector3(zp.x - pos.x, 0.0, zp.y - pos.z).normalized()
			_hurt(minf(m, 4.0) * 13.0 * maul_acc)
		maul_acc = 0.0
	# you get your breath back, not your blood: past a third takes a medkit
	if hp > 0.0 and hp < REGEN_TO and float(main.t) - hurt_at > 6.0:
		hp = minf(REGEN_TO, hp + 5.0 * dt)


func _hurt(d: float) -> void:
	if dead or d <= 0.0:
		return
	if armor > 0.0:
		# the plates take most of it, while they last
		var a := minf(armor, d * 0.6)
		armor -= a
		d -= a
	hp -= d
	if heal_t >= 0.0:
		heal_t = maxf(0.0, heal_t - 0.5)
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
		driving = false
		if store_open:
			set_store(false)
		view.visible = false
		main.sfx.play("alarm", -8.0, 0.7)
		main.radio("SPECTRE 2-1", "Ranger six, Spectre, say status. Ranger six, respond!", true)
	hp = maxf(hp, 0.0)


## Every detonation, ours and Spectre's: the ground jumps, and our own 40 mm hurts if it's close.
func on_blast(p: Vector3, w: Dictionary, support: bool, _k := 0) -> void:
	var d := p.distance_to(pos + Vector3.UP)
	var rf: float = w["r_frag"]
	if d < rf * 6.0:
		main.kick(clampf(rf / maxf(d, 4.0) * 0.12, 0.0, 1.4))
	if not support and d < rf * 0.7 and not driving:
		_hurt(70.0 * (1.0 - d / (rf * 0.7)))


# ---------------------------------------------------------------- camera
func update_camera(cam: Camera3D, delta: float) -> void:
	var w: Dictionary = weapons[cur]
	if driving and not dead:
		# the driver's seat: left of centre, looking out over the bonnet through the screen
		fov = lerpf(fov, HIP_FOV + 6.0 * absf(vspeed) / V_TOP, 1.0 - exp(-delta * 6.0))
		var jv: float = 0.0004 + float(main.shake) * 0.012 + absf(vspeed) * 0.00012
		var seat := vpos + Basis(Vector3.UP, vyaw) * Vector3(-0.45, 1.86, -0.05)
		cam.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), seat)
		cam.rotate_object_local(Vector3.RIGHT, randf_range(-jv, jv))
		cam.rotate_object_local(Vector3.UP, randf_range(-jv, jv))
		main.shake = float(main.shake) * exp(-delta * 5.0)
		main._apply_fov(cam, fov)
		return
	var a := smoothstep(0.0, 1.0, ads)
	fov = lerpf(HIP_FOV, float(w["ads_fov"]), a) * (1.06 if sprinting else 1.0)
	var eye := EYE + sin(bob * 2.0) * 0.03 * moving
	var roll := 0.0
	if dead:
		var f := clampf(dead_t / 0.7, 0.0, 1.0)
		eye = lerpf(EYE, 0.3, f * f)
		roll = 1.1 * f
	var j: float = 0.0002 + float(main.shake) * 0.012
	var sw := _sway()
	cam.global_transform = Transform3D(Basis(Vector3.UP, yaw + sw.x) * Basis(Vector3.RIGHT, pitch + kick_p + sw.y) * Basis(Vector3.FORWARD, roll), pos + Vector3.UP * eye)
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
	if heal_t >= 0.0:
		dip = 1.0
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
	# where the last bite came from
	if hurt_flash > 0.03 and hurt_dir != Vector3.ZERO:
		var rel := atan2(hurt_dir.dot(Vector3(cos(yaw), 0.0, -sin(yaw))), hurt_dir.dot(Vector3(-sin(yaw), 0.0, -cos(yaw))))
		var arc := PackedVector2Array()
		for k in 9:
			var aa := rel - 0.35 + 0.7 * float(k) / 8.0
			arc.append(c + Vector2(sin(aa), -cos(aa)) * 130.0)
		h.draw_polyline(arc, Color(0.95, 0.1, 0.05, clampf(hurt_flash * 1.5, 0.0, 0.9)), 6.0)
	if driving:
		_draw_drive(h, sz, c)
	elif w["id"] == "laser":
		var dia := PackedVector2Array([c + Vector2(0, -10), c + Vector2(10, 0), c + Vector2(0, 10), c + Vector2(-10, 0), c + Vector2(0, -10)])
		var near: bool = Vector2(main.aim_point.x - pos.x, main.aim_point.z - pos.z).length() < DANGER_CLOSE
		var lcol := WARN if near else (amber if laser_cd > 0.0 else GOOD)
		h.draw_polyline(dia, Color(0, 0, 0, 0.6), 3.5)
		h.draw_polyline(dia, lcol, 1.5)
		h.draw_circle(c, 1.5, lcol)
		h.txt(c + Vector2(18, -6), "%d M" % int(main.aim_range), lcol, 13, 0, h.font_b)
		var line := "DANGER CLOSE" if near else ("NO FIRE MISSIONS  //  BUY MORE AT THE HUMVEE" if missions <= 0 else ("105 READY  //  CLICK: ONE ROUND   KEEP PAINTING: 40 MM FOLLOWS" if laser_cd <= 0.0 else "105 RELOADING  %.0f" % ceilf(laser_cd)))
		if missions <= 0:
			lcol = WARN
		h.txt(c + Vector2(0, 42), line, lcol, 12, 1, h.font_b)
	else:
		if heal_t >= 0.0:
			h.txt(c + Vector2(0, 46), "DRESSING THE WOUND", GOOD, 13, 1, h.font_b)
			h.bar(Rect2(c + Vector2(-60, 54), Vector2(120, 5)), heal_t / 2.4, GOOD)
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
			h.txt(c + Vector2(0, 46), "EMPTY  //  BUY MORE AT THE HUMVEE", WARN, 13, 1, h.font_b)
		elif int(w["ammo"]) <= int(w["mag"]) / 5 and int(w["mag"]) > 4:
			h.txt(c + Vector2(0, 46), "%s  RELOAD" % main.bound_key("reload"), DIM, 12, 1, h.font_b)
	# heading
	var hdg := fposmod(rad_to_deg(atan2(-sin(yaw), cos(yaw))), 360.0)
	h.txt(Vector2(c.x, 52), "%03d  %s" % [int(hdg), String(main.SECTORS[int(round(hdg / 45.0)) % 8])], FG, 16, 1, h.font_b)
	# the weapon in hand, and the rest of the kit
	var xr := sz.x - 60.0
	var yb := sz.y - 120.0
	if driving:
		pass
	elif w["id"] == "laser":
		h.txt(Vector2(xr, yb), "FIRE MISSIONS  %d" % missions, WARN if missions <= 0 else (GOOD if laser_cd <= 0.0 else amber), 26, 2, h.font_b)
	else:
		h.txt(Vector2(xr, yb), "%d  /  %d" % [int(w["ammo"]), int(w["reserve"])], WARN if int(w["ammo"]) <= 0 else FG, 34, 2, h.font_b)
	h.txt(Vector2(xr, yb + 24), "HUMVEE" if driving else String(w["name"]), DIM, 14, 2, h.font_b)
	for i in weapons.size():
		var ww: Dictionary = weapons[i]
		if not bool(ww["own"]):
			continue
		var sel: bool = i == cur and not driving
		var out_of: bool = int(ww["mag"]) > 0 and int(ww["ammo"]) + int(ww["reserve"]) <= 0
		var tail := ("  %4d" % missions) if int(ww["mag"]) <= 0 else "  %4d" % (int(ww["ammo"]) + int(ww["reserve"]))
		out_of = out_of or (int(ww["mag"]) <= 0 and missions <= 0)
		h.txt(Vector2(xr, yb - 150.0 + i * 20.0), "%d  %s%s" % [i + 1, String(ww["short"]), tail], WARN if out_of else (FG if sel else DIM), 13, 2, h.font_b if sel else h.font)
	# you
	var x := 60.0
	var hcol := WARN if hp < 35.0 else FG
	h.txt(Vector2(x, sz.y - 128), "RANGER 6  //  %d" % int(ceil(hp)), hcol, 18, 0, h.font_b)
	h.bar(Rect2(Vector2(x, sz.y - 120), Vector2(240, 8)), hp / 100.0, hcol)
	h.bar(Rect2(Vector2(x, sz.y - 108), Vector2(240, 3)), stamina, Color(FG, 0.55))
	if armor > 0.5:
		h.bar(Rect2(Vector2(x, sz.y - 136 - 14), Vector2(240, 4)), armor / 100.0, Color(0.55, 0.75, 1.0))
		h.txt(Vector2(x + 250, sz.y - 144), "PLATES", Color(0.55, 0.75, 1.0), 11)
	h.txt(Vector2(x + 250, sz.y - 112), "MEDKIT x%d  [H]" % medkits, GOOD if medkits > 0 and hp < 60.0 else DIM, 12, 0, h.font_b)
	h.txt(Vector2(x, sz.y - 86), "KILLS %s   HEADSHOTS %s" % [h.commas(kills), h.commas(headshots)], DIM, 12)
	# they've seen you
	if hunters.size() > 0:
		var pulse := 0.65 + 0.35 * sin(float(main.real_t) * 7.0)
		h.txt(Vector2(c.x, 136), "%d HUNTING YOU" % hunters.size(), Color(WARN, pulse if hunters.size() > 12 else 0.85), 14, 1, h.font_b)
	# the refuge and the wave
	h.txt(Vector2(x, sz.y - 62), "%s %d%%  //  DAY %d WAVE %d  //  CONTACTS %s  //  REQ %s" % [String(main.refuge_name), int(ceil(float(main.integrity))), main.day(), int(main.wave), h.commas(int(main.horde.alive_count) + int(main.to_spawn)), h.commas(int(main.rp))], FG, 14, 0, h.font_b)
	h.bar(Rect2(Vector2(x, sz.y - 54), Vector2(240, 6)), float(main.integrity) / 100.0, FG if float(main.integrity) > 35.0 else WARN)
	if not main.wave_active and float(main.intermission) > 0.0:
		h.txt(Vector2(c.x, 112), "NEXT WAVE IN %d   //   ENTER: BRING IT ON" % int(ceil(float(main.intermission))), amber, 15, 1, h.font_b)
	# what's in reach
	var dv := Vector2(pos.x - vpos.x, pos.z - vpos.z).length()
	if not store_open:
		var tip := ""
		if driving:
			tip = "F  GET OUT     %s  SUPPLY" % main.bound_key("armory")
		elif dv < 5.0 and vhp > 0.0:
			tip = "F  DRIVE     %s  SUPPLY" % main.bound_key("armory")
		elif near_supply():
			tip = "%s  SUPPLY" % main.bound_key("armory")
		if tip != "":
			h.txt(Vector2(c.x, c.y + 120), tip, GOOD, 14, 1, h.font_b)
	if float(main.real_t) - store_note_t < 2.6:
		h.txt(Vector2(c.x, c.y + 144), store_note, amber, 13, 1, h.font_b)
	# where things are
	h._mark(cam, main.air_pos, "SPECTRE 2-1", sz, c, false, Color(GOOD, 0.7))
	if Vector2(pos.x - crate.x, pos.z - crate.z).length() > 6.0:
		h._mark(cam, crate + Vector3.UP * 1.2, "SUPPLY", sz, c, true, GOOD)
	if dv > 8.0:
		h._mark(cam, vpos + Vector3.UP * 2.6, "HUMVEE" if vhp > 0.0 else "HUMVEE (WRECKED)", sz, c, true, GOOD if vhp > 0.0 else WARN)
	if Vector2(pos.x, pos.z).length() > float(main.wall_r) + 60.0:
		h._mark(cam, Vector3(0, 12, 0), String(main.refuge_name), sz, c, true, Color(FG, 0.7))
	if store_open:
		_draw_store(h, sz, c)


## Behind the wheel: speed, what's left of the truck.
func _draw_drive(h, sz: Vector2, c: Vector2) -> void:
	var col: Color = h.WARN if vhp < V_HP * 0.3 else h.FG
	var xr := sz.x - 60.0
	var yb := sz.y - 120.0
	h.txt(Vector2(xr, yb), "%d KM/H" % int(absf(vspeed) * 3.6), h.FG, 34, 2, h.font_b)
	h.txt(Vector2(xr, yb - 44), "HUMVEE  %d%%" % int(ceil(vhp / V_HP * 100.0)), col, 14, 2, h.font_b)
	h.bar(Rect2(Vector2(xr - 200, yb - 38), Vector2(200, 6)), vhp / V_HP, col)
	if vspeed < -0.3:
		h.txt(Vector2(c.x, c.y + 60), "REVERSE", h.DIM, 13, 1, h.font_b)


## The supply list. The world doesn't stop for it.
func _draw_store(h, sz: Vector2, c: Vector2) -> void:
	var W := 560.0
	var row_h := 30.0
	var H := 96.0 + row_h * STORE.size()
	var o := Vector2(c.x - W * 0.5, c.y - H * 0.5)
	h.draw_rect(Rect2(o, Vector2(W, H)), Color(0.02, 0.03, 0.03, 0.88))
	h.draw_rect(Rect2(o, Vector2(W, H)), Color(h.FG, 0.5), false, 1.0)
	h.txt(o + Vector2(18, 28), "FIELD SUPPLY", h.FG, 20, 0, h.font_b)
	h.txt(o + Vector2(W - 18, 28), "REQ  %s" % h.commas(int(main.rp)), h.GOOD, 20, 2, h.font_b)
	h.txt(o + Vector2(18, 48), "Every kill pays. Nothing is issued free. They are still coming while you shop.", h.DIM, 12)
	var m: Vector2 = h.vmouse()
	for k in STORE.size():
		var item: Dictionary = STORE[k]
		var r := Rect2(o + Vector2(12, 60 + row_h * k), Vector2(W - 24, row_h - 4))
		var why := store_block(item)
		var ok := why == ""
		var hover := r.has_point(m)
		h.draw_rect(r, Color(h.FG, 0.16 if (hover and ok) else 0.06))
		var col: Color = h.FG if ok else h.DIM
		h.txt(r.position + Vector2(10, 18), "%s" % ("0" if k == 9 else ("-" if k > 9 else str(k + 1))), h.DIM, 13, 0, h.font_b)
		h.txt(r.position + Vector2(36, 18), String(item["name"]), col, 14, 0, h.font_b)
		var tail := ""
		if item.has("ammo"):
			var w := _weapon(String(item["ammo"][0]))
			tail = "%d / %d" % [int(w["reserve"]), int(w["max"])]
		elif item["id"] == "med":
			tail = "%d / 3" % medkits
		elif item["id"] == "plate":
			tail = "%d%%" % int(armor)
		elif item["id"] == "fm":
			tail = "%d / 6" % missions
		elif item["id"] == "truck":
			tail = "%d%%" % int(ceil(vhp / V_HP * 100.0))
		h.txt(r.position + Vector2(r.size.x - 150, 18), tail, h.DIM, 12, 2)
		h.txt(r.position + Vector2(r.size.x - 10, 18), ("%d REQ" % int(item["cost"])) if ok else why, h.GOOD if ok else (h.WARN if why.begins_with("NEED") else h.DIM), 13, 2, h.font_b)
		h.buttons.append([r, "fbuy:%d" % k])
	h.txt(o + Vector2(W * 0.5, H - 12), "CLICK OR NUMBER TO BUY   //   %s OR ESC TO CLOSE" % main.bound_key("armory"), h.DIM, 12, 1)
