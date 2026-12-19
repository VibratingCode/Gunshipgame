extends RefCounted
## The weapons you hold in FPS mode (fps.gd), built in code like everything else in the game.
## Each is a handful of extruded side profiles (receiver, stock, magazine, grip), tubes (barrel,
## handguard, optic) and small details (rails, sights, levers), with a pair of gloved hands on it.
##
## A weapon lies along -Z with the muzzle forward, +Y up, +X to the right; the origin is the
## middle of the receiver. Profiles are drawn from the side as Vector2(z, y), in metres.
## Parts are sorted by material key into one surface each: see fps.gd for the materials.

# ---------------------------------------------------------------- primitives
static func _st(b: Dictionary, key: String) -> SurfaceTool:
	if not b.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		b[key] = st
	return b[key]


## A flat convex face, its normal turned away from `inside`.
static func _face(st: SurfaceTool, pts: Array, inside: Vector3) -> void:
	var p0: Vector3 = pts[0]
	var n := ((pts[1] as Vector3) - p0).cross((pts[2] as Vector3) - p0).normalized()
	if n.dot(p0 - inside) < 0.0:
		n = -n
	for k in range(1, pts.size() - 1):
		for p: Vector3 in [p0, pts[k], pts[k + 1]]:
			st.set_normal(n)
			st.add_vertex(p)


static func box(b: Dictionary, key: String, c: Vector3, size: Vector3, rot := Basis()) -> void:
	var st := _st(b, key)
	var h := size * 0.5
	var ax: Array[Vector3] = [rot.x * h.x, rot.y * h.y, rot.z * h.z]
	for a in 3:
		var u := ax[(a + 1) % 3]
		var v := ax[(a + 2) % 3]
		for s: float in [-1.0, 1.0]:
			var o := c + ax[a] * s
			_face(st, [o - u - v, o + u - v, o + u + v, o - u + v], c)


## A cylinder or cone from p0 to p1. caps: 1 closes the p0 end, 2 the p1 end, 3 both, 0 leaves
## it a hollow sleeve. squash flattens it (x across, y up, for a tube lying along the weapon).
static func tube(b: Dictionary, key: String, p0: Vector3, p1: Vector3, r0: float, r1 := -1.0, segs := 12, caps := 3, squash := Vector2.ONE) -> void:
	if r1 < 0.0:
		r1 = r0
	var st := _st(b, key)
	var ax := (p1 - p0).normalized()
	var u := Vector3.RIGHT if absf(ax.x) < 0.9 else Vector3.UP
	u = (u - ax * u.dot(ax)).normalized()
	var v := ax.cross(u).normalized()
	var ra: Array[Vector3] = []
	var rb: Array[Vector3] = []
	var nr: Array[Vector3] = []
	for k in segs:
		var a := TAU * (float(k) + 0.5) / float(segs)
		var d := u * cos(a) * squash.x + v * sin(a) * squash.y
		ra.append(p0 + d * r0)
		rb.append(p1 + d * r1)
		nr.append((u * cos(a) * squash.y + v * sin(a) * squash.x).normalized())
	var smooth := segs >= 10
	var mid := (p0 + p1) * 0.5
	for k in segs:
		var k2 := (k + 1) % segs
		if smooth:
			for q: Array in [[ra[k], nr[k]], [ra[k2], nr[k2]], [rb[k2], nr[k2]], [ra[k], nr[k]], [rb[k2], nr[k2]], [rb[k], nr[k]]]:
				st.set_normal(q[1])
				st.add_vertex(q[0])
		else:
			_face(st, [ra[k], ra[k2], rb[k2], rb[k]], mid)
	if caps & 1:
		_face(st, ra, p1)
	if caps & 2:
		_face(st, rb, p0)


## A side profile, Vector2(z, y), extruded to w either side of x = cx.
static func slab(b: Dictionary, key: String, prof: Array, w: float, cx := 0.0) -> void:
	var st := _st(b, key)
	var poly := PackedVector2Array(prof)
	var idx := Geometry2D.triangulate_polygon(poly)
	for s: float in [-1.0, 1.0]:
		for k in idx.size():
			var p := poly[idx[k]]
			st.set_normal(Vector3(s, 0.0, 0.0))
			st.add_vertex(Vector3(cx + w * s, p.y, p.x))
	var flip := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	for k in poly.size():
		var a := poly[k]
		var c := poly[(k + 1) % poly.size()]
		var e := c - a
		var n2 := Vector2(e.y, -e.x).normalized() * flip
		var n := Vector3(0.0, n2.y, n2.x)
		var q: Array[Vector3] = [Vector3(cx - w, a.y, a.x), Vector3(cx + w, a.y, a.x), Vector3(cx + w, c.y, c.x), Vector3(cx - w, c.y, c.x)]
		for j: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.add_vertex(q[j])


