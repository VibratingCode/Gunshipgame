extends Node3D
## Pooled GPU effects. Each pool is a ring buffer in a MultiMesh; particles move
## analytically in their shaders, so the CPU only writes a particle once at birth.

const CAP_ADD := 16000
const CAP_MIX := 18000
const CAP_TR := 6000
const CAP_DEC := 5000
const CAP_DOME := 320

var time := 0.0
## The EFFECTS graphics option: how much of the secondary detail (trails, dirt, embers, dust)
## each blast gets. 0.5 low, 1 normal, 1.6 high.
var detail := 1.0
## What the smoke leans on as it rises.
const WIND := Vector3(2.4, 0.0, 1.2)
var mm_add: MultiMesh
var mm_mix: MultiMesh
var mm_tr: MultiMesh
var mm_dec: MultiMesh
var mm_dome: MultiMesh
var i_dome := 0
var n_dome := 0
var i_add := 0
var i_mix := 0
var i_tr := 0
var i_dec := 0
var n_add := 0
var n_mix := 0
var n_tr := 0
var n_dec := 0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var plane := PlaneMesh.new()
	plane.size = Vector2(1, 1)
	mm_dec = _make(plane, "res://shaders/decal.gdshader", CAP_DEC)
	mm_mix = _make(quad, "res://shaders/fx_mix.gdshader", CAP_MIX)
	mm_add = _make(quad, "res://shaders/fx_add.gdshader", CAP_ADD)
	mm_tr = _make(quad, "res://shaders/tracer.gdshader", CAP_TR)
	var hemi := SphereMesh.new()
	hemi.radius = 1.0
	hemi.height = 1.0
	hemi.is_hemisphere = true
	hemi.radial_segments = 40
	hemi.rings = 14
	mm_dome = _make(hemi, "res://shaders/dome.gdshader", CAP_DOME)


func _make(mesh: Mesh, shader_path: String, cap: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.custom_aabb = AABB(Vector3(-6000, -100, -6000), Vector3(12000, 4000, 12000))
	mm.mesh = mesh
	mm.instance_count = cap
	var buf := PackedFloat32Array()
	buf.resize(cap * 16)
	mm.buffer = buf
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load(shader_path)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-6000, -100, -6000), Vector3(12000, 4000, 12000))
	add_child(mi)
	return mm


func _process(_dt: float) -> void:
	for pair in [[mm_add, n_add], [mm_mix, n_mix], [mm_tr, n_tr], [mm_dec, n_dec], [mm_dome, n_dome]]:
		var m: MultiMesh = pair[0]
		if m.visible_instance_count != int(pair[1]):
			m.visible_instance_count = pair[1]


## kind: 0 flash, 1 fireball, 2 smoke/dust, 3 spark/debris, 4 ground shock ring.
## With a delay the particle is written now but only appears that many seconds from now.
## In the smoke pool, kind 3 is a clod of thrown earth.
func particle(additive: bool, pos: Vector3, vel: Vector3, life: float, s0: float, s1: float, heat: float, kind: int, grav := 0.0, drag := 0.0, delay := 0.0) -> void:
	var xf := Transform3D(Basis(vel, Vector3(grav, drag, heat), Vector3(kind, randf() * TAU, 0.0)), pos)
	var cd := Color(time + delay, life, s0, s1)
	if additive:
		mm_add.set_instance_transform(i_add, xf)
		mm_add.set_instance_custom_data(i_add, cd)
		i_add = (i_add + 1) % CAP_ADD
		n_add = mini(n_add + 1, CAP_ADD)
	else:
		mm_mix.set_instance_transform(i_mix, xf)
		mm_mix.set_instance_custom_data(i_mix, cd)
		i_mix = (i_mix + 1) % CAP_MIX
		n_mix = mini(n_mix + 1, CAP_MIX)


## A hot projectile on a ballistic arc from p0 with launch velocity v0, landing after tf seconds.
## shape: 0 bullet, 1 shell, 2 energy bolt, 3 re-entry body; -1 picks one from the width and heat.
func tracer(p0: Vector3, v0: Vector3, tf: float, heat: float, width: float, streak: float, delay := 0.0, shape := -1.0) -> void:
	if shape < 0.0:
		shape = 3.0 if width >= 1.0 else (1.0 if width >= 0.15 else 0.0)
	var xf := Transform3D(Basis(v0, Vector3(heat, width, streak), Vector3(shape, randf(), 0.0)), p0)
	mm_tr.set_instance_transform(i_tr, xf)
	mm_tr.set_instance_custom_data(i_tr, Color(time + delay, tf, 0.0, 0.0))
	i_tr = (i_tr + 1) % CAP_TR
	n_tr = mini(n_tr + 1, CAP_TR)


