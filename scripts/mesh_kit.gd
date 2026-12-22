extends RefCounted
## Helpers for building box-based meshes with per-vertex heat colours.
##
## `tag` is the material the daylight colour camera paints whatever is built next with: it is
## written into UV.x, and world.gdshader turns it into an albedo. World builders set it before
## each kind of thing they build and put it back to TAG_AUTO afterwards.

const TAG_AUTO := 0
const TAG_ASPHALT := 1
const TAG_CONCRETE := 2
const TAG_BUILDING := 3
const TAG_GLASS := 4
const TAG_MUD := 5
const TAG_STEEL := 6
const TAG_CONTAINER := 7
const TAG_OLIVE := 8
const TAG_HESCO := 9
const TAG_ROCK := 10
const TAG_SNOW := 11
const TAG_WHITE := 12
const TAG_RED := 13
const TAG_TIMBER := 14
const TAG_GRASS := 15
const TAG_FOREST := 16
const TAG_TENT := 17
const TAG_YELLOW := 18
const TAG_DIRT := 19
const TAG_SEATS := 20
const TAG_STONE := 21
const TAG_DARK := 22
const TAG_BURNT := 23
const TAG_SOLAR := 24
const TAG_AWNING := 25

static var tag := 0

const _CORNERS := [
	Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1),
	Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1),
]
const _FACES := [
	[[0, 1, 2, 3], Vector3(0, 0, -1)],
	[[5, 4, 7, 6], Vector3(0, 0, 1)],
	[[4, 0, 3, 7], Vector3(-1, 0, 0)],
	[[1, 5, 6, 2], Vector3(1, 0, 0)],
	[[3, 2, 6, 7], Vector3(0, 1, 0)],
	[[4, 5, 1, 0], Vector3(0, -1, 0)],
]


static func box(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color, uv := Vector2(-1.0, 0.0)) -> void:
	var h := size * 0.5
	if uv.x < 0.0:
		uv = Vector2(tag, 0.0)
	for f in _FACES:
		var idx: Array = f[0]
		var n: Vector3 = (xf.basis * (f[1] as Vector3)).normalized()
		var q: Array[Vector3] = []
		for k in 4:
			var c: Vector3 = _CORNERS[idx[k]]
			q.append(xf * (c * h))
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(uv)
			st.add_vertex(q[k])


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	for p in [a, b, c, a, c, d]:
		st.set_color(col)
		st.set_normal(n)
		st.set_uv(Vector2(tag, 0.0))
		st.add_vertex(p)


## A body of revolution about Z with its nose toward -Z. prof is [[z, r], ...] nose to tail.
static func lathe(st: SurfaceTool, prof: Array, col: Color, segs := 10) -> void:
	for i in prof.size() - 1:
		var z0: float = prof[i][0]
		var r0: float = prof[i][1]
		var z1: float = prof[i + 1][0]
		var r1: float = prof[i + 1][1]
		var slope := (r1 - r0) / maxf(absf(z1 - z0), 0.0001)
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			var d0 := Vector3(cos(a0), sin(a0), 0.0)
			var d1 := Vector3(cos(a1), sin(a1), 0.0)
			var n := (((d0 + d1) * 0.5).normalized() - Vector3(0.0, 0.0, slope)).normalized()
			quad(st, d0 * r0 + Vector3(0, 0, z0), d1 * r0 + Vector3(0, 0, z0), d1 * r1 + Vector3(0, 0, z1), d0 * r1 + Vector3(0, 0, z1), n, col)


## n flat fins set radially round the Z axis: each `span` out from radius r, `chord` long, centred at z.
static func fins(st: SurfaceTool, n: int, r: float, span: float, chord: float, z: float, col: Color, twist := 0.0, thick := 0.0) -> void:
	var th := thick if thick > 0.0 else maxf(span * 0.08, 0.02)
	for k in n:
		var b := Basis(Vector3(0, 0, 1), twist + TAU * k / n)
		box(st, Transform3D(b, b * Vector3(r + span * 0.5, 0.0, z)), Vector3(span, th, chord), col)