## A length of accessory rail from z0 to z1: a strip with a tooth every centimetre.
## `at` is the middle of the strip's cross-section, `out` the way the teeth point.
static func rail(b: Dictionary, key: String, z0: float, z1: float, at: Vector2, out := Vector3.UP) -> void:
	var across := Vector3(out.y, -out.x, 0.0)
	var rot := Basis(across, out, Vector3.BACK)
	var zc := (z0 + z1) * 0.5
	var l := absf(z1 - z0)
	box(b, key, Vector3(at.x, at.y, zc), Vector3(0.016, 0.005, l), rot)
	var n := int(l / 0.01)
	for k in n:
		var z := minf(z0, z1) + 0.005 + float(k) * 0.01
		box(b, key, Vector3(at.x, at.y, z) + out * 0.004, Vector3(0.021, 0.004, 0.0055), rot)


static func finish(b: Dictionary, mats: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for key: String in b:
		(b[key] as SurfaceTool).commit(m)
		m.surface_set_material(m.get_surface_count() - 1, mats[key])
	return m


# ---------------------------------------------------------------- hands
static func arm(b: Dictionary, wrist: Vector3, elbow: Vector3) -> void:
	var d := (elbow - wrist).normalized()
	tube(b, "sleeve", wrist, elbow, 0.033, 0.05, 10, 3, Vector2(1.0, 0.9))
	tube(b, "glove", wrist - d * 0.025, wrist + d * 0.03, 0.036, 0.037, 10)
	tube(b, "dark", wrist + d * 0.03, wrist + d * 0.042, 0.038, 0.038, 10)


## The firing hand, wrapped round a pistol grip whose middle is g.
static func hand_grip(b: Dictionary, g: Vector3) -> void:
	var tilt := Basis(Vector3.RIGHT, -0.22)
	box(b, "glove", g + Vector3(0.014, 0.0, 0.016), Vector3(0.06, 0.088, 0.066), tilt)
	for k in 3:
		box(b, "glove", g + Vector3(-0.012, 0.012 - float(k) * 0.024, -0.03 - float(k) * 0.005), Vector3(0.05, 0.021, 0.026), tilt)
	box(b, "glove", g + Vector3(-0.027, 0.046, 0.004), Vector3(0.018, 0.02, 0.066), Basis(Vector3.RIGHT, 0.15))
	box(b, "glove", g + Vector3(0.027, 0.05, -0.04), Vector3(0.015, 0.017, 0.066), Basis(Vector3.RIGHT, 0.1))
	arm(b, g + Vector3(0.022, -0.03, 0.06), g + Vector3(0.12, -0.2, 0.4))


## The other hand, cupped under a handguard of half-width r whose underside is at h.
static func hand_support(b: Dictionary, h: Vector3, r: float) -> void:
	box(b, "glove", h + Vector3(0.0, -0.016, 0.0), Vector3(r * 2.0 + 0.026, 0.032, 0.096))
	for k in 4:
		box(b, "glove", h + Vector3(-(r + 0.011), 0.022, -0.036 + float(k) * 0.024), Vector3(0.02, 0.06, 0.021), Basis(Vector3.BACK, 0.18))
	box(b, "glove", h + Vector3(r + 0.01, 0.018, -0.02), Vector3(0.019, 0.05, 0.028), Basis(Vector3.BACK, -0.2))
	arm(b, h + Vector3(-0.02, -0.034, 0.05), h + Vector3(-0.3, -0.17, 0.42))


static func _trigger(b: Dictionary, z: float, y: float) -> void:
	box(b, "metal", Vector3(0.0, y - 0.03, z), Vector3(0.011, 0.004, 0.075))
	box(b, "metal", Vector3(0.0, y - 0.015, z - 0.037), Vector3(0.011, 0.032, 0.004), Basis(Vector3.RIGHT, 0.25))
	box(b, "dark", Vector3(0.0, y - 0.013, z + 0.004), Vector3(0.006, 0.024, 0.007), Basis(Vector3.RIGHT, -0.3))


# ---------------------------------------------------------------- the weapons
## M4A1: flat-top receiver, quad-rail handguard, red dot, PEQ box, collapsible stock.
static func m4(b: Dictionary) -> void:
	slab(b, "metal", [Vector2(-0.105, 0.004), Vector2(0.135, 0.004), Vector2(0.135, 0.038), Vector2(0.118, 0.052), Vector2(-0.105, 0.052)], 0.019)
	slab(b, "metal", [Vector2(-0.105, 0.006), Vector2(0.14, 0.006), Vector2(0.14, -0.012), Vector2(0.095, -0.034), Vector2(-0.02, -0.034),
		Vector2(-0.02, -0.052), Vector2(-0.078, -0.052), Vector2(-0.078, -0.034), Vector2(-0.105, -0.034)], 0.0165)
	# ejection port and its cover, forward assist, the bolt release, the charging handle
	box(b, "dark", Vector3(0.0195, 0.03, -0.03), Vector3(0.002, 0.017, 0.062))
	box(b, "metal", Vector3(0.021, 0.018, -0.03), Vector3(0.003, 0.006, 0.066))
	tube(b, "metal", Vector3(0.018, 0.032, 0.075), Vector3(0.03, 0.026, 0.1), 0.007, 0.008, 8)
	box(b, "metal", Vector3(-0.019, 0.012, -0.02), Vector3(0.004, 0.022, 0.012))
	box(b, "metal", Vector3(0.0, 0.046, 0.14), Vector3(0.034, 0.008, 0.014))
	_trigger(b, 0.038, -0.034)
	# grip, magazine
	slab(b, "poly", [Vector2(0.078, -0.03), Vector2(0.118, -0.03), Vector2(0.142, -0.125), Vector2(0.102, -0.132)], 0.0145)
	slab(b, "mag", [Vector2(-0.074, -0.045), Vector2(-0.024, -0.045), Vector2(-0.03, -0.11), Vector2(-0.046, -0.17), Vector2(-0.098, -0.158), Vector2(-0.083, -0.105)], 0.0115)
	box(b, "dark", Vector3(0.0, -0.166, -0.073), Vector3(0.027, 0.008, 0.056), Basis(Vector3.RIGHT, -0.23))
	# buffer tube and the stock that slides on it
	tube(b, "metal", Vector3(0, 0.024, 0.13), Vector3(0, 0.024, 0.31), 0.0145)
	tube(b, "metal", Vector3(0, 0.024, 0.13), Vector3(0, 0.024, 0.145), 0.019, 0.019, 8)
	slab(b, "poly", [Vector2(0.185, 0.045), Vector2(0.325, 0.045), Vector2(0.335, -0.08), Vector2(0.305, -0.085), Vector2(0.27, -0.012), Vector2(0.185, 0.002)], 0.0185)
	box(b, "dark", Vector3(0.0, -0.018, 0.336), Vector3(0.036, 0.13, 0.008))
	# barrel nut, handguard with four rails, gas block, barrel, flash hider
	tube(b, "metal", Vector3(0, 0.022, -0.1), Vector3(0, 0.022, -0.118), 0.027, 0.027, 12)
	tube(b, "metal", Vector3(0, 0.022, -0.118), Vector3(0, 0.022, -0.345), 0.0265, 0.0265, 8)
	rail(b, "metal", 0.115, -0.345, Vector2(0.0, 0.0545))
	rail(b, "metal", -0.13, -0.34, Vector2(0.0275, 0.022), Vector3.RIGHT)
	rail(b, "metal", -0.13, -0.34, Vector2(-0.0275, 0.022), Vector3.LEFT)
	rail(b, "metal", -0.13, -0.34, Vector2(0.0, -0.0055), Vector3.DOWN)
	tube(b, "barrel", Vector3(0, 0.022, -0.34), Vector3(0, 0.022, -0.465), 0.009)
	tube(b, "metal", Vector3(0, 0.022, -0.365), Vector3(0, 0.022, -0.39), 0.0135, 0.0135, 8)
	tube(b, "barrel", Vector3(0, 0.022, -0.465), Vector3(0, 0.022, -0.51), 0.0115)
	tube(b, "dark", Vector3(0, 0.022, -0.5105), Vector3(0, 0.022, -0.511), 0.005)
	# red dot on its mount, a folded rear sight, the laser box up front
	box(b, "metal", Vector3(0.0, 0.068, 0.03), Vector3(0.024, 0.014, 0.05))
	tube(b, "poly", Vector3(0, 0.094, 0.078), Vector3(0, 0.094, -0.018), 0.021, 0.021, 14, 0)
	tube(b, "poly", Vector3(0, 0.094, 0.078), Vector3(0, 0.094, 0.066), 0.0235, 0.0235, 14, 0)
	tube(b, "poly", Vector3(0, 0.094, -0.006), Vector3(0, 0.094, -0.018), 0.0235, 0.0235, 14, 0)
	tube(b, "metal", Vector3(0.012, 0.112, 0.03), Vector3(0.026, 0.118, 0.03), 0.007, 0.007, 8)
	box(b, "metal", Vector3(0.0, 0.066, 0.115), Vector3(0.022, 0.009, 0.034))
	box(b, "tan", Vector3(0.0, 0.074, -0.27), Vector3(0.05, 0.024, 0.075))
	tube(b, "lens", Vector3(0.013, 0.074, -0.308), Vector3(0.013, 0.074, -0.312), 0.007, 0.007, 8)
	tube(b, "dark", Vector3(-0.013, 0.074, -0.308), Vector3(-0.013, 0.074, -0.312), 0.006, 0.006, 8)
	hand_grip(b, Vector3(0.0, -0.08, 0.11))
	hand_support(b, Vector3(0.0, -0.012, -0.24), 0.027)


## M249: a deep receiver under a feed cover, the belt box hanging off the left, a long barrel
## under a heat shield, a folded bipod.
static func m249(b: Dictionary) -> void:
	slab(b, "metal", [Vector2(-0.17, -0.034), Vector2(-0.17, 0.044), Vector2(0.2, 0.044), Vector2(0.2, -0.01), Vector2(0.16, -0.034)], 0.027)
	slab(b, "metal", [Vector2(-0.15, 0.044), Vector2(0.11, 0.044), Vector2(0.1, 0.066), Vector2(-0.125, 0.07)], 0.0255)
	box(b, "dark", Vector3(0.0275, 0.018, -0.02), Vector3(0.002, 0.022, 0.07))
	tube(b, "metal", Vector3(0.027, 0.01, 0.07), Vector3(0.045, 0.01, 0.07), 0.006, 0.006, 8)
	box(b, "metal", Vector3(0.0, 0.074, -0.135), Vector3(0.03, 0.008, 0.02))
	_trigger(b, 0.075, -0.034)
	slab(b, "poly", [Vector2(0.105, -0.03), Vector2(0.146, -0.03), Vector2(0.172, -0.125), Vector2(0.13, -0.132)], 0.015)
	# the belt: out of the box, up the left side and into the tray
	box(b, "tan", Vector3(-0.018, -0.092, -0.035), Vector3(0.105, 0.105, 0.13))
	box(b, "dark", Vector3(-0.018, -0.037, -0.035), Vector3(0.108, 0.008, 0.134))
	for k in 6:
		tube(b, "brass", Vector3(-0.034 - float(k) * 0.001, -0.03 + float(k) * 0.014, -0.006), Vector3(-0.034 - float(k) * 0.001, -0.03 + float(k) * 0.014, -0.058), 0.0048, 0.0036, 6)
	# stock
	slab(b, "poly", [Vector2(0.2, 0.04), Vector2(0.415, 0.03), Vector2(0.425, -0.085), Vector2(0.395, -0.09), Vector2(0.33, -0.028), Vector2(0.2, -0.028)], 0.02)
	box(b, "dark", Vector3(0.0, -0.028, 0.425), Vector3(0.04, 0.125, 0.01))
	box(b, "metal", Vector3(0.0, 0.046, 0.3), Vector3(0.018, 0.006, 0.12))
	# handguard, gas tube, barrel, heat shield, carry handle, bipod, flash hider
	slab(b, "poly", [Vector2(-0.17, -0.044), Vector2(-0.385, -0.034), Vector2(-0.385, 0.002), Vector2(-0.17, 0.002)], 0.025)
	tube(b, "metal", Vector3(0, -0.004, -0.17), Vector3(0, -0.004, -0.44), 0.0085)
	tube(b, "barrel", Vector3(0, 0.022, -0.17), Vector3(0, 0.022, -0.565), 0.0115)
	tube(b, "barrel", Vector3(0, 0.022, -0.17), Vector3(0, 0.022, -0.23), 0.017)
	tube(b, "metal", Vector3(0, 0.022, -0.43), Vector3(0, 0.022, -0.455), 0.016, 0.016, 8)
	for k in 7:
		box(b, "metal", Vector3(0.0, 0.043, -0.245 - float(k) * 0.025), Vector3(0.032, 0.005, 0.016))
	box(b, "metal", Vector3(0.016, 0.036, -0.32), Vector3(0.003, 0.012, 0.17))
	box(b, "metal", Vector3(-0.016, 0.036, -0.32), Vector3(0.003, 0.012, 0.17))
	tube(b, "metal", Vector3(0.012, 0.03, -0.2), Vector3(0.03, 0.075, -0.2), 0.005, 0.005, 6)
	tube(b, "poly", Vector3(0.03, 0.075, -0.25), Vector3(0.03, 0.075, -0.15), 0.008, 0.008, 8)
	tube(b, "barrel", Vector3(0, 0.022, -0.565), Vector3(0, 0.022, -0.61), 0.0125, 0.016, 10)
	tube(b, "metal", Vector3(0.016, -0.014, -0.44), Vector3(0.03, -0.04, -0.2), 0.005, 0.005, 6)
	tube(b, "metal", Vector3(-0.016, -0.014, -0.44), Vector3(-0.03, -0.04, -0.2), 0.005, 0.005, 6)
	# iron sights: a notch at the back of the cover, a hooded post on the barrel
	box(b, "metal", Vector3(0.0, 0.075, 0.085), Vector3(0.034, 0.014, 0.028))
	box(b, "metal", Vector3(0.0085, 0.088, 0.085), Vector3(0.007, 0.014, 0.006))
	box(b, "metal", Vector3(-0.0085, 0.088, 0.085), Vector3(0.007, 0.014, 0.006))
	slab(b, "metal", [Vector2(-0.515, 0.03), Vector2(-0.49, 0.03), Vector2(-0.499, 0.094), Vector2(-0.506, 0.094)], 0.0022)
	box(b, "metal", Vector3(0.011, 0.064, -0.502), Vector3(0.003, 0.064, 0.02))
	box(b, "metal", Vector3(-0.011, 0.064, -0.502), Vector3(0.003, 0.064, 0.02))
	hand_grip(b, Vector3(0.0, -0.08, 0.138))
	hand_support(b, Vector3(0.0, -0.04, -0.29), 0.025)


## M870: a slab-sided receiver, barrel over the magazine tube, a ribbed pump, a full stock and
## six shells in a carrier on the left.
static func m870(b: Dictionary) -> void:
	slab(b, "metal", [Vector2(-0.115, -0.03), Vector2(-0.115, 0.032), Vector2(0.11, 0.032), Vector2(0.135, 0.01), Vector2(0.125, -0.03)], 0.019)
	box(b, "dark", Vector3(0.0195, 0.008, -0.03), Vector3(0.002, 0.02, 0.075))
	box(b, "dark", Vector3(0.0, -0.031, -0.04), Vector3(0.026, 0.003, 0.09))
	_trigger(b, 0.07, -0.03)
	box(b, "poly", Vector3(-0.0215, 0.004, 0.0), Vector3(0.005, 0.04, 0.15))
	for k in 6:
		tube(b, "shell", Vector3(-0.031, -0.02, -0.058 + float(k) * 0.023), Vector3(-0.031, 0.022, -0.058 + float(k) * 0.023), 0.0098, 0.0098, 8)
		tube(b, "brass", Vector3(-0.031, 0.022, -0.058 + float(k) * 0.023), Vector3(-0.031, 0.034, -0.058 + float(k) * 0.023), 0.0102, 0.0102, 8)
	# barrel, magazine tube and its cap, the clamp, a bead
	tube(b, "barrel", Vector3(0, 0.018, -0.115), Vector3(0, 0.018, -0.62), 0.0112)
	tube(b, "dark", Vector3(0, 0.018, -0.6205), Vector3(0, 0.018, -0.621), 0.0088)
	tube(b, "metal", Vector3(0, -0.011, -0.115), Vector3(0, -0.011, -0.54), 0.0118)
	tube(b, "metal", Vector3(0, -0.011, -0.54), Vector3(0, -0.011, -0.56), 0.013, 0.0105, 10)
	box(b, "metal", Vector3(0.0, 0.004, -0.5), Vector3(0.03, 0.05, 0.016))
	tube(b, "brass", Vector3(0, 0.029, -0.61), Vector3(0, 0.036, -0.61), 0.0028, 0.0028, 6)
	# the pump, ribbed
	tube(b, "poly", Vector3(0, -0.012, -0.2), Vector3(0, -0.012, -0.39), 0.023, 0.023, 12, 3, Vector2(1.0, 1.08))
	for k in 7:
		tube(b, "poly", Vector3(0, -0.012, -0.222 - float(k) * 0.024), Vector3(0, -0.012, -0.232 - float(k) * 0.024), 0.0255, 0.0255, 12, 3, Vector2(1.0, 1.08))
	box(b, "metal", Vector3(0.014, -0.004, -0.16), Vector3(0.003, 0.008, 0.1))
	# stock: wrist, comb, butt, recoil pad
	slab(b, "poly", [Vector2(0.11, 0.032), Vector2(0.19, 0.024), Vector2(0.41, 0.012), Vector2(0.42, -0.105), Vector2(0.395, -0.108),
		Vector2(0.24, -0.058), Vector2(0.185, -0.082), Vector2(0.14, -0.075), Vector2(0.125, -0.03)], 0.018)
	box(b, "dark", Vector3(0.0, -0.047, 0.427), Vector3(0.04, 0.125, 0.016))
	hand_grip(b, Vector3(0.0, -0.058, 0.17))
	hand_support(b, Vector3(0.0, -0.037, -0.3), 0.023)


## M320: a fat rifled tube that swings out of a short receiver, a leaf sight, a fold-down
## foregrip and a spindly stock.
static func m320(b: Dictionary) -> void:
	slab(b, "poly", [Vector2(-0.05, -0.036), Vector2(-0.05, 0.036), Vector2(0.1, 0.036), Vector2(0.125, 0.008), Vector2(0.11, -0.036)], 0.021)
	box(b, "metal", Vector3(0.0, 0.039, 0.02), Vector3(0.022, 0.006, 0.13))
	tube(b, "metal", Vector3(0.021, 0.0, 0.04), Vector3(0.03, 0.0, 0.04), 0.008, 0.008, 8)
	_trigger(b, 0.06, -0.036)
	slab(b, "poly", [Vector2(0.06, -0.032), Vector2(0.1, -0.032), Vector2(0.122, -0.128), Vector2(0.082, -0.135)], 0.0145)
	tube(b, "barrel", Vector3(0, 0.0, -0.045), Vector3(0, 0.0, -0.275), 0.0265, 0.0265, 14)
	tube(b, "metal", Vector3(0, 0.0, -0.045), Vector3(0, 0.0, -0.075), 0.029, 0.029, 14)
	tube(b, "metal", Vector3(0, 0.0, -0.255), Vector3(0, 0.0, -0.28), 0.0285, 0.0285, 14)
	tube(b, "dark", Vector3(0, 0.0, -0.2805), Vector3(0, 0.0, -0.281), 0.0205, 0.0205, 14)
	for k in 4:
		tube(b, "metal", Vector3(0, 0.0, -0.11 - float(k) * 0.035), Vector3(0, 0.0, -0.118 - float(k) * 0.035), 0.0275, 0.0275, 14)
	# the leaf sight: two uprights and the range bars between them
	box(b, "metal", Vector3(0.0, 0.031, -0.1), Vector3(0.03, 0.01, 0.03))
	box(b, "metal", Vector3(0.0105, 0.066, -0.1), Vector3(0.003, 0.064, 0.004))
	box(b, "metal", Vector3(-0.0105, 0.066, -0.1), Vector3(0.003, 0.064, 0.004))
	for k in 4:
		box(b, "metal", Vector3(0.0, 0.05 + float(k) * 0.015, -0.1), Vector3(0.02, 0.0025, 0.004))
	# foregrip, stock
	slab(b, "poly", [Vector2(-0.155, -0.026), Vector2(-0.118, -0.026), Vector2(-0.112, -0.115), Vector2(-0.15, -0.118)], 0.0135)
	tube(b, "metal", Vector3(0.012, 0.01, 0.12), Vector3(0.012, 0.01, 0.315), 0.0065, 0.0065, 8)
	tube(b, "metal", Vector3(-0.012, 0.01, 0.12), Vector3(-0.012, 0.01, 0.315), 0.0065, 0.0065, 8)
	box(b, "poly", Vector3(0.0, -0.02, 0.322), Vector3(0.036, 0.11, 0.02))
	hand_grip(b, Vector3(0.0, -0.085, 0.09))
	box(b, "glove", Vector3(-0.004, -0.075, -0.132), Vector3(0.06, 0.08, 0.064))
	box(b, "glove", Vector3(0.026, -0.03, -0.14), Vector3(0.018, 0.022, 0.05))
	arm(b, Vector3(-0.03, -0.095, -0.09), Vector3(-0.31, -0.2, 0.3))


## The designator: a squat housing with a big receiving lens, the laser's own small aperture
## beside it, an eyepiece, and a hand on either side.
static func laser(b: Dictionary) -> void:
	slab(b, "tan", [Vector2(-0.085, -0.042), Vector2(-0.085, 0.03), Vector2(-0.055, 0.046), Vector2(0.07, 0.046), Vector2(0.092, 0.022), Vector2(0.092, -0.042)], 0.088)
	slab(b, "poly", [Vector2(-0.06, 0.046), Vector2(0.05, 0.046), Vector2(0.04, 0.058), Vector2(-0.05, 0.058)], 0.03)
	rail(b, "metal", -0.045, 0.035, Vector2(0.0, 0.0605))
	tube(b, "poly", Vector3(-0.04, 0.0, -0.085), Vector3(-0.04, 0.0, -0.135), 0.034, 0.036, 14)
	tube(b, "lens", Vector3(-0.04, 0.0, -0.1355), Vector3(-0.04, 0.0, -0.136), 0.03, 0.03, 14)
	tube(b, "poly", Vector3(0.048, 0.008, -0.085), Vector3(0.048, 0.008, -0.12), 0.019, 0.019, 12)
	tube(b, "hot", Vector3(0.048, 0.008, -0.1205), Vector3(0.048, 0.008, -0.121), 0.012, 0.012, 12)
	tube(b, "poly", Vector3(-0.04, 0.0, 0.092), Vector3(-0.04, 0.0, 0.125), 0.017, 0.02, 12)
	tube(b, "dark", Vector3(-0.04, 0.0, 0.1255), Vector3(-0.04, 0.0, 0.126), 0.014, 0.014, 12)
	tube(b, "metal", Vector3(0.07, 0.046, 0.05), Vector3(0.07, 0.12, 0.05), 0.004, 0.003, 6)
	for k in 3:
		box(b, "dark", Vector3(0.03 + float(k) * 0.018, 0.048, 0.02), Vector3(0.011, 0.005, 0.011))
	box(b, "glove", Vector3(0.1, -0.005, 0.0), Vector3(0.03, 0.085, 0.1))
	box(b, "glove", Vector3(-0.1, -0.005, 0.0), Vector3(0.03, 0.085, 0.1))
	for k in 4:
		box(b, "glove", Vector3(0.07, 0.052, -0.036 + float(k) * 0.024), Vector3(0.05, 0.018, 0.02))
		box(b, "glove", Vector3(-0.07, 0.052, -0.036 + float(k) * 0.024), Vector3(0.05, 0.018, 0.02))
	arm(b, Vector3(0.105, -0.04, 0.05), Vector3(0.2, -0.24, 0.36))
	arm(b, Vector3(-0.105, -0.04, 0.05), Vector3(-0.2, -0.24, 0.36))


static func build(id: String, mats: Dictionary) -> ArrayMesh:
	var b := {}
	match id:
		"m4":
			m4(b)
		"m249":
			m249(b)
		"m870":
			m870(b)
		"m320":
			m320(b)
		_:
			laser(b)
	return finish(b, mats)