## A blast dome standing on the ground at pos, growing (or, with r1 < r0, collapsing) from r0 to
## r1 metres over life seconds. style: 0 pressure, 1 energy, 2 gravity, 3 radiation, 4 fire.
func dome(pos: Vector3, r0: float, r1: float, life: float, heat: float, style := 0, delay := 0.0) -> void:
	var xf := Transform3D(Basis(Vector3(r0, r1, heat), Vector3(style, randf(), 0.0), Vector3.ZERO), pos)
	mm_dome.set_instance_transform(i_dome, xf)
	mm_dome.set_instance_custom_data(i_dome, Color(time + delay, life, 0.0, 0.0))
	i_dome = (i_dome + 1) % CAP_DOME
	n_dome = mini(n_dome + 1, CAP_DOME)


func decal(pos: Vector3, size: float, h0: float, residual: float, cool: float) -> void:
	var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, 1.0, size))
	mm_dec.set_instance_transform(i_dec, Transform3D(b, pos + Vector3(0, 0.12, 0)))
	mm_dec.set_instance_custom_data(i_dec, Color(time, h0, residual, cool))
	i_dec = (i_dec + 1) % CAP_DEC
	n_dec = mini(n_dec + 1, CAP_DEC)


func _n(base: float) -> int:
	return int(round(base * detail))


## A burning fragment thrown out on an arc, dragging a trail of smoke behind it.
func streamer(pos: Vector3, vel: Vector3, life: float, size: float) -> void:
	particle(true, pos, vel, life, size, size * 0.5, 1.6, 3, 1.0, 0.25)
	var n := mini(int(life / 0.085), _n(12.0))
	for j in n:
		var t := life * (j + 1.0) / (n + 1.0)
		var p := pos + vel * ((1.0 - exp(-0.25 * t)) / 0.25) + Vector3(0.0, -4.9 * t * t, 0.0)
		if p.y < 0.4:
			break
		particle(false, p, WIND * 0.3 + Vector3(randf_range(-0.6, 0.6), randf_range(0.0, 0.8), randf_range(-0.6, 0.6)), randf_range(1.4, 2.6), size * 1.1, size * 3.6, 0.58, 2, -0.01, 0.6, t)


## Earth and rubble kicked up: dark clods that arc out and fall back.
func dirt(pos: Vector3, n: int, speed: float, size: float, up := 1.3) -> void:
	for k in n:
		particle(false, pos + Vector3.UP * 0.3, _rdir(up) * speed * randf_range(0.35, 1.0), randf_range(0.9, 2.0), size * randf_range(0.6, 1.3), size * 0.5, 0.2, 3, 1.0, 0.35)


## Dust the blast wave strips off the ground, rolling out low in every direction.
func dust_ring(pos: Vector3, n: int, speed: float, s0: float, s1: float, life: float) -> void:
	var a0 := randf() * TAU
	for k in n:
		var d := Vector3(cos(a0 + TAU * k / n), 0.0, sin(a0 + TAU * k / n))
		particle(false, pos + d * s0 * 0.6 + Vector3.UP * s0 * 0.35, d * speed * randf_range(0.75, 1.15) + Vector3.UP * randf_range(0.0, 1.5), life * randf_range(0.8, 1.2), s0, s1, 0.5, 2, 0.0, 1.5)


## Sparks that don't fall: embers carried up on the heat, winking out one by one.
func embers(pos: Vector3, n: int, spread: float, rise: float) -> void:
	for k in n:
		var o := Vector3(randf_range(-1, 1), randf_range(0.1, 0.8), randf_range(-1, 1)) * spread
		particle(true, pos + o, WIND * 0.6 + Vector3(randf_range(-2, 2), rise * randf_range(0.5, 1.3), randf_range(-2, 2)), randf_range(1.8, 4.5), randf_range(0.22, 0.4), 0.12, 1.35, 3, -0.03, 0.5, randf_range(0.0, 0.8))


## What's left burning and smoking in a crater for a while after.
func aftermath(pos: Vector3, sc: float) -> void:
	for k in _n(3.0 * clampf(sc, 0.6, 2.0)):
		var o := Vector3(randf_range(-4, 4), 0.6, randf_range(-4, 4)) * sc
		particle(true, pos + o, Vector3.UP * 1.5, randf_range(3.5, 7.0), randf_range(1.6, 2.8) * sc, 0.8 * sc, 1.3, 1, 0.0, 0.6, randf_range(0.3, 1.0))
	for k in _n(9.0):
		particle(false, pos + Vector3(randf_range(-2, 2), 1.0, randf_range(-2, 2)) * sc, WIND + Vector3(randf_range(-0.5, 0.5), randf_range(2.5, 4.0), randf_range(-0.5, 0.5)), randf_range(6.0, 9.0), 2.5 * sc, 11.0 * sc, 0.6, 2, -0.01, 0.05, 1.0 + k * 1.4 * sqrt(sc))