## A munition L metres long, nose toward -Z, as two surfaces: 0 the casing, 1 whatever on it burns
## (the motor, a seeker window). Shapes: missile, rocket, bomb, lgb, glide, canister, heavy,
## cruise, drone, nuke.
static func munition(shape: String, L: float) -> ArrayMesh:
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hot := SurfaceTool.new()
	hot.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(0.5, 0.5, 0.5, 1.0)
	var h := L * 0.5
	var R := L * 0.1
	var has_hot := false
	match shape:
		"missile":
			R = L * 0.085
			lathe(body, [[-h, 0.0], [-h * 0.9, R * 0.55], [-h * 0.76, R * 0.9], [-h * 0.6, R], [h * 0.92, R], [h, R * 0.8]], c)
			fins(body, 4, R, R * 2.0, L * 0.16, h * 0.1, c, PI * 0.25)
			fins(body, 4, R, R * 1.5, L * 0.1, h * 0.84, c, PI * 0.25)
			lathe(hot, [[h, R * 0.75], [h * 1.1, R * 0.5], [h * 1.1, 0.0]], c)
			lathe(hot, [[-h * 1.01, 0.0], [-h * 0.93, R * 0.42]], c)
			has_hot = true
		"rocket":
			R = L * 0.06
			lathe(body, [[-h, 0.0], [-h * 0.7, R], [h * 0.95, R], [h, R * 0.7]], c, 8)
			fins(body, 4, R * 0.8, R * 2.2, L * 0.12, h * 0.88, c)
			lathe(hot, [[h, R * 0.7], [h * 1.12, R * 0.45], [h * 1.12, 0.0]], c, 8)
			has_hot = true
		"bomb", "nuke":
			R = L * (0.115 if shape == "bomb" else 0.1)
			lathe(body, [[-h, 0.0], [-h * 0.9, R * 0.5], [-h * 0.72, R * 0.86], [-h * 0.45, R], [h * 0.2, R], [h * 0.7, R * 0.5], [h, R * 0.38], [h, 0.0]], c, 12)
			fins(body, 4, R * 0.4, R * 1.7, L * 0.22, h * 0.82, c, PI * 0.25)
			if shape == "nuke":
				# the ring tail of a weapon nobody wanted to see used
				lathe(body, [[h * 0.68, R * 1.95], [h, R * 1.95]], c, 12)
				lathe(body, [[h * 0.68, R * 1.8], [h, R * 1.8]], c, 12)
		"lgb":
			R = L * 0.105
			lathe(body, [[-h, R * 0.3], [-h * 0.86, R * 0.45], [-h * 0.84, R * 0.8], [-h * 0.6, R], [h * 0.3, R], [h * 0.75, R * 0.5], [h, R * 0.4], [h, 0.0]], c, 12)
			# the seeker's ring-tail and canards up front, pop-out wings behind
			lathe(body, [[-h * 1.12, R * 0.35], [-h, R * 0.35]], c, 8)
			fins(body, 4, R * 0.4, R * 1.5, L * 0.07, -h * 0.7, c, PI * 0.25)
			fins(body, 4, R * 0.4, R * 2.6, L * 0.2, h * 0.8, c, PI * 0.25)
			lathe(hot, [[-h * 1.13, 0.0], [-h * 1.12, R * 0.33]], c, 8)
			has_hot = true
		"glide":
			R = L * 0.07
			lathe(body, [[-h, 0.0], [-h * 0.85, R * 0.7], [-h * 0.6, R], [h * 0.8, R], [h, R * 0.6], [h, 0.0]], c)
			# diamond-back wings, swept open
			for s: float in [-1.0, 1.0]:
				var wb := Basis(Vector3.UP, s * 0.5)
				box(body, Transform3D(wb, Vector3(s * L * 0.28, R * 0.9, h * 0.1)), Vector3(L * 0.6, R * 0.16, L * 0.09), c)
			fins(body, 4, R * 0.6, R * 1.6, L * 0.1, h * 0.86, c, PI * 0.25)
		"canister":
			R = L * 0.105
			lathe(body, [[-h, 0.0], [-h * 0.94, R * 0.7], [-h * 0.82, R], [h * 0.6, R], [h * 0.75, R * 0.7], [h, R * 0.7], [h, 0.0]], c, 12)
			fins(body, 4, R * 0.6, R * 1.3, L * 0.2, h * 0.8, c, PI * 0.25)
			# the bands the skin splits along when it opens
			for z: float in [-h * 0.4, 0.0, h * 0.4]:
				lathe(body, [[z - L * 0.01, R * 1.07], [z + L * 0.01, R * 1.07]], c, 12)
		"heavy":
			R = L * 0.075
			lathe(body, [[-h, 0.0], [-h * 0.93, R * 0.5], [-h * 0.8, R * 0.85], [-h * 0.6, R], [h * 0.7, R], [h * 0.9, R * 0.75], [h, R * 0.7], [h, 0.0]], c, 14)
			# stub wings and lattice fins
			fins(body, 4, R * 0.8, R * 0.7, L * 0.3, -h * 0.1, c, PI * 0.25)
			for k in 4:
				var gb := Basis(Vector3(0, 0, 1), PI * 0.25 + TAU * k / 4.0)
				for o: float in [-0.5, 0.0, 0.5]:
					box(body, Transform3D(gb, gb * Vector3(R * 1.9, o * R * 0.9, h * 0.88)), Vector3(R * 1.8, R * 0.07, L * 0.06), c)
				for o: float in [-0.6, 0.0, 0.6]:
					box(body, Transform3D(gb, gb * Vector3(R * 1.9 + o * R * 1.4, 0.0, h * 0.88)), Vector3(R * 0.07, R * 0.9, L * 0.06), c)
		"cruise":
			R = L * 0.045
			lathe(body, [[-h, 0.0], [-h * 0.95, R * 0.6], [-h * 0.85, R], [h * 0.9, R], [h, R * 0.6], [h, 0.0]], c)
			box(body, Transform3D(Basis(), Vector3(0.0, -R * 0.4, -h * 0.05)), Vector3(L * 0.48, R * 0.14, L * 0.09), c)
			fins(body, 3, R * 0.6, R * 2.4, L * 0.07, h * 0.86, c, PI * 0.5)
			box(body, Transform3D(Basis(), Vector3(0.0, -R * 1.3, h * 0.55)), Vector3(R * 1.1, R * 0.9, L * 0.12), c)
			lathe(hot, [[h, R * 0.55], [h * 1.04, R * 0.4], [h * 1.04, 0.0]], c, 8)
			has_hot = true
		_:
			# a loitering munition: a tube, tandem wings, a pusher at the back
			R = L * 0.07
			lathe(body, [[-h, 0.0], [-h * 0.85, R], [h * 0.9, R], [h, R * 0.6], [h, 0.0]], c, 8)
			box(body, Transform3D(Basis(), Vector3(0.0, R, -h * 0.35)), Vector3(L * 0.95, R * 0.15, L * 0.12), c)
			box(body, Transform3D(Basis(), Vector3(0.0, -R, h * 0.6)), Vector3(L * 0.6, R * 0.15, L * 0.1), c)
			box(body, Transform3D(Basis(), Vector3(0.0, R * 1.6, h * 0.8)), Vector3(R * 0.15, R * 2.0, L * 0.1), c)
			box(hot, Transform3D(Basis(), Vector3(0.0, 0.0, h * 1.02)), Vector3(R * 3.0, R * 0.2, L * 0.02), c)
			has_hot = true
	var mesh := ArrayMesh.new()
	body.commit(mesh)
	if has_hot:
		hot.commit(mesh)
	return mesh