static func _rdir(up_bias: float) -> Vector3:
	var v := Vector3(randf_range(-1, 1), randf_range(0.0, 1.0) + up_bias, randf_range(-1, 1))
	return v.normalized()


## power: 0 = 30 mm, 1 = 40 mm, 2 = 105 mm, 3 = Hellfire, 4 = SDB, 5 = JDAM, 6 = MOAB,
## 7 = .50 cal, 8 = 25 mm, 9 = THOR rod
## tnt: TNT-equivalent kg (explosive fill, or impact energy for kinetic weapons). When given, the
## ground shock ring is sized from it instead of from the visual recipe.
func explosion(pos: Vector3, power: int, tnt := -1.0) -> void:
	var own_ring := tnt < 0.0
	if not own_ring:
		shock(pos, tnt)
	match power:
		0:
			# 30 mm HEI: a small but solid blast wave, visible as a ring racing out over the ground
			if own_ring:
				particle(true, pos + Vector3(0, 0.3, 0), Vector3.ZERO, 0.16, 0.5, 13.0, 1.2, 4)
			particle(true, pos + Vector3(0, 0.8, 0), Vector3.ZERO, 0.07, 1.0, 5.5, 1.8, 0)
			particle(true, pos + Vector3(0, 1.0, 0), Vector3(0, 3, 0), 0.35, 1.5, 3.5, 1.0, 1, 0.0, 2.0)
			for k in 4:
				particle(true, pos, _rdir(0.6) * randf_range(14, 32), randf_range(0.3, 0.7), 0.35, 0.25, 1.3, 3, 1.0, 0.6)
			particle(false, pos + Vector3(0, 1.5, 0), Vector3(randf_range(-1, 1), 2.5, randf_range(-1, 1)), randf_range(2.0, 3.2), 2.0, 7.0, 0.5, 2, 0.0, 0.8)
			dirt(pos, _n(3.0), 13.0, 0.3)
			decal(pos, randf_range(2.2, 3.4), 0.75, 0.35, 9.0)
		1:
			particle(true, pos + Vector3(0, 1.5, 0), Vector3.ZERO, 0.09, 2.0, 10.0, 2.0, 0)
			particle(true, pos + Vector3(0, 2.0, 0), Vector3(0, 4, 0), 0.6, 4.0, 8.0, 1.1, 1, 0.0, 1.5)
			for k in 12:
				particle(true, pos, _rdir(0.5) * randf_range(18, 45), randf_range(0.4, 1.1), 0.5, 0.35, 1.4, 3, 1.0, 0.5)
			for k in 2:
				particle(false, pos + Vector3(randf_range(-2, 2), 3, randf_range(-2, 2)), Vector3(randf_range(-1.5, 1.5), 3.0, randf_range(-1.5, 1.5)), randf_range(4.0, 6.0), 4.0, 15.0, 0.55, 2, -0.02, 0.5)
			dirt(pos, _n(7.0), 20.0, 0.4)
			dust_ring(pos, _n(5.0), 13.0, 1.6, 5.5, 2.2)
			if randf() < 0.5 * detail:
				streamer(pos + Vector3.UP, _rdir(0.9) * randf_range(16, 26), randf_range(0.8, 1.3), 0.45)
			decal(pos, randf_range(5.0, 6.5), 0.8, 0.37, 18.0)
		7:
			# .50 cal ball: a kick of dirt, a spark, no detonation
			particle(true, pos + Vector3(0, 0.3, 0), Vector3.ZERO, 0.05, 0.4, 1.2, 1.2, 0)
			particle(false, pos + Vector3(0, 0.6, 0), Vector3(randf_range(-0.5, 0.5), 1.5, randf_range(-0.5, 0.5)), randf_range(1.0, 1.6), 0.8, 2.6, 0.42, 2, 0.0, 1.0)
			if detail >= 1.0:
				dirt(pos, 1, 7.0, 0.2)
		8:
			# 25 mm HEI
			particle(true, pos + Vector3(0, 0.6, 0), Vector3.ZERO, 0.06, 0.8, 3.2, 1.5, 0)
			for k in 3:
				particle(true, pos, _rdir(0.6) * randf_range(10, 24), randf_range(0.25, 0.5), 0.3, 0.2, 1.2, 3, 1.0, 0.6)
			particle(false, pos + Vector3(0, 1.0, 0), Vector3(randf_range(-1, 1), 2.0, randf_range(-1, 1)), randf_range(1.5, 2.4), 1.4, 5.0, 0.48, 2, 0.0, 0.8)
			dirt(pos, _n(2.0), 10.0, 0.26)
			if randf() < 0.5:
				decal(pos, randf_range(1.6, 2.4), 0.7, 0.33, 7.0)
		9:
			_rod_impact(pos, own_ring)
		13:
			# directed energy / lightning: a white-hot spot, sparks, and a scorch that glows then cools
			particle(true, pos + Vector3(0, 0.8, 0), Vector3.ZERO, 0.1, 1.0, 5.0, 2.4, 0)
			for k in 4:
				particle(true, pos, _rdir(0.8) * randf_range(10, 28), randf_range(0.3, 0.7), 0.35, 0.2, 1.6, 3, 1.0, 0.6)
			particle(true, pos + Vector3.UP, Vector3.UP * 2.0, 0.6, 1.5, 3.0, 1.3, 1, 0.0, 1.0)
			if randf() < 0.6:
				decal(pos, randf_range(1.5, 2.6), 1.15, 0.36, 12.0)
			# now and then the discharge stands up off the ground as a little dome of arcs
			if randf() < 0.3:
				dome(pos, 0.8, randf_range(4.0, 7.0), 0.28, 2.0, 1)
		14:
			# plasma: no fragments, no smoke, a ball of star that stands on the ground and burns
			particle(true, pos + Vector3(0, 4, 0), Vector3.ZERO, 0.22, 10.0, 60.0, 3.2, 0)
			dome(pos, 3.0, 24.0, 0.9, 2.8, 1)
			dome(pos, 2.0, 15.0, 1.6, 2.2, 4, 0.05)
			dome(pos, 20.0, 34.0, 0.35, 1.5, 0)
			for k in 5:
				particle(true, pos + Vector3(randf_range(-5, 5), randf_range(2, 9), randf_range(-5, 5)), Vector3.UP * randf_range(3, 8), randf_range(0.9, 1.6), 9.0, 22.0, 2.4, 1, -0.05, 1.0)
			for k in 26:
				particle(true, pos, _rdir(0.9) * randf_range(30, 80), randf_range(0.6, 1.6), 0.6, 0.3, 2.2, 3, 0.4, 0.4)
			embers(pos, _n(20.0), 10.0, 8.0)
			decal(pos, 26.0, 1.4, 0.5, 60.0)
		15:
			# concussion: nothing burns, the air itself hits them
			dome(pos, 2.0, 26.0, 0.4, 1.5, 0)
			dome(pos, 1.0, 16.0, 0.28, 1.1, 0, 0.06)
			particle(true, pos + Vector3(0, 0.4, 0), Vector3.ZERO, 0.4, 1.0, 52.0, 1.2, 4)
			dust_ring(pos, _n(14.0), 30.0, 2.0, 8.0, 2.4)
			dirt(pos, _n(6.0), 16.0, 0.3)
		_:
			big_blast(pos, {2: 1.0, 3: 0.6, 4: 1.25, 5: 2.2, 6: 3.6, 11: 1.4, 12: 1.6}.get(power, 1.0), own_ring)
			if power == 11:
				# (and for a moment the whole cloud is one dome of fire)
				dome(pos, 6.0, 30.0, 1.1, 1.9, 4)
				# thermobaric: the fuel cloud burns for a moment after the blast
				for k in 6:
					particle(true, pos + Vector3(randf_range(-14, 14), randf_range(3, 12), randf_range(-14, 14)), Vector3.UP * randf_range(4, 9), randf_range(1.5, 2.5), 10.0, 26.0, 1.5, 1, -0.05, 0.8)


## The ground shock ring for a blast of `tnt` kg TNT equivalent. Radius follows Hopkinson
## cube-root scaling (R ∝ W^1/3), pinned so a 30 mm HEI round (60 g) makes the 13 m ring.
## Big rings expand faster, like a real shock front, and get a second, fainter overpressure ring.
func shock(pos: Vector3, tnt: float) -> void:
	if tnt <= 0.0:
		return
	var r := minf(33.0 * pow(tnt, 1.0 / 3.0), 2600.0)
	var life := r / (80.0 + 0.4 * r)
	var heat := clampf(1.15 + 0.08 * log(tnt + 1.0), 1.15, 1.8)
	particle(true, pos + Vector3(0, 0.4, 0), Vector3.ZERO, life, 0.5, r, heat, 4)
	if r > 40.0:
		particle(true, pos + Vector3(0, 0.6, 0), Vector3.ZERO, life * 1.5, 1.0, r * 1.4, heat * 0.7, 4)


## An airburst: the round goes off hob metres over the ground. A flash and a black puff left
## hanging in the air, fragments sleeting down across a wide circle, a ring of dust beneath and
## no crater.
func airburst(ground: Vector3, hob: float, sc: float, tnt: float) -> void:
	var p := ground + Vector3.UP * hob
	particle(true, p, Vector3.ZERO, 0.08 + 0.05 * sqrt(sc), 2.0 * sc, 9.0 * sc, 2.4, 0)
	particle(true, p, Vector3.UP * 2.0, 0.35 * sqrt(sc), 2.5 * sc, 6.0 * sc, 1.5, 1, 0.0, 1.5)
	particle(false, p, Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)), randf_range(4.0, 7.0) * sqrt(sc), 3.0 * sc, 10.0 * sc, 0.62, 2, -0.01, 0.4)
	for k in int(10 + 14 * minf(sc, 3.0)):
		var d := Vector3(randf_range(-1, 1), randf_range(-1.6, -0.3), randf_range(-1, 1)).normalized()
		particle(true, p, d * randf_range(30, 70) * sqrt(sc), randf_range(0.3, 0.7), 0.4, 0.25, 1.3, 3, 1.0, 0.4)
	# a moment later the fragments arrive: dust and dirt jumping all across the circle beneath
	var hit_r := hob * 1.4 + 6.0 * sc
	for k in _n(10.0 + 8.0 * minf(sc, 3.0)):
		var a := randf() * TAU
		var g := ground + Vector3(cos(a), 0.0, sin(a)) * hit_r * sqrt(randf())
		particle(false, g + Vector3.UP * 0.5, Vector3(randf_range(-0.5, 0.5), randf_range(1.5, 3.0), randf_range(-0.5, 0.5)), randf_range(1.2, 2.2), 0.8, 3.2 * sqrt(sc), 0.45, 2, 0.0, 0.9, randf_range(0.12, 0.3))
	embers(p, _n(6.0), 2.0 * sc, -3.0)
	shock(ground, tnt * 0.5)
	if sc >= 1.0:
		decal(ground, 9.0 * sc, 0.6, 0.33, 15.0)