## One flat-shaded triangle. With up_facing the normal is flipped to point skyward (terrain).
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, up_facing := true) -> void:
	var n := (b - a).cross(c - a).normalized()
	if up_facing and n.y < 0.0:
		n = -n
	for p in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.set_uv(Vector2(tag, 0.0))
		st.add_vertex(p)


## Vertical cylinder standing on `base` (tanks, silos, towers).
static func cylinder(st: SurfaceTool, base: Vector3, r: float, h: float, col: Color, top_col: Color, segs := 18) -> void:
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var n := ((d0 + d1) * 0.5).normalized()
		quad(st, base + d0 * r, base + d1 * r, base + d1 * r + Vector3.UP * h, base + d0 * r + Vector3.UP * h, n, col)
		var top := base + Vector3.UP * h
		for p in [top, top + d0 * r, top + d1 * r]:
			st.set_color(top_col)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(tag, 0.0))
			st.add_vertex(p)


## Low-poly hemisphere (radomes, domes).
static func dome(st: SurfaceTool, c: Vector3, r: float, col: Color, rings := 5, segs := 14) -> void:
	for i in rings:
		var p0 := PI * 0.5 * i / rings
		var p1 := PI * 0.5 * (i + 1) / rings
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			var v := [
				c + Vector3(cos(a0) * cos(p0), sin(p0), sin(a0) * cos(p0)) * r,
				c + Vector3(cos(a1) * cos(p0), sin(p0), sin(a1) * cos(p0)) * r,
				c + Vector3(cos(a1) * cos(p1), sin(p1), sin(a1) * cos(p1)) * r,
				c + Vector3(cos(a0) * cos(p1), sin(p1), sin(a0) * cos(p1)) * r,
			]
			var n: Vector3 = ((v[0] + v[2]) * 0.5 - c).normalized()
			quad(st, v[0], v[1], v[2], v[3], n, col)


## A human figure facing -Z, about 1.85 m to the crown, built from tapered lofts so it has
## hips, a waist, shoulders, knees, elbows, a neck and a jaw rather than six boxes.
## UV.x tags the part for the shaders: 0/1 legs, 2 torso, 3 head and neck, 4 arms held out in
## front (the infected), 5 arms at the sides (survivors, bodies).
## UV.y tags what it's made of: 0 clothing, 1 bare skin, 2 hair, 3 shoes.
## hunched: the infected carry the head low and forward, shoulders rolled.
static func humanoid(arms_forward: bool) -> ArrayMesh:
	# One body, not a kit of parts: the thighs come out of the pelvis, the shoulders are part of
	# the chest, the neck rises out of the slope between them. Every limb starts inside the trunk,
	# so there is no seam to see from any angle, and the rings follow the anatomy: glutes and
	# hips, a waist, a rib cage, deltoids, a calf, a forearm, a jaw and a skull.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := -0.04 if arms_forward else 0.0   # how far the upper body hangs forward
	# legs: hip joint (buried in the pelvis), thigh, knee, calf, ankle, and a shoe
	for side: float in [1.0, -1.0]:
		var lt := 0.0 if side > 0.0 else 1.0
		var x := 0.1 * side
		var l0 := _flat_ring(Vector3(x, 0.97, 0.01), 0.105, 0.12, 6)
		var l1 := _flat_ring(Vector3(x * 1.08, 0.74, 0.0), 0.088, 0.098, 6)
		var l2 := _flat_ring(Vector3(x * 1.12, 0.5, -0.02), 0.06, 0.066, 6)
		var l3 := _flat_ring(Vector3(x * 1.12, 0.36, 0.014), 0.064, 0.072, 6)
		var l4 := _flat_ring(Vector3(x * 1.12, 0.1, 0.012), 0.042, 0.05, 6)
		_loft(st, l0, l1, Vector2(lt, 0))
		_loft(st, l1, l2, Vector2(lt, 0))
		_loft(st, l2, l3, Vector2(lt, 0))
		_loft(st, l3, l4, Vector2(lt, 0))
		var fx := x * 1.12
		var heel := [Vector3(fx - 0.055, 0.0, 0.08), Vector3(fx + 0.055, 0.0, 0.08), Vector3(fx + 0.062, 0.0, -0.2), Vector3(fx - 0.062, 0.0, -0.2)]
		var top := [Vector3(fx - 0.048, 0.115, 0.07), Vector3(fx + 0.048, 0.115, 0.07), Vector3(fx + 0.05, 0.06, -0.185), Vector3(fx - 0.05, 0.06, -0.185)]
		_loft(st, heel, top, Vector2(lt, 3))
		_cap(st, top, Vector2(lt, 3))
	# trunk: crotch, hips and glutes, waist, ribs, chest, the shoulder line, the root of the neck
	var t0 := _flat_ring(Vector3(0, 0.8, 0.0), 0.1, 0.085, 8)
	var t1 := _flat_ring(Vector3(0, 0.92, 0.012), 0.19, 0.14, 8)
	var t2 := _flat_ring(Vector3(0, 1.1, hz * 0.3), 0.155, 0.112, 8)
	var t3 := _flat_ring(Vector3(0, 1.25, hz * 0.6 - 0.008), 0.19, 0.138, 8)
	var t4 := _flat_ring(Vector3(0, 1.38, hz * 0.9 - 0.008), 0.225, 0.148, 8)
	var t5 := _flat_ring(Vector3(0, 1.46, hz * 1.15), 0.2, 0.118, 8)
	var t6 := _flat_ring(Vector3(0, 1.53, hz * 1.4), 0.075, 0.078, 8)
	_cap(st, t0, Vector2(2, 0))
	_loft(st, t0, t1, Vector2(2, 0))
	# two rings more than the outline needs, through the belly: the swollen strains bulge here,
	# and a bulge needs something to be round with
	var t1b := _flat_ring(Vector3(0, 1.01, 0.008), 0.178, 0.13, 8)
	var t2b := _flat_ring(Vector3(0, 1.18, hz * 0.45 - 0.004), 0.17, 0.125, 8)
	_loft(st, t1, t1b, Vector2(2, 0))
	_loft(st, t1b, t2, Vector2(2, 0))
	_loft(st, t2, t2b, Vector2(2, 0))
	_loft(st, t2b, t3, Vector2(2, 0))
	_loft(st, t3, t4, Vector2(2, 0))
	_loft(st, t4, t5, Vector2(2, 0))
	_loft(st, t5, t6, Vector2(2, 0))
	# neck, jaw, cheekbones, brow, crown
	var hd := hz * 2.3
	var n0 := _flat_ring(Vector3(0, 1.5, hz * 1.4), 0.06, 0.066, 6)
	var n1 := _flat_ring(Vector3(0, 1.6, hd - 0.02), 0.07, 0.092, 6)
	var n2 := _flat_ring(Vector3(0, 1.68, hd - 0.018), 0.098, 0.118, 6)
	var n3 := _flat_ring(Vector3(0, 1.77, hd - 0.005), 0.104, 0.124, 6)
	var n4 := _flat_ring(Vector3(0, 1.85, hd + 0.008), 0.07, 0.088, 6)
	_loft(st, n0, n1, Vector2(3, 1))
	_loft(st, n1, n2, Vector2(3, 1))
	_loft(st, n2, n3, Vector2(3, 1))
	_loft(st, n3, n4, Vector2(3, 2))
	_cap(st, n4, Vector2(3, 2))
	# arms: the root inside the chest, the deltoid, elbow, wrist and a flat hand. Sleeves to the
	# elbow, bare below. The infected carry them half raised, elbows bent, hands out in front.
	var at := 4.0 if arms_forward else 5.0
	for side: float in [1.0, -1.0]:
		var pts: Array[Vector3]
		if arms_forward:
			pts = [Vector3(0.17 * side, 1.42, hz), Vector3(0.262 * side, 1.38, hz - 0.02), Vector3(0.3 * side, 1.16, -0.13), Vector3(0.262 * side, 1.07, -0.4), Vector3(0.245 * side, 1.03, -0.54)]
		else:
			pts = [Vector3(0.17 * side, 1.42, hz), Vector3(0.268 * side, 1.38, 0.0), Vector3(0.315 * side, 1.13, 0.012), Vector3(0.31 * side, 0.9, -0.04), Vector3(0.3 * side, 0.78, -0.055)]
		var rad := [0.07, 0.082, 0.054, 0.04, 0.03]
		var rings: Array = []
		for j in 5:
			var d := (pts[mini(j + 1, 4)] - pts[maxi(j - 1, 0)]).normalized()
			rings.append(_ring_about(pts[j], d, float(rad[j]) * (1.5 if j == 4 else 1.0), float(rad[j]) * (0.7 if j == 4 else 1.0), 5))
		_loft(st, rings[0], rings[1], Vector2(at, 0))
		_loft(st, rings[1], rings[2], Vector2(at, 0))
		_loft(st, rings[2], rings[3], Vector2(at, 1))
		_loft(st, rings[3], rings[4], Vector2(at, 1))
		_cap(st, rings[4], Vector2(at, 1))
	st.index()
	return st.commit()