## A delay-fuzed round buries itself before it goes off: a muffled flash, a column of earth and
## smoke thrown straight up, a deep dark crater, and little of the blast getting out sideways.
## Into a building, it guts it: dust coughing out of every window.
func delay_burst(pos: Vector3, sc: float, tnt: float, structure: bool) -> void:
	particle(true, pos + Vector3.UP, Vector3.ZERO, 0.06 + 0.05 * sqrt(sc), 1.5 * sc, 5.0 * sc, 1.6, 0)
	for k in int(8 + 10 * minf(sc, 4.0)):
		var v := Vector3(randf_range(-0.35, 0.35), 1.0, randf_range(-0.35, 0.35)).normalized() * randf_range(18.0, 45.0) * sqrt(sc)
		particle(false, pos + Vector3.UP * 1.5, v, randf_range(3.0, 6.0) * sqrt(sc), 1.5 * sc, 7.0 * sc, 0.5, 2, 0.6, 0.6)
	for k in int(6 + 6 * minf(sc, 4.0)):
		particle(true, pos, Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 1)).normalized() * randf_range(20, 50) * sqrt(sc), randf_range(0.6, 1.4), 0.6, 0.4, 1.2, 3, 1.0, 0.3)
	dirt(pos, _n(22.0 + 14.0 * minf(sc, 3.0)), 30.0 * sqrt(sc), 0.55 * sqrt(sc), 2.2)
	dust_ring(Vector3(pos.x, 0.0, pos.z), _n(10.0), 14.0 * sqrt(sc), 2.5 * sc, 9.0 * sc, 4.0)
	aftermath(Vector3(pos.x, 0.0, pos.z), sc * 0.6)
	if structure:
		for k in 10:
			particle(false, pos + Vector3(randf_range(-6, 6), randf_range(-4, 4), randf_range(-6, 6)) * sqrt(sc), Vector3(randf_range(-6, 6), randf_range(0, 4), randf_range(-6, 6)), randf_range(6.0, 10.0), 4.0 * sc, 14.0 * sc, 0.45, 2, 0.05, 0.4)
	shock(Vector3(pos.x, 0.0, pos.z), tnt * 0.25)
	decal(Vector3(pos.x, 0.0, pos.z), 8.0 * sc, 1.0, 0.45, 40.0 * sqrt(sc))


## Everything from the 105 up: one recipe scaled by blast size.
func big_blast(pos: Vector3, sc: float, ring := true) -> void:
	var many := clampf(sc, 0.6, 2.0)
	particle(true, pos + Vector3(0, 4, 0) * sc, Vector3.ZERO, 0.14 * sqrt(sc), 8.0 * sc, 38.0 * sc, 2.6, 0)
	# the pressure dome: every heavy bomb shows one, a smaller blast only when the air is right
	if sc >= 2.0:
		dome(pos, 6.0 * sc, 46.0 * sc, 0.4 * sqrt(sc), 1.6, 0)
		dome(pos, 3.0 * sc, 17.0 * sc, 0.9 * sqrt(sc), 2.0, 4)
	elif randf() < 0.25:
		dome(pos, 3.0 * sc, 26.0 * sc, 0.3 * sqrt(sc), 1.4, 0)
	if ring:
		particle(true, pos + Vector3(0, 0.5, 0), Vector3.ZERO, 0.45 * sqrt(sc), 2.0, 75.0 * sc, 1.4, 4)
	for k in int(7 * many):
		particle(true, pos + Vector3(randf_range(-4, 4), randf_range(1, 6), randf_range(-4, 4)) * sc, _rdir(1.0) * randf_range(3, 9) * sqrt(sc), randf_range(0.8, 1.4) * sqrt(sc), 7.0 * sc, 20.0 * sc, 1.25, 1, -0.1, 1.2)
	for k in int(40 * many):
		particle(true, pos, _rdir(0.8) * randf_range(25, 75) * sqrt(sc), randf_range(1.0, 3.0), 0.7, 0.5, 1.5, 3, 1.0, 0.3)
	for k in int(10 * many):
		var off := Vector3(randf_range(-8, 8), randf_range(2, 10), randf_range(-8, 8)) * sc
		particle(false, pos + off, Vector3(randf_range(-2, 2), randf_range(3, 7), randf_range(-2, 2)) * sqrt(sc), randf_range(14.0, 24.0) * sqrt(sc), 10.0 * sc, 38.0 * sc, 0.62, 2, -0.03, 0.25)
	# the heart of it, white-hot for an instant before the fireball proper rolls up
	particle(true, pos + Vector3(0, 3, 0) * sc, Vector3.UP * 2.0, 0.28 * sqrt(sc), 5.0 * sc, 15.0 * sc, 2.3, 1, 0.0, 1.0)
	# the fire turns to soot: black smoke boiling up out of where each ball of flame was
	for k in _n(7.0 * many):
		var off2 := Vector3(randf_range(-5, 5), randf_range(2, 8), randf_range(-5, 5)) * sc
		particle(false, pos + off2, WIND * 0.4 + Vector3(randf_range(-2, 2), randf_range(5, 10), randf_range(-2, 2)) * sqrt(sc), randf_range(7.0, 12.0) * sqrt(sc), 7.0 * sc, 26.0 * sc, 0.72, 2, -0.04, 0.45, randf_range(0.25, 0.6) * sqrt(sc))
	if sc >= 1.0:
		# and climbs: a column punching up through the middle, opening into a cap
		for k in _n(6.0 * many):
			particle(false, pos + Vector3(randf_range(-3, 3), 6.0 + k * 2.0, randf_range(-3, 3)) * sc, WIND * 0.5 + Vector3.UP * randf_range(11, 19) * sqrt(sc), randf_range(10.0, 16.0) * sqrt(sc), 6.0 * sc, 30.0 * sc, 0.66, 2, -0.02, 0.4, 0.35 + k * 0.16)
	# burning fragments arcing out, each dragging its own smoke
	for k in _n(7.0 * many):
		streamer(pos + Vector3.UP * 2.0, _rdir(0.9) * randf_range(26, 58) * sqrt(sc), randf_range(1.3, 2.6), 0.75 * sqrt(sc))
	dirt(pos, _n(30.0 * many), 46.0 * sqrt(sc), 0.7 * sqrt(sc))
	if sc <= 2.0:
		dust_ring(pos, _n(16.0 * many), 34.0 * sqrt(sc), 4.0 * sc, 15.0 * sc, 5.0 * sqrt(sc))
	embers(pos, _n(16.0 * many), 7.0 * sc, 5.0)
	aftermath(pos, sc)
	if sc > 2.0:
		# heavy bombs throw a dust skirt out along the ground
		for k in 36:
			var d := Vector3(cos(TAU * k / 36.0), 0.0, sin(TAU * k / 36.0))
			particle(false, pos + d * 6.0 * sc + Vector3.UP * 3.0, d * randf_range(60, 90) * sqrt(sc), randf_range(8.0, 14.0), 6.0 * sc, 22.0 * sc, 0.5, 2, 0.0, 1.4)
	decal(pos, 17.0 * sc, 0.85, 0.4, 45.0 * sqrt(sc))