## The same figure with a second surface: one flat quad the blob_shadow shader lays on the
## ground as the figure's shadow. kind 0 for the infected, 1 for survivors.
static func with_shadow(body: ArrayMesh, body_mat: Material, kind: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(p)
	st.commit(body)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/blob_shadow.gdshader")
	sm.set_shader_parameter("kind", kind)
	sm.render_priority = -1
	body.surface_set_material(0, body_mat)
	body.surface_set_material(1, sm)
	return body


## n points round an ellipse in the XZ plane, starting on +X: with six, the front and the back
## each get one flat face.
static func _flat_ring(c: Vector3, rx: float, rz: float, n: int) -> Array:
	var out: Array = []
	for i in n:
		var a := TAU * i / n
		out.append(c + Vector3(cos(a) * rx, 0.0, sin(a) * rz))
	return out


## n points round an ellipse perpendicular to dir (for limbs that don't run straight up and down).
static func _ring_about(c: Vector3, dir: Vector3, ru: float, rv: float, n: int) -> Array:
	var u := dir.cross(Vector3.RIGHT)
	if u.length_squared() < 0.01:
		u = dir.cross(Vector3.BACK)
	u = u.normalized()
	var v := dir.cross(u).normalized()
	var out: Array = []
	for i in n:
		var a := TAU * (i + 0.5) / n
		out.append(c + u * cos(a) * ru + v * sin(a) * rv)
	return out


## Smooth-shaded skin between two rings of the same count, normals facing away from the axis.
static func _loft(st: SurfaceTool, r0: Array, r1: Array, uv: Vector2) -> void:
	var n := r0.size()
	var mid := Vector3.ZERO
	for i in n:
		mid += (r0[i] as Vector3) + (r1[i] as Vector3)
	mid /= n * 2.0
	var c0 := Vector3.ZERO
	var c1 := Vector3.ZERO
	for i in n:
		c0 += r0[i]
		c1 += r1[i]
	c0 /= n
	c1 /= n
	var axis := (c1 - c0).normalized()
	for i in n:
		var a: Vector3 = r0[i]
		var b: Vector3 = r0[(i + 1) % n]
		var c: Vector3 = r1[(i + 1) % n]
		var d: Vector3 = r1[i]
		# smooth: each corner's normal points out from its own ring, so neighbouring faces share
		# vertices (a third of the vertex work on 80,000 bodies) and limbs read as round
		for q: Array in [[a, c0], [b, c0], [c, c1], [a, c0], [c, c1], [d, c1]]:
			var p: Vector3 = q[0]
			var nm := (p - (q[1] as Vector3)).normalized()
			nm = (nm - axis * nm.dot(axis) * 0.6).normalized()
			st.set_color(Color.WHITE)
			st.set_normal(nm)
			st.set_uv(uv)
			st.add_vertex(p)


## Close a ring with a fan. The normal points along the ring's own facing, away from the origin-side.
static func _cap(st: SurfaceTool, r: Array, uv: Vector2) -> void:
	var n := r.size()
	var c := Vector3.ZERO
	for p: Vector3 in r:
		c += p
	c /= n
	var nm := ((r[1] as Vector3) - (r[0] as Vector3)).cross((r[2] as Vector3) - (r[0] as Vector3)).normalized()
	# outward: away from the middle of the body (the chest, about a metre up)
	if nm.dot(c - Vector3(0.0, 1.05, 0.0)) < 0.0:
		nm = -nm
	for i in n:
		for p: Vector3 in [c, r[i], r[(i + 1) % n]]:
			st.set_color(Color.WHITE)
			st.set_normal(nm)
			st.set_uv(uv)
			st.add_vertex(p)


## A pitched roof over a w x d footprint whose eaves are at height h: two slopes rising to a
## ridge along the longer side, and the gable triangles at the ends.
static func gable(st: SurfaceTool, c: Vector3, w: float, d: float, h: float, rise: float, yaw: float, col: Color) -> void:
	# build it with the ridge along local x, swapping the axes when the footprint is deeper than wide
	var b := Basis(Vector3.UP, yaw) if w >= d else Basis(Vector3.UP, yaw + PI * 0.5)
	var hl := maxf(w, d) * 0.5 + 0.3
	var hs := minf(w, d) * 0.5 + 0.3
	var r0 := c + b * Vector3(-hl, h + rise, 0.0)
	var r1 := c + b * Vector3(hl, h + rise, 0.0)
	var a0 := c + b * Vector3(-hl, h, -hs)
	var a1 := c + b * Vector3(hl, h, -hs)
	var b0 := c + b * Vector3(-hl, h, hs)
	var b1 := c + b * Vector3(hl, h, hs)
	quad(st, a0, a1, r1, r0, b * Vector3(0.0, hs, -rise).normalized(), col)
	quad(st, b1, b0, r0, r1, b * Vector3(0.0, hs, rise).normalized(), col)
	tri_n(st, a0, r0, b0, b * Vector3.LEFT, col)
	tri_n(st, a1, b1, r1, b * Vector3.RIGHT, col)


static func tri_n(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	for p in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.set_uv(Vector2(tag, 0.0))
		st.add_vertex(p)


## A car with its origin on the ground, facing -Z. UV.x tags the parts for car.gdshader:
## 0 body, 1 glasshouse, 2 wheels and underside.
static func car() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := Color.WHITE
	box(st, Transform3D(Basis(), Vector3(0, 0.62, 0)), Vector3(1.82, 0.62, 4.45), w, Vector2(0, 0))
	box(st, Transform3D(Basis(), Vector3(0, 1.2, 0.25)), Vector3(1.6, 0.56, 2.3), w, Vector2(1, 0))
	for x: float in [-0.82, 0.82]:
		for z: float in [-1.4, 1.35]:
			box(st, Transform3D(Basis(), Vector3(x, 0.33, z)), Vector3(0.26, 0.64, 0.64), w, Vector2(2, 0))
	return st.commit()


## A bus or a box lorry (cab forward), origin on the ground, facing -Z. Same part tags as car().
static func bus(lorry: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := Color.WHITE
	if lorry:
		box(st, Transform3D(Basis(), Vector3(0, 1.3, -3.0)), Vector3(2.4, 2.1, 2.0), w, Vector2(0, 0))
		box(st, Transform3D(Basis(), Vector3(0, 1.7, -3.2)), Vector3(2.2, 0.7, 1.4), w, Vector2(1, 0))
		box(st, Transform3D(Basis(), Vector3(0, 2.0, 1.2)), Vector3(2.5, 2.9, 6.2), w, Vector2(0, 0))
	else:
		box(st, Transform3D(Basis(), Vector3(0, 1.75, 0)), Vector3(2.55, 2.7, 11.5), w, Vector2(0, 0))
		box(st, Transform3D(Basis(), Vector3(0, 2.25, 0)), Vector3(2.6, 0.9, 11.0), w, Vector2(1, 0))
	for z: float in ([-3.0, 0.4, 2.8] if lorry else [-3.8, 3.8]):
		for x: float in [-1.15, 1.15]:
			box(st, Transform3D(Basis(), Vector3(x, 0.5, z)), Vector3(0.35, 1.0, 1.0), w, Vector2(2, 0))
	return st.commit()


## A streetlight with its foot at the origin, the arm reaching out toward -Z. UV.x tags:
## 0 pole and arm, 1 the lamp head.
static func streetlight() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := Color.WHITE
	box(st, Transform3D(Basis(), Vector3(0, 4.5, 0)), Vector3(0.22, 9.0, 0.22), w, Vector2(0, 0))
	box(st, Transform3D(Basis(), Vector3(0, 8.95, -1.15)), Vector3(0.14, 0.14, 2.4), w, Vector2(0, 0))
	box(st, Transform3D(Basis(), Vector3(0, 8.85, -2.3)), Vector3(0.42, 0.22, 0.85), w, Vector2(1, 0))
	return st.commit()


## A tree trunk: a unit-tall post, scaled per tree.
static func trunk() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	box(st, Transform3D(Basis(), Vector3(0, 0.5, 0)), Vector3(0.35, 1.0, 0.35), Color(0.24, 0.3, 0.5, 1.0), Vector2(TAG_TIMBER, 0))
	return st.commit()


## A-10C Thunderbolt II silhouette facing -Z, hot TF34 engines.
static func a10() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grey := Vector2(TAG_STEEL, 0)
	var dark := Vector2(TAG_DARK, 0)
	var glass := Vector2(TAG_GLASS, 0)
	var body := Color(0.46, 0.0, 0.3, 1.0)
	var wing := Color(0.4, 0.0, 0.3, 1.0)
	var warm := Color(0.7, 0.0, 0.0, 1.0)
	var hot := Color(1.25, 0.0, 0.0, 1.0)
	# fuselage: the long centre section, a tapering nose with the gun under it, the tail cone
	box(st, Transform3D(Basis(), Vector3(0, 0, 0.5)), Vector3(1.7, 1.9, 9.5), body, grey)
	box(st, Transform3D(Basis(), Vector3(0, -0.1, -5.6)), Vector3(1.35, 1.5, 3.0), body, grey)
	box(st, Transform3D(Basis(), Vector3(0, -0.25, -7.6)), Vector3(0.9, 1.0, 1.4), body, grey)
	box(st, Transform3D(Basis(), Vector3(0, -0.55, -8.9)), Vector3(0.3, 0.3, 1.6), Color(0.5, 0.0, 0.0, 1.0), dark)
	box(st, Transform3D(Basis(), Vector3(0, 0.95, -5.2)), Vector3(1.0, 0.75, 2.4), Color(0.42, 0.0, 0.0, 1.0), glass)
	box(st, Transform3D(Basis(), Vector3(0, 0.15, 7.3)), Vector3(1.1, 1.3, 4.2), body, grey)
	# the straight wing, outer panels with a little dihedral, pylons and stores under it
	box(st, Transform3D(Basis(), Vector3(0, -0.35, -0.6)), Vector3(7.0, 0.38, 3.0), wing, grey)
	for s: float in [-1.0, 1.0]:
		box(st, Transform3D(Basis(Vector3.BACK, 0.08 * s), Vector3(6.4 * s, -0.12, -0.4)), Vector3(5.8, 0.3, 2.3), wing, grey)
		box(st, Transform3D(Basis(), Vector3(2.3 * s, -0.75, -0.2)), Vector3(0.7, 0.6, 2.4), body, grey)
		for x: float in [3.4, 5.2]:
			box(st, Transform3D(Basis(), Vector3(x * s, -0.85, -0.6)), Vector3(0.38, 0.38, 2.4), Color(0.6, 0.0, 0.0, 1.0), Vector2(TAG_OLIVE, 0))
		# the TF34s on their pylons over the rear fuselage
		box(st, Transform3D(Basis(), Vector3(1.55 * s, 1.0, 2.6)), Vector3(0.3, 0.6, 1.2), body, grey)
		box(st, Transform3D(Basis(), Vector3(1.55 * s, 1.35, 3.3)), Vector3(1.25, 1.25, 3.4), warm, grey)
		box(st, Transform3D(Basis(), Vector3(1.55 * s, 1.35, 5.15)), Vector3(0.95, 0.95, 0.4), hot, dark)
		# twin fins on the ends of the tailplane
		box(st, Transform3D(Basis(), Vector3(2.85 * s, 1.5, 8.2)), Vector3(0.22, 3.0, 1.8), wing, grey)
	box(st, Transform3D(Basis(), Vector3(0, 0.45, 8.3)), Vector3(5.9, 0.22, 1.7), wing, grey)
	return st.commit()