## THOR: no explosive, just kinetic energy. A blinding flash and a crater-shaped ring of dust.
func _rod_impact(pos: Vector3, ring := true) -> void:
	particle(true, pos + Vector3.UP * 10.0, Vector3.ZERO, 0.2, 20.0, 160.0, 3.2, 0)
	dome(pos, 20.0, 250.0, 0.75, 1.7, 0)
	dome(pos, 8.0, 60.0, 1.2, 2.4, 4)
	if ring:
		particle(true, pos + Vector3.UP, Vector3.ZERO, 0.7, 4.0, 320.0, 1.6, 4)
	particle(true, pos + Vector3.UP * 30.0, Vector3.UP * 40.0, 1.2, 10.0, 60.0, 1.8, 1, 0.0, 1.0)
	for k in 70:
		particle(true, pos, _rdir(1.5) * randf_range(60, 160), randf_range(2.0, 4.5), 1.4, 1.0, 1.6, 3, 1.0, 0.25)
	for k in 48:
		var d := Vector3(cos(TAU * k / 48.0), 0.0, sin(TAU * k / 48.0))
		particle(false, pos + d * 15.0 + Vector3.UP * 4.0, d * randf_range(90, 150) + Vector3.UP * randf_range(5, 30), randf_range(12.0, 20.0), 12.0, 50.0, 0.52, 2, 0.0, 1.1)
	for k in 10:
		particle(false, pos + Vector3(randf_range(-20, 20), randf_range(10, 60), randf_range(-20, 20)), Vector3.UP * randf_range(10, 25), randf_range(20.0, 30.0), 30.0, 80.0, 0.6, 2, -0.02, 0.2)
	for k in _n(14.0):
		streamer(pos + Vector3.UP * 3.0, _rdir(1.1) * randf_range(60, 130), randf_range(2.0, 3.6), 1.6)
	dirt(pos, _n(70.0), 120.0, 1.6, 1.8)
	embers(pos, _n(30.0), 25.0, 9.0)
	aftermath(pos, 3.0)
	decal(pos, 70.0, 1.1, 0.45, 90.0)


## A nuclear detonation seen through a thermal imager: the flash, a fireball that rises and
## lingers, a ground shock ring running out at the speed of sound, a dust skirt,
## a stem and a mushroom cap climbing for half a minute, and a scorched, glowing scar.
## The Atomic Gatling's round: the whole nuclear recipe in miniature, cheap enough for four a second.
func mini_nuke(pos: Vector3) -> void:
	particle(true, pos + Vector3.UP * 8.0, Vector3.ZERO, 0.25, 25.0, 120.0, 3.0, 0)
	particle(true, pos + Vector3.UP, Vector3.ZERO, 0.9, 6.0, 260.0, 1.5, 4)
	dome(pos, 8.0, 40.0, 1.3, 2.6, 4)
	dome(pos, 12.0, 115.0, 0.7, 1.5, 3)
	for k in 10:
		var d := Vector3(cos(TAU * k / 10.0), 0.0, sin(TAU * k / 10.0))
		particle(false, pos + d * 8.0 + Vector3.UP * 3.0, d * randf_range(60, 90) + Vector3.UP * 4.0, randf_range(5.0, 8.0), 8.0, 30.0, 0.55, 2, 0.0, 0.9)
	# a little stem and cap
	for k in 6:
		particle(false, pos + Vector3(randf_range(-5, 5), k * 5.0, randf_range(-5, 5)), Vector3.UP * randf_range(8, 14), randf_range(10.0, 16.0), 12.0, 34.0, 0.7, 2, -0.04, 0.05)
	for k in 6:
		var d := Vector3(cos(TAU * k / 6.0), 0.0, sin(TAU * k / 6.0))
		particle(true, pos + Vector3.UP * 40.0 + d * 10.0, Vector3.UP * 8.0 + d * randf_range(4, 8), randf_range(8.0, 12.0), 16.0, 48.0, 1.5, 1, -0.02, 0.05)
	for k in 12:
		particle(true, pos, _rdir(1.0) * randf_range(40, 120), randf_range(1.5, 3.0), 1.5, 1.0, 1.8, 3, 1.0, 0.15)
	decal(pos, 70.0, 1.3, 0.55, 90.0)


func nuke(pos: Vector3, s := 1.0, mushroom := true) -> void:
	var n := clampf(s, 0.35, 1.0)
	particle(true, pos + Vector3.UP * 60.0 * s, Vector3.ZERO, 0.5 * sqrt(s), 200.0 * s, 1100.0 * s, 4.0, 0)
	particle(true, pos + Vector3.UP * 2.0, Vector3.ZERO, 2.6 * s, 10.0, 1900.0 * s, 1.7, 4)
	particle(true, pos + Vector3.UP * 2.0, Vector3.ZERO, 4.0 * s, 10.0, 2600.0 * s, 0.9, 4)
	# the fireball is a dome before it is a mushroom, and the shock front is a bigger one racing out
	dome(pos, 60.0 * s, 330.0 * s, 3.5 * sqrt(s), 3.2, 4)
	dome(pos, 120.0 * s, 1500.0 * s, 3.4 * s, 1.5, 0)
	dome(pos, 200.0 * s, 2300.0 * s, 5.5 * s, 0.9, 0, 0.3)
	for k in int(8 * n):
		var o := Vector3(randf_range(-25, 25), randf_range(40, 90), randf_range(-25, 25)) * s
		particle(true, pos + o, Vector3.UP * randf_range(10, 16) * sqrt(s), randf_range(18.0, 28.0) * sqrt(s), 90.0 * s, 230.0 * s, 2.6, 1, -0.012, 0.04)
	# dust skirt pushed out by the shock front
	for k in int(96 * n):
		var d := Vector3(cos(TAU * k / (96.0 * n)), 0.0, sin(TAU * k / (96.0 * n)))
		particle(false, pos + d * 40.0 * s + Vector3.UP * 8.0, d * randf_range(280, 360) * sqrt(s) + Vector3.UP * randf_range(0, 20), randf_range(20.0, 32.0) * sqrt(s), 30.0 * s, 110.0 * s, 0.55, 2, 0.0, 0.9)
	if mushroom:
		# stem
		for k in int(34 * n):
			particle(false, pos + Vector3(randf_range(-30, 30) * s, k * 14.0 * s, randf_range(-30, 30) * s), Vector3.UP * randf_range(18, 32) * sqrt(s), randf_range(35.0, 50.0) * sqrt(s), 45.0 * s, 110.0 * s, 0.7, 2, -0.04, 0.05)
		# cap: hot core and the rolling toroid
		for k in int(26 * n):
			var a := TAU * k / (26.0 * n)
			var d := Vector3(cos(a), 0.0, sin(a))
			particle(true, pos + Vector3.UP * 160.0 * s + d * 40.0 * s, (Vector3.UP * 26.0 + d * randf_range(10, 25)) * sqrt(s), randf_range(25.0, 35.0) * sqrt(s), 60.0 * s, 170.0 * s, 1.5, 1, -0.02, 0.05)
			particle(false, pos + Vector3.UP * 150.0 * s + d * 70.0 * s, (Vector3.UP * 24.0 + d * randf_range(15, 40)) * sqrt(s), randf_range(40.0, 55.0) * sqrt(s), 80.0 * s, 260.0 * s, 0.78, 2, -0.035, 0.05)
	else:
		# enhanced radiation: little blast, a fading glow dome
		particle(true, pos + Vector3.UP * 30.0, Vector3.ZERO, 9.0, 300.0, 700.0, 0.7, 1, 0.0, 0.0)
		# and the dose itself, pulse after pulse, out to where it stops killing
		for k in 4:
			dome(pos, 80.0, 1100.0, 4.5, 1.3, 3, k * 1.6)
	# hot debris raining out
	for k in int(120 * n):
		particle(true, pos, _rdir(1.0) * randf_range(80, 260) * sqrt(s), randf_range(3.0, 8.0), 3.0, 2.0, 1.8, 3, 1.0, 0.15)
	# the scar: ground that will glow for minutes, and fires across the blocks
	decal(pos, 330.0 * s, 1.4, 0.6, 240.0)
	decal(pos, 900.0 * s, 0.7, 0.33, 120.0)
	for k in int(70 * n):
		var p := pos + Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)).normalized() * randf_range(60, 420) * s
		particle(true, p + Vector3.UP * 2.0, Vector3.UP * 2.0, randf_range(60.0, 140.0), randf_range(4.0, 9.0), randf_range(5.0, 12.0), 1.4, 1, 0.0, 0.5)