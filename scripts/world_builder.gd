extends RefCounted
## Procedurally builds each area of operations (AO). Every AO is a refuge at the origin with
## corridors radiating out of it; the horde walks straight radial lines down those corridors,
## so buildings, water and terrain are always kept clear of them.
##   city    - gridded city, stadium refuge, eight avenues
##   desert  - FOB in a mountain valley, open sand, a mud-brick village, a highway
##   port    - container terminal and hospital ship, sea to the south, attacks from the land only
##   river   - island prison, four bridges as the only way in
##   arctic  - polar research station on the ice, mountains, blowing snow

const MeshKit = preload("res://scripts/mesh_kit.gd")

# Variants reuse a base AO's builder ("base") with their own approaches ("lay": ["a", deg, half
# width] avenues and ["w", deg, half angle] open wedges) and their own tuning ("tune", merged
# into the world info). "paths" is how many ways in there are; the title screen groups AOs by it.
# The list is in title-screen order: by category, then threat.
const AOS := [
	{"id": "heaven", "name": "FOR GOD, FOR HEAVEN", "refuge": "FIREBASE GABRIEL", "kind": "HIGHLANDS", "threat": 5, "paths": 1,
		"approaches": "One valley. All of them.", "terrain": "Forested hills, real terrain",
		"desc": "Forested hills and one way in. The entire horde comes down a single valley.",
		"brief": "Firebase Gabriel holds the mouth of the valley. Everything in it is coming for us. For God, for heaven."},
	{"id": "needle", "base": "city", "builder": "_needle", "name": "AO NEEDLE", "refuge": "MERIDIAN TOWER", "kind": "URBAN", "threat": 3, "paths": 1,
		"lay": [["a", 90.0, 34.0]], "tune": {"horde_mult": 1.2},
		"approaches": "One boulevard", "terrain": "A canyon of glass towers, an elevated railway",
		"desc": "Downtown. One boulevard between walls of glass, and the refuge is a skyscraper at the end of it.",
		"brief": "The towers came down across every street but one. Meridian Tower is at the end of the boulevard, and so are they."},
	{"id": "chute", "base": "desert", "builder": "_chute", "name": "AO CHUTE", "refuge": "FORT CHUTE", "kind": "DESERT", "threat": 3, "paths": 1,
		"lay": [["w", 0.0, 9.0]], "tune": {"horde_mult": 1.2},
		"approaches": "One canyon", "terrain": "Canyon walls, mesas, a dry riverbed",
		"desc": "Canyon country. A dry riverbed between walls of rock is the only way through, and an old fort sits at its mouth.",
		"brief": "Fort Chute has held the mouth of this canyon for four hundred years. Nothing else gets through the rock."},
	{"id": "pincer", "base": "desert", "builder": "_pincer", "name": "AO PINCER", "refuge": "DELTA REFINERY", "kind": "DESERT", "threat": 2, "paths": 2,
		"lay": [["w", 60.0, 16.0], ["w", 300.0, 16.0]],
		"approaches": "2 sand wedges", "terrain": "A refinery, an oilfield, wells still burning",
		"desc": "An oil refinery out in the desert, the flare stacks still lit. Two arms of sand close on it from either side.",
		"brief": "Delta Refinery is a hundred thousand tonnes of fuel with people living in it. Mind where you put the big ones."},
	{"id": "twingates", "base": "arctic", "builder": "_twingates", "name": "AO TWIN GATES", "refuge": "HALDEN PASS", "kind": "ARCTIC", "threat": 2, "paths": 2,
		"lay": [["a", 20.0, 26.0], ["a", 200.0, 26.0]],
		"approaches": "One road, both ends", "terrain": "A mountain pass walled in by ridges",
		"desc": "A mountain pass with one road through it and a gate at each end of the station. They come from both.",
		"brief": "Halden Pass: two gates, one road, rock on both sides. Everything on that road is theirs."},
	{"id": "saltflats", "base": "desert", "builder": "_saltflats", "name": "AO SALT FLATS", "refuge": "HELIOS ONE", "kind": "DESERT", "threat": 3, "paths": 3,
		"lay": [["w", 30.0, 20.0], ["w", 150.0, 20.0], ["w", 270.0, 20.0]],
		"approaches": "3 broad wedges", "terrain": "A white salt pan, mirror fields, brine ponds",
		"desc": "A solar tower on a dead-flat salt pan, rings of mirrors all round it. Nowhere on the flats for them to hide.",
		"brief": "Helios One still has power, which is why everyone is there. Three ways in across the salt, all of them wide open."},
	{"id": "river", "name": "AO GALLOWS", "refuge": "BLACKWATER PRISON", "kind": "RIVERINE", "threat": 3, "paths": 4,
		"approaches": "4 bridges", "terrain": "River island, towns on both banks",
		"desc": "An island prison in a wide river. Four bridges, and every one is a killing ground.",
		"brief": "Blackwater is the only dry ground for miles. They're coming over the bridges."},
	{"id": "oldtown", "base": "city", "builder": "_oldtown", "name": "AO OLD TOWN", "refuge": "THE CITADEL", "kind": "URBAN", "threat": 2, "paths": 4,
		"lay": [["a", 0.0, 18.0], ["a", 90.0, 18.0], ["a", 180.0, 18.0], ["a", 270.0, 18.0]],
		"approaches": "4 gates", "terrain": "A walled old town, orchards and farms outside",
		"desc": "A walled medieval town with a citadel in the middle. Four gates, four streets, one from each point of the compass.",
		"brief": "The old town wall is holding everywhere but the gates. Four streets from the gates to the citadel: keep them clear."},
	{"id": "isles", "base": "river", "builder": "_isles", "water": "lake", "name": "AO CAUSEWAY", "refuge": "FORT SOLACE", "kind": "LAKE", "threat": 3, "paths": 5,
		"lay": [["a", 18.0, 9.0], ["a", 90.0, 9.0], ["a", 162.0, 9.0], ["a", 234.0, 9.0], ["a", 306.0, 9.0]],
		"approaches": "5 bridges", "terrain": "An island fort in a lake, a town at every bridgehead",
		"desc": "A fort on an island in the middle of a lake. Five long bridges are the only way over, and they are crossing all of them.",
		"brief": "Fort Solace is dry ground with water all round it. Five bridges, a third of a mile each. Make them pay for every yard."},
	{"id": "desert", "name": "AO ANVIL", "refuge": "FOB ANVIL", "kind": "DESERT", "threat": 2, "paths": 6,
		"approaches": "Highway, 4 broad sand wedges", "terrain": "Open desert, mud-brick village, mountains",
		"desc": "A firebase in a mountain valley. They come across the open sand in broad waves.",
		"brief": "FOB Anvil has two hundred souls behind the HESCO. The whole valley is crawling."},
	{"id": "sprawl", "base": "city", "builder": "_sprawl", "name": "AO SPRAWL", "refuge": "NORTHGATE MALL", "kind": "URBAN", "threat": 3, "paths": 6,
		"lay": [["a", 30.0, 16.0], ["a", 90.0, 16.0], ["a", 150.0, 16.0], ["a", 210.0, 16.0], ["a", 270.0, 16.0], ["a", 330.0, 16.0]],
		"approaches": "6 roads", "terrain": "Suburbs, car parks, a ring road on stilts",
		"desc": "The suburbs. A shopping mall in a sea of parked cars, houses to the horizon, six roads in.",
		"brief": "Northgate Mall: a wall of lorries, two thousand cars and everyone from the estates inside. Six roads lead to it."},
	{"id": "port", "name": "AO TRIDENT", "refuge": "PORT TERMINAL", "kind": "COASTAL", "threat": 3, "paths": 7,
		"approaches": "5 roads and 2 yard lanes, landward only", "terrain": "Container yards, cranes, sea",
		"desc": "A container port. A hospital ship at the quay and the sea at your back.",
		"brief": "The hospital ship can't sail until it's loaded. Hold the terminal and the quay."},
	{"id": "arctic", "name": "AO FROSTBITE", "refuge": "KEPLER STATION", "kind": "ARCTIC", "threat": 3, "paths": 7,
		"approaches": "Skiway, 5 ice fields", "terrain": "Ice sheet, frozen lake, mountains",
		"desc": "A polar station on the ice. Nothing out here is warm except them.",
		"brief": "Kepler Station is all that's left on the ice. Nothing out there is warm except them."},
	{"id": "city", "name": "AO HOMEFIELD", "refuge": "STADIUM", "kind": "URBAN", "threat": 2, "paths": 10,
		"approaches": "8 avenues, 2 city parks", "terrain": "Dense city grid, farmland beyond",
		"desc": "A gridded city. Eight avenues funnel the horde into the last stadium.",
		"brief": "The stadium is the last safe zone in the city. Anything outside the wall is hostile."},
	{"id": "starfall", "base": "arctic", "builder": "_starfall", "name": "AO STARFALL", "refuge": "TYCHO OBSERVATORY", "kind": "ARCTIC", "threat": 4, "paths": 12,
		"lay": [["a", 0.0, 14.0], ["a", 45.0, 14.0], ["a", 90.0, 14.0], ["a", 135.0, 14.0], ["a", 180.0, 14.0], ["a", 225.0, 14.0], ["a", 270.0, 14.0], ["a", 315.0, 14.0],
			["w", 22.5, 8.0], ["w", 112.5, 8.0], ["w", 202.5, 8.0], ["w", 292.5, 8.0]], "tune": {"horde_mult": 1.3},
		"approaches": "8 ice roads, 4 ice fields", "terrain": "An impact crater on the ice sheet",
		"desc": "An observatory on the floor of an impact crater. The rim has a gap for every road, and they use all of them.",
		"brief": "Tycho sits in the bottom of the crater. Every gap in the rim has a road through it, and every road is moving."},
	{"id": "gridlock", "base": "city", "builder": "_gridlock", "name": "AO GRIDLOCK", "refuge": "GRAND CENTRAL", "kind": "URBAN", "threat": 4, "paths": 12,
		"lay": [["a", 0.0, 14.0], ["a", 30.0, 12.0], ["a", 60.0, 12.0], ["a", 90.0, 14.0], ["a", 120.0, 12.0], ["a", 150.0, 12.0],
			["a", 180.0, 14.0], ["a", 210.0, 12.0], ["a", 240.0, 12.0], ["a", 270.0, 14.0], ["a", 300.0, 12.0], ["a", 330.0, 12.0]], "tune": {"horde_mult": 1.3},
		"approaches": "12 streets", "terrain": "Downtown, rail viaducts, stopped trains",
		"desc": "The middle of the city, at rush hour for ever. Twelve streets into the terminus, every one of them jammed.",
		"brief": "Grand Central is the last station on every line. Twelve streets into it and all twelve are moving."},
	{"id": "theopen", "base": "desert", "builder": "_theopen", "name": "AO THE OPEN", "refuge": "THE ZIGGURAT", "kind": "DESERT", "threat": 4, "paths": 10,
		"lay": [["w", 0.0, 12.0], ["w", 36.0, 12.0], ["w", 72.0, 12.0], ["w", 108.0, 12.0], ["w", 144.0, 12.0],
			["w", 180.0, 12.0], ["w", 216.0, 12.0], ["w", 252.0, 12.0], ["w", 288.0, 12.0], ["w", 324.0, 12.0]], "tune": {"horde_mult": 1.3},
		"approaches": "10 sand wedges", "terrain": "Dunes, a stepped pyramid, broken colonnades",
		"desc": "A ruin in the open desert, a dig camp on its terraces. They come over the dunes from every side.",
		"brief": "The Ziggurat is the only thing standing for fifty kilometres. They are coming from everywhere."},
	{"id": "sott", "base": "desert", "name": "SMOKE OF THEIR TORMENT", "refuge": "THE LAST LIGHT", "kind": "CHALLENGE", "threat": 5, "paths": 1, "challenge": true,
		"lay": [["w", 0.0, 35.0]], "torment": true,
		"tune": {"horde_mult": 4.0, "mega_from": 999, "haze_heat": 0.34, "haze_dist": 8000.0,
			"sun": Vector3(-0.8, 0.22, 0.4), "sky": Vector3(0.42, 0.24, 0.18), "tv_fog": 5000.0},
		"approaches": "One front, horizon to horizon", "terrain": "A burnt plain under smoke",
		"desc": "Every wave rolls in from the horizon as one tide of the dead, three bosses in it, at blood-moon pace. Hold as long as you can.",
		"brief": "There is no rescue coming. Hold the last light as long as you can."},
	{"id": "sott_iron", "base": "desert", "name": "SOTT  //  IRON TORMENT", "refuge": "THE LAST LIGHT", "kind": "CHALLENGE", "threat": 5, "paths": 1, "challenge": true,
		"lay": [["w", 0.0, 35.0]], "torment": true, "iron": true,
		"tune": {"horde_mult": 4.0, "mega_from": 999, "haze_heat": 0.34, "haze_dist": 8000.0,
			"sun": Vector3(-0.8, 0.22, 0.4), "sky": Vector3(0.42, 0.24, 0.18), "tv_fog": 5000.0},
		"approaches": "One front, horizon to horizon", "terrain": "A burnt plain under smoke",
		"desc": "Smoke of Their Torment with nothing but a GAU-8. Earn and buy everything else wave by wave. Nothing comes in with you and nothing leaves but XP.",
		"brief": "One gun, no upgrades, no career. Everything you buy dies with the sortie."},
	# Built for FPS mode: small, close, with ground you can fight from. Deploying on one puts you on foot.
	{"id": "gauntlet", "base": "city", "builder": "_fpstown", "name": "AO GAUNTLET", "refuge": "CHECKPOINT ZULU", "kind": "ON FOOT", "threat": 3, "paths": 1, "fps": true,
		"lay": [["a", 0.0, 12.0]], "tune": {"fps": true, "horde_mult": 0.3, "spawn_r": Vector2(330.0, 620.0), "mega_from": 999},
		"approaches": "One street", "terrain": "A street canyon, barricades, a checkpoint",
		"desc": "One long street between high walls and a checkpoint at the end of it. Nowhere to go but back.",
		"brief": "Checkpoint Zulu is the cork in the bottle. One street, and all of them are on it."},
	{"id": "crossfire", "base": "city", "builder": "_fpstown", "name": "AO CROSSFIRE", "refuge": "CHECKPOINT YANKEE", "kind": "ON FOOT", "threat": 4, "paths": 3, "fps": true,
		"lay": [["a", 0.0, 10.0], ["a", 90.0, 10.0], ["a", 180.0, 10.0]], "tune": {"fps": true, "horde_mult": 0.36, "spawn_r": Vector2(280.0, 520.0), "mega_from": 999},
		"approaches": "3 streets", "terrain": "A junction in the old quarter",
		"desc": "A checkpoint on a junction. Three streets, and you can only watch one at a time.",
		"brief": "Checkpoint Yankee sits on the junction. Three streets in: keep moving between them."},
	{"id": "trenchline", "base": "desert", "builder": "_fpsline", "name": "AO TRENCHLINE", "refuge": "OUTPOST XRAY", "kind": "ON FOOT", "threat": 4, "paths": 1, "fps": true,
		"lay": [["w", 0.0, 17.0]], "tune": {"fps": true, "horde_mult": 0.42, "spawn_r": Vector2(420.0, 760.0), "mega_from": 999},
		"approaches": "One open front", "terrain": "Open ground, three lines of HESCO, bunkers",
		"desc": "Open ground in front of an outpost, and three lines to fall back through. Take the truck.",
		"brief": "Outpost Xray has three lines out front. Hold the first as long as you can, then fall back."},
]
const PITCH := 70.0
const STREET := 14.0

var ao := "city"
# which water the AO has ("port", "river", "lake"): the base AO's unless its spec says otherwise
var water := ""
var corridors: Array = []
var lock_corridors := false
var bodies: Array[RID] = []
var survivor_spots: Array = []
var defender_spots: Array[Vector3] = []
var rng := RandomNumberGenerator.new()
var root: Node3D
var space: RID
var mat_world: ShaderMaterial
var st: SurfaceTool
var tree_xf: Array[Transform3D] = []
var trunk_xf: Array[Transform3D] = []
var car_xf: Array[Transform3D] = []
var car_cd: Array[Color] = []
var bus_xf: Array[Transform3D] = []
var bus_cd: Array[Color] = []
var lorry_xf: Array[Transform3D] = []
var lorry_cd: Array[Color] = []
var lamp_xf: Array[Transform3D] = []
# things that keep burning (wrecks, barrel fires, rooftop campfires): main keeps the flames going
var fires: Array[Vector3] = []
# lots kept clear of the procedural blocks: landmarks and the airstrip
var reserved: Array[Rect2] = []
var info := {}


static func ao_info(id: String) -> Dictionary:
	for a in AOS:
		if a["id"] == id:
			return a
	return AOS[0]


## The AO whose builder, story and weather an AO uses.
static func base_of(id: String) -> String:
	return String(ao_info(id).get("base", id))


func build(parent: Node3D, id: String) -> Dictionary:
	root = parent
	var spec := ao_info(id)
	ao = base_of(id)
	water = String(spec.get("water", ao if not spec.has("builder") else ""))
	rng.seed = 7741 + hash(id)
	space = parent.get_world_3d().space
	mat_world = ShaderMaterial.new()
	mat_world.shader = load("res://shaders/world.gdshader")
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	info = {
		"wall_r": 58.0, "arrive": Vector2(60.0, 84.0), "attract": Vector3(260, 0, 30),
		"haze_heat": 0.30, "haze_dist": 11000.0, "ground": 0, "refuge_h": 24.0,
		"horde_mult": 1.0, "mega_from": 4, "garrison": 1.0,
		# daylight colour camera: sun direction, horizon haze colour, haze distance
		"sun": Vector3(-0.45, 0.78, 0.43), "sky": Vector3(0.66, 0.74, 0.84), "tv_fog": 7000.0,
	}
	MeshKit.tag = MeshKit.TAG_AUTO
	# a variant lays its own approaches first, and the base builder's are ignored
	if spec.has("lay"):
		for l in spec["lay"]:
			if String(l[0]) == "a":
				_avenue(float(l[1]), float(l[2]))
			else:
				_wedge(float(l[1]), float(l[2]))
		lock_corridors = true
	match String(spec.get("builder", ao)):
		"_needle":
			_needle()
		"_oldtown":
			_oldtown()
		"_sprawl":
			_sprawl()
		"_gridlock":
			_gridlock()
		"_chute":
			_chute()
		"_pincer":
			_pincer()
		"_saltflats":
			_saltflats()
		"_theopen":
			_theopen()
		"_twingates":
			_twingates()
		"_starfall":
			_starfall()
		"_isles":
			_isles()
		"_fpstown":
			_fpstown()
		"_fpsline":
			_fpsline()
		"desert":
			_desert()
		"port":
			_port()
		"river":
			_river()
		"arctic":
			_arctic()
		"heaven":
			_heaven()
		_:
			_city()
	lock_corridors = false
	if spec.has("tune"):
		info.merge(spec["tune"], true)
	if spec.get("torment", false):
		_torment()
	_ground(int(info["ground"]))
	MeshKit.tag = MeshKit.TAG_AUTO
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_world
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

	if not tree_xf.is_empty():
		var tree := SphereMesh.new()
		tree.radius = 1.0
		tree.height = 2.0
		tree.radial_segments = 12
		tree.rings = 6
		_static_multimesh(tree, tree_xf, "res://shaders/tree.gdshader")
	if not trunk_xf.is_empty():
		_static_multimesh(MeshKit.trunk(), trunk_xf, "res://shaders/world.gdshader")
	if not car_xf.is_empty():
		_static_multimesh(MeshKit.car(), car_xf, "res://shaders/car.gdshader", car_cd)
	if not bus_xf.is_empty():
		_static_multimesh(MeshKit.bus(false), bus_xf, "res://shaders/car.gdshader", bus_cd)
	if not lorry_xf.is_empty():
		_static_multimesh(MeshKit.bus(true), lorry_xf, "res://shaders/car.gdshader", lorry_cd)
	if not lamp_xf.is_empty():
		_static_multimesh(MeshKit.streetlight(), lamp_xf, "res://shaders/lamp.gdshader")
		# and the pool of light each one throws on the road
		var pool := PlaneMesh.new()
		pool.size = Vector2(24, 24)
		pool.center_offset = Vector3(0, 0.22, -2.3)
		_static_multimesh(pool, lamp_xf, "res://shaders/lamp_pool.gdshader")

	var a := ao_info(id)
	info.merge({
		"id": id, "base": ao, "builder": String(a.get("builder", "")), "name": a["name"], "refuge": a["refuge"], "brief": a["brief"],
		"torment": bool(a.get("torment", false)), "iron": bool(a.get("iron", false)),
		"corridors": corridors, "bodies": bodies,
		"survivor_spots": survivor_spots, "defender_spots": defender_spots,
		"fires": fires, "landmarks": landmarks,
	}, true)
	return info


# --------------------------------------------------------------- corridors
func _avenue(deg: float, hw: float) -> Dictionary:
	var c := {"type": 0, "ang": deg_to_rad(deg), "hw": hw, "rmin": 0.0, "rmax": 100000.0}
	if not lock_corridors:
		corridors.append(c)
	return c


func _wedge(deg: float, half_deg: float) -> Dictionary:
	var c := {"type": 1, "ang": deg_to_rad(deg), "half": deg_to_rad(half_deg), "rmin": 0.0, "rmax": 100000.0}
	if not lock_corridors:
		corridors.append(c)
	return c


## Smoke of Their Torment: the plain the tide comes across is burnt, and still burning.
func _torment() -> void:
	MeshKit.tag = MeshKit.TAG_DIRT
	for k in 120:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(250.0, 3200.0)
		var s := rng.randf_range(0.8, 2.0)
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, 0.3, p.y)), Vector3(s, 0.6, s), Color(1.5, 0.0, 0.0, 1.0))
		fires.append(Vector3(p.x, 0.9, p.y))
	MeshKit.tag = MeshKit.TAG_AUTO


func blocked(p: Vector2, margin: float) -> bool:
	for c in corridors:
		var ang: float = c["ang"]
		var d := Vector2(cos(ang), sin(ang))
		if int(c["type"]) == 0:
			if p.dot(d) > 0.0 and absf(p.cross(d)) < float(c["hw"]) + margin:
				return true
		else:
			var r := p.length()
			if r > 60.0 and absf(angle_difference(ang, p.angle())) < float(c["half"]) + margin / maxf(r, 1.0):
				return true
	return false


func in_wedge(p: Vector2) -> bool:
	for c in corridors:
		if int(c["type"]) == 1 and absf(angle_difference(float(c["ang"]), p.angle())) < float(c["half"]) + 0.05:
			return true
	return false


# --------------------------------------------------------------- landmarks
# A few big buildings beside the approaches. They're nodes of their own with their own collision,
# so a mission can infest one and the player can bring it down.
const LANDMARK_NAMES := {
	"city": ["THE OLD HOSPITAL", "CENTRAL MALL", "THE HIGH SCHOOL", "THE PARKING GARAGE"],
	"desert": ["THE CEMENT WORKS", "THE PUMP STATION", "THE OLD MOSQUE"],
	"port": ["WAREHOUSE NINE", "THE COLD STORE", "THE CUSTOMS HOUSE"],
	"river": ["THE CANNERY", "THE COURTHOUSE", "THE OLD MILL"],
	"arctic": ["THE DRILL HANGAR", "THE FUEL DEPOT", "THE SEISMIC HUT"],
	"heaven": ["THE HUNTING LODGE", "THE SAWMILL", "THE RANGER STATION"],
}
var landmarks: Array = []


## Find sites for landmarks beside the approaches, between r0 and r1 from the refuge, and keep
## their lots clear (snap: on the city block grid).
func _plan_landmarks(n: int, r0: float, r1: float, snap: bool) -> Array[Vector2]:
	var sites: Array[Vector2] = []
	var tries := 0
	while sites.size() < n and tries < 600:
		tries += 1
		var c: Dictionary = corridors[rng.randi() % corridors.size()]
		var a: float = c["ang"]
		var r := rng.randf_range(maxf(r0, float(c["rmin"]) + 80.0), r1)
		var d := Vector2(cos(a), sin(a))
		var perp := Vector2(-d.y, d.x)
		var off := float(c["hw"]) + 38.0 if int(c["type"]) == 0 else r * tan(float(c["half"])) + 40.0
		var p := d * r + perp * off * (1.0 if rng.randf() < 0.5 else -1.0)
		if snap:
			p = (p / PITCH).floor() * PITCH + Vector2(PITCH * 0.5, PITCH * 0.5)
		if blocked(p, 30.0) or is_water(p) or is_water(p + Vector2(30, 30)) or is_water(p - Vector2(30, 30)) or _reserved_at(p):
			continue
		if terrain_noise != null and terrain_h(p) > 0.3:
			continue
		var crowded := false
		for s in sites:
			if s.distance_to(p) < 300.0:
				crowded = true
		if crowded:
			continue
		sites.append(p)
		reserved.append(Rect2(p - Vector2(PITCH, PITCH) * 0.5, Vector2(PITCH, PITCH)))
	return sites


func _build_landmark(p: Vector2, lname: String) -> void:
	var lst := SurfaceTool.new()
	lst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heat := rng.randf_range(0.33, 0.38)
	var size := Vector3(44.0, rng.randf_range(18.0, 28.0), 40.0)
	var tag := MeshKit.TAG_BUILDING
	match ao:
		"desert":
			size = Vector3(40.0, 10.0, 34.0)
			tag = MeshKit.TAG_MUD
		"port":
			size = Vector3(50.0, 15.0, 30.0)
			tag = MeshKit.TAG_STEEL
		"arctic":
			size = Vector3(40.0, 14.0, 30.0)
			tag = MeshKit.TAG_RED
		"heaven":
			size = Vector3(32.0, 10.0, 22.0)
			tag = MeshKit.TAG_TIMBER
		"river":
			size = Vector3(40.0, 16.0, 28.0)
	var yaw := 0.0 if ao in ["city", "river", "port"] else rng.randf() * TAU
	var b := Basis(Vector3.UP, yaw)
	var prev := MeshKit.tag
	MeshKit.tag = tag
	MeshKit.box(lst, Transform3D(b, Vector3(0, size.y * 0.5, 0)), size, Color(heat, 1.0, 1.0, 0.4))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	for e: Array in [[Vector3(0, 0, -size.z * 0.5 + 0.25), Vector3(size.x, 1.2, 0.5)], [Vector3(0, 0, size.z * 0.5 - 0.25), Vector3(size.x, 1.2, 0.5)],
			[Vector3(-size.x * 0.5 + 0.25, 0, 0), Vector3(0.5, 1.2, size.z)], [Vector3(size.x * 0.5 - 0.25, 0, 0), Vector3(0.5, 1.2, size.z)]]:
		MeshKit.box(lst, Transform3D(b, Vector3(0, size.y + 0.6, 0) + b * (e[0] as Vector3)), e[1], Color(heat, 1.0, 1.0, 1.0))
	MeshKit.tag = MeshKit.TAG_STEEL
	for k in 5:
		MeshKit.box(lst, Transform3D(b, Vector3(rng.randf_range(-size.x * 0.35, size.x * 0.35), size.y + 0.8, rng.randf_range(-size.z * 0.35, size.z * 0.35))), Vector3(3.0, 1.6, 3.0), Color(rng.randf_range(0.5, 0.75), 0.2, 0.4, 1.0))
	if ao == "heaven":
		MeshKit.tag = MeshKit.TAG_TIMBER
		MeshKit.gable(lst, Vector3.ZERO, size.x, size.z, size.y, 5.0, yaw, Color(heat - 0.03, 0.8, 0.6, 1.0))
	elif ao == "desert":
		MeshKit.tag = MeshKit.TAG_MUD
		MeshKit.dome(lst, Vector3(0, size.y, 0), 9.0, Color(heat, 0.4, 0.8, 1.0))
	MeshKit.tag = prev
	var mi := MeshInstance3D.new()
	mi.mesh = lst.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/world.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.position = Vector3(p.x, 0.0, p.y)
	# collision of its own, kept out of `bodies`: a mission may knock it down
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	var sh := PhysicsServer3D.box_shape_create()
	PhysicsServer3D.shape_set_data(sh, size * 0.5)
	PhysicsServer3D.body_add_shape(body, sh)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(b, Vector3(p.x, size.y * 0.5, p.y)))
	PhysicsServer3D.body_set_space(body, space)
	landmarks.append({"pos": Vector3(p.x, 0.0, p.y), "size": size, "yaw": yaw, "node": mi, "mat": mat, "body": body, "shape": sh, "name": lname, "alive": true})


func _landmarks(n: int, r0: float, r1: float, snap: bool) -> void:
	var names: Array = (LANDMARK_NAMES.get(ao, LANDMARK_NAMES["city"]) as Array).duplicate()
	var sites := _plan_landmarks(mini(n, names.size()), r0, r1, snap)
	for i in sites.size():
		_build_landmark(sites[i], String(names[i]))


# --------------------------------------------------------------- the airstrip
## The FARP the A-10 flies from in CAS mode: a runway out past the approaches, an apron with a
## hangar, fuel bowsers and bombs on trolleys, a tower and a windsock. Rearm and refuel happen
## anywhere on it once you've stopped.
func _airfield(center: Vector2, dir: Vector2, length := 1600.0, width := 45.0) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var apron := center - dir * (length * 0.5 - 140.0) + perp * (width * 0.5 + 75.0)
	# keep the blocks, trees and farms off it
	var corners: Array[Vector2] = []
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(center + dir * (length * 0.5 + 60.0) * s.x + perp * (width * 0.5 + 170.0) * s.y)
	var lo := corners[0]
	var hi := corners[0]
	for q in corners:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	reserved.append(Rect2(lo, hi - lo))
	info["airfield"] = {"center": Vector3(center.x, 0.0, center.y), "dir": Vector3(dir.x, 0.0, dir.y), "length": length, "width": width,
		"apron": Vector3(apron.x, 0.0, apron.y)}
	var asphalt := Color(0.4, 0.0, 0.6, 1.0)
	MeshKit.tag = MeshKit.TAG_ASPHALT
	_flat(center, Vector2(length * 0.5, width * 0.5), dir, 0.11, asphalt)
	_flat(apron, Vector2(110.0, 60.0), dir, 0.1, asphalt)
	# a taxiway from the apron to the runway
	var tw := (apron + center - dir * (length * 0.5 - 140.0)) * 0.5
	_flat(tw, Vector2(12.0, (width * 0.5 + 75.0) * 0.5 + 6.0), perp, 0.105, asphalt)
	# markings: centreline dashes, threshold piano keys, touchdown bars
	MeshKit.tag = MeshKit.TAG_WHITE
	var paint := Color(0.4, 0.0, 0.6, 1.0)
	var x := -length * 0.5 + 120.0
	while x < length * 0.5 - 120.0:
		_flat(center + dir * x, Vector2(9.0, 0.45), dir, 0.12, paint)
		x += 36.0
	for end: float in [-1.0, 1.0]:
		for k in 8:
			var lat := (float(k) - 3.5) * 4.6
			_flat(center + dir * (length * 0.5 - 30.0) * end + perp * lat, Vector2(15.0, 0.9), dir, 0.12, paint)
		for k in 3:
			for s: float in [-1.0, 1.0]:
				_flat(center + dir * (length * 0.5 - 150.0 - k * 60.0) * end + perp * 9.0 * s, Vector2(11.0, 1.6), dir, 0.12, paint)
	# edge lights, lamps that glow after dark
	MeshKit.tag = MeshKit.TAG_WHITE
	x = -length * 0.5
	while x <= length * 0.5:
		for s: float in [-1.0, 1.0]:
			var lp := center + dir * x + perp * (width * 0.5 + 2.0) * s
			MeshKit.box(st, Transform3D(Basis(), Vector3(lp.x, 0.35, lp.y)), Vector3(0.4, 0.7, 0.4), Color(1.12, 0.8, 0.0, 1.0))
		x += 60.0
	# the apron: a hangar, the tower, fuel bowsers, bombs on trolleys, tents, a windsock
	var yaw := -dir.angle()
	var b := Basis(Vector3.UP, yaw)
	var ap3 := Vector3(apron.x, 0.0, apron.y)
	MeshKit.tag = MeshKit.TAG_STEEL
	_solid(ap3 + b * Vector3(-40.0, 8.0, 40.0), Vector3(46.0, 16.0, 34.0), Color(0.37, 1.0, 1.0, 1.0), yaw)
	MeshKit.tag = MeshKit.TAG_DARK
	MeshKit.box(st, Transform3D(b, ap3 + b * Vector3(-40.0, 6.0, 22.9)), Vector3(36.0, 12.0, 0.3), Color(0.3, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_solid(ap3 + b * Vector3(55.0, 9.0, 45.0), Vector3(6.0, 18.0, 6.0), Color(0.38, 1.0, 1.0, 1.0), yaw)
	MeshKit.tag = MeshKit.TAG_GLASS
	MeshKit.box(st, Transform3D(b, ap3 + b * Vector3(55.0, 19.5, 45.0)), Vector3(8.0, 3.0, 8.0), Color(0.42, 1.0, 1.0, 0.4))
	MeshKit.tag = MeshKit.TAG_OLIVE
	for k in 6:
		MeshKit.box(st, Transform3D(b, ap3 + b * Vector3(-5.0 + k * 3.0, 0.5, 30.0)), Vector3(2.2, 1.0, 3.6), Color(0.3, 0.3, 0.5, 1.0))
	for k in 3:
		_big_vehicle(ap3 + b * Vector3(20.0 + k * 9.0, 0.0, 34.0), yaw, true)
	MeshKit.tag = MeshKit.TAG_TENT
	for k in 5:
		MeshKit.box(st, Transform3D(b, ap3 + b * Vector3(80.0 + (k % 3) * 9.0, 1.4, 20.0 + int(k / 3) * 10.0)), Vector3(6.0, 2.8, 8.0), Color(0.5, 0.0, 0.6, 1.0))
	var ws := ap3 + b * Vector3(95.0, 0.0, -50.0)
	MeshKit.tag = MeshKit.TAG_DARK
	MeshKit.box(st, Transform3D(Basis(), ws + Vector3.UP * 4.0), Vector3(0.2, 8.0, 0.2), Color(0.26, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_YELLOW
	MeshKit.box(st, Transform3D(b, ws + Vector3.UP * 7.6 + b * Vector3(1.5, 0.0, 0.0)), Vector3(3.0, 0.5, 0.5), Color(0.3, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	for k in 4:
		var lp := apron + perp * (-55.0 + k * 36.0) - dir * 62.0
		_lamp(lp, lp + dir * 10.0)


## How much of the forest terrain is left standing at p: zero on and around the airstrip.
func _airstrip_clear(p: Vector2) -> float:
	if not info.has("airfield"):
		return 1.0
	var af: Dictionary = info["airfield"]
	var c: Vector3 = af["center"]
	var d: Vector3 = af["dir"]
	var rel := Vector2(p.x - c.x, p.y - c.z)
	var along := absf(rel.dot(Vector2(d.x, d.z))) - float(af["length"]) * 0.5
	var lat := absf(rel.cross(Vector2(d.x, d.z))) - float(af["width"]) * 0.5 - 200.0
	return smoothstep(0.0, 160.0, maxf(along, lat))


## Must agree with water_mask() in ground.gdshader.
func is_water(p: Vector2) -> bool:
	match water:
		"lake":
			var lk: Vector2 = info.get("lake", Vector2.ZERO)
			var r := p.length()
			return r > lk.x and r < lk.y
		"port":
			return p.y > 40.0
		"river":
			var m := 25.0 * sin(p.x * 0.004)
			var island := (p.x / 230.0) * (p.x / 230.0) + (p.y / 160.0) * (p.y / 160.0) < 1.0
			return absf(p.y - m) < 270.0 and not island
	return false


# --------------------------------------------------------------- helpers
func _body(center: Vector3, size: Vector3, basis := Basis()) -> void:
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	var sh := PhysicsServer3D.box_shape_create()
	PhysicsServer3D.shape_set_data(sh, size * 0.5)
	PhysicsServer3D.body_add_shape(b, sh)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(basis, center))
	PhysicsServer3D.body_set_space(b, space)
	bodies.append(b)
	bodies.append(sh)


## A solid box with collision. `yaw` rotates it about the vertical.
func _solid(center: Vector3, size: Vector3, col: Color, yaw := 0.0, collide := true) -> void:
	var b := Basis(Vector3.UP, yaw)
	MeshKit.box(st, Transform3D(b, center), size, col)
	if collide:
		_body(center, size, b)


func _flat(c: Vector2, half: Vector2, axis: Vector2, y: float, col: Color) -> void:
	var u := axis * half.x
	var v := Vector2(-axis.y, axis.x) * half.y
	var p := [c - u - v, c + u - v, c + u + v, c - u + v]
	var q: Array[Vector3] = []
	for k in 4:
		q.append(Vector3(p[k].x, y, p[k].y))
	MeshKit.quad(st, q[0], q[1], q[2], q[3], Vector3.UP, col)


## A wall segment between two ground points.
func _wall(a: Vector2, b: Vector2, h: float, thick: float, col: Color, collide := true) -> void:
	var mid := (a + b) * 0.5
	var d := b - a
	_solid(Vector3(mid.x, h * 0.5, mid.y), Vector3(d.length(), h, thick), col, -d.angle(), collide)


func _ground(kind: int) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(17000, 17000)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ground.gdshader")
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("moat", info.get("lake", Vector2.ZERO))
	# a one-off AO on a base that has water of its own (a salt pan on the arctic ground, say) has none
	mat.set_shader_parameter("dry", water == "" and not info.has("lake"))
	mi.material_override = mat
	root.add_child(mi)

	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	var sh := PhysicsServer3D.world_boundary_shape_create()
	PhysicsServer3D.shape_set_data(sh, Plane(Vector3.UP, 0.0))
	PhysicsServer3D.body_add_shape(b, sh)
	PhysicsServer3D.body_set_space(b, space)
	bodies.append(b)
	bodies.append(sh)


## An abandoned car (pos.y is the old box centre height; the car sits on the ground under it).
## Some are burnt-out wrecks, a handful still burning, a few with a warm engine.
func _car(pos: Vector3, yaw: float, burnt_p := 0.12) -> void:
	car_xf.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(pos.x, pos.y - 0.72, pos.z)))
	car_cd.append(_wreck_state(Vector3(pos.x, 0.0, pos.z), burnt_p))


## A bus or a lorry, sitting on the ground at pos.
func _big_vehicle(pos: Vector3, yaw: float, lorry: bool, basis := Basis()) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw) * basis, pos)
	if lorry:
		lorry_xf.append(xf)
		lorry_cd.append(_wreck_state(pos, 0.2))
	else:
		bus_xf.append(xf)
		bus_cd.append(_wreck_state(pos, 0.2))


## (burnt out, still burning, paint seed, warm engine) for car.gdshader.
func _wreck_state(pos: Vector3, burnt_p: float) -> Color:
	var burnt := rng.randf() < burnt_p
	var burning := burnt and rng.randf() < 0.14
	if burning:
		fires.append(pos + Vector3.UP * 1.5)
	return Color(1.0 if burnt else 0.0, 1.0 if burning else 0.0, rng.randf(), 1.0 if rng.randf() < 0.14 else 0.0)


func _tree(p: Vector2, scale := 1.0) -> void:
	if _reserved_at(p):
		return
	var r := rng.randf_range(2.4, 5.5) * scale
	var cy := r + 1.5 * scale
	tree_xf.append(Transform3D(Basis().scaled(Vector3(r, r * rng.randf_range(0.8, 1.1), r)), Vector3(p.x, cy, p.y)))
	var th := cy - r * 0.5
	var tw := 0.7 + scale * 0.5
	trunk_xf.append(Transform3D(Basis().scaled(Vector3(tw, th, tw)), Vector3(p.x, 0.0, p.y)))


## A streetlight at p with its arm reaching toward `toward` (the middle of the road).
func _lamp(p: Vector2, toward: Vector2) -> void:
	var d := toward - p
	var yaw := atan2(-d.x, -d.y) if d.length() > 0.01 else 0.0
	lamp_xf.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0.0, p.y)))


func _static_multimesh(mesh: Mesh, xfs: Array[Transform3D], shader_path: String, customs: Array[Color] = []) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not customs.is_empty()
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if i < customs.size():
			mm.set_instance_custom_data(i, customs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load(shader_path)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Road surface down every avenue corridor between r0 and r1, skipping water.
func _avenue_roads(r0: float, r1: float, heat := 0.42) -> void:
	for c in corridors:
		if int(c["type"]) != 0:
			continue
		var a: float = c["ang"]
		var d := Vector2(cos(a), sin(a))
		var r := r0
		while r < r1:
			var seg := 40.0
			if not is_water(d * (r + seg * 0.5)):
				MeshKit.tag = MeshKit.TAG_SNOW if ao == "arctic" else MeshKit.TAG_ASPHALT
				_flat(d * (r + seg * 0.5), Vector2(seg * 0.5 + 0.5, float(c["hw"])), d, 0.08, Color(heat, 0.0, 0.7, 1.0))
				# painted centre line, dashed
				if ao != "arctic" and int(r / seg) % 2 == 0:
					MeshKit.tag = MeshKit.TAG_WHITE
					_flat(d * (r + seg * 0.5), Vector2(seg * 0.25, 0.18), d, 0.09, Color(heat, 0.0, 0.7, 1.0))
			r += seg
	MeshKit.tag = MeshKit.TAG_AUTO


## City blocks (streets + buildings) everywhere `in_district` allows.
func _district(in_district: Callable, clear_r: float, town := false) -> void:
	var asphalt := Color(0.39, 0.0, 0.7, 1.0)
	var bs := PITCH - STREET
	for bx in range(-19, 19):
		for bz in range(-19, 19):
			var sx := bx * PITCH
			var sz := bz * PITCH
			var center := Vector2(sx + PITCH * 0.5, sz + PITCH * 0.5)
			if not in_district.call(center):
				continue
			MeshKit.tag = MeshKit.TAG_ASPHALT
			_flat(Vector2(sx, sz + PITCH * 0.5), Vector2(PITCH * 0.5 + STREET * 0.5, STREET * 0.5), Vector2(0, 1), 0.06, asphalt)
			_flat(Vector2(sx + PITCH * 0.5, sz), Vector2(PITCH * 0.5 + STREET * 0.5, STREET * 0.5), Vector2(1, 0), 0.06, asphalt)
			var r := center.length()
			if r < clear_r or _reserved_at(center):
				continue
			# the block itself: kerbed pavement (or a garden, out in the suburbs)
			if not blocked(center, bs * 0.5):
				MeshKit.tag = MeshKit.TAG_GRASS if (town and rng.randf() < 0.5) else MeshKit.TAG_CONCRETE
				_flat(center, Vector2(bs * 0.5, bs * 0.5), Vector2(1, 0), 0.07, Color(0.34, 0.0, 0.6, 1.0))
			var x0 := sx + STREET * 0.5
			var z0 := sz + STREET * 0.5
			var div := 3 if town else (1 if r < 380.0 else (2 if r < 760.0 else 3))
			var lot := bs / div
			for i in div:
				for j in div:
					if rng.randf() < (0.06 if div == 1 else 0.16):
						continue
					var setback := 2.5 if div == 3 else 3.0
					var w := lot - setback * 2.0 - rng.randf_range(0.0, lot * 0.22)
					var dd := lot - setback * 2.0 - rng.randf_range(0.0, lot * 0.22)
					var cx := x0 + lot * (i + 0.5)
					var cz := z0 + lot * (j + 0.5)
					var hx := w * 0.5 + 2.0
					var hz := dd * 0.5 + 2.0
					var ok := true
					for corner in [Vector2(cx - hx, cz - hz), Vector2(cx + hx, cz - hz), Vector2(cx + hx, cz + hz), Vector2(cx - hx, cz + hz), Vector2(cx, cz)]:
						if blocked(corner, 3.0) or not in_district.call(corner):
							ok = false
							break
					if not ok:
						continue
					var h: float
					if div == 1:
						h = rng.randf_range(14.0, 34.0) * clampf(1.5 - r / 800.0, 0.7, 1.4)
						if rng.randf() < 0.22:
							h *= 1.7
					elif div == 2:
						h = rng.randf_range(7.0, 18.0)
					else:
						h = rng.randf_range(4.5, 8.0)
					var heat := rng.randf_range(0.31, 0.39) if div < 3 else rng.randf_range(0.3, 0.36)
					# the street sides of this lot, for shopfront awnings and balconies
					var faces: Array[Vector2] = []
					if i == 0:
						faces.append(Vector2.LEFT)
					if i == div - 1:
						faces.append(Vector2.RIGHT)
					if j == 0:
						faces.append(Vector2.UP)
					if j == div - 1:
						faces.append(Vector2.DOWN)
					if div < 3:
						# a few blocks have already burnt out: lower, gutted, rubble round the foot
						var burnt := rng.randf() < 0.07
						if burnt:
							h *= rng.randf_range(0.45, 0.8)
							heat = rng.randf_range(0.26, 0.3)
							MeshKit.tag = MeshKit.TAG_BURNT
						else:
							MeshKit.tag = MeshKit.TAG_GLASS if (div == 1 and h > 38.0 and rng.randf() < 0.7) else MeshKit.TAG_BUILDING
						_solid(Vector3(cx, h * 0.5, cz), Vector3(w, h, dd), Color(heat, 1.0, 1.0, 0.35))
						_rooftop(Vector2(cx, cz), w, dd, h, heat, r, burnt, div)
						if burnt:
							_rubble(Vector2(cx, cz), w, dd)
						elif not faces.is_empty():
							_street_face(Vector2(cx, cz), w, dd, h, faces[rng.randi() % faces.size()], r, div)
					else:
						# a house: walls, a pitched roof, a chimney now and then, a car in the drive
						MeshKit.tag = MeshKit.TAG_BUILDING
						_solid(Vector3(cx, h * 0.5, cz), Vector3(w, h, dd), Color(heat, 1.0, 1.0, 1.0))
						MeshKit.gable(st, Vector3(cx, 0.0, cz), w, dd, h, minf(w, dd) * 0.32, 0.0, Color(heat - 0.02, 0.8, 0.6, 1.0))
						if rng.randf() < 0.4:
							MeshKit.box(st, Transform3D(Basis(), Vector3(cx + w * 0.3, h + minf(w, dd) * 0.25, cz)), Vector3(0.8, 1.8, 0.8), Color(rng.randf_range(0.5, 0.75), 0.2, 0.3, 1.0))
						if rng.randf() < 0.5:
							_car(Vector3(cx + w * 0.5 + 2.2, 0.72, cz), rng.randf_range(-0.2, 0.2))
			# streetlights down both streets of the block
			if r > clear_r * 0.8:
				var pa := Vector2(sx + 7.8, sz + PITCH * 0.5)
				var pb := Vector2(sx + PITCH * 0.5, sz + 7.8)
				if not blocked(pa, 2.0) and in_district.call(pa):
					_lamp(pa, Vector2(sx, pa.y))
				if not blocked(pb, 2.0) and in_district.call(pb):
					_lamp(pb, Vector2(pb.x, sz))
			# street trees and parked cars
			if r > 300.0:
				for k in 3:
					var p := Vector2(sx + rng.randf_range(-5, 5) + (8.5 if rng.randf() < 0.5 else -8.5), sz + rng.randf_range(0, PITCH))
					if in_district.call(p) and not blocked(p, 2.0) and (town or r > 520.0):
						_tree(p)
				if rng.randf() < 0.7:
					var p := Vector2(sx + (5.0 if rng.randf() < 0.5 else -5.0), sz + rng.randf_range(0, PITCH))
					if not blocked(p, 1.0):
						_car(Vector3(p.x, 0.72, p.y), 0.0)
	MeshKit.tag = MeshKit.TAG_AUTO


## A flat roof's furniture: a parapet round the edge, stair and lift housings, air handlers, old
## water tanks on legs, solar panels, masts with obstruction lights on the tall ones. Near the
## refuge, some roofs have people holding out on them: tents, a fire, SOS painted on the roof.
## A burnt-out block just gets the broken stumps of its top floors.
func _rooftop(c: Vector2, w: float, d: float, h: float, heat: float, r: float, burnt: bool, div: int) -> void:
	var pc := Color(heat, 1.0, 1.0, 1.0)
	MeshKit.tag = MeshKit.TAG_BURNT if burnt else MeshKit.TAG_CONCRETE
	for e: Array in [[Vector3(0, 0, -d * 0.5 + 0.2), Vector3(w, 1.1, 0.4)], [Vector3(0, 0, d * 0.5 - 0.2), Vector3(w, 1.1, 0.4)],
			[Vector3(-w * 0.5 + 0.2, 0, 0), Vector3(0.4, 1.1, d - 0.8)], [Vector3(w * 0.5 - 0.2, 0, 0), Vector3(0.4, 1.1, d - 0.8)]]:
		var off: Vector3 = e[0]
		MeshKit.box(st, Transform3D(Basis(), Vector3(c.x, h + 0.55, c.y) + off), e[1], pc)
	if burnt:
		for k in rng.randi_range(1, 3):
			var bw := rng.randf_range(w * 0.2, w * 0.5)
			var bh := rng.randf_range(2.0, 6.0)
			MeshKit.box(st, Transform3D(Basis(), Vector3(c.x + rng.randf_range(-w * 0.3, w * 0.3), h + bh * 0.5, c.y + rng.randf_range(-d * 0.3, d * 0.3))), Vector3(bw, bh, rng.randf_range(0.4, 2.0)), pc)
		return
	# stair and lift housing
	if h > 10.0:
		MeshKit.box(st, Transform3D(Basis(), Vector3(c.x + w * 0.22, h + 1.6, c.y - d * 0.2)), Vector3(3.8, 3.2, 3.4), pc)
	# a stepped crown on the tallest
	if h > 30.0 and rng.randf() < 0.5:
		MeshKit.box(st, Transform3D(Basis(), Vector3(c.x, h + 2.5, c.y)), Vector3(w * 0.55, 5.0, d * 0.55), pc)
	# air handlers
	MeshKit.tag = MeshKit.TAG_STEEL
	for k in rng.randi_range(0, 4):
		var ac := Vector3(c.x + rng.randf_range(-w * 0.32, w * 0.32), h + 0.6, c.y + rng.randf_range(-d * 0.32, d * 0.32))
		MeshKit.box(st, Transform3D(Basis(), ac), Vector3(2.2, 1.2, 2.2), Color(rng.randf_range(0.5, 0.78), 0.2, 0.4, 1.0))
	# an old timber water tank on legs, on the mid-rises
	if div == 2 and rng.randf() < 0.35:
		var tp := Vector3(c.x - w * 0.22, h, c.y + d * 0.2)
		MeshKit.tag = MeshKit.TAG_DARK
		for s: Vector2 in [Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(1.4, 1.4), Vector2(-1.4, 1.4)]:
			MeshKit.box(st, Transform3D(Basis(), tp + Vector3(s.x, 1.5, s.y)), Vector3(0.25, 3.0, 0.25), Color(0.3, 0.2, 0.3, 1.0))
		MeshKit.tag = MeshKit.TAG_TIMBER
		MeshKit.cylinder(st, tp + Vector3.UP * 3.0, 2.0, 3.6, Color(0.33, 0.3, 0.5, 1.0), Color(0.3, 0.3, 0.5, 1.0), 10)
	# solar panels in rows
	if rng.randf() < 0.2 and w > 12.0:
		MeshKit.tag = MeshKit.TAG_SOLAR
		for k in 3:
			MeshKit.box(st, Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(c.x - w * 0.15, h + 0.7, c.y - d * 0.25 + k * 2.6)), Vector3(w * 0.45, 0.08, 1.8), Color(0.42, 0.9, 0.3, 1.0))
	# a mast with an obstruction light on the tall ones
	if h > 30.0 and rng.randf() < 0.45:
		MeshKit.tag = MeshKit.TAG_DARK
		MeshKit.box(st, Transform3D(Basis(), Vector3(c.x - w * 0.3, h + 7.0, c.y - d * 0.3)), Vector3(0.3, 14.0, 0.3), Color(0.24, 0.0, 0.0, 1.0))
		MeshKit.box(st, Transform3D(Basis(), Vector3(c.x - w * 0.3, h + 14.3, c.y - d * 0.3)), Vector3(0.6, 0.6, 0.6), Color(1.2, 0.5, 0.0, 1.0))
	# people holding out on the roof
	if r < 700.0 and rng.randf() < 0.07:
		MeshKit.tag = MeshKit.TAG_TENT
		for k in rng.randi_range(1, 3):
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(c.x + rng.randf_range(-w * 0.25, w * 0.25), h + 1.1, c.y + rng.randf_range(-d * 0.25, d * 0.25))), Vector3(3.0, 2.2, 4.0), Color(rng.randf_range(0.5, 0.62), 0.0, 0.6, 1.0))
		var fp := Vector3(c.x + rng.randf_range(-w * 0.2, w * 0.2), h + 0.3, c.y + rng.randf_range(-d * 0.2, d * 0.2))
		MeshKit.tag = MeshKit.TAG_DARK
		MeshKit.box(st, Transform3D(Basis(), fp), Vector3(1.0, 0.6, 1.0), Color(1.45, 0.0, 0.0, 1.0))
		fires.append(fp + Vector3.UP * 0.5)
		if w > 16.0 and d > 10.0 and rng.randf() < 0.5:
			_sos(Vector3(c.x, h + 0.08, c.y), minf(w, 22.0))
	MeshKit.tag = MeshKit.TAG_AUTO


## SOS painted big on a roof: white strokes a couple of metres long.
func _sos(c: Vector3, span: float) -> void:
	MeshKit.tag = MeshKit.TAG_WHITE
	var col := Color(0.34, 0.0, 0.0, 1.0)
	var lw := span / 3.6
	var lh := lw * 1.3
	var s := 0.45
	for k in 3:
		var x := c.x + (float(k) - 1.0) * lw * 1.2
		var top := c.z - lh * 0.5
		if k == 1:
			# O: four sides
			MeshKit.box(st, Transform3D(Basis(), Vector3(x, c.y, top)), Vector3(lw, 0.1, s), col)
			MeshKit.box(st, Transform3D(Basis(), Vector3(x, c.y, top + lh)), Vector3(lw, 0.1, s), col)
			MeshKit.box(st, Transform3D(Basis(), Vector3(x - lw * 0.5, c.y, c.z)), Vector3(s, 0.1, lh), col)
			MeshKit.box(st, Transform3D(Basis(), Vector3(x + lw * 0.5, c.y, c.z)), Vector3(s, 0.1, lh), col)
		else:
			# S: three bars and two half-uprights
			for f: float in [0.0, 0.5, 1.0]:
				MeshKit.box(st, Transform3D(Basis(), Vector3(x, c.y, top + lh * f)), Vector3(lw, 0.1, s), col)
			MeshKit.box(st, Transform3D(Basis(), Vector3(x - lw * 0.5, c.y, top + lh * 0.25)), Vector3(s, 0.1, lh * 0.5), col)
			MeshKit.box(st, Transform3D(Basis(), Vector3(x + lw * 0.5, c.y, top + lh * 0.75)), Vector3(s, 0.1, lh * 0.5), col)


## What faces the street: a striped awning over the shopfronts, and balconies stacked up the
## residential mid-rises. `face` points from the building toward the street.
func _street_face(c: Vector2, w: float, d: float, h: float, face: Vector2, r: float, div: int) -> void:
	var along := Vector2(-face.y, face.x)
	var half := (w if absf(face.x) < 0.5 else d) * 0.5
	var depth := (d if absf(face.x) < 0.5 else w) * 0.5
	var yaw := -face.angle() + PI * 0.5
	if r < 900.0 and rng.randf() < 0.5:
		MeshKit.tag = MeshKit.TAG_AWNING
		var ap := c + face * (depth + 0.9)
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.28), Vector3(ap.x, 3.6, ap.y)), Vector3(half * 1.4, 0.12, 1.9), Color(rng.randf_range(0.32, 0.38), 0.6, 0.3, 1.0))
	if div == 2 and rng.randf() < 0.45:
		MeshKit.tag = MeshKit.TAG_CONCRETE
		var bp := c + face * (depth + 0.65)
		var floors := int(h / 3.4)
		for f in range(1, floors):
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(bp.x, f * 3.4 + 0.5, bp.y)), Vector3(half * 1.1, 1.0, 1.3), Color(0.33, 0.6, 1.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO


## Rubble spilled round the foot of a burnt-out block.
func _rubble(c: Vector2, w: float, d: float) -> void:
	MeshKit.tag = MeshKit.TAG_CONCRETE
	for k in rng.randi_range(3, 7):
		var a := rng.randf() * TAU
		var p := c + Vector2(cos(a) * (w * 0.5 + rng.randf_range(0.5, 3.0)), sin(a) * (d * 0.5 + rng.randf_range(0.5, 3.0)))
		var s := rng.randf_range(1.0, 3.2)
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)), Vector3(p.x, s * 0.25, p.y)), Vector3(s, s * 0.55, s * 1.2), Color(rng.randf_range(0.28, 0.33), 1.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO


## Streetlights down both sides of every avenue between r0 and r1, every `spacing` metres.
func _avenue_lights(r0: float, r1: float, spacing: float) -> void:
	for c in corridors:
		if int(c["type"]) != 0:
			continue
		var d := Vector2(cos(float(c["ang"])), sin(float(c["ang"])))
		var perp := Vector2(-d.y, d.x)
		var hw: float = c["hw"]
		var r := r0
		while r < r1:
			for s: float in [-1.0, 1.0]:
				var p := d * r + perp * (hw + 1.6) * s
				if not is_water(p) and not is_water(d * r) and not _reserved_at(p):
					_lamp(p, d * r)
			r += spacing


## Traffic that never made it out: lines of cars nose to tail in the lanes of the avenues, facing
## out of town, with the odd crash, bus or lorry in among them.
func _jams(per_avenue: int, r0: float, r1: float) -> void:
	for c in corridors:
		if int(c["type"]) != 0:
			continue
		var d := Vector2(cos(float(c["ang"])), sin(float(c["ang"])))
		var perp := Vector2(-d.y, d.x)
		var hw: float = c["hw"]
		var out_yaw := atan2(-d.x, -d.y)
		for k in per_avenue:
			var r := rng.randf_range(maxf(r0, float(c["rmin"]) + 30.0), r1)
			var lanes := [-0.62, -0.22, 0.22, 0.62]
			lanes.shuffle()
			for li in rng.randi_range(1, 3):
				var lat: float = float(lanes[li]) * hw
				var rr := r + rng.randf_range(-20.0, 20.0)
				for n in rng.randi_range(5, 16):
					var p := d * rr + perp * (lat + rng.randf_range(-0.6, 0.6))
					if is_water(p):
						break
					var big := rng.randf() < 0.1
					if big:
						_big_vehicle(Vector3(p.x, 0.0, p.y), out_yaw + rng.randf_range(-0.1, 0.1), rng.randf() < 0.5)
						rr -= 13.0
					else:
						var crash := rng.randf() < 0.08
						_car(Vector3(p.x, 0.72, p.y), out_yaw + (rng.randf_range(-0.9, 0.9) if crash else rng.randf_range(-0.12, 0.12)), 0.18)
						rr -= rng.randf_range(5.6, 7.2)
					if rng.randf() < 0.06:
						rr -= rng.randf_range(10.0, 30.0)


## What the survivors threw across the side streets round the refuge: concrete barriers,
## sandbags, a car dragged sideways, wire, and a fire in a barrel to keep warm by.
func _barricades(ring: float, limit: float) -> void:
	for k in range(-19, 20):
		var x := k * PITCH
		if absf(x) >= ring:
			continue
		var y := sqrt(ring * ring - x * x)
		for p: Vector2 in [Vector2(x, y), Vector2(x, -y), Vector2(y, x), Vector2(-y, x)]:
			if blocked(p, 8.0) or maxf(absf(p.x), absf(p.y)) > limit:
				continue
			# across the street: the street here runs along z for the first two, along x for the others
			var along_z := absf(p.x - x) < 0.01
			var across := Vector2(1, 0) if along_z else Vector2(0, 1)
			var yaw := 0.0 if along_z else PI * 0.5
			MeshKit.tag = MeshKit.TAG_CONCRETE
			for b in 3:
				var bp := p + across * (-4.4 + 4.4 * b) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
				MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.12, 0.12)), Vector3(bp.x, 0.48, bp.y)), Vector3(3.6, 0.95, 0.7), Color(0.32, 0.6, 0.8, 1.0))
			MeshKit.tag = MeshKit.TAG_HESCO
			var inward := -p.normalized() * 3.0
			for b in 2:
				var sp := p + inward + across * (-2.0 + 4.0 * b)
				MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(sp.x, 0.6, sp.y)), Vector3(3.0, 1.2, 1.0), Color(0.31, 0.6, 1.0, 1.0))
			MeshKit.tag = MeshKit.TAG_DARK
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 1.25, p.y) - Vector3(inward.x, 0.0, inward.y) * 0.8), Vector3(13.0, 0.5, 0.5), Color(0.26, 0.0, 0.0, 1.0))
			if rng.randf() < 0.5:
				var cp := p - inward * 1.6 + across * rng.randf_range(-4.0, 4.0)
				_car(Vector3(cp.x, 0.72, cp.y), yaw + PI * 0.5 + rng.randf_range(-0.3, 0.3), 0.5)
			var fp := p + inward * 2.4 + across * rng.randf_range(-5.0, 5.0)
			MeshKit.box(st, Transform3D(Basis(), Vector3(fp.x, 0.45, fp.y)), Vector3(0.7, 0.9, 0.7), Color(1.45, 0.0, 0.0, 1.0))
			fires.append(Vector3(fp.x, 1.0, fp.y))
	MeshKit.tag = MeshKit.TAG_AUTO


## Abandoned checkpoints on a few avenues: sandbagged positions either side of the road, a guard
## hut, a Humvee, a tent, the boom raised for good, and the cars that didn't get through.
func _checkpoints(n: int, r: float) -> void:
	var avenues: Array = corridors.filter(func(c: Dictionary) -> bool: return int(c["type"]) == 0 and float(c["rmin"]) < r - 50.0)
	avenues.shuffle()
	for c in avenues.slice(0, n):
		var d := Vector2(cos(float(c["ang"])), sin(float(c["ang"])))
		var perp := Vector2(-d.y, d.x)
		var hw: float = c["hw"]
		var yaw := atan2(-d.x, -d.y)
		var base := d * r
		if is_water(base):
			continue
		for s: float in [-1.0, 1.0]:
			var side := base + perp * (hw + 4.5) * s
			MeshKit.tag = MeshKit.TAG_HESCO
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(side.x, 0.7, side.y) - Vector3(perp.x, 0.0, perp.y) * 2.0 * s), Vector3(1.0, 1.4, 6.0), Color(0.31, 0.6, 1.0, 1.0))
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), Vector3(side.x, 0.7, side.y) + Vector3(d.x, 0.0, d.y) * 3.0), Vector3(1.0, 1.4, 4.0), Color(0.31, 0.6, 1.0, 1.0))
			MeshKit.tag = MeshKit.TAG_OLIVE
			var hut := side + perp * 5.0 * s
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(hut.x, 1.3, hut.y)), Vector3(3.0, 2.6, 3.0), Color(0.3, 0.4, 0.6, 0.6))
		# the boom, raised and left that way
		MeshKit.tag = MeshKit.TAG_AWNING
		var post := base + perp * (hw + 1.2)
		MeshKit.box(st, Transform3D(Basis(), Vector3(post.x, 4.5, post.y)), Vector3(0.25, 9.0, 0.25), Color(0.3, 0.4, 0.3, 1.0))
		# a Humvee and a tent
		var hv := base + perp * (hw + 9.0) - d * 8.0
		MeshKit.tag = MeshKit.TAG_OLIVE
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(hv.x, 1.0, hv.y)), Vector3(2.2, 1.9, 4.6), Color(0.29, 0.3, 0.4, 1.0))
		MeshKit.tag = MeshKit.TAG_TENT
		var tent := base - perp * (hw + 10.0) - d * 6.0
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(tent.x, 1.4, tent.y)), Vector3(5.0, 2.8, 7.0), Color(0.5, 0.0, 0.6, 1.0))
		# the queue that never got through, nose to tail outbound of the boom
		for k in 7:
			var p := base + d * (10.0 + k * 6.4) + perp * hw * (0.3 if k % 2 == 0 else -0.3)
			_car(Vector3(p.x, 0.72, p.y), yaw + PI + rng.randf_range(-0.15, 0.15), 0.3)
	MeshKit.tag = MeshKit.TAG_AUTO


## Power lines across the farmland on timber poles, along the field boundaries.
func _power_lines(xs: Array, inner: float, outer: float) -> void:
	for xv in xs:
		var x: float = xv
		var prev := Vector3.INF
		var z := -outer
		while z <= outer:
			var p := Vector2(x, z)
			var ok := maxf(absf(p.x), absf(p.y)) > inner and not blocked(p, 8.0) and not _reserved_at(p)
			if ok:
				MeshKit.tag = MeshKit.TAG_TIMBER
				MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 4.5, p.y)), Vector3(0.3, 9.0, 0.3), Color(0.24, 0.4, 0.5, 1.0))
				MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 8.6, p.y)), Vector3(2.4, 0.15, 0.15), Color(0.24, 0.4, 0.5, 1.0))
				var top := Vector3(p.x, 8.7, p.y)
				if prev != Vector3.INF:
					MeshKit.tag = MeshKit.TAG_DARK
					for wx: float in [-1.0, 0.0, 1.0]:
						var a := prev + Vector3(wx, 0.0, 0.0)
						var b := top + Vector3(wx, 0.0, 0.0)
						MeshKit.box(st, Transform3D(Basis(), (a + b) * 0.5 - Vector3(0, 0.3, 0)), Vector3(0.06, 0.06, a.distance_to(b)), Color(0.22, 0.0, 0.0, 1.0))
				prev = top
			else:
				prev = Vector3.INF
			z += 55.0
	MeshKit.tag = MeshKit.TAG_AUTO


func _reserved_at(p: Vector2) -> bool:
	for rr in reserved:
		if rr.has_point(p):
			return true
	return false


## Ring of ridged mountains around the valley, well outside the orbit.
func _mountains(r0: float, r1: float, hmax: float, heat_lo: float, heat_hi: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.0007
	noise.fractal_octaves = 5
	var rings := 26
	var segs := 150
	var grid: Array = []
	MeshKit.tag = MeshKit.TAG_ROCK
	for i in rings + 1:
		var r := lerpf(r0, r1, pow(float(i) / rings, 1.3))
		var row: Array[Vector3] = []
		for j in segs:
			var a := TAU * j / segs
			var x := cos(a) * r
			var z := sin(a) * r
			var env := smoothstep(r0, r0 + 1400.0, r)
			var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
			var ridge := 1.0 - absf(noise.get_noise_2d(x * 0.45 + 977.0, z * 0.45))
			row.append(Vector3(x, env * hmax * (0.3 * n + 0.7 * ridge * ridge) - 3.0, z))
		grid.append(row)
	for i in rings:
		var ra: Array = grid[i]
		var rb: Array = grid[i + 1]
		for j in segs:
			var a: Vector3 = ra[j]
			var b: Vector3 = ra[(j + 1) % segs]
			var c: Vector3 = rb[(j + 1) % segs]
			var d: Vector3 = rb[j]
			var hk := clampf((a.y + c.y) * 0.5 / hmax, 0.0, 1.0)
			var col := Color(lerpf(heat_lo, heat_hi, hk) + rng.randf_range(-0.015, 0.015), 2.6, 1.0, 1.0)
			MeshKit.tri(st, a, b, c, col)
			MeshKit.tri(st, a, c, d, col)
	MeshKit.tag = MeshKit.TAG_AUTO


func _survivors(n: int, r_max: float, y := 0.3, wander := 4.0, center := Vector2.ZERO, half := Vector2.ZERO) -> void:
	for k in n:
		var p: Vector2
		if half != Vector2.ZERO:
			p = center + Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
		else:
			p = center + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * r_max
		survivor_spots.append([Vector3(p.x, y, p.y), rng.randf_range(wander * 0.3, wander)])


# ================================================================ shared pieces for the one-off AOs
## A ring wall of straight lengths. With gap > 0 it is left open wherever an approach comes through.
func _ring_wall(R: float, h: float, thick: float, n: int, col: Color, gap := 0.0, collide := true) -> void:
	for k in n:
		var v0 := Vector2.from_angle(TAU * k / n) * R
		var v1 := Vector2.from_angle(TAU * (k + 1) / n) * R
		if gap > 0.0 and blocked((v0 + v1) * 0.5, gap):
			continue
		_wall(v0, v1, h, thick, col, collide)


## A round tower, solid.
func _round(p: Vector2, r: float, h: float, col: Color, y0 := 0.0) -> void:
	MeshKit.cylinder(st, Vector3(p.x, y0, p.y), r, h, col, col)
	_body(Vector3(p.x, y0 + h * 0.5, p.y), Vector3(r * 1.5, h, r * 1.5))


## A road or rail deck on legs from a to b, deck_y up. Nothing under it is blocked.
func _viaduct(a: Vector2, b: Vector2, deck_y: float, width: float, col: Color) -> void:
	var u := b - a
	var n := maxi(1, int(u.length() / 46.0))
	var prev := MeshKit.tag
	for k in n:
		var p0 := a.lerp(b, float(k) / n)
		var p1 := a.lerp(b, float(k + 1) / n)
		var mid := (p0 + p1) * 0.5
		MeshKit.tag = MeshKit.TAG_CONCRETE
		_solid(Vector3(mid.x, deck_y, mid.y), Vector3(p0.distance_to(p1) + 0.5, 1.2, width), col, -u.angle(), false)
		if not blocked(p0, 6.0) and not is_water(p0):
			MeshKit.box(st, Transform3D(Basis(), Vector3(p0.x, deck_y * 0.5, p0.y)), Vector3(2.4, deck_y, 2.4), col)
	MeshKit.tag = prev


## A train standing on a deck or on the ground: n wagons nose to tail from p along dir.
func _train(p: Vector2, dir: Vector2, n: int, y: float) -> void:
	var prev := MeshKit.tag
	for k in n:
		var q := p + dir * (k * 21.0)
		MeshKit.tag = MeshKit.TAG_STEEL if k > 0 else MeshKit.TAG_RED
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, -dir.angle()), Vector3(q.x, y + 2.0, q.y)), Vector3(19.5, 3.8, 3.1), Color(rng.randf_range(0.28, 0.36), 0.3, 0.4, 1.0))
	MeshKit.tag = prev


func _desert_light() -> void:
	info.merge({"ground": 1, "haze_heat": 0.24, "haze_dist": 15000.0,
		"sun": Vector3(-0.3, 0.85, 0.42), "sky": Vector3(0.8, 0.76, 0.68), "tv_fog": 9000.0}, true)


func _arctic_light() -> void:
	info.merge({"ground": 4, "sun": Vector3(-0.6, 0.35, 0.72), "sky": Vector3(0.82, 0.87, 0.94), "tv_fog": 5000.0}, true)


# ================================================================ AO NEEDLE
## Downtown. One boulevard between walls of glass, the other streets shut by towers that came
## down across them, an elevated railway over the top, and the refuge is a skyscraper.
func _needle() -> void:
	info.merge({"wall_r": 50.0, "arrive": Vector2(56.0, 80.0), "refuge_h": 120.0, "ground": 0}, true)
	var c0: Dictionary = corridors[0]
	var d := Vector2.from_angle(float(c0["ang"]))
	var perp := Vector2(-d.y, d.x)
	var hw: float = c0["hw"]
	_airfield(Vector2.from_angle(deg_to_rad(200.0)) * 4200.0, Vector2.from_angle(deg_to_rad(200.0)))
	_landmarks(3, 520.0, 1000.0, true)
	_district(func(p: Vector2) -> bool: return maxf(absf(p.x), absf(p.y)) < 1150.0 and not (p.dot(d) > 60.0 and absf(p.cross(d)) < hw + 80.0), 190.0)
	_avenue_roads(50.0, 3300.0)
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_flat(Vector2.ZERO, Vector2(150, 150), Vector2(1, 0), 0.05, Color(0.34, 0.0, 0.6, 1.0))
	# Meridian Tower: the tower on the north side of a walled plaza
	_ring_wall(48.0, 5.0, 1.4, 28, Color(0.33, 0.6, 0.8, 1.0))
	var tc := -d * 26.0
	_solid(Vector3(tc.x, 5.0, tc.y), Vector3(44.0, 10.0, 30.0), Color(0.36, 1.0, 1.0, 0.4), -perp.angle())
	MeshKit.tag = MeshKit.TAG_GLASS
	_solid(Vector3(tc.x, 62.0, tc.y), Vector3(30.0, 104.0, 24.0), Color(0.37, 1.0, 1.0, 0.35), -perp.angle())
	MeshKit.tag = MeshKit.TAG_CONCRETE
	MeshKit.box(st, Transform3D(Basis(Vector3.UP, -perp.angle()), Vector3(tc.x, 116.0, tc.y)), Vector3(34.0, 4.0, 28.0), Color(0.34, 0.6, 0.8, 1.0))
	MeshKit.tag = MeshKit.TAG_STEEL
	MeshKit.box(st, Transform3D(Basis(), Vector3(tc.x, 136.0, tc.y)), Vector3(1.2, 36.0, 1.2), Color(0.3, 0.3, 0.5, 1.0))
	_helicopter(tc + perp * 4.0, 0.6)
	for s: float in [-1.0, 1.0]:
		defender_spots.append(Vector3(tc.x + perp.x * 20.0 * s, 10.3, tc.y + perp.y * 20.0 * s) + Vector3(d.x, 0, d.y) * 13.0)
		defender_spots.append(Vector3(d.x * 30.0 + perp.x * 34.0 * s, 5.2, d.y * 30.0 + perp.y * 34.0 * s))
	MeshKit.tag = MeshKit.TAG_AUTO
	_camp(16.0, 9, 2, 3, 0.0, d * 16.0)
	_survivors(220, 0.0, 0.1, 4.0, d * 16.0, Vector2(30, 20))
	# the canyon: towers shoulder to shoulder down both sides of the boulevard
	for s: float in [-1.0, 1.0]:
		var r := 110.0
		while r < 1700.0:
			var w := rng.randf_range(40.0, 72.0)
			var dep := rng.randf_range(40.0, 62.0)
			var h := rng.randf_range(70.0, 200.0) * (1.0 if r < 950.0 else 0.55)
			var cp := d * (r + w * 0.5) + perp * s * (hw + 7.0 + dep * 0.5)
			var heat := rng.randf_range(0.32, 0.39)
			MeshKit.tag = MeshKit.TAG_GLASS if rng.randf() < 0.6 else MeshKit.TAG_BUILDING
			var along_x := absf(d.x) > 0.5
			var sx := w if along_x else dep
			var sz := dep if along_x else w
			_solid(Vector3(cp.x, h * 0.5, cp.y), Vector3(sx, h, sz), Color(heat, 1.0, 1.0, 0.35))
			_rooftop(cp, sx, sz, h, heat, cp.length(), false, 1)
			r += w + rng.randf_range(8.0, 18.0)
	# the towers that came down: one across every other street out of the plaza
	for deg: float in [0.0, 45.0, 135.0, 180.0, 225.0, 270.0, 315.0]:
		var a := deg_to_rad(deg)
		var p := Vector2.from_angle(a) * rng.randf_range(250.0, 420.0)
		if blocked(p, 80.0):
			continue
		MeshKit.tag = MeshKit.TAG_BURNT
		_solid(Vector3(p.x, 14.0, p.y), Vector3(30.0, 28.0, rng.randf_range(110.0, 170.0)), Color(0.28, 1.0, 1.0, 0.3), -a + rng.randf_range(-0.25, 0.25))
		_rubble(p, 60.0, 60.0)
		fires.append(Vector3(p.x + 20.0, 2.0, p.y))
	MeshKit.tag = MeshKit.TAG_AUTO
	# the elevated line, across the boulevard a third of a mile out, a train stopped on it
	var e0 := d * 560.0 - perp * 1150.0
	var e1 := d * 560.0 + perp * 1150.0
	_viaduct(e0, e1, 15.0, 9.0, Color(0.33, 0.5, 0.7, 1.0))
	_train(d * 560.0 - perp * 60.0, perp, 6, 15.6)
	_avenue_lights(90.0, 1500.0, 36.0)
	_jams(7, 160.0, 1500.0)
	_checkpoints(1, 900.0)
	_farmsteads(50, 1400.0, 3000.0)
	for k in 900:
		var p := Vector2(rng.randf_range(-3000, 3000), rng.randf_range(-3000, 3000))
		if maxf(absf(p.x), absf(p.y)) > 1200.0 and not blocked(p, 6.0):
			_tree(p)


# ================================================================ AO OLD TOWN
## A walled medieval town: a star-cornered citadel and its cathedral in the middle, tight streets
## of pitched roofs inside a town wall with four gates, fields and orchards outside.
func _oldtown() -> void:
	info.merge({"wall_r": 76.0, "arrive": Vector2(82.0, 106.0), "refuge_h": 46.0, "ground": 0}, true)
	_airfield(Vector2.from_angle(deg_to_rad(45.0)) * 4200.0, Vector2.from_angle(deg_to_rad(45.0)))
	_landmarks(3, 760.0, 1250.0, true)
	_district(func(p: Vector2) -> bool: return p.length() < 600.0, 150.0, true)
	_avenue_roads(60.0, 3300.0)
	var stone := Color(0.35, 0.8, 1.0, 1.0)
	MeshKit.tag = MeshKit.TAG_STONE
	_flat(Vector2.ZERO, Vector2(120, 120), Vector2(1, 0), 0.05, Color(0.33, 0.0, 0.6, 1.0))
	# the citadel: a square on the diagonals, a pointed bastion at each corner
	for k in 4:
		var a0 := PI * 0.25 + k * PI * 0.5
		var v0 := Vector2.from_angle(a0) * 74.0
		var v1 := Vector2.from_angle(a0 + PI * 0.5) * 74.0
		_wall(v0, v1, 9.0, 3.0, stone)
		_solid(Vector3(v0.x, 5.5, v0.y), Vector3(22.0, 11.0, 22.0), stone, -a0)
		_round(v0 * 1.12, 6.0, 15.0, stone)
		defender_spots.append(Vector3(v0.x, 11.3, v0.y))
		var mid := (v0 + v1) * 0.5
		# a gatehouse where each street meets the wall
		_solid(Vector3(mid.x, 7.0, mid.y), Vector3(8.0, 14.0, 16.0), stone, -mid.angle())
		defender_spots.append(Vector3(mid.x * 0.94, 14.3, mid.y * 0.94))
	# the cathedral
	_solid(Vector3(-14, 10.0, -6), Vector3(18.0, 20.0, 48.0), stone)
	MeshKit.gable(st, Vector3(-14, 0.0, -6), 18.0, 48.0, 20.0, 8.0, 0.0, Color(0.3, 0.8, 0.6, 1.0))
	_solid(Vector3(-14, 7.0, -6), Vector3(40.0, 14.0, 14.0), stone)
	_solid(Vector3(-14, 22.0, -34), Vector3(10.0, 44.0, 10.0), stone)
	MeshKit.gable(st, Vector3(-14, 0.0, -34), 10.0, 10.0, 44.0, 16.0, 0.0, Color(0.3, 0.8, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_camp(18.0, 10, 2, 4, 0.0, Vector2(22, 12))
	_survivors(230, 0.0, 0.1, 4.0, Vector2(22, 10), Vector2(22, 30))
	# the town wall, open at the four gates, a tower every so often and two at each gate
	MeshKit.tag = MeshKit.TAG_STONE
	_ring_wall(620.0, 8.0, 2.6, 96, stone, 12.0)
	for k in 24:
		var p := Vector2.from_angle(TAU * (k + 0.5) / 24.0) * 620.0
		if not blocked(p, 30.0):
			_round(p, 5.5, 13.0, stone)
	for c in corridors:
		var d := Vector2.from_angle(float(c["ang"]))
		var perp := Vector2(-d.y, d.x)
		for s: float in [-1.0, 1.0]:
			_round(d * 620.0 + perp * s * (float(c["hw"]) + 7.0), 7.0, 18.0, stone)
		# the market cross a little way inside each gate
		var mp := d * 330.0 + perp * (float(c["hw"]) + 20.0)
		MeshKit.box(st, Transform3D(Basis(), Vector3(mp.x, 4.0, mp.y)), Vector3(1.6, 8.0, 1.6), stone)
	MeshKit.tag = MeshKit.TAG_AUTO
	_avenue_lights(100.0, 600.0, 44.0)
	_jams(2, 200.0, 1100.0)
	_abandoned_cars(160.0, 600.0, 14)
	_farmsteads(80, 760.0, 3000.0)
	# orchards in rows outside the wall
	for k in 26:
		var o := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(720.0, 1700.0)
		var ax := Vector2.from_angle(rng.randf() * PI)
		for i in 9:
			for j in 6:
				var p := o + ax * (i * 11.0) + Vector2(-ax.y, ax.x) * (j * 11.0)
				if not blocked(p, 5.0) and not _reserved_at(p):
					_tree(p, 0.6)
	for k in 700:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(700.0, 3000.0)
		if not blocked(p, 6.0) and not _reserved_at(p):
			_tree(p)


# ================================================================ AO SPRAWL
## The suburbs: a shopping mall in a sea of car park, cul-de-sacs of houses in every direction,
## big-box stores, and a ring road on stilts all the way round.
func _sprawl() -> void:
	info.merge({"wall_r": 86.0, "arrive": Vector2(92.0, 116.0), "refuge_h": 20.0, "ground": 0}, true)
	_airfield(Vector2.from_angle(deg_to_rad(15.0)) * 4200.0, Vector2.from_angle(deg_to_rad(15.0)))
	_landmarks(3, 700.0, 1200.0, true)
	_district(func(p: Vector2) -> bool: return maxf(absf(p.x), absf(p.y)) < 1300.0 and p.length() > 250.0, 0.0, true)
	_avenue_roads(80.0, 3300.0)
	MeshKit.tag = MeshKit.TAG_ASPHALT
	_flat(Vector2.ZERO, Vector2(240, 240), Vector2(1, 0), 0.05, Color(0.38, 0.0, 0.6, 1.0))
	# the car park: bay after bay, about half of them still full
	for ix in range(-33, 34):
		for iz in range(-12, 13):
			var p := Vector2(ix * 6.6, iz * 18.0 + (2.6 if ix % 2 == 0 else -2.6))
			if p.length() < 100.0 or p.length() > 236.0 or blocked(p, 3.0) or rng.randf() < 0.5:
				continue
			_car(Vector3(p.x, 0.72, p.y), 0.0 if rng.randf() < 0.5 else PI)
	# Northgate Mall
	var mall := Color(0.38, 1.0, 1.0, 0.4)
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_solid(Vector3(0, 7.0, 0), Vector3(124.0, 14.0, 54.0), mall)
	_solid(Vector3(-52, 9.0, 0), Vector3(30.0, 18.0, 74.0), mall)
	_solid(Vector3(52, 9.0, 0), Vector3(30.0, 18.0, 74.0), mall)
	MeshKit.tag = MeshKit.TAG_GLASS
	_solid(Vector3(0, 10.0, 0), Vector3(22.0, 20.0, 60.0), Color(0.36, 1.0, 1.0, 0.35))
	MeshKit.tag = MeshKit.TAG_STEEL
	for k in 10:
		var p := Vector2(rng.randf_range(-34, 34), rng.randf_range(-22, 22))
		if absf(p.x) > 13.0:
			MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 14.8, p.y)), Vector3(3.5, 1.6, 2.5), Color(0.5, 0.3, 0.4, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	for s: float in [-1.0, 1.0]:
		_camp(9.0, 6, 0, 2, 14.0, Vector2(26.0 * s, 0))
		_survivors(110, 0.0, 14.2, 3.0, Vector2(26.0 * s, 0), Vector2(11, 24))
		for sz: float in [-1.0, 1.0]:
			defender_spots.append(Vector3(64.0 * s, 18.3, 34.0 * sz))
			defender_spots.append(Vector3(30.0 * s, 14.3, 25.0 * sz))
	# the wall: lorries and buses nose to tail round the building
	for k in 44:
		var a := TAU * k / 44.0
		var p := Vector2.from_angle(a) * 84.0
		_big_vehicle(Vector3(p.x, 0.0, p.y), -a + rng.randf_range(-0.08, 0.08), k % 3 != 0)
		_body(Vector3(p.x, 1.6, p.y), Vector3(3.0, 3.2, 12.0), Basis(Vector3.UP, -a))
	# the ring road
	for k in 64:
		var v0 := Vector2.from_angle(TAU * k / 64.0) * 960.0
		var v1 := Vector2.from_angle(TAU * (k + 1) / 64.0) * 960.0
		_viaduct(v0, v1, 11.0, 26.0, Color(0.36, 0.3, 0.6, 1.0))
		if rng.randf() < 0.6:
			var q := v0.lerp(v1, rng.randf())
			_car(Vector3(q.x, 12.3, q.y), -(v1 - v0).angle() + PI * 0.5)
	# big-box stores and their own car parks; a water tower here and there
	var placed := 0
	for k in 400:
		if placed >= 16:
			break
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(330.0, 900.0)
		if blocked(p, 60.0) or _reserved_at(p):
			continue
		placed += 1
		MeshKit.tag = MeshKit.TAG_CONCRETE
		_solid(Vector3(p.x, 5.0, p.y), Vector3(70.0, 10.0, 46.0), Color(rng.randf_range(0.34, 0.4), 1.0, 1.0, 0.4))
		MeshKit.tag = MeshKit.TAG_STEEL
		if placed % 3 == 0:
			var t := p + Vector2(48, 30)
			MeshKit.box(st, Transform3D(Basis(), Vector3(t.x, 10.0, t.y)), Vector3(2.0, 20.0, 2.0), Color(0.33, 0.4, 0.6, 1.0))
			MeshKit.cylinder(st, Vector3(t.x, 20.0, t.y), 5.0, 6.0, Color(0.35, 0.4, 0.6, 1.0), Color(0.3, 0.2, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_avenue_lights(120.0, 1300.0, 40.0)
	_jams(3, 260.0, 1250.0)
	_checkpoints(2, 1000.0)
	_farmsteads(60, 1450.0, 3000.0)
	for k in 1200:
		var p := Vector2(rng.randf_range(-3000, 3000), rng.randf_range(-3000, 3000))
		if maxf(absf(p.x), absf(p.y)) > 1340.0 and not blocked(p, 6.0):
			_tree(p)


# ================================================================ AO GRIDLOCK
## The middle of the city at rush hour, for ever: a rail terminus for a refuge, two viaducts of
## stopped trains, and twelve streets of traffic that never moved again.
func _gridlock() -> void:
	info.merge({"wall_r": 74.0, "arrive": Vector2(80.0, 104.0), "refuge_h": 50.0, "ground": 0}, true)
	_airfield(Vector2.from_angle(deg_to_rad(15.0)) * 4200.0, Vector2.from_angle(deg_to_rad(15.0)))
	_landmarks(4, 520.0, 1020.0, true)
	_district(func(p: Vector2) -> bool: return maxf(absf(p.x), absf(p.y)) < 1150.0, 150.0)
	_avenue_roads(60.0, 3300.0)
	MeshKit.tag = MeshKit.TAG_ASPHALT
	_flat(Vector2.ZERO, Vector2(140, 140), Vector2(1, 0), 0.05, Color(0.38, 0.0, 0.6, 1.0))
	# Grand Central: the concourse and clock tower, five vaults of train shed behind it
	var stone := Color(0.36, 0.9, 1.0, 0.45)
	MeshKit.tag = MeshKit.TAG_STONE
	_solid(Vector3(0, 11.0, -30), Vector3(70.0, 22.0, 26.0), stone)
	_solid(Vector3(0, 24.0, -40), Vector3(12.0, 48.0, 12.0), stone)
	MeshKit.gable(st, Vector3(0, 0.0, -40), 12.0, 12.0, 48.0, 9.0, 0.0, Color(0.3, 0.6, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_STEEL
	for k in 5:
		var x := -36.0 + k * 18.0
		_solid(Vector3(x, 8.0, 18.0), Vector3(17.0, 16.0, 70.0), Color(0.33, 0.5, 0.7, 0.5))
		MeshKit.gable(st, Vector3(x, 0.0, 18.0), 17.0, 70.0, 16.0, 4.0, 0.0, Color(0.3, 0.4, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_ring_wall(72.0, 3.0, 1.2, 28, Color(0.33, 0.6, 0.8, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_camp(9.0, 8, 0, 3, 22.0, Vector2(0, -30))
	_survivors(200, 0.0, 22.2, 3.0, Vector2(0, -30), Vector2(32, 10))
	_survivors(60, 0.0, 0.1, 3.0, Vector2(56, 40), Vector2(6, 14))
	for s: float in [-1.0, 1.0]:
		defender_spots.append(Vector3(33.0 * s, 22.3, -19.0))
		defender_spots.append(Vector3(33.0 * s, 22.3, -41.0))
		defender_spots.append(Vector3(44.0 * s, 16.3, 50.0))
	# the lines out, on viaducts between the streets
	for deg: float in [15.0, 195.0, 105.0]:
		var d := Vector2.from_angle(deg_to_rad(deg))
		_viaduct(d * 78.0, d * 2900.0, 12.0, 11.0, Color(0.33, 0.5, 0.7, 1.0))
		for k in 5:
			_train(d * rng.randf_range(120.0 + k * 500.0, 500.0 + k * 500.0), d, rng.randi_range(4, 9), 12.6)
	_avenue_lights(90.0, 1150.0, 38.0)
	_abandoned_cars(150.0, 1100.0, 30)
	_jams(9, 130.0, 1150.0)
	_barricades(230.0, 1150.0)
	_checkpoints(3, 950.0)
	_farmsteads(60, 1350.0, 3000.0)
	for k in 1200:
		var p := Vector2(rng.randf_range(-3000, 3000), rng.randf_range(-3000, 3000))
		if maxf(absf(p.x), absf(p.y)) > 1200.0 and not blocked(p, 6.0):
			_tree(p)


# ================================================================ AO CHUTE
## Canyon country. The only way through the rock is a dry riverbed with walls on both sides, and
## an old stone fort sits where it opens out.
func _chute() -> void:
	_desert_light()
	info.merge({"wall_r": 64.0, "arrive": Vector2(70.0, 92.0), "refuge_h": 20.0}, true)
	var c0: Dictionary = corridors[0]
	var ang: float = c0["ang"]
	var half: float = c0["half"]
	var d := Vector2.from_angle(ang)
	_airfield(-d * 2400.0, -d)
	_landmarks(2, 700.0, 1400.0, false)
	# the riverbed
	MeshKit.tag = MeshKit.TAG_DIRT
	var r := 90.0
	while r < 3200.0:
		_flat(d * (r + 30.0), Vector2(30.5, (r + 30.0) * tan(half) * 0.92), d, 0.04, Color(0.27 + 0.02 * sin(r * 0.05), 0.0, 0.6, 1.0))
		r += 60.0
	# the canyon walls: two tiers of rock down each bank
	MeshKit.tag = MeshKit.TAG_ROCK
	for s: float in [-1.0, 1.0]:
		r = 230.0
		while r < 3100.0:
			var w := rng.randf_range(70.0, 150.0)
			for tier in 2:
				var off := half + (w * 0.5 + 6.0 + tier * w * 0.9) / r
				var p := Vector2.from_angle(ang + s * off) * (r + rng.randf_range(-10.0, 10.0))
				var h := rng.randf_range(22.0, 48.0) * (1.0 + 0.6 * tier)
				_solid(Vector3(p.x, h * 0.5 - 2.0, p.y), Vector3(w * 1.25, h, w * rng.randf_range(0.9, 1.3)), Color(rng.randf_range(0.3, 0.37), 1.0, 0.6, 1.0), -ang + rng.randf_range(-0.3, 0.3))
			r += w * 0.85
	# mesas across the rest of the badlands
	for k in 110:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(260.0, 3000.0)
		if blocked(p, 320.0) or _reserved_at(p) or absf(angle_difference(ang, p.angle())) < half + 0.5:
			continue
		var w := rng.randf_range(80.0, 260.0)
		var h := rng.randf_range(18.0, 50.0)
		var yaw := rng.randf() * TAU
		_solid(Vector3(p.x, h * 0.5 - 2.0, p.y), Vector3(w, h, w * rng.randf_range(0.6, 1.2)), Color(rng.randf_range(0.3, 0.37), 1.0, 0.6, 1.0), yaw)
		_solid(Vector3(p.x, h + 5.0, p.y), Vector3(w * 0.55, 12.0, w * 0.45), Color(rng.randf_range(0.31, 0.38), 1.0, 0.6, 1.0), yaw + 0.3, false)
	# Fort Chute: square, a round tower on each corner, a keep
	var stone := Color(0.36, 0.8, 1.0, 1.0)
	MeshKit.tag = MeshKit.TAG_STONE
	_flat(Vector2.ZERO, Vector2(58, 58), Vector2(1, 0), 0.03, Color(0.31, 0.0, 0.6, 1.0))
	for k in 4:
		var v0 := Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * 62.0
		var v1 := Vector2.from_angle(PI * 0.75 + k * PI * 0.5) * 62.0
		_wall(v0, v1, 9.0, 2.6, stone)
		_round(v0, 7.5, 15.0, stone)
		defender_spots.append(Vector3(v0.x, 15.3, v0.y))
		var mid := (v0 + v1) * 0.5
		defender_spots.append(Vector3(mid.x * 0.96, 9.3, mid.y * 0.96))
	_solid(Vector3(-16, 9.0, -14), Vector3(22.0, 18.0, 22.0), stone)
	_round(Vector2(-16, -14), 5.0, 8.0, stone, 18.0)
	MeshKit.tag = MeshKit.TAG_AUTO
	_camp(14.0, 8, 2, 3, 0.0, Vector2(14, 12))
	_helicopter(Vector2(-18, 22), 0.4)
	_survivors(210, 0.0, 0.1, 4.0, Vector2(12, 10), Vector2(22, 24))
	for k in 500:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(120.0, 2800.0)
		var s2 := rng.randf_range(1.0, 5.0)
		MeshKit.tag = MeshKit.TAG_ROCK
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, s2 * 0.3, p.y)), Vector3(s2, s2 * 0.7, s2 * 1.2), Color(rng.randf_range(0.28, 0.35), 1.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_mountains(3300.0, 8000.0, 1100.0, 0.29, 0.4)


# ================================================================ AO PINCER
## An oil refinery in the open desert: a tank farm, columns, flare stacks burning, a pipeline
## running out to a field of nodding donkeys, some of the wells alight.
func _pincer() -> void:
	_desert_light()
	info.merge({"wall_r": 90.0, "arrive": Vector2(96.0, 118.0), "refuge_h": 60.0}, true)
	_airfield(Vector2(-2400.0, 0.0), Vector2(-1.0, 0.0))
	_landmarks(2, 700.0, 1400.0, false)
	var steel := Color(0.34, 0.4, 0.6, 1.0)
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_flat(Vector2.ZERO, Vector2(92, 92), Vector2(1, 0), 0.04, Color(0.34, 0.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_STEEL
	_ring_wall(88.0, 3.4, 0.6, 40, Color(0.3, 0.3, 0.5, 1.0))
	# tank farm
	MeshKit.tag = MeshKit.TAG_WHITE
	for ix in 3:
		for iz in 2:
			var p := Vector2(-58.0 + ix * 30.0, -52.0 + iz * 30.0)
			_round(p, 12.5, 13.0, Color(rng.randf_range(0.42, 0.5), 0.3, 0.5, 1.0))
	# the columns and their pipe rack
	MeshKit.tag = MeshKit.TAG_STEEL
	for k in 6:
		var p := Vector2(34.0 + k * 7.5, -44.0 + (6.0 if k % 2 == 0 else 0.0))
		_round(p, 2.6, rng.randf_range(28.0, 52.0), Color(0.5, 0.4, 0.6, 1.0))
	for z: float in [-30.0, -8.0]:
		MeshKit.box(st, Transform3D(Basis(), Vector3(8, 5.0, z)), Vector3(140.0, 1.4, 3.0), steel)
		for k in 8:
			MeshKit.box(st, Transform3D(Basis(), Vector3(-58.0 + k * 19.0, 2.5, z)), Vector3(0.6, 5.0, 3.0), steel)
	# flare stacks, lit
	for p: Vector2 in [Vector2(66, 34), Vector2(-70, 30)]:
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 29.0, p.y)), Vector3(1.6, 58.0, 1.6), steel)
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 59.0, p.y)), Vector3(2.4, 2.4, 2.4), Color(1.7, 0.0, 0.0, 1.0))
		fires.append(Vector3(p.x, 60.0, p.y))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_solid(Vector3(40, 4.0, 10), Vector3(30.0, 8.0, 16.0), Color(0.4, 1.0, 1.0, 0.4))
	MeshKit.tag = MeshKit.TAG_AUTO
	_camp(18.0, 10, 3, 3, 0.0, Vector2(-8, 44))
	_helicopter(Vector2(40, 52), 1.0)
	_survivors(220, 0.0, 0.1, 4.0, Vector2(-8, 44), Vector2(40, 20))
	for k in 10:
		var a := TAU * k / 10.0
		defender_spots.append(Vector3(cos(a) * 84.0, 3.6, sin(a) * 84.0))
	for p: Vector2 in [Vector2(-58, -52), Vector2(2, -52), Vector2(-58, -22), Vector2(2, -22)]:
		defender_spots.append(Vector3(p.x, 13.3, p.y))
	# the pipeline west and the field it drains
	MeshKit.tag = MeshKit.TAG_STEEL
	var pd := Vector2(-1.0, 0.0)
	var r := 92.0
	while r < 2300.0:
		var q := pd * (r + 25.0)
		MeshKit.box(st, Transform3D(Basis(), Vector3(q.x, 1.2, q.y)), Vector3(50.0, 1.3, 1.3), Color(0.4, 0.4, 0.6, 1.0))
		MeshKit.box(st, Transform3D(Basis(), Vector3(q.x, 0.6, q.y)), Vector3(0.6, 1.2, 2.2), steel)
		r += 50.0
	for k in 60:
		var p := Vector2(rng.randf_range(-2300.0, -500.0), rng.randf_range(-700.0, 700.0))
		if blocked(p, 12.0) or _reserved_at(p):
			continue
		# a nodding donkey: frame, beam, the horse's head
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 2.5, p.y)), Vector3(1.0, 5.0, 1.0), steel)
		MeshKit.box(st, Transform3D(b * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), Vector3(p.x, 5.2, p.y)), Vector3(0.6, 0.6, 9.0), steel)
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.0, p.y) + b * Vector3(0, 0, 4.0)), Vector3(2.4, 2.0, 3.0), Color(0.55, 0.3, 0.4, 1.0))
		if k % 7 == 0:
			# this one blew out and is still burning
			MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.2, p.y)), Vector3(2.0, 2.4, 2.0), Color(1.7, 0.0, 0.0, 1.0))
			fires.append(Vector3(p.x, 3.0, p.y))
	MeshKit.tag = MeshKit.TAG_AUTO
	# the workers' town east of the wire
	var placed := 0
	for k in 600:
		if placed >= 34:
			break
		var p := Vector2(rng.randf_range(260.0, 1300.0), rng.randf_range(-320.0, 320.0))
		var size := rng.randf_range(18.0, 30.0)
		if blocked(p, size) or _reserved_at(p):
			continue
		_compound(p, size)
		placed += 1
	MeshKit.tag = MeshKit.TAG_ROCK
	for k in 700:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(130.0, 2600.0)
		if _reserved_at(p):
			continue
		var s := rng.randf_range(1.0, 4.5)
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, s * 0.3, p.y)), Vector3(s, s * 0.7, s * 1.2), Color(rng.randf_range(0.28, 0.35), 1.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_mountains(3300.0, 8000.0, 950.0, 0.29, 0.4)


# ================================================================ AO SALT FLATS
## A solar tower on a dead-flat white pan: one tall tower with a glowing head, rings of mirrors
## round it, and evaporation ponds out on the salt.
func _saltflats() -> void:
	_desert_light()
	info.merge({"ground": 4, "wall_r": 74.0, "arrive": Vector2(80.0, 102.0), "refuge_h": 124.0, "haze_heat": 0.2}, true)
	_airfield(Vector2.from_angle(deg_to_rad(90.0)) * 2600.0, Vector2.from_angle(deg_to_rad(90.0)))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_solid(Vector3(0, 55.0, 0), Vector3(12.0, 110.0, 12.0), Color(0.36, 0.6, 0.8, 1.0))
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 117.0, 0)), Vector3(15.0, 14.0, 15.0), Color(1.7, 0.0, 0.0, 1.0))
	fires.append(Vector3(0, 126.0, 0))
	# the heliostat field: every mirror turned to the tower
	MeshKit.tag = MeshKit.TAG_SOLAR
	var r := 112.0
	while r < 600.0:
		var n := int(TAU * r / 15.0)
		for k in n:
			var a := TAU * (k + 0.5 * float(int(r) % 2)) / n
			var p := Vector2.from_angle(a) * r
			if blocked(p, 8.0) or rng.randf() < 0.04:
				continue
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, -0.55), Vector3(p.x, 2.4, p.y)), Vector3(9.0, 0.25, 6.5), Color(0.2, 0.3, 0.3, 1.0))
		r += 21.0
	# power block, cooling, the switchyard
	MeshKit.tag = MeshKit.TAG_STEEL
	_solid(Vector3(34, 6.0, 30), Vector3(36.0, 12.0, 18.0), Color(0.5, 0.6, 0.6, 0.4))
	_round(Vector2(-36, 34), 9.0, 12.0, Color(0.45, 0.3, 0.5, 1.0))
	_round(Vector2(-14, 44), 9.0, 12.0, Color(0.45, 0.3, 0.5, 1.0))
	for k in 6:
		MeshKit.box(st, Transform3D(Basis(), Vector3(22.0 + k * 6.0, 4.0, -46.0)), Vector3(0.5, 8.0, 0.5), Color(0.3, 0.3, 0.5, 1.0))
		MeshKit.box(st, Transform3D(Basis(), Vector3(22.0 + k * 6.0, 8.0, -46.0)), Vector3(4.0, 0.4, 0.4), Color(0.3, 0.3, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_HESCO
	_ring_wall(72.0, 3.2, 3.0, 32, Color(0.33, 0.8, 1.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_camp(16.0, 10, 3, 3, 0.0, Vector2(-30, -26))
	_helicopter(Vector2(30, -18), 0.0)
	_survivors(220, 0.0, 0.1, 4.0, Vector2(-30, -26), Vector2(26, 22))
	for k in 12:
		var a := TAU * k / 12.0
		defender_spots.append(Vector3(cos(a) * 70.0, 3.5, sin(a) * 70.0))
	# evaporation ponds: big squares of brine in every colour the salt comes in
	for k in 60:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(760.0, 2800.0)
		if blocked(p, 220.0) or _reserved_at(p):
			continue
		MeshKit.tag = [MeshKit.TAG_GLASS, MeshKit.TAG_RED, MeshKit.TAG_GRASS, MeshKit.TAG_DIRT][rng.randi() % 4]
		var half := Vector2(rng.randf_range(90.0, 200.0), rng.randf_range(70.0, 150.0))
		_flat(p, half, Vector2(1, 0), 0.05, Color(rng.randf_range(0.24, 0.34), 0.0, 0.3, 1.0))
		MeshKit.tag = MeshKit.TAG_DIRT
		_wall(p + Vector2(-half.x, -half.y), p + Vector2(half.x, -half.y), 0.8, 2.0, Color(0.33, 0.0, 0.6, 1.0), false)
		_wall(p + Vector2(-half.x, half.y), p + Vector2(half.x, half.y), 0.8, 2.0, Color(0.33, 0.0, 0.6, 1.0), false)
	MeshKit.tag = MeshKit.TAG_AUTO
	_mountains(4200.0, 9000.0, 700.0, 0.29, 0.4)


# ================================================================ AO THE OPEN
## Nothing for fifty kilometres but dunes and a ruin: a stepped pyramid with a dig camp on its
## terraces, rings of broken columns round it, and they come over the sand from every side.
func _theopen() -> void:
	_desert_light()
	info.merge({"wall_r": 66.0, "arrive": Vector2(72.0, 94.0), "refuge_h": 46.0}, true)
	_airfield(Vector2.from_angle(deg_to_rad(90.0)) * 2500.0, Vector2.from_angle(deg_to_rad(90.0)))
	var mud := Color(0.36, 0.8, 1.0, 1.0)
	MeshKit.tag = MeshKit.TAG_MUD
	for k in 5:
		var half := 60.0 - k * 11.0
		_solid(Vector3(0, k * 7.0 + 3.5, 0), Vector3(half * 2.0, 7.0, half * 2.0), Color(0.34 + 0.01 * k, 0.8, 1.0, 1.0))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				defender_spots.append(Vector3(sx * (half - 2.0), k * 7.0 + 7.3, sz * (half - 2.0)))
	# the great stair up the east face, and the shrine on top
	_ramp(Vector2(96.0, 0.0), Vector2(18.0, 0.0), 35.0, 12.0, mud)
	_solid(Vector3(0, 39.0, 0), Vector3(12.0, 8.0, 12.0), mud)
	MeshKit.tag = MeshKit.TAG_AUTO
	# the dig camp is on the first two terraces
	for s: float in [-1.0, 1.0]:
		_camp(4.0, 4, 0, 1, 7.0, Vector2(0, 54.0 * s))
		_survivors(60, 0.0, 7.2, 2.0, Vector2(0, 54.5 * s), Vector2(50, 4))
		_survivors(50, 0.0, 7.2, 2.0, Vector2(-54.5, 20.0 * s), Vector2(4, 24))
		_survivors(40, 0.0, 14.2, 2.0, Vector2(0, 43.5 * s), Vector2(40, 4))
	# colonnades, where the wedges leave room for them
	MeshKit.tag = MeshKit.TAG_STONE
	for ring: float in [120.0, 170.0, 230.0]:
		var n := int(TAU * ring / 12.0)
		for k in n:
			var p := Vector2.from_angle(TAU * k / n) * ring
			if blocked(p, 4.0) or rng.randf() < 0.3:
				continue
			var h := rng.randf_range(3.0, 11.0)
			MeshKit.cylinder(st, Vector3(p.x, 0, p.y), 1.1, h, mud, mud, 8)
	# obelisks, and what's left of two colossi
	for k in 10:
		var p := Vector2.from_angle(deg_to_rad(18.0 + 36.0 * k)) * 300.0
		if blocked(p, 6.0):
			continue
		if k % 5 == 2:
			_solid(Vector3(p.x, 9.0, p.y), Vector3(12.0, 18.0, 9.0), mud, rng.randf() * TAU)
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 1.3), Vector3(p.x + 16.0, 3.0, p.y + 6.0)), Vector3(7.0, 16.0, 7.0), mud)
		else:
			MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 13.0, p.y)), Vector3(3.0, 26.0, 3.0), mud)
	# the buried city: stubs of wall in rows, the plan of streets still readable from the air
	MeshKit.tag = MeshKit.TAG_MUD
	for k in 90:
		var o := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(330.0, 1700.0)
		if blocked(o, 40.0) or _reserved_at(o):
			continue
		var yaw := rng.randf() * TAU
		var b := Basis(Vector3.UP, yaw)
		var size := rng.randf_range(14.0, 34.0)
		for e in 4:
			if rng.randf() < 0.3:
				continue
			var off := Vector3(size * 0.5, 0, 0).rotated(Vector3.UP, e * PI * 0.5)
			var h := rng.randf_range(0.8, 3.2)
			MeshKit.box(st, Transform3D(b * Basis(Vector3.UP, e * PI * 0.5 + PI * 0.5), Vector3(o.x, h * 0.5, o.y) + b * off), Vector3(size * rng.randf_range(0.5, 1.0), h, 1.2), Color(rng.randf_range(0.32, 0.37), 0.8, 1.0, 1.0))
	# a processional way of plinths east from the stair
	for k in 14:
		for s: float in [-1.0, 1.0]:
			var p := Vector2(120.0 + k * 22.0, 13.0 * s)
			if not blocked(p, 2.0):
				MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 1.6, p.y)), Vector3(3.0, 3.2, 6.0), mud)
	MeshKit.tag = MeshKit.TAG_AUTO
	_mountains(4000.0, 9000.0, 500.0, 0.29, 0.4)


# ================================================================ AO TWIN GATES
## A mountain pass. Ridges of rock and ice wall it in on both sides, one road runs through it,
## and the station is a compound with a gate across the pass at each end.
func _twingates() -> void:
	_arctic_light()
	info.merge({"wall_r": 66.0, "arrive": Vector2(72.0, 94.0), "refuge_h": 24.0}, true)
	var c0: Dictionary = corridors[0]
	var d := Vector2.from_angle(float(c0["ang"]))
	var perp := Vector2(-d.y, d.x)
	var hw: float = c0["hw"]
	_airfield(d.rotated(0.3) * 4300.0, d.rotated(0.3))
	_avenue_roads(70.0, 6000.0)
	# the ridges: four ranks of rock each side, higher the further back
	for s: float in [-1.0, 1.0]:
		var x := -3300.0
		while x < 3300.0:
			var lat := 215.0 + 55.0 * sin(x * 0.004 + s * 1.3) + 40.0 * sin(x * 0.011)
			for j in 4:
				var p := d * (x + rng.randf_range(-30.0, 30.0)) + perp * s * (lat + j * 125.0 + rng.randf_range(-20.0, 20.0))
				var h := 26.0 + j * 34.0 + rng.randf_range(0.0, 34.0)
				MeshKit.tag = MeshKit.TAG_SNOW if (j > 1 and rng.randf() < 0.6) else MeshKit.TAG_ROCK
				_solid(Vector3(p.x, h * 0.5 - 3.0, p.y), Vector3(rng.randf_range(120.0, 180.0), h, rng.randf_range(130.0, 180.0)), Color(rng.randf_range(0.2, 0.27), 1.0, 0.6, 1.0), rng.randf() * TAU, j < 2)
			x += 105.0
	# Halden Pass: a wall and a gate across the road at each end
	var wall := Color(0.3, 0.6, 0.8, 1.0)
	for e: float in [-1.0, 1.0]:
		MeshKit.tag = MeshKit.TAG_CONCRETE
		for s: float in [-1.0, 1.0]:
			_wall(d * 64.0 * e + perp * s * (hw + 5.0), d * 64.0 * e + perp * s * 170.0, 7.0, 2.0, wall)
			var g := d * 64.0 * e + perp * s * (hw + 5.0)
			_solid(Vector3(g.x, 10.0, g.y), Vector3(8.0, 20.0, 8.0), wall, -d.angle())
			defender_spots.append(Vector3(g.x, 20.3, g.y))
			var m := d * 62.0 * e + perp * s * 90.0
			defender_spots.append(Vector3(m.x, 7.3, m.y))
		MeshKit.tag = MeshKit.TAG_STEEL
		var top := d * 64.0 * e
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, -perp.angle()), Vector3(top.x, 17.0, top.y)), Vector3(hw * 2.0 + 14.0, 3.0, 4.0), Color(0.3, 0.3, 0.5, 1.0))
	# modules either side of the road, a radar dome, fuel, the pad
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var p := d * (-42.0 + k * 17.0) + perp * s * (hw + 26.0)
			MeshKit.tag = MeshKit.TAG_RED if k % 2 == 0 else MeshKit.TAG_WHITE
			_solid(Vector3(p.x, 3.0, p.y), Vector3(14.0, 4.5, 7.0), Color(0.5, 0.6, 0.6, 0.5), -d.angle())
			MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 0.8, p.y)), Vector3(1.0, 1.6, 1.0), Color(0.3, 0.3, 0.5, 1.0))
		_camp(14.0, 6, 2, 2, 0.0, perp * s * 85.0)
		_survivors(110, 0.0, 0.1, 4.0, perp * s * 85.0, Vector2(26, 26))
	MeshKit.tag = MeshKit.TAG_WHITE
	var dp := d * 20.0 + perp * 120.0
	_round(dp, 9.0, 9.0, Color(0.3, 0.4, 0.8, 1.0))
	MeshKit.dome(st, Vector3(dp.x, 9.0, dp.y), 11.0, Color(0.24, 0.4, 0.8, 1.0))
	MeshKit.tag = MeshKit.TAG_STEEL
	for k in 3:
		_round(-d * 30.0 - perp * (112.0 + k * 13.0), 5.0, 7.0, Color(0.3, 0.3, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_helicopter(-d * 10.0 - perp * 60.0, 0.5)
	_jams(2, 300.0, 1600.0)
	_mountains(3600.0, 8500.0, 1500.0, 0.18, 0.3)


# ================================================================ AO STARFALL
## Something came down here once. The station is an observatory on the floor of the crater, the
## rim is a ring of rock with a gap wherever a road cuts it, and a piece of it is still hot.
func _starfall() -> void:
	_arctic_light()
	info.merge({"wall_r": 66.0, "arrive": Vector2(72.0, 94.0), "refuge_h": 40.0}, true)
	_airfield(Vector2.from_angle(deg_to_rad(67.0)) * 2700.0, Vector2.from_angle(deg_to_rad(67.0)))
	_avenue_roads(70.0, 6000.0)
	# the rim, with its terraces inside and the slope outside
	for ring: Array in [[700.0, 0.4], [770.0, 1.0], [850.0, 0.55], [930.0, 0.25]]:
		var R: float = ring[0]
		var n := int(TAU * R / 34.0)
		for k in n:
			var a := TAU * k / n
			var p := Vector2.from_angle(a) * (R + rng.randf_range(-18.0, 18.0))
			if blocked(p, 24.0):
				continue
			var h := rng.randf_range(60.0, 130.0) * float(ring[1])
			MeshKit.tag = MeshKit.TAG_SNOW if rng.randf() < 0.35 else MeshKit.TAG_ROCK
			_solid(Vector3(p.x, h * 0.5 - 3.0, p.y), Vector3(rng.randf_range(44.0, 70.0), h, rng.randf_range(40.0, 60.0)), Color(rng.randf_range(0.2, 0.27), 1.0, 0.6, 1.0), -a + rng.randf_range(-0.3, 0.3), float(ring[1]) > 0.9)
	# rays of thrown rock, out across the ice
	MeshKit.tag = MeshKit.TAG_ROCK
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0 + 0.1
		var r := 980.0
		while r < 2700.0:
			var p := Vector2.from_angle(a + rng.randf_range(-0.03, 0.03)) * r
			if not blocked(p, 12.0) and not _reserved_at(p):
				var s := rng.randf_range(4.0, 16.0) * (1.0 - r / 4000.0)
				MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, s * 0.3, p.y)), Vector3(s, s * 0.7, s * 1.2), Color(rng.randf_range(0.2, 0.26), 1.0, 0.6, 1.0))
			r += rng.randf_range(20.0, 70.0)
	# the piece that's still warm, and the glass it made of the ice
	var hot := Vector2.from_angle(deg_to_rad(67.0)) * 330.0
	MeshKit.tag = MeshKit.TAG_DARK
	_flat(hot, Vector2(60, 60), Vector2(1, 0), 0.05, Color(0.3, 0.0, 0.2, 1.0))
	_solid(Vector3(hot.x, 5.0, hot.y), Vector3(16.0, 12.0, 13.0), Color(1.3, 0.0, 0.0, 1.0), 0.7)
	fires.append(Vector3(hot.x, 8.0, hot.y))
	# Tycho Observatory: the big dome, three small ones, a ring of dishes
	MeshKit.tag = MeshKit.TAG_WHITE
	_round(Vector2.ZERO, 20.0, 14.0, Color(0.3, 0.4, 0.8, 1.0))
	MeshKit.dome(st, Vector3(0, 14.0, 0), 20.0, Color(0.24, 0.4, 0.8, 1.0), 6, 20)
	MeshKit.tag = MeshKit.TAG_DARK
	MeshKit.box(st, Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0, 26.0, 9.0)), Vector3(5.0, 16.0, 3.0), Color(0.2, 0.2, 0.2, 1.0))
	for k in 3:
		var p := Vector2.from_angle(TAU * k / 3.0 + 0.5) * 42.0
		MeshKit.tag = MeshKit.TAG_WHITE
		_round(p, 7.0, 6.0, Color(0.3, 0.4, 0.8, 1.0))
		MeshKit.dome(st, Vector3(p.x, 6.0, p.y), 7.0, Color(0.24, 0.4, 0.8, 1.0))
		defender_spots.append(Vector3(p.x * 1.2, 6.3, p.y * 1.2))
	for k in 12:
		var a := TAU * k / 12.0
		var p := Vector2.from_angle(a) * 58.0
		MeshKit.tag = MeshKit.TAG_STEEL
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 3.0, p.y)), Vector3(0.8, 6.0, 0.8), Color(0.3, 0.3, 0.5, 1.0))
		MeshKit.tag = MeshKit.TAG_WHITE
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.9), Vector3(p.x, 7.0, p.y)), Vector3(0.5, 7.0, 7.0), Color(0.3, 0.4, 0.8, 1.0))
		defender_spots.append(Vector3(cos(a + 0.26) * 62.0, 4.3, sin(a + 0.26) * 62.0))
	MeshKit.tag = MeshKit.TAG_SNOW
	_ring_wall(66.0, 4.0, 4.0, 28, Color(0.2, 0.8, 1.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	for k in 4:
		var c := Vector2.from_angle(TAU * k / 4.0 + 1.3) * 40.0
		_camp(7.0, 4, 1, 1, 0.0, c)
		_survivors(55, 9.0, 0.1, 3.0, c)
	_jams(1, 300.0, 1500.0)
	_mountains(3600.0, 8500.0, 1100.0, 0.18, 0.3)


# ================================================================ AO CAUSEWAY
## A fort on an island in the middle of a lake. Five bridges are the only way over, each from a
## town on the shore, and every one of them is a third of a mile of open deck.
func _isles() -> void:
	var lake := Vector2(200.0, 640.0)
	info.merge({"wall_r": 96.0, "arrive": Vector2(102.0, 124.0), "refuge_h": 44.0, "ground": 3, "lake": lake}, true)
	for c in corridors:
		c["rmin"] = lake.y + 25.0
		c["bridge"] = Vector2(lake.x - 8.0, lake.y + 12.0)
	_airfield(Vector2.from_angle(deg_to_rad(54.0)) * 4200.0, Vector2.from_angle(deg_to_rad(54.0)))
	_landmarks(3, 860.0, 1400.0, true)
	var stone := Color(0.35, 0.8, 1.0, 1.0)
	# Fort Solace: five walls, a drum tower at each corner, pointing between the bridges
	MeshKit.tag = MeshKit.TAG_STONE
	_flat(Vector2.ZERO, Vector2(100, 100), Vector2(1, 0), 0.04, Color(0.32, 0.0, 0.6, 1.0))
	for k in 5:
		var a0 := deg_to_rad(54.0 + 72.0 * k)
		var v0 := Vector2.from_angle(a0) * 94.0
		var v1 := Vector2.from_angle(a0 + deg_to_rad(72.0)) * 94.0
		_wall(v0, v1, 9.0, 3.0, stone)
		_round(v0, 10.0, 15.0, stone)
		defender_spots.append(Vector3(v0.x, 15.3, v0.y))
		var mid := (v0 + v1) * 0.5
		_solid(Vector3(mid.x, 7.0, mid.y), Vector3(8.0, 14.0, 20.0), stone, -mid.angle())
		defender_spots.append(Vector3(mid.x * 0.95, 14.3, mid.y * 0.95))
	# the keep, in two drums
	_round(Vector2(-10, -8), 17.0, 22.0, stone)
	_round(Vector2(-10, -8), 11.0, 12.0, stone, 22.0)
	MeshKit.tag = MeshKit.TAG_BUILDING
	_solid(Vector3(34, 5.0, -34), Vector3(40.0, 10.0, 14.0), Color(0.38, 1.0, 1.0, 0.45), 0.6)
	_solid(Vector3(-44, 5.0, 36), Vector3(36.0, 10.0, 14.0), Color(0.38, 1.0, 1.0, 0.45), -0.5)
	MeshKit.tag = MeshKit.TAG_AUTO
	_camp(18.0, 10, 2, 4, 0.0, Vector2(24, 26))
	_helicopter(Vector2(-30, -48), 0.3)
	_survivors(230, 0.0, 0.1, 4.0, Vector2(24, 26), Vector2(26, 24))
	# the lighthouse on the point, and the rest of the island under trees
	var lp := Vector2.from_angle(deg_to_rad(126.0)) * 172.0
	MeshKit.tag = MeshKit.TAG_WHITE
	_round(lp, 4.5, 36.0, Color(0.36, 0.4, 0.6, 1.0))
	MeshKit.box(st, Transform3D(Basis(), Vector3(lp.x, 38.0, lp.y)), Vector3(4.0, 4.0, 4.0), Color(1.5, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	for k in 260:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(112.0, lake.x - 6.0)
		if not blocked(p, 5.0):
			_tree(p, 0.8)
	# jetties and the boats nobody is coming back for
	for k in 5:
		var a := deg_to_rad(54.0 + 72.0 * k + 14.0)
		var dj := Vector2.from_angle(a)
		MeshKit.tag = MeshKit.TAG_TIMBER
		_flat(dj * (lake.x + 14.0), Vector2(16.0, 2.0), dj, 0.5, Color(0.3, 0.3, 0.6, 1.0))
		MeshKit.tag = MeshKit.TAG_WHITE
		for j in 3:
			var bp := dj * (lake.x + 8.0 + j * 9.0) + Vector2(-dj.y, dj.x) * (5.0 if j % 2 == 0 else -5.0)
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, -a + rng.randf_range(-0.3, 0.3)), Vector3(bp.x, 0.6, bp.y)), Vector3(7.0, 1.4, 2.6), Color(0.3, 0.3, 0.5, 1.0))
	# rocks out in the lake, some with a tree or two
	for k in 26:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(lake.x + 60.0, lake.y - 60.0)
		if blocked(p, 40.0):
			continue
		var s := rng.randf_range(8.0, 26.0)
		MeshKit.tag = MeshKit.TAG_ROCK
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, 0.5, p.y)), Vector3(s, 3.0, s * rng.randf_range(0.6, 1.2)), Color(0.31, 1.0, 0.6, 1.0))
		MeshKit.tag = MeshKit.TAG_AUTO
		if s > 14.0:
			_tree(p, 0.7)
	# the bridges: deck, parapets, two towers each with their stays, a pier under every span
	for c in corridors:
		var d := Vector2.from_angle(float(c["ang"]))
		var side := Vector2(-d.y, d.x)
		var span: Vector2 = c["bridge"]
		var hw: float = c["hw"]
		var length := span.y - span.x
		MeshKit.tag = MeshKit.TAG_ASPHALT
		_flat(d * (span.x + span.y) * 0.5, Vector2(length * 0.5, hw + 1.0), d, 0.12, Color(0.36, 0.0, 0.6, 1.0))
		MeshKit.tag = MeshKit.TAG_CONCRETE
		for s: float in [-1.0, 1.0]:
			_wall(d * span.x + side * (hw + 0.8) * s, d * span.y + side * (hw + 0.8) * s, 1.3, 0.35, Color(0.3, 0.3, 0.3, 1.0), false)
		for f: float in [0.28, 0.72]:
			var p := d * lerpf(span.x, span.y, f)
			for s: float in [-1.0, 1.0]:
				var q := p + side * (hw + 2.2) * s
				MeshKit.tag = MeshKit.TAG_CONCRETE
				MeshKit.box(st, Transform3D(Basis(), Vector3(q.x, 24.0, q.y)), Vector3(2.6, 48.0, 2.6), Color(0.3, 0.4, 0.5, 1.0))
				MeshKit.tag = MeshKit.TAG_DARK
				for k in 5:
					for dirs: float in [-1.0, 1.0]:
						var anchor := p + d * dirs * (14.0 + k * 17.0) + side * (hw + 2.2) * s
						var top := Vector3(q.x, 46.0 - k * 2.5, q.y)
						var bot := Vector3(anchor.x, 1.0, anchor.y)
						MeshKit.box(st, Transform3D(Basis.looking_at(top - bot, Vector3.UP), (top + bot) * 0.5), Vector3(0.25, 0.25, top.distance_to(bot)), Color(0.24, 0.0, 0.0, 1.0))
			MeshKit.tag = MeshKit.TAG_CONCRETE
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, -d.angle()), Vector3(p.x, 47.0, p.y)), Vector3(2.6, 2.0, hw * 2.0 + 7.0), Color(0.3, 0.4, 0.5, 1.0))
		MeshKit.tag = MeshKit.TAG_AUTO
		for k in 7:
			var p := d * rng.randf_range(span.x + 10.0, span.y - 10.0) + side * rng.randf_range(-hw + 2.0, hw - 2.0)
			_car(Vector3(p.x, 0.72, p.y), rng.randf() * TAU)
		# a toll plaza at the shore end
		var tp := d * (lake.y + 40.0)
		MeshKit.tag = MeshKit.TAG_CONCRETE
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, -side.angle()), Vector3(tp.x, 6.5, tp.y)), Vector3(hw * 2.0 + 16.0, 1.0, 9.0), Color(0.34, 0.5, 0.7, 1.0))
		for s: float in [-1.0, 1.0]:
			var q := tp + side * (hw + 5.0) * s
			_solid(Vector3(q.x, 3.2, q.y), Vector3(4.0, 6.4, 5.0), Color(0.36, 0.8, 0.8, 0.5), -d.angle())
		MeshKit.tag = MeshKit.TAG_AUTO
	# a town at each bridgehead, woods along the rest of the shore
	_district(func(p: Vector2) -> bool: return p.length() > lake.y + 70.0 and p.length() < 1500.0 and blocked(p, 330.0), 0.0, true)
	_avenue_roads(lake.y, 3300.0)
	_avenue_lights(lake.y + 30.0, 1500.0, 40.0)
	_abandoned_cars(lake.y + 60.0, 1400.0, 18)
	_jams(3, lake.y + 80.0, 1400.0)
	_checkpoints(2, 1100.0)
	for k in 5200:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(lake.y + 8.0, 3000.0)
		if not blocked(p, 340.0 if p.length() < 1500.0 else 8.0) and not _reserved_at(p):
			_tree(p)


# ================================================================ maps for fighting on foot
## A box you can walk up: `a` is the foot of it on the ground, `b` the top edge, `rise` metres up.
func _ramp(a: Vector2, b: Vector2, rise: float, width: float, col: Color) -> void:
	var u := b - a
	var run := u.length()
	var bas := Basis(Vector3.UP, -u.angle()) * Basis(Vector3.BACK, atan2(rise, run))
	var mid := (a + b) * 0.5
	var c := Vector3(mid.x, rise * 0.5, mid.y) - bas.y * 0.15
	var size := Vector3(sqrt(run * run + rise * rise), 0.3, width)
	MeshKit.box(st, Transform3D(bas, c), size, col)
	_body(c, size, bas)


## A checkpoint: a square of HESCO with a gate in each face, a fighting platform in each corner
## with a ramp up to it, tents and people in the middle.
func _checkpoint(half: float) -> void:
	var hes := Color(0.31, 0.6, 1.0, 1.0)
	var deck := Color(0.33, 0.4, 0.6, 1.0)
	for s in 4:
		var n := Vector2.from_angle(s * PI * 0.5)
		var t := Vector2(-n.y, n.x)
		MeshKit.tag = MeshKit.TAG_HESCO
		for side: float in [-1.0, 1.0]:
			var mid := n * half + t * side * (half * 0.5 + 1.25)
			_solid(Vector3(mid.x, 1.3, mid.y), Vector3(half - 2.5, 2.6, 1.6), hes, -t.angle())
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var pc := Vector2(sx * (half - 3.2), sz * (half - 3.2))
			MeshKit.tag = MeshKit.TAG_TIMBER
			_solid(Vector3(pc.x, 4.0, pc.y), Vector3(4.6, 0.4, 4.6), deck)
			for lx: float in [-1.0, 1.0]:
				for lz: float in [-1.0, 1.0]:
					MeshKit.box(st, Transform3D(Basis(), Vector3(pc.x + lx * 2.0, 1.9, pc.y + lz * 2.0)), Vector3(0.3, 3.8, 0.3), deck)
			_ramp(Vector2(pc.x - sx * 11.3, pc.y), Vector2(pc.x - sx * 2.3, pc.y), 4.2, 2.2, deck)
			# sandbags along the two outward edges: low enough to fire over
			MeshKit.tag = MeshKit.TAG_HESCO
			_solid(Vector3(pc.x + sx * 2.0, 4.65, pc.y), Vector3(0.6, 0.9, 4.6), hes)
			_solid(Vector3(pc.x, 4.65, pc.y + sz * 2.0), Vector3(4.6, 0.9, 0.6), hes)
			defender_spots.append(Vector3(pc.x + sx * 1.2, 4.4, pc.y + sz * 1.2))
	MeshKit.tag = MeshKit.TAG_AUTO
	_camp(half * 0.5, 4, 1, 2, 0.0)
	_survivors(40, half * 0.55)
	info.merge({"wall_r": half + 2.0, "arrive": Vector2(half + 4.0, half + 15.0), "refuge_h": 6.0}, true)


## A three-sided sandbag position facing down the approach `d`, at p.
func _nest(p: Vector2, d: Vector2) -> void:
	var hes := Color(0.31, 0.6, 1.0, 1.0)
	var t := Vector2(-d.y, d.x)
	MeshKit.tag = MeshKit.TAG_HESCO
	var f := p + d * 1.6
	_solid(Vector3(f.x, 0.55, f.y), Vector3(4.4, 1.1, 0.9), hes, -t.angle())
	for s: float in [-1.0, 1.0]:
		var q := p + t * s * 2.2
		_solid(Vector3(q.x, 0.55, q.y), Vector3(3.2, 1.1, 0.9), hes, -d.angle())
	MeshKit.tag = MeshKit.TAG_AUTO


## AO GAUNTLET and AO CROSSFIRE: streets walled in by buildings from the checkpoint out to where
## the horde masses, with concrete barriers to fight from, traffic that never got out, and sandbag
## positions on the way back. The avenues are axis-aligned so the roofs get their furniture.
func _fpstown() -> void:
	info.merge({"ground": 0}, true)
	_checkpoint(18.0)
	_airfield(Vector2.from_angle(deg_to_rad(300.0)) * 4200.0, Vector2.from_angle(deg_to_rad(300.0)))
	_avenue_roads(22.0, 1100.0)
	MeshKit.tag = MeshKit.TAG_ASPHALT
	_flat(Vector2.ZERO, Vector2(46.0, 46.0), Vector2(1, 0), 0.05, Color(0.38, 0.0, 0.6, 1.0))
	for c in corridors:
		var ang: float = c["ang"]
		var d := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-d.y, d.x)
		var hw: float = c["hw"]
		var along_x := absf(d.x) > 0.5
		for s: float in [-1.0, 1.0]:
			var r := 50.0
			while r < 1050.0:
				if rng.randf() < 0.13:
					# an alley: a gap in the wall of buildings, shut off a little way in
					var gap := rng.randf_range(5.0, 7.0)
					var back := d * (r + gap * 0.5) + perp * s * (hw + 13.0)
					MeshKit.tag = MeshKit.TAG_CONCRETE
					if not blocked(back, 3.0):
						_solid(Vector3(back.x, 2.0, back.y), Vector3(gap + 1.0, 4.0, 0.6), Color(0.33, 0.6, 0.8, 1.0), -d.angle())
					r += gap
					continue
				var w := rng.randf_range(16.0, 38.0)
				var dep := rng.randf_range(15.0, 24.0)
				var h := rng.randf_range(8.0, 22.0) * (1.4 if r < 400.0 else 1.0)
				var cp := d * (r + w * 0.5) + perp * s * (hw + 2.6 + dep * 0.5)
				var ok := cp.length() > 60.0
				for q: Vector2 in [cp, cp + d * w * 0.5 + perp * dep * 0.5, cp + d * w * 0.5 - perp * dep * 0.5, cp - d * w * 0.5 + perp * dep * 0.5, cp - d * w * 0.5 - perp * dep * 0.5]:
					if blocked(q, 2.0) or maxf(absf(q.x), absf(q.y)) < 48.0:
						ok = false
				if ok:
					var heat := rng.randf_range(0.31, 0.39)
					var burnt := rng.randf() < 0.1
					MeshKit.tag = MeshKit.TAG_BURNT if burnt else MeshKit.TAG_BUILDING
					var sx := w if along_x else dep
					var sz := dep if along_x else w
					_solid(Vector3(cp.x, h * 0.5, cp.y), Vector3(sx, h, sz), Color(heat, 1.0, 1.0, 0.35))
					_rooftop(cp, sx, sz, h, heat, cp.length(), burnt, 2)
					if burnt:
						_rubble(cp, sx, sz)
					else:
						_street_face(cp, sx, sz, h, -perp * s, cp.length(), 2)
					# a taller block behind it, for the skyline
					if rng.randf() < 0.5:
						var bp := cp + perp * s * (dep * 0.5 + 16.0)
						if not blocked(bp, 14.0):
							MeshKit.tag = MeshKit.TAG_BUILDING
							_solid(Vector3(bp.x, h * 0.9, bp.y), Vector3(22.0, h * 1.8, 22.0), Color(heat, 1.0, 1.0, 0.35), 0.0, false)
				r += w + rng.randf_range(0.4, 1.6)
		# staggered concrete barriers across the street: cover to fight from and to fall back to
		var r2 := 95.0
		var k := 0
		while r2 < 900.0:
			MeshKit.tag = MeshKit.TAG_CONCRETE
			var slots := [-0.7, -0.25, 0.25, 0.7]
			var skip := k % 4
			for j in 4:
				if j == skip:
					continue
				var bp := d * (r2 + rng.randf_range(-1.5, 1.5)) + perp * float(slots[j]) * hw
				_solid(Vector3(bp.x, 0.48, bp.y), Vector3(3.6, 0.95, 0.7), Color(0.32, 0.6, 0.8, 1.0), -perp.angle() + rng.randf_range(-0.1, 0.1))
			var fp := d * (r2 - 3.0) + perp * (hw - 2.0) * (1.0 if k % 2 == 0 else -1.0)
			MeshKit.box(st, Transform3D(Basis(), Vector3(fp.x, 0.45, fp.y)), Vector3(0.7, 0.9, 0.7), Color(1.45, 0.0, 0.0, 1.0))
			fires.append(Vector3(fp.x, 1.0, fp.y))
			r2 += rng.randf_range(75.0, 100.0)
			k += 1
		for rn: float in [44.0, 150.0, 300.0]:
			_nest(d * rn + perp * (hw - 3.5) * (1.0 if int(rn) % 2 == 0 else -1.0), d)
	MeshKit.tag = MeshKit.TAG_AUTO
	_avenue_lights(60.0, 1000.0, 34.0)
	_jams(4, 130.0, 950.0)
	for k in 500:
		var p := Vector2(rng.randf_range(-1300, 1300), rng.randf_range(-1300, 1300))
		if not blocked(p, 70.0) and p.length() > 120.0:
			_tree(p)


## AO TRENCHLINE: open ground in front of an outpost, crossed by three lines of HESCO with gaps
## in them, a bunker on each you can get on top of, wire, wrecks and rock along both flanks.
func _fpsline() -> void:
	info.merge({"ground": 1}, true)
	_checkpoint(18.0)
	_airfield(Vector2.from_angle(deg_to_rad(200.0)) * 4200.0, Vector2.from_angle(deg_to_rad(200.0)))
	var hes := Color(0.31, 0.6, 1.0, 1.0)
	var c: Dictionary = corridors[0]
	var ang: float = c["ang"]
	var half: float = c["half"]
	var li := 0
	for lr: float in [120.0, 250.0, 400.0]:
		var n := int(2.0 * half * lr / 9.5)
		for k in n:
			if k % 4 == (1 + li) % 4:
				continue
			var a := ang - half + (float(k) + 0.5) / float(n) * 2.0 * half
			var p := Vector2.from_angle(a) * lr
			MeshKit.tag = MeshKit.TAG_HESCO
			_solid(Vector3(p.x, 0.65, p.y), Vector3(9.0, 1.3, 1.5), hes, -(a + PI * 0.5))
			# wire strung out in front of every other length
			if k % 2 == 0:
				var wp := Vector2.from_angle(a) * (lr + 9.0)
				MeshKit.tag = MeshKit.TAG_DARK
				MeshKit.box(st, Transform3D(Basis(Vector3.UP, -(a + PI * 0.5)), Vector3(wp.x, 0.5, wp.y)), Vector3(9.0, 0.9, 0.9), Color(0.27, 0.0, 0.0, 1.0))
		# the bunker: three walls, a roof you can reach by the ramp behind it
		var d := Vector2.from_angle(ang + (0.35 * half if li % 2 == 0 else -0.35 * half))
		var t := Vector2(-d.y, d.x)
		var bc := d * (lr - 8.0)
		MeshKit.tag = MeshKit.TAG_CONCRETE
		var con := Color(0.33, 0.6, 0.8, 1.0)
		var f := bc + d * 2.6
		_solid(Vector3(f.x, 1.5, f.y), Vector3(7.0, 1.2, 0.6), con, -t.angle())
		_solid(Vector3(f.x, 0.35, f.y), Vector3(7.0, 0.7, 0.6), con, -t.angle())
		for s: float in [-1.0, 1.0]:
			var q := bc + t * s * 3.2
			_solid(Vector3(q.x, 1.3, q.y), Vector3(5.8, 2.6, 0.6), con, -d.angle())
		_solid(Vector3(bc.x, 2.8, bc.y), Vector3(6.2, 0.4, 7.2), con, -d.angle())
		_ramp(bc - d * 10.6 + t * 4.6, bc - d * 3.0 + t * 4.6, 3.0, 2.2, con)
		_solid(Vector3((bc + t * 4.6).x, 2.8, (bc + t * 4.6).y), Vector3(6.2, 0.4, 2.4), con, -d.angle())
		_nest(d.rotated(-0.5 * half) * (lr - 14.0), d)
		li += 1
	# rock along both flanks, so the open ground has edges
	MeshKit.tag = MeshKit.TAG_ROCK
	for k in 150:
		var r := rng.randf_range(70.0, 1100.0)
		var s := 1.0 if k % 2 == 0 else -1.0
		var a := ang + s * (half + (8.0 + rng.randf_range(0.0, 26.0)) / r)
		var p := Vector2.from_angle(a) * r
		var sz := rng.randf_range(5.0, 16.0)
		_solid(Vector3(p.x, sz * 0.3, p.y), Vector3(sz, sz * rng.randf_range(0.5, 1.1), sz * rng.randf_range(0.7, 1.3)), Color(rng.randf_range(0.34, 0.4), 0.9, 1.0, 1.0), rng.randf() * TAU)
	MeshKit.tag = MeshKit.TAG_AUTO
	# what's left of the last column that tried to drive out
	for k in 26:
		var a := ang + rng.randf_range(-half, half) * 0.9
		var p := Vector2.from_angle(a) * rng.randf_range(90.0, 800.0)
		if rng.randf() < 0.25:
			_big_vehicle(Vector3(p.x, 0.0, p.y), rng.randf() * TAU, true)
		else:
			_car(Vector3(p.x, 0.72, p.y), rng.randf() * TAU, 0.6)
	for k in 260:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(140.0, 1500.0)
		if not blocked(p, 30.0):
			_tree(p, rng.randf_range(0.6, 1.0))


# ================================================================ AO HOMEFIELD
func _city() -> void:
	for i in 8:
		_avenue(i * 45.0, 20.0 if i % 2 == 0 else 15.0)
	_wedge(112.5, 13.0)
	_wedge(292.5, 13.0)
	info.merge({"wall_r": 58.0, "arrive": Vector2(60.0, 84.0), "refuge_h": 24.0, "ground": 0, "attract": Vector3(260, 0, 30)}, true)

	_airfield(Vector2.from_angle(deg_to_rad(22.5)) * 4200.0, Vector2.from_angle(deg_to_rad(22.5)))
	_landmarks(4, 520.0, 1020.0, true)
	_district(func(p: Vector2) -> bool: return maxf(absf(p.x), absf(p.y)) < 1150.0, 150.0)
	_avenue_roads(55.0, 3300.0)
	var lot := Color(0.38, 0.0, 0.6, 1.0)
	MeshKit.tag = MeshKit.TAG_ASPHALT
	for i in 72:
		var a0 := TAU * i / 72
		var a1 := TAU * (i + 1) / 72
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var y := Vector3(0, 0.05, 0)
		MeshKit.quad(st, d0 * 56.0 + y, d1 * 56.0 + y, d1 * 135.0 + y, d0 * 135.0 + y, Vector3.UP, lot)
	_stadium()
	for ring: float in [72.0, 82.0, 96.0, 106.0, 120.0, 128.0]:
		var n := int(TAU * ring / 3.1)
		for k in n:
			if rng.randf() < 0.5:
				var a := TAU * k / n
				_car(Vector3(cos(a) * ring, 0.72, sin(a) * ring), -a + PI * 0.5 + rng.randf_range(-0.08, 0.08))
	_abandoned_cars(150.0, 1100.0, 34)
	_avenue_lights(80.0, 1150.0, 38.0)
	_jams(4, 220.0, 1100.0)
	_barricades(230.0, 1150.0)
	_checkpoints(3, 950.0)
	_power_lines([1600.0, -1600.0, 2400.0, -2400.0], 1250.0, 3000.0)
	# the two wedges are city parks: lawns under the trees
	MeshKit.tag = MeshKit.TAG_GRASS
	for c in corridors:
		if int(c["type"]) != 1:
			continue
		var a: float = c["ang"]
		var hf: float = c["half"]
		for k in 22:
			var r0 := 170.0 + k * 45.0
			var r1 := r0 + 45.0
			var e0 := Vector3(cos(a - hf), 0, sin(a - hf))
			var e1 := Vector3(cos(a + hf), 0, sin(a + hf))
			var y := Vector3(0, 0.065, 0)
			MeshKit.quad(st, e0 * r0 + y, e1 * r0 + y, e1 * r1 + y, e0 * r1 + y, Vector3.UP, Color(0.25, 0.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	for k in 1500:
		var p := Vector2(rng.randf_range(-1150, 1150), rng.randf_range(-1150, 1150))
		if p.length() > 160.0 and in_wedge(p) and rng.randf() < 0.9:
			_tree(p)
	_x_city()
	_farmsteads(70, 1350.0, 3000.0)
	for k in 1800:
		var p := Vector2(rng.randf_range(-3000, 3000), rng.randf_range(-3000, 3000))
		if maxf(absf(p.x), absf(p.y)) < 1200.0:
			continue
		if rng.randf() < 0.5:
			p.x = round(p.x / 160.0) * 160.0 + rng.randf_range(-3, 3)
		else:
			p.y = round(p.y / 160.0) * 160.0 + rng.randf_range(-3, 3)
		_tree(p)


## Farms out in the patchwork beyond town: a house, a red barn, a silo and a few trees.
func _farmsteads(n: int, r0: float, r1: float) -> void:
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 30:
		tries += 1
		var p := Vector2(rng.randf_range(-r1, r1), rng.randf_range(-r1, r1))
		if maxf(absf(p.x), absf(p.y)) < r0 or blocked(p, 40.0) or _reserved_at(p):
			continue
		# set back from a field corner, so they line up with the hedgerows
		p = (p / 160.0).floor() * 160.0 + Vector2(rng.randf_range(20, 50), rng.randf_range(20, 50))
		if blocked(p, 40.0):
			continue
		var yaw := rng.randf_range(-0.1, 0.1) + (PI * 0.5 if rng.randf() < 0.5 else 0.0)
		var b := Basis(Vector3.UP, yaw)
		MeshKit.tag = MeshKit.TAG_BUILDING
		var hp := Vector3(p.x, 3.0, p.y)
		MeshKit.box(st, Transform3D(b, hp), Vector3(11.0, 6.0, 8.0), Color(rng.randf_range(0.3, 0.36), 1.0, 1.0, 0.5))
		_body(hp, Vector3(11.0, 6.0, 8.0), b)
		MeshKit.tag = MeshKit.TAG_RED
		var bp := Vector3(p.x, 4.5, p.y) + b * Vector3(18.0, 0, 6.0)
		MeshKit.box(st, Transform3D(b, bp), Vector3(12.0, 9.0, 20.0), Color(rng.randf_range(0.27, 0.31), 1.0, 1.0, 1.0))
		_body(bp, Vector3(12.0, 9.0, 20.0), b)
		MeshKit.tag = MeshKit.TAG_STEEL
		var sp := Vector3(p.x, 0.0, p.y) + b * Vector3(28.0, 0, -4.0)
		MeshKit.cylinder(st, sp, 3.0, 14.0, Color(0.27, 0.4, 0.6, 1.0), Color(0.25, 0.2, 0.5, 1.0), 12)
		MeshKit.tag = MeshKit.TAG_AUTO
		for k in rng.randi_range(2, 5):
			_tree(p + Vector2(rng.randf_range(-20, 12), rng.randf_range(-24, -12)))
		placed += 1


func _abandoned_cars(r0: float, r1: float, per: int) -> void:
	for c in corridors:
		if int(c["type"]) != 0:
			continue
		var a: float = c["ang"]
		var d := Vector2(cos(a), sin(a))
		var pp := Vector2(-d.y, d.x)
		for k in per:
			var p := d * rng.randf_range(maxf(r0, float(c["rmin"]) - 200.0), r1) + pp * rng.randf_range(-float(c["hw"]) + 3.0, float(c["hw"]) - 3.0)
			_car(Vector3(p.x, 0.72, p.y), rng.randf() * TAU)


func _stadium() -> void:
	var seg := 64
	var up := Vector3.UP
	var wall := Color(0.37, 1.0, 1.0, 0.55)
	var rim := Color(0.35, 0.4, 0.6, 1.0)
	var bowl := Color(0.45, 0.3, 1.0, 1.0)
	var field := Color(0.33, 0.0, 0.8, 1.0)
	var R := 52.0
	var F := 34.0
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var nm := ((d0 + d1) * 0.5).normalized()
		MeshKit.tag = MeshKit.TAG_CONCRETE
		MeshKit.quad(st, d0 * R, d1 * R, d1 * R + up * 21.0, d0 * R + up * 21.0, nm, wall)
		MeshKit.quad(st, d0 * R + up * 21.0, d1 * R + up * 21.0, d1 * 49.0 + up * 21.0, d0 * 49.0 + up * 21.0, up, rim)
		var bn := (-nm * 18.0 + up * 15.0).normalized()
		MeshKit.tag = MeshKit.TAG_SEATS
		MeshKit.quad(st, d0 * 49.0 + up * 21.0, d1 * 49.0 + up * 21.0, d1 * F + up * 3.0, d0 * F + up * 3.0, bn, bowl)
		MeshKit.tag = MeshKit.TAG_CONCRETE
		MeshKit.quad(st, d0 * F + up * 3.0, d1 * F + up * 3.0, d1 * F, d0 * F, -nm, wall)
		var y := up * 0.3
		MeshKit.tag = MeshKit.TAG_GRASS
		MeshKit.quad(st, y, y, d1 * F + y, d0 * F + y, up, field)
		if i % 2 == 0:
			var mid := TAU * (i + 1) / seg
			var dm := Vector3(cos(mid), 0, sin(mid))
			_body(dm * 43.0 + up * 10.5, Vector3(2.0 * R * sin(TAU / seg) + 0.5, 21.0, 18.0), Basis(Vector3.UP, -(mid + PI * 0.5)))
	MeshKit.tag = MeshKit.TAG_STEEL
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		MeshKit.box(st, Transform3D(Basis(), d * 56.0 + up * 21.0), Vector3(1.6, 42.0, 1.6), Color(0.3, 0.0, 0.3, 1.0))
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, -a), d * 56.0 + up * 43.0), Vector3(1.4, 3.0, 6.0), Color(1.15, 0.8, 0.0, 1.0))
	# pitch markings: halfway line and centre circle
	MeshKit.tag = MeshKit.TAG_WHITE
	_flat(Vector2.ZERO, Vector2(0.3, 30.0), Vector2(1, 0), 0.33, Color(0.33, 0.0, 0.8, 1.0))
	_camp(27.0, 22, 9, 7, 0.0)
	MeshKit.tag = MeshKit.TAG_CONTAINER
	for k in 30:
		var a := TAU * k / 30.0 + rng.randf_range(-0.02, 0.02)
		var d := Vector3(cos(a), 0, sin(a))
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, -(a + PI * 0.5)), d * 58.5 + up * 1.3), Vector3(12.2, 2.6, 2.45), Color(rng.randf_range(0.22, 0.27), 0.6, 0.3, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_survivors(260, 30.0, 0.3, 6.0)
	for k in 70:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(37.0, 47.0)
		survivor_spots.append([Vector3(cos(a) * rr, 3.0 + (rr - F) / 15.0 * 18.0, sin(a) * rr), 0.4])
	for k in 24:
		var a := TAU * k / 24.0
		defender_spots.append(Vector3(cos(a) * 50.5, 21.2, sin(a) * 50.5))


## Refugee camp: tents, trucks with warm engines and cooking fires within radius r.
func _camp(r: float, tents: int, trucks: int, fires: int, y: float, center := Vector2.ZERO) -> void:
	var prev := MeshKit.tag
	MeshKit.tag = MeshKit.TAG_TENT
	for k in tents:
		var p := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.0, r)
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(p.x, y + 1.3, p.y)), Vector3(4.0, 2.6, 6.0), Color(rng.randf_range(0.5, 0.64), 0.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_OLIVE
	for k in trucks:
		var p := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(5.0, r)
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		MeshKit.box(st, Transform3D(b, Vector3(p.x, y + 1.4, p.y)), Vector3(2.5, 2.8, 7.5), Color(0.3, 0.2, 0.4, 1.0))
		MeshKit.box(st, Transform3D(b, Vector3(p.x, y + 1.1, p.y) + b * Vector3(0, 0, -3.3)), Vector3(2.2, 1.2, 1.0), Color(0.8, 0.0, 0.0, 1.0))
	for k in fires:
		var p := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, r * 0.9)
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, y + 0.3, p.y)), Vector3(1.2, 0.6, 1.2), Color(1.5, 0.0, 0.0, 1.0))
		self.fires.append(Vector3(p.x, y + 0.9, p.y))
	MeshKit.tag = prev


# ================================================================ AO ANVIL
func _desert() -> void:
	_avenue(0.0, 14.0)
	_avenue(180.0, 14.0)
	for a: float in [50.0, 125.0, 235.0, 305.0]:
		_wedge(a, 18.0)
	info.merge({"wall_r": 82.0, "arrive": Vector2(88.0, 110.0), "refuge_h": 14.0, "ground": 1,
		"attract": Vector3(-220, 0, 260), "haze_heat": 0.24, "haze_dist": 15000.0,
		"sun": Vector3(-0.3, 0.85, 0.42), "sky": Vector3(0.8, 0.76, 0.68), "tv_fog": 9000.0}, true)

	_airfield(Vector2(0.0, 2400.0), Vector2(0.0, 1.0))
	_landmarks(3, 600.0, 1400.0, false)
	# the highway and its wrecks
	_avenue_roads(84.0, 6000.0, 0.36)
	_abandoned_cars(150.0, 1600.0, 40)
	_avenue_lights(110.0, 700.0, 60.0)
	_jams(3, 300.0, 1600.0)
	_checkpoints(1, 1200.0)

	# FOB Anvil: an octagon of HESCO bastions with guard towers at every corner
	var rv := 75.0 / cos(PI / 8.0)
	var hesco := Color(0.33, 0.8, 1.0, 1.0)
	MeshKit.tag = MeshKit.TAG_DIRT
	_flat(Vector2.ZERO, Vector2(rv * 0.92, rv * 0.92), Vector2(1, 0), 0.03, Color(0.3, 0.0, 0.6, 1.0))
	for k in 8:
		var a0 := PI / 8.0 + k * PI / 4.0
		var a1 := a0 + PI / 4.0
		var v0 := Vector2(cos(a0), sin(a0)) * rv
		var v1 := Vector2(cos(a1), sin(a1)) * rv
		MeshKit.tag = MeshKit.TAG_HESCO
		_wall(v0, v1, 2.4, 1.4, hesco)
		_wall(v0 * 0.985, v1 * 0.985, 3.6, 0.7, Color(0.31, 0.6, 1.0, 1.0), false)
		MeshKit.tag = MeshKit.TAG_TIMBER
		_solid(Vector3(v0.x, 4.5, v0.y), Vector3(4.0, 9.0, 4.0), Color(0.3, 0.4, 0.8, 1.0))
		MeshKit.tag = MeshKit.TAG_OLIVE
		MeshKit.box(st, Transform3D(Basis(), Vector3(v0.x, 9.8, v0.y)), Vector3(4.6, 2.2, 4.6), Color(0.55, 0.2, 0.5, 1.0))
		defender_spots.append(Vector3(v0.x * 0.98, 10.0, v0.y * 0.98))
		var mid := (v0 + v1) * 0.5
		defender_spots.append(Vector3(mid.x * 0.97, 2.6, mid.y * 0.97))
	# inside the wire
	MeshKit.tag = MeshKit.TAG_TENT
	for row in 3:
		for k in 6:
			_solid(Vector3(-36.0 + k * 11.0, 1.8, -40.0 + row * 9.0), Vector3(9.0, 3.6, 5.0), Color(rng.randf_range(0.5, 0.6), 0.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_solid(Vector3(20, 3.0, 10), Vector3(22.0, 6.0, 12.0), Color(0.42, 1.0, 1.0, 0.4))
	MeshKit.tag = MeshKit.TAG_STEEL
	_solid(Vector3(-15, 7.0, 25), Vector3(4.0, 14.0, 4.0), Color(0.33, 0.4, 0.6, 1.0))
	MeshKit.cylinder(st, Vector3(-15, 14, 25), 4.0, 5.0, Color(0.35, 0.4, 0.6, 1.0), Color(0.3, 0.2, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_OLIVE
	for k in 8:
		var p := Vector2(rng.randf_range(-30, 50), rng.randf_range(30, 55))
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.6, p.y)), Vector3(3.0, 3.2, 7.0), Color(0.29, 0.3, 0.4, 1.0))
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.4, p.y) + b * Vector3(0, 0, -3.0)), Vector3(2.4, 1.4, 1.0), Color(0.8, 0.0, 0.0, 1.0))
	# helipad with a parked Black Hawk
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_flat(Vector2(-45, -5), Vector2(13, 13), Vector2(1, 0), 0.07, Color(0.38, 0.0, 0.5, 1.0))
	_helicopter(Vector2(-45, -5), 0.0)
	# generators and the burn pit
	MeshKit.tag = MeshKit.TAG_OLIVE
	for k in 3:
		_solid(Vector3(45.0, 1.2, -20.0 + k * 6.0), Vector3(2.5, 2.4, 4.5), Color(0.85, 0.2, 0.2, 1.0))
	MeshKit.box(st, Transform3D(Basis(), Vector3(48, 0.3, -48)), Vector3(7.0, 0.6, 7.0), Color(1.6, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_survivors(220, 58.0, 0.0, 5.0)

	_x_desert()
	# a mud-brick village in the gaps between the approach wedges
	var placed := 0
	var tries := 0
	while placed < 70 and tries < 2000:
		tries += 1
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(260.0, 1150.0)
		var size := rng.randf_range(18.0, 34.0)
		if blocked(p, size) or blocked(p + Vector2(size, size) * 0.5, 5.0) or blocked(p - Vector2(size, size) * 0.5, 5.0) or _reserved_at(p):
			continue
		_compound(p, size)
		placed += 1
		if rng.randf() < 0.5:
			_tree(p + Vector2(size * 0.8, rng.randf_range(-size, size)), 0.6)
	# boulders that hold the day's heat
	MeshKit.tag = MeshKit.TAG_ROCK
	for k in 900:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(130.0, 2600.0)
		if _reserved_at(p):
			continue
		var s := rng.randf_range(1.0, 4.5)
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), Vector3(p.x, s * 0.3, p.y)), Vector3(s, s * 0.7, s * 1.2), Color(rng.randf_range(0.28, 0.35), 1.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	for k in 260:
		_tree(Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(200.0, 2500.0), 0.35)
	_mountains(3300.0, 8000.0, 950.0, 0.29, 0.4)


## A walled qalat compound: courtyard wall and rooms of sun-baked mud brick.
func _compound(c: Vector2, size: float) -> void:
	MeshKit.tag = MeshKit.TAG_MUD
	var yaw := rng.randf() * TAU
	var b := Basis(Vector3.UP, yaw)
	var h := size * 0.5
	var mud := Color(rng.randf_range(0.33, 0.37), 1.0, 1.0, 1.0)
	# swept-earth courtyard
	MeshKit.tag = MeshKit.TAG_DIRT
	MeshKit.box(st, Transform3D(b, Vector3(c.x, 0.04, c.y)), Vector3(size, 0.08, size), Color(mud.r - 0.02, 0.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_MUD
	for side in [[Vector3(0, 0, -h), size], [Vector3(0, 0, h), size], [Vector3(-h, 0, 0), size], [Vector3(h, 0, 0), size]]:
		var off: Vector3 = side[0]
		var along_x := absf(off.z) > 0.0
		var sz := Vector3(size, 3.2, 0.7) if along_x else Vector3(0.7, 3.2, size)
		MeshKit.box(st, Transform3D(b, Vector3(c.x, 1.6, c.y) + b * off), sz, mud)
	for k in rng.randi_range(1, 3):
		var off := Vector3(rng.randf_range(-h + 4, h - 4), 0, -h + 3.0) if k % 2 == 0 else Vector3(-h + 3.0, 0, rng.randf_range(-h + 4, h - 4))
		var rs := Vector3(rng.randf_range(5, 9), rng.randf_range(3.5, 5.0), 5.0)
		var center := Vector3(c.x, rs.y * 0.5, c.y) + b * off
		MeshKit.box(st, Transform3D(b, center), rs, Color(rng.randf_range(0.36, 0.41), 1.0, 1.0, 0.6))
		_body(center, rs, b)
	MeshKit.tag = MeshKit.TAG_AUTO


# ================================================================ AO TRIDENT
func _port() -> void:
	for a: float in [200.0, 235.0, 305.0, 340.0]:
		_avenue(a, 16.0)
	_avenue(270.0, 22.0)
	_wedge(252.5, 6.0)
	_wedge(287.5, 6.0)
	info.merge({"wall_r": 100.0, "arrive": Vector2(104.0, 124.0), "refuge_h": 30.0, "ground": 2,
		"attract": Vector3(-60, 0, -330)}, true)

	# quay apron along the waterline
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_flat(Vector2(0, 5), Vector2(1600, 35), Vector2(1, 0), 0.05, Color(0.37, 0.0, 0.5, 1.0))
	# the container yard is paved too
	MeshKit.tag = MeshKit.TAG_ASPHALT
	_flat(Vector2(0, -300), Vector2(830, 265), Vector2(1, 0), 0.04, Color(0.35, 0.0, 0.5, 1.0))
	_airfield(Vector2(2500.0, -150.0), Vector2(1.0, 0.0))
	_landmarks(3, 650.0, 1350.0, true)
	_district(func(p: Vector2) -> bool: return p.y < -540.0 and p.length() < 1500.0, 0.0)
	_avenue_roads(100.0, 3300.0)
	_abandoned_cars(150.0, 1300.0, 26)
	_avenue_lights(110.0, 1500.0, 38.0)
	_jams(3, 300.0, 1300.0)

	# the hospital ship alongside the quay: white hull, red crosses
	MeshKit.tag = MeshKit.TAG_WHITE
	_solid(Vector3(0, 6.5, 78), Vector3(250.0, 13.0, 32.0), Color(0.33, 1.0, 0.6, 1.0))
	_solid(Vector3(-92, 23.0, 78), Vector3(30.0, 20.0, 28.0), Color(0.4, 1.0, 1.0, 0.4))
	MeshKit.box(st, Transform3D(Basis(), Vector3(-75, 30.0, 78)), Vector3(4.0, 3.0, 34.0), Color(0.38, 0.4, 1.0, 1.0))
	MeshKit.tag = MeshKit.TAG_RED
	MeshKit.box(st, Transform3D(Basis(), Vector3(-92, 38.0, 78)), Vector3(8.0, 10.0, 8.0), Color(0.95, 0.0, 0.0, 1.0))
	for side: float in [-1.0, 1.0]:
		for x: float in [-30.0, 60.0]:
			MeshKit.box(st, Transform3D(Basis(), Vector3(x, 7.0, 78 + 16.1 * side)), Vector3(10.0, 2.6, 0.2), Color(0.33, 1.0, 0.6, 1.0))
			MeshKit.box(st, Transform3D(Basis(), Vector3(x, 7.0, 78 + 16.1 * side)), Vector3(2.6, 10.0, 0.2), Color(0.33, 1.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	_flat(Vector2(102, 78), Vector2(13, 13), Vector2(1, 0), 13.05, Color(0.36, 0.0, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_CONTAINER
	for k in 6:
		MeshKit.box(st, Transform3D(Basis(), Vector3(-40.0 + k * 22.0, 13.8, 78)), Vector3(14.0, 1.6, 18.0), Color(rng.randf_range(0.28, 0.32), 0.2, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_survivors(180, 0.0, 13.2, 3.0, Vector2(15, 78), Vector2(85, 12))
	_survivors(90, 0.0, 0.1, 5.0, Vector2(0, 22), Vector2(110, 12))

	# terminal building and a container barricade around the landward side
	MeshKit.tag = MeshKit.TAG_GLASS
	_solid(Vector3(0, 8.0, -42), Vector3(70.0, 16.0, 26.0), Color(0.4, 1.0, 1.0, 0.4))
	MeshKit.tag = MeshKit.TAG_CONTAINER
	for k in 34:
		var a := deg_to_rad(184.0 + k * 5.2)
		var d := Vector3(cos(a), 0, sin(a))
		_solid(d * 98.0 + Vector3.UP * 1.3, Vector3(12.2, 2.6, 2.45), Color(rng.randf_range(0.22, 0.27), 0.6, 0.3, 1.0), -(a + PI * 0.5))
		if k % 2 == 0:
			defender_spots.append(d * 97.0 + Vector3.UP * 2.8)
	for k in 6:
		defender_spots.append(Vector3(-30.0 + k * 12.0, 16.4, -45.0))

	# gantry cranes along the quay
	for x: float in [-380.0, -260.0, -150.0, 150.0, 260.0, 380.0]:
		var steel := Color(0.27, 0.4, 0.3, 1.0)
		MeshKit.tag = MeshKit.TAG_YELLOW
		for lx: float in [-10.0, 10.0]:
			for lz: float in [15.0, 38.0]:
				_solid(Vector3(x + lx, 21.0, lz), Vector3(1.6, 42.0, 1.6), steel)
		MeshKit.box(st, Transform3D(Basis(), Vector3(x, 43.0, 45.0)), Vector3(22.0, 2.5, 100.0), steel)
		MeshKit.tag = MeshKit.TAG_WHITE
		MeshKit.box(st, Transform3D(Basis(), Vector3(x, 46.0, 30.0)), Vector3(8.0, 4.0, 10.0), Color(0.5, 0.3, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO

	# container stacks in yard blocks between the avenues
	MeshKit.tag = MeshKit.TAG_CONTAINER
	for gx in range(-6, 6):
		for gz in range(0, 9):
			var bx := gx * 138.0 + 6.0
			var bz := -130.0 - gz * 40.0
			var block_center := Vector2(bx + 63.0, bz - 8.0)
			if blocked(block_center, 70.0) or block_center.length() < 130.0:
				continue
			var tallest := 0.0
			for row in 6:
				for bay in 10:
					if rng.randf() > 0.85:
						continue
					var p := Vector2(bx + bay * 12.8 + 6.1, bz - row * 2.8)
					if blocked(p, 3.0):
						continue
					var hgt := rng.randi_range(1, 5)
					tallest = maxf(tallest, hgt * 2.6)
					var heat := rng.randf_range(0.2, 0.31)
					if rng.randf() < 0.08:
						heat = rng.randf_range(0.45, 0.55)
					MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, hgt * 1.3, p.y)), Vector3(12.2, hgt * 2.6, 2.44), Color(heat, 0.5, 0.3, 1.0))
			if tallest > 0.0:
				_body(Vector3(bx + 63.0, 3.9, bz - 7.0), Vector3(128.0, 7.8, 17.0))
	# fuel tank farm to the east
	MeshKit.tag = MeshKit.TAG_WHITE
	for k in 8:
		var c := Vector2(820.0 + (k % 4) * 45.0, -90.0 - int(k / 4) * 50.0)
		if blocked(c, 25.0):
			continue
		MeshKit.cylinder(st, Vector3(c.x, 0, c.y), 17.0, 14.0, Color(0.37, 1.0, 0.6, 1.0), Color(0.31, 0.3, 0.5, 1.0))
		_body(Vector3(c.x, 7.0, c.y), Vector3(30.0, 14.0, 30.0))
	_x_port()
	# a breakwater out to sea, and its light
	MeshKit.tag = MeshKit.TAG_STONE
	MeshKit.box(st, Transform3D(Basis(), Vector3(-200, 1.5, 520)), Vector3(1400.0, 3.0, 12.0), Color(0.31, 0.5, 1.0, 1.0))
	MeshKit.tag = MeshKit.TAG_RED
	MeshKit.box(st, Transform3D(Basis(), Vector3(500, 10.0, 520)), Vector3(5.0, 20.0, 5.0), Color(0.45, 0.2, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	for k in 400:
		var p := Vector2(rng.randf_range(-1500, 1500), rng.randf_range(-1500, -560))
		if not blocked(p, 3.0) and rng.randf() < 0.4:
			_tree(p)


# ================================================================ AO GALLOWS
func _river() -> void:
	var bridges := [[90.0, 10.0], [250.0, 10.0], [290.0, 10.0], [25.0, 8.0]]
	for b in bridges:
		var c := _avenue(float(b[0]), float(b[1]))
		var d := Vector2(cos(float(c["ang"])), sin(float(c["ang"])))
		var r_isl := 0.0
		while not is_water(d * r_isl) and r_isl < 400.0:
			r_isl += 2.0
		var r_land := r_isl
		while is_water(d * r_land) and r_land < 1500.0:
			r_land += 2.0
		c["rmin"] = r_land + 25.0
		c["bridge"] = Vector2(r_isl - 6.0, r_land + 12.0)
	info.merge({"wall_r": 100.0, "arrive": Vector2(108.0, 126.0), "refuge_h": 20.0, "ground": 3,
		"attract": Vector3(-30, 0, -360)}, true)

	# Blackwater Prison
	var wall := Color(0.35, 0.8, 1.0, 1.0)
	var hx := 85.0
	var hz := 60.0
	var corners := [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]
	MeshKit.tag = MeshKit.TAG_GRASS
	_flat(Vector2.ZERO, Vector2(225, 155), Vector2(1, 0), 0.02, Color(0.24, 0.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_flat(Vector2.ZERO, Vector2(hx, hz), Vector2(1, 0), 0.03, Color(0.32, 0.0, 0.6, 1.0))
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		_wall(a, b, 7.0, 1.4, wall)
		for t: float in [0.0, 0.5]:
			var p := a.lerp(b, t)
			_solid(Vector3(p.x, 7.0, p.y), Vector3(5.0, 14.0, 5.0), Color(0.33, 0.4, 0.8, 1.0))
			MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 15.0, p.y)), Vector3(6.0, 3.0, 6.0), Color(0.58, 0.2, 0.5, 1.0))
			defender_spots.append(Vector3(p.x * 0.97, 16.6, p.y * 0.97))
		for t: float in [0.25, 0.75]:
			var p := a.lerp(b, t)
			defender_spots.append(Vector3(p.x * 0.98, 7.3, p.y * 0.98))
	for k in 3:
		_solid(Vector3(-45.0 + k * 30.0, 7.0, -28.0), Vector3(14.0, 14.0, 52.0) if k != 1 else Vector3(14.0, 18.0, 52.0), Color(0.39, 1.0, 1.0, 0.4))
	MeshKit.tag = MeshKit.TAG_BUILDING
	_solid(Vector3(45, 6.0, 30), Vector3(40.0, 12.0, 20.0), Color(0.4, 1.0, 1.0, 0.45))
	MeshKit.tag = MeshKit.TAG_STEEL
	_solid(Vector3(60, 9.0, -35), Vector3(4.0, 18.0, 4.0), Color(0.33, 0.3, 0.6, 1.0))
	MeshKit.cylinder(st, Vector3(60, 18, -35), 5.0, 6.0, Color(0.34, 0.4, 0.6, 1.0), Color(0.3, 0.2, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	_wall(Vector2(-78, -54), Vector2(78, -54), 4.0, 0.3, Color(0.26, 0.2, 0.3, 1.0), false)
	_wall(Vector2(-78, 54), Vector2(78, 54), 4.0, 0.3, Color(0.26, 0.2, 0.3, 1.0), false)
	MeshKit.tag = MeshKit.TAG_ASPHALT
	_flat(Vector2(-20, 28), Vector2(42, 20), Vector2(1, 0), 0.06, Color(0.36, 0.0, 0.6, 1.0))
	_camp(18.0, 10, 3, 4, 0.0, Vector2(-20, 28))
	MeshKit.tag = MeshKit.TAG_AUTO
	_survivors(220, 0.0, 0.1, 4.0, Vector2(-20, 28), Vector2(40, 18))
	_survivors(60, 0.0, 0.1, 3.0, Vector2(0, -8), Vector2(70, 8))
	for k in 160:
		var p := Vector2(rng.randf_range(-225, 225), rng.randf_range(-155, 155))
		if not is_water(p) and (absf(p.x) > hx + 12.0 or absf(p.y) > hz + 12.0) and not blocked(p, 4.0):
			_tree(p, 0.8)

	# the bridges
	for c in corridors:
		var a: float = c["ang"]
		var d := Vector2(cos(a), sin(a))
		var span: Vector2 = c["bridge"]
		var hw: float = c["hw"]
		var mid := d * (span.x + span.y) * 0.5
		MeshKit.tag = MeshKit.TAG_ASPHALT
		_flat(mid, Vector2((span.y - span.x) * 0.5, hw + 1.0), d, 0.12, Color(0.36, 0.0, 0.6, 1.0))
		var side := Vector2(-d.y, d.x)
		MeshKit.tag = MeshKit.TAG_CONCRETE
		for s: float in [-1.0, 1.0]:
			var a0 := d * span.x + side * (hw + 0.8) * s
			var a1 := d * span.y + side * (hw + 0.8) * s
			_wall(a0, a1, 1.3, 0.35, Color(0.3, 0.3, 0.3, 1.0), false)
		var length := span.y - span.x
		MeshKit.tag = MeshKit.TAG_STEEL if hw < 9.0 else MeshKit.TAG_CONCRETE
		if hw < 9.0:
			# rail bridge: steel truss
			var n := int(length / 14.0)
			for k in n:
				var p := d * (span.x + (k + 0.5) * length / n)
				for s: float in [-1.0, 1.0]:
					var q := p + side * (hw + 0.5) * s
					MeshKit.box(st, Transform3D(Basis(Vector3.UP, -d.angle()).rotated(Vector3(-d.y, 0, d.x).normalized(), 0.7 if k % 2 == 0 else -0.7), Vector3(q.x, 6.0, q.y)), Vector3(17.0, 0.6, 0.6), Color(0.26, 0.3, 0.3, 1.0))
				MeshKit.box(st, Transform3D(Basis(Vector3.UP, -d.angle()), Vector3(p.x, 11.5, p.y)), Vector3(length / n, 0.8, hw * 2.0 + 1.0), Color(0.25, 0.3, 0.3, 1.0))
		else:
			# road bridges: two towers with cable stays
			for f: float in [0.3, 0.7]:
				var p := d * lerpf(span.x, span.y, f)
				for s: float in [-1.0, 1.0]:
					var q := p + side * (hw + 2.0) * s
					MeshKit.box(st, Transform3D(Basis(), Vector3(q.x, 22.0, q.y)), Vector3(2.5, 44.0, 2.5), Color(0.3, 0.4, 0.5, 1.0))
					for k in 4:
						for dirs: float in [-1.0, 1.0]:
							var anchor := p + d * dirs * (12.0 + k * 14.0) + side * (hw + 2.0) * s
							var top := Vector3(q.x, 42.0 - k * 2.0, q.y)
							var bot := Vector3(anchor.x, 1.0, anchor.y)
							var cm := (top + bot) * 0.5
							var lb := Basis.looking_at(top - bot, Vector3.UP)
							MeshKit.tag = MeshKit.TAG_DARK
							MeshKit.box(st, Transform3D(lb, cm), Vector3(0.25, 0.25, top.distance_to(bot)), Color(0.24, 0.0, 0.0, 1.0))
							MeshKit.tag = MeshKit.TAG_CONCRETE
		MeshKit.tag = MeshKit.TAG_AUTO
		for k in 4:
			var p := d * rng.randf_range(span.x + 10.0, span.y - 10.0) + side * rng.randf_range(-hw + 2.0, hw - 2.0)
			_car(Vector3(p.x, 0.72, p.y), rng.randf() * TAU)

	# towns on both banks
	_airfield(Vector2(-3200.0, -900.0), Vector2(1.0, 0.0))
	_landmarks(3, 600.0, 1300.0, true)
	_district(func(p: Vector2) -> bool: return p.length() < 1450.0 and absf(p.y - 25.0 * sin(p.x * 0.004)) > 300.0, 0.0, true)
	_avenue_roads(150.0, 3300.0)
	_abandoned_cars(300.0, 1300.0, 20)
	_avenue_lights(300.0, 1450.0, 40.0)
	_jams(2, 400.0, 1300.0)
	_checkpoints(2, 900.0)
	_x_river()
	for k in 1400:
		var p := Vector2(rng.randf_range(-2200, 2200), 0.0)
		var m := 25.0 * sin(p.x * 0.004)
		p.y = m + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(276.0, 300.0)
		if not blocked(p, 3.0):
			_tree(p)


# ================================================================ AO FROSTBITE
func _arctic() -> void:
	_avenue(20.0, 25.0)
	_avenue(175.0, 10.0)
	for a: float in [75.0, 135.0, 215.0, 268.0, 325.0]:
		_wedge(a, 15.0)
	info.merge({"wall_r": 72.0, "arrive": Vector2(78.0, 98.0), "refuge_h": 18.0, "ground": 4,
		"attract": Vector3(-150, 0, -280), "haze_heat": 0.12, "haze_dist": 6500.0,
		"sun": Vector3(-0.6, 0.35, 0.72), "sky": Vector3(0.82, 0.87, 0.94), "tv_fog": 5000.0}, true)

	_avenue_roads(70.0, 3300.0, 0.13)
	_airfield(Vector2.from_angle(deg_to_rad(40.0)) * 2500.0, Vector2.from_angle(deg_to_rad(40.0)))
	_landmarks(3, 500.0, 1400.0, false)
	# skiway edge lights
	MeshKit.tag = MeshKit.TAG_WHITE
	var skd := Vector2(cos(deg_to_rad(20.0)), sin(deg_to_rad(20.0)))
	var skp := Vector2(-skd.y, skd.x)
	for k in 24:
		for s: float in [-1.0, 1.0]:
			var lp := skd * (110.0 + k * 60.0) + skp * 27.0 * s
			MeshKit.box(st, Transform3D(Basis(), Vector3(lp.x, 0.4, lp.y)), Vector3(0.5, 0.8, 0.5), Color(1.12, 0.8, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO

	# Kepler Station: red modules on stilts around a white hub
	var stilt := Color(0.15, 0.0, 0.0, 1.0)
	MeshKit.tag = MeshKit.TAG_WHITE
	_solid(Vector3(0, 7.0, 0), Vector3(20.0, 7.0, 20.0), Color(0.46, 1.0, 1.0, 0.4))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var d := Vector2(cos(a), sin(a))
		var c := d * 30.0
		MeshKit.tag = MeshKit.TAG_RED
		_solid(Vector3(c.x, 6.0, c.y), Vector3(28.0, 5.0, 9.0), Color(0.43, 1.0, 1.0, 0.4), -a)
		MeshKit.tag = MeshKit.TAG_WHITE
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, -a), Vector3(d.x * 12.0, 6.0, d.y * 12.0)), Vector3(8.0, 3.0, 3.0), Color(0.4, 0.5, 1.0, 1.0))
		MeshKit.tag = MeshKit.TAG_DARK
		for s: float in [-10.0, 0.0, 10.0]:
			var q := c + d * s
			MeshKit.box(st, Transform3D(Basis(), Vector3(q.x, 1.8, q.y)), Vector3(0.6, 3.6, 0.6), stilt)
	MeshKit.tag = MeshKit.TAG_WHITE
	MeshKit.box(st, Transform3D(Basis(), Vector3(48, 6.0, -38)), Vector3(4.0, 12.0, 4.0), Color(0.18, 0.2, 0.6, 1.0))
	MeshKit.dome(st, Vector3(48, 12.0, -38), 8.0, Color(0.24, 0.4, 0.8, 1.0))
	MeshKit.tag = MeshKit.TAG_OLIVE
	_solid(Vector3(-40, 3.0, 35), Vector3(12.0, 6.0, 10.0), Color(0.75, 0.3, 0.5, 1.0))
	MeshKit.box(st, Transform3D(Basis(), Vector3(-36, 9.0, 35)), Vector3(1.2, 6.0, 1.2), Color(1.05, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	MeshKit.box(st, Transform3D(Basis(), Vector3(-10, 30.0, 52)), Vector3(1.0, 60.0, 1.0), Color(0.14, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_YELLOW
	for k in 6:
		MeshKit.box(st, Transform3D(Basis(), Vector3(-55.0 + (k % 3) * 12.0, 0.6, -40.0 - int(k / 3) * 9.0)), Vector3(10.0, 1.2, 6.0), Color(0.16, 0.0, 0.3, 1.0))
	MeshKit.tag = MeshKit.TAG_WHITE
	for k in 3:
		var a := TAU * k / 3.0 + 1.0
		var p := Vector2(cos(a), sin(a)) * 56.0
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 15.0, p.y)), Vector3(1.2, 30.0, 1.2), Color(0.15, 0.0, 0.0, 1.0))
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 30.5, p.y)), Vector3(2.0, 2.0, 4.0), Color(0.35, 0.0, 0.0, 1.0))
		for bl in 3:
			var ba := TAU * bl / 3.0
			MeshKit.box(st, Transform3D(Basis(Vector3.BACK, ba), Vector3(p.x, 30.5, p.y - 2.2) + Basis(Vector3.BACK, ba) * Vector3(0, 7.0, 0)), Vector3(0.8, 14.0, 0.2), Color(0.14, 0.0, 0.0, 1.0))
	# snowcats, red as they always are
	MeshKit.tag = MeshKit.TAG_RED
	for k in 8:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 58.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.3, p.y)), Vector3(2.6, 2.6, 5.0), Color(0.18, 0.2, 0.4, 1.0))
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.2, p.y) + b * Vector3(0, 0, -2.0)), Vector3(2.0, 1.2, 1.0), Color(0.7, 0.0, 0.0, 1.0))
	# snow berm and vehicle barricade
	MeshKit.tag = MeshKit.TAG_SNOW
	for k in 36:
		var a := TAU * k / 36.0
		var d := Vector3(cos(a), 0, sin(a))
		_solid(d * 68.0 + Vector3.UP * 1.0, Vector3(12.5, 2.0, 3.5), Color(0.12, 0.3, 1.0, 1.0), -(a + PI * 0.5))
		if k % 2 == 0:
			defender_spots.append(d * 67.0 + Vector3.UP * 2.2)
	for k in 4:
		defender_spots.append(Vector3(-6.0 + (k % 2) * 12.0, 10.6, -6.0 + int(k / 2) * 12.0))
	_survivors(200, 55.0, 0.0, 4.0)
	# an LC-130 parked on the skiway
	var sd := Vector2(cos(deg_to_rad(20.0)), sin(deg_to_rad(20.0)))
	var pl := sd * 330.0 + Vector2(-sd.y, sd.x) * 14.0
	var pb := Basis(Vector3.UP, -sd.angle() + PI * 0.5)
	MeshKit.tag = MeshKit.TAG_WHITE
	MeshKit.box(st, Transform3D(pb, Vector3(pl.x, 3.0, pl.y)), Vector3(4.2, 4.2, 30.0), Color(0.15, 0.4, 0.6, 1.0))
	MeshKit.box(st, Transform3D(pb, Vector3(pl.x, 5.0, pl.y)), Vector3(40.0, 0.6, 4.0), Color(0.14, 0.4, 0.6, 1.0))
	MeshKit.box(st, Transform3D(pb, Vector3(pl.x, 7.0, pl.y) + pb * Vector3(0, 0, 13.0)), Vector3(0.6, 8.0, 4.0), Color(0.14, 0.4, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	for s: float in [-14.0, -7.5, 7.5, 14.0]:
		MeshKit.box(st, Transform3D(pb, Vector3(pl.x, 4.6, pl.y) + pb * Vector3(s, 0, -2.5)), Vector3(1.4, 1.4, 4.5), Color(0.3, 0.0, 0.0, 1.0))
	_x_arctic()
	# rock outcrops poking through the ice
	MeshKit.tag = MeshKit.TAG_ROCK
	for k in 160:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(250.0, 2800.0)
		if blocked(p, 10.0) or _reserved_at(p):
			continue
		var s := rng.randf_range(4.0, 18.0)
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)), Vector3(p.x, s * 0.25, p.y)), Vector3(s, s * 0.6, s * 0.8), Color(rng.randf_range(0.17, 0.23), 1.0, 0.6, 1.0))
	# fuel drums and marker flags along the approaches
	MeshKit.tag = MeshKit.TAG_RED
	for k in 200:
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(90.0, 900.0)
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 0.5, p.y)), Vector3(0.7, 1.0, 0.7), Color(0.14, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	_mountains(3300.0, 8000.0, 1150.0, 0.11, 0.2)


# ================================================================ FOR GOD, FOR HEAVEN
## Forested highlands with one way in: the whole horde funnels down a single valley from
## the north onto Firebase Gabriel. The hills are real terrain with collision, so rounds hit
## the hillsides; the valley floor and the firebase clearing stay flat, so the horde's
## straight-line walk still holds.
const VALLEY_DEG := 270.0
const VALLEY_HALF_DEG := 6.0

var terrain_noise: FastNoiseLite


## Distance from p to the edge of the approach valley (0 inside it).
func _valley_dist(p: Vector2) -> float:
	var d := Vector2(cos(deg_to_rad(VALLEY_DEG)), sin(deg_to_rad(VALLEY_DEG)))
	var along := p.dot(d)
	if along < -150.0:
		return 100000.0
	var hw := 70.0 + maxf(along, 0.0) * tan(deg_to_rad(VALLEY_HALF_DEG + 1.5))
	return maxf(0.0, absf(p.cross(d)) - hw)


## Ground height of the highlands; zero in the valley and the firebase clearing.
func terrain_h(p: Vector2) -> float:
	if terrain_noise == null:
		return 0.0
	var e := smoothstep(340.0, 650.0, p.length()) * smoothstep(0.0, 260.0, _valley_dist(p)) * _airstrip_clear(p)
	if e <= 0.0:
		return 0.0
	var n := terrain_noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5
	var ridge := 1.0 - absf(terrain_noise.get_noise_2d(p.x * 0.6 + 731.0, p.y * 0.6 - 377.0))
	return e * (25.0 + 165.0 * (0.4 * n + 0.6 * ridge * ridge))


func _heaven() -> void:
	_wedge(VALLEY_DEG, VALLEY_HALF_DEG)
	_avenue(VALLEY_DEG, 8.0)
	info.merge({"wall_r": 105.0, "arrive": Vector2(106.0, 126.0), "refuge_h": 26.0, "ground": 5,
		"attract": Vector3(0, 0, -1500), "haze_heat": 0.22, "haze_dist": 8500.0,
		"horde_mult": 2.4, "mega_from": 1, "garrison": 2.0,
		"sun": Vector3(0.5, 0.55, 0.66), "sky": Vector3(0.72, 0.76, 0.78), "tv_fog": 6000.0}, true)
	_airfield(Vector2(0.0, 1060.0), Vector2(0.0, 1.0))
	_forest_terrain()
	_landmarks(3, 600.0, 1700.0, false)
	_avenue_roads(100.0, 4200.0, 0.3)
	_abandoned_cars(250.0, 2600.0, 30)
	_jams(2, 400.0, 2400.0)
	_checkpoints(1, 700.0)
	_firebase()
	_x_heaven()
	# the forest: thousands of canopies over the hills, thinning out into the valley meadow
	for k in 11000:
		var p := Vector2(rng.randf_range(-4300, 4300), rng.randf_range(-4300, 4300))
		var h := terrain_h(p)
		if h < 3.0:
			continue
		var r := rng.randf_range(3.0, 7.0)
		tree_xf.append(Transform3D(Basis().scaled(Vector3(r, r * rng.randf_range(0.9, 1.3), r)), Vector3(p.x, h + r * 0.7, p.y)))
	for k in 900:
		var p := Vector2(rng.randf_range(-700, 700), rng.randf_range(-3800, -400))
		if _valley_dist(p) <= 0.0 and not blocked(p, 25.0):
			_tree(p, 0.8)
	_mountains(4300.0, 8500.0, 800.0, 0.2, 0.28)


func _forest_terrain() -> void:
	terrain_noise = FastNoiseLite.new()
	terrain_noise.seed = rng.randi()
	terrain_noise.frequency = 0.0011
	terrain_noise.fractal_octaves = 4
	var step := 50.0
	var n := 176
	var origin := -n * step * 0.5
	MeshKit.tag = MeshKit.TAG_FOREST
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			hs[j * (n + 1) + i] = terrain_h(Vector2(origin + i * step, origin + j * step))
	var faces := PackedVector3Array()
	for j in n:
		for i in n:
			var h00 := hs[j * (n + 1) + i]
			var h10 := hs[j * (n + 1) + i + 1]
			var h01 := hs[(j + 1) * (n + 1) + i]
			var h11 := hs[(j + 1) * (n + 1) + i + 1]
			var hmax := maxf(maxf(h00, h10), maxf(h01, h11))
			if hmax < 0.5:
				continue
			var x0 := origin + i * step
			var z0 := origin + j * step
			if Vector2(x0 + step * 0.5, z0 + step * 0.5).length() > 4500.0:
				continue
			# sunk slightly so the flat valley floor (the ground plane) wins where they meet
			var a := Vector3(x0, h00 - 0.3, z0)
			var b := Vector3(x0 + step, h10 - 0.3, z0)
			var c := Vector3(x0 + step, h11 - 0.3, z0 + step)
			var d := Vector3(x0, h01 - 0.3, z0 + step)
			var hmin := minf(minf(h00, h10), minf(h01, h11))
			var hm := (h00 + h10 + h01 + h11) * 0.25
			# canopy; ridgelines sit above the cold air pooled in the valleys, so run warmer
			var heat := 0.19 + hm / 190.0 * 0.05 + rng.randf_range(-0.012, 0.012)
			if (hmax - hmin) / step > 0.9:
				heat = rng.randf_range(0.25, 0.29)
			var col := Color(heat, 1.2, 1.0, 1.0)
			MeshKit.tri(st, a, b, c, col)
			MeshKit.tri(st, a, c, d, col)
			for v in [a, b, c, a, c, d]:
				faces.append(v)
	MeshKit.tag = MeshKit.TAG_AUTO
	if faces.is_empty():
		return
	# collision, so rounds, missiles and bombs strike the hillsides
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	var sh := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(sh, {"faces": faces, "backface_collision": true})
	PhysicsServer3D.body_add_shape(body, sh)
	PhysicsServer3D.body_set_space(body, space)
	bodies.append(body)
	bodies.append(sh)


## Firebase Gabriel: T-wall perimeter with a north gate facing the valley, towers, barracks,
## a hangar and helipads, a motor pool, artillery pits, and a chapel at its heart.
func _firebase() -> void:
	var hx := 130.0
	var hz := 100.0
	var tw := Color(0.34, 0.8, 1.0, 1.0)
	MeshKit.tag = MeshKit.TAG_DIRT
	_flat(Vector2.ZERO, Vector2(hx, hz), Vector2(1, 0), 0.04, Color(0.31, 0.0, 0.6, 1.0))
	# a gravel road from the gate down the middle of the base
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_flat(Vector2(0, -40), Vector2(9, hz - 40.0), Vector2(1, 0), 0.05, Color(0.32, 0.0, 0.6, 1.0))
	# perimeter, with a 24 m gate in the north wall
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_wall(Vector2(-hx, -hz), Vector2(-12.0, -hz), 4.2, 1.0, tw)
	_wall(Vector2(12.0, -hz), Vector2(hx, -hz), 4.2, 1.0, tw)
	_wall(Vector2(hx, -hz), Vector2(hx, hz), 4.2, 1.0, tw)
	_wall(Vector2(hx, hz), Vector2(-hx, hz), 4.2, 1.0, tw)
	_wall(Vector2(-hx, hz), Vector2(-hx, -hz), 4.2, 1.0, tw)
	# gate bunkers and a second line of HESCO behind the north wall
	MeshKit.tag = MeshKit.TAG_HESCO
	for s: float in [-1.0, 1.0]:
		_solid(Vector3(18.0 * s, 1.6, -hz - 5.0), Vector3(7.0, 3.2, 6.0), Color(0.36, 0.6, 1.0, 1.0))
		MeshKit.box(st, Transform3D(Basis(), Vector3(18.0 * s, 3.6, -hz - 5.0)), Vector3(3.0, 0.8, 1.0), Color(0.62, 0.2, 0.4, 1.0))
	MeshKit.tag = MeshKit.TAG_YELLOW
	_solid(Vector3(0, 0.6, -hz), Vector3(22.0, 1.2, 1.4), Color(0.27, 0.4, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_HESCO
	_wall(Vector2(-70.0, -hz + 14.0), Vector2(70.0, -hz + 14.0), 2.6, 1.6, Color(0.33, 0.8, 1.0, 1.0))
	# watchtowers at the corners and along each wall
	for p: Vector2 in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz), Vector2(-60, -hz), Vector2(60, -hz), Vector2(hx, 0), Vector2(-hx, 0), Vector2(0, hz)]:
		MeshKit.tag = MeshKit.TAG_TIMBER
		_solid(Vector3(p.x, 5.0, p.y), Vector3(4.0, 10.0, 4.0), Color(0.3, 0.4, 0.8, 1.0))
		MeshKit.tag = MeshKit.TAG_OLIVE
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 10.8, p.y)), Vector3(4.6, 2.2, 4.6), Color(0.56, 0.2, 0.5, 1.0))
	# barracks rows (timber B-huts), the TOC and a hangar with a bird out front
	MeshKit.tag = MeshKit.TAG_TIMBER
	for row in 2:
		for k in 5:
			_solid(Vector3(-110.0 + k * 18.0, 2.6, 18.0 + row * 38.0), Vector3(13.0, 5.2, 30.0), Color(rng.randf_range(0.39, 0.41), 1.0, 1.0, 0.4))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_solid(Vector3(45, 5.0, 25), Vector3(30.0, 10.0, 20.0), Color(0.42, 1.0, 1.0, 0.35))
	MeshKit.tag = MeshKit.TAG_STEEL
	_solid(Vector3(92, 8.0, 62), Vector3(40.0, 16.0, 28.0), Color(0.38, 1.0, 1.0, 1.0))
	_helicopter(Vector2(92, 40), 0.0)
	for k in 3:
		var pad := Vector2(50.0 + k * 28.0, -55.0)
		MeshKit.tag = MeshKit.TAG_CONCRETE
		_flat(pad, Vector2(11, 11), Vector2(1, 0), 0.06, Color(0.37, 0.0, 0.5, 1.0))
		if k != 1:
			_helicopter(pad, 0.3 * k)
	# motor pool
	MeshKit.tag = MeshKit.TAG_OLIVE
	for k in 16:
		var p := Vector2(-115.0 + (k % 8) * 9.0, -70.0 + int(k / 8) * 14.0)
		var b := Basis(Vector3.UP, PI * 0.5)
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.5, p.y)), Vector3(3.0, 3.0, 7.0), Color(0.29, 0.3, 0.4, 1.0))
		if k % 3 == 0:
			MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.4, p.y) + b * Vector3(0, 0, -3.0)), Vector3(2.4, 1.4, 1.0), Color(0.8, 0.0, 0.0, 1.0))
	# artillery pits facing the valley
	for gx: float in [-30.0, 10.0]:
		MeshKit.tag = MeshKit.TAG_HESCO
		for k in 8:
			var a := TAU * k / 8.0
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, -a), Vector3(gx + cos(a) * 8.0, 0.8, -35.0 + sin(a) * 8.0)), Vector3(6.0, 1.6, 1.4), Color(0.32, 0.6, 1.0, 1.0))
		MeshKit.tag = MeshKit.TAG_OLIVE
		MeshKit.box(st, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(gx, 2.0, -38.0)), Vector3(0.6, 0.6, 7.0), Color(0.36, 0.3, 0.3, 1.0))
		MeshKit.box(st, Transform3D(Basis(), Vector3(gx, 1.0, -34.0)), Vector3(3.0, 2.0, 3.0), Color(0.33, 0.3, 0.4, 1.0))
	# fuel farm, comms mast, radar dome, floodlights
	MeshKit.tag = MeshKit.TAG_OLIVE
	for k in 4:
		MeshKit.cylinder(st, Vector3(100.0 + (k % 2) * 16.0, 0, -10.0 + int(k / 2) * 16.0), 6.0, 7.0, Color(0.36, 1.0, 0.6, 1.0), Color(0.3, 0.3, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	MeshKit.box(st, Transform3D(Basis(), Vector3(-112, 25.0, 85)), Vector3(1.5, 50.0, 1.5), Color(0.2, 0.0, 0.0, 1.0))
	MeshKit.box(st, Transform3D(Basis(), Vector3(-112, 50.5, 85)), Vector3(1.2, 1.2, 1.2), Color(1.2, 0.5, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_WHITE
	MeshKit.box(st, Transform3D(Basis(), Vector3(-60, 5.0, 85)), Vector3(5.0, 10.0, 5.0), Color(0.3, 0.3, 0.6, 1.0))
	MeshKit.dome(st, Vector3(-60, 10.0, 85), 7.0, Color(0.26, 0.4, 0.8, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	for p: Vector2 in [Vector2(-120, -90), Vector2(120, -90), Vector2(120, 90), Vector2(-120, 90)]:
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 9.0, p.y)), Vector3(0.8, 18.0, 0.8), Color(0.25, 0.0, 0.0, 1.0))
		MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 18.5, p.y)), Vector3(3.0, 1.4, 1.2), Color(1.15, 0.8, 0.0, 1.0))
	# the chapel: whitewashed, candle-lit windows, a steeple and a cross over the firebase
	MeshKit.tag = MeshKit.TAG_WHITE
	_solid(Vector3(0, 4.5, 40), Vector3(12.0, 9.0, 22.0), Color(0.42, 1.0, 1.0, 0.3))
	_solid(Vector3(0, 11.0, 27), Vector3(4.5, 22.0, 4.5), Color(0.38, 1.0, 1.0, 0.6))
	MeshKit.tag = MeshKit.TAG_TIMBER
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 24.5, 27)), Vector3(0.5, 5.0, 0.5), Color(0.4, 0.0, 0.0, 1.0))
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 25.6, 27)), Vector3(2.6, 0.5, 0.5), Color(0.4, 0.0, 0.0, 1.0))
	_camp(22.0, 10, 2, 4, 0.0, Vector2(-25, 75))
	# a cemetery outside the south wall: cold stone crosses in rows, on a mown lawn
	MeshKit.tag = MeshKit.TAG_GRASS
	_flat(Vector2(0, hz + 44.0), Vector2(76, 30), Vector2(1, 0), 0.03, Color(0.2, 0.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_STONE
	for row in 6:
		for k in 12:
			var p := Vector2(-66.0 + k * 12.0, hz + 22.0 + row * 9.0)
			MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 0.9, p.y)), Vector3(0.25, 1.8, 0.25), Color(0.19, 0.0, 0.0, 1.0))
			MeshKit.box(st, Transform3D(Basis(), Vector3(p.x, 1.35, p.y)), Vector3(1.0, 0.25, 0.25), Color(0.19, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	# the garrison and the people they protect
	_survivors(200, 0.0, 0.1, 5.0, Vector2(0, 20), Vector2(110, 70))
	_survivors(60, 0.0, 0.1, 3.0, Vector2(-25, 75), Vector2(20, 18))
	for k in 36:
		var a := TAU * k / 36.0
		var d := Vector2(cos(a), sin(a))
		var tr := minf(hx / maxf(absf(d.x), 0.001), hz / maxf(absf(d.y), 0.001)) * 0.985
		defender_spots.append(Vector3(d.x * tr, 4.4, d.y * tr))


# ================================================================ set pieces of the six first AOs
## A box between two points in space: cables, spars, fallen decks. `wide` is its horizontal width.
func _beam(a: Vector3, b: Vector3, thick: float, col: Color, wide := 0.0) -> void:
	var u := b - a
	var L := u.length()
	if L < 0.01:
		return
	var x := u / L
	var ref := Vector3.UP if absf(x.y) < 0.95 else Vector3.RIGHT
	var z := x.cross(ref).normalized()
	var y := z.cross(x)
	MeshKit.box(st, Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(L, thick, wide if wide > 0.0 else thick), col)


## The point r out along d, y up.
func _at(d: Vector2, r: float, y: float) -> Vector3:
	return Vector3(d.x * r, y, d.y * r)


## An upright box standing at p with its foot at y0.
func _bx(p: Vector2, y0: float, size: Vector3, col: Color, yaw := 0.0) -> void:
	MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y0 + size.y * 0.5, p.y)), size, col)


## Keep the scatter that comes later (villages, boulders, trees) off a set piece.
func _keep(p: Vector2, half: float) -> void:
	reserved.append(Rect2(p - Vector2(half, half), Vector2(half, half) * 2.0))


## A guyed lattice mast with a hut at its foot.
func _mast(p: Vector2, h: float, y0 := 0.0) -> void:
	var prev := MeshKit.tag
	MeshKit.tag = MeshKit.TAG_STEEL
	_bx(p, y0, Vector3(2.6, h, 2.6), Color(0.3, 0.4, 0.3, 1.0))
	_body(Vector3(p.x, y0 + h * 0.5, p.y), Vector3(2.6, h, 2.6))
	var top := Vector3(p.x, y0 + h * 0.86, p.y)
	for k in 3:
		var g := Vector2.from_angle(TAU * k / 3.0 + 0.4) * h * 0.55
		_beam(Vector3(p.x + g.x, y0, p.y + g.y), top, 0.35, Color(0.24, 0.2, 0.2, 1.0))
	MeshKit.tag = MeshKit.TAG_RED
	for f: float in [0.5, 0.75, 1.0]:
		_bx(p, y0 + h * f, Vector3(3.4, 1.2, 3.4), Color(0.9, 0.2, 0.2, 1.0))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_bx(p + Vector2(7.0, 4.0), y0, Vector3(7.0, 3.4, 5.0), Color(0.5, 1.0, 1.0, 0.4))
	MeshKit.tag = prev


## HOMEFIELD: floodlights over the stadium, a fairground on the edge of town, a grain elevator
## out in the fields and a TV mast.
func _x_city() -> void:
	var prev := MeshKit.tag
	for deg: float in [22.5, 67.5, 157.5, 202.5, 247.5, 337.5]:
		var p := Vector2.from_angle(deg_to_rad(deg)) * 142.0
		if blocked(p, 3.0):
			continue
		MeshKit.tag = MeshKit.TAG_STEEL
		_bx(p, 0.0, Vector3(1.6, 44.0, 1.6), Color(0.3, 0.4, 0.3, 1.0))
		_body(Vector3(p.x, 22.0, p.y), Vector3(1.6, 44.0, 1.6))
		MeshKit.tag = MeshKit.TAG_WHITE
		_bx(p - p.normalized() * 1.6, 42.0, Vector3(10.0, 4.5, 1.0), Color(0.92, 0.2, 0.2, 1.0), -p.angle() + PI * 0.5)

	# the fairground
	var F := Vector2.from_angle(deg_to_rad(67.5)) * 1292.0
	_keep(F, 70.0)
	MeshKit.tag = MeshKit.TAG_DIRT
	_flat(F, Vector2(64, 52), Vector2(1, 0), 0.05, Color(0.3, 0.0, 0.6, 1.0))
	var hub := Vector3(F.x - 28.0, 31.0, F.y)
	var T := Vector3(0, 0, 1)
	var steel := Color(0.3, 0.4, 0.3, 1.0)
	MeshKit.tag = MeshKit.TAG_STEEL
	for s: float in [-1.0, 1.0]:
		_beam(hub + Vector3(2.4 * s, 0, 0), Vector3(hub.x + 2.4 * s, 0.0, hub.z - 14.0), 1.0, steel)
		_beam(hub + Vector3(2.4 * s, 0, 0), Vector3(hub.x + 2.4 * s, 0.0, hub.z + 14.0), 1.0, steel)
	_body(Vector3(hub.x, 16.0, hub.z), Vector3(5.0, 32.0, 28.0))
	for k in 20:
		var a0 := TAU * k / 20.0
		var a1 := TAU * (k + 1) / 20.0
		var r0 := hub + (T * cos(a0) + Vector3.UP * sin(a0)) * 28.0
		var r1 := hub + (T * cos(a1) + Vector3.UP * sin(a1)) * 28.0
		MeshKit.tag = MeshKit.TAG_WHITE
		_beam(r0, r1, 0.7, Color(0.36, 0.3, 0.3, 1.0), 2.6)
		if k % 2 == 0:
			MeshKit.tag = MeshKit.TAG_STEEL
			_beam(hub, r0, 0.35, steel)
			MeshKit.tag = MeshKit.TAG_RED if k % 4 == 0 else MeshKit.TAG_YELLOW
			MeshKit.box(st, Transform3D(Basis(), r0 + Vector3(0, -2.2, 0)), Vector3(3.0, 2.6, 2.4), Color(0.34, 0.6, 0.6, 1.0))
	# big top, carousel, a helter-skelter and the stalls
	MeshKit.tag = MeshKit.TAG_RED
	MeshKit.cylinder(st, Vector3(F.x + 22.0, 0.0, F.y - 18.0), 19.0, 5.0, Color(0.34, 0.2, 0.4, 1.0), Color(0.34, 0.2, 0.4, 1.0))
	MeshKit.tag = MeshKit.TAG_TENT
	MeshKit.dome(st, Vector3(F.x + 22.0, 5.0, F.y - 18.0), 19.0, Color(0.36, 0.0, 0.6, 1.0))
	_body(Vector3(F.x + 22.0, 6.0, F.y - 18.0), Vector3(30.0, 12.0, 30.0))
	MeshKit.tag = MeshKit.TAG_YELLOW
	MeshKit.cylinder(st, Vector3(F.x + 30.0, 0.0, F.y + 26.0), 8.0, 3.6, Color(0.36, 0.4, 0.4, 1.0), Color(0.4, 0.2, 0.4, 1.0))
	MeshKit.dome(st, Vector3(F.x + 30.0, 3.6, F.y + 26.0), 8.4, Color(0.38, 0.2, 0.4, 1.0), 3)
	MeshKit.tag = MeshKit.TAG_RED
	MeshKit.cylinder(st, Vector3(F.x + 2.0, 0.0, F.y + 30.0), 4.0, 19.0, Color(0.34, 0.3, 0.4, 1.0), Color(0.34, 0.3, 0.4, 1.0))
	MeshKit.tag = MeshKit.TAG_AWNING
	for k in 12:
		_bx(F + Vector2(-8.0 + k * 5.6, -44.0), 0.0, Vector3(4.6, 3.0, 4.0), Color(rng.randf_range(0.32, 0.4), 0.3, 0.5, 1.0))
		if k < 8:
			_bx(F + Vector2(-2.0 + k * 5.6, 4.0), 0.0, Vector3(4.6, 3.0, 4.0), Color(rng.randf_range(0.32, 0.4), 0.3, 0.5, 1.0))
	for k in 30:
		_car(Vector3(F.x - 58.0 + (k % 15) * 3.2, 0.72, F.y + 44.0 + int(k / 15) * 6.0), PI * 0.5)

	# grain elevator: a row of silos and the head house
	var G := Vector2.from_angle(deg_to_rad(157.5)) * 1900.0
	_keep(G, 60.0)
	MeshKit.tag = MeshKit.TAG_CONCRETE
	for k in 8:
		_round(G + Vector2((k % 4) * 19.0 - 28.5, int(k / 4) * 19.0 - 9.5), 9.2, 40.0, Color(0.36, 0.2, 0.5, 1.0))
	_solid(Vector3(G.x + 52.0, 29.0, G.y), Vector3(12.0, 58.0, 14.0), Color(0.38, 0.6, 0.8, 0.5))
	MeshKit.tag = MeshKit.TAG_STEEL
	_beam(Vector3(G.x + 52.0, 52.0, G.y), Vector3(G.x - 30.0, 42.0, G.y), 3.0, steel, 4.0)
	_solid(Vector3(G.x + 10.0, 4.0, G.y + 40.0), Vector3(70.0, 8.0, 18.0), Color(0.34, 0.2, 0.5, 1.0))
	_train(G + Vector2(-90.0, -26.0), Vector2(1, 0), 9, 0.0)

	# TV mast
	var M := Vector2.from_angle(deg_to_rad(247.5)) * 1560.0
	_keep(M, 30.0)
	_mast(M, 230.0)
	MeshKit.tag = prev


## ANVIL: a mosque in the village, an oasis, a ruined hill fort and a convoy that never arrived.
func _x_desert() -> void:
	var prev := MeshKit.tag
	var mud := Color(0.33, 0.8, 1.0, 1.0)
	# the mosque
	var M := Vector2.from_angle(deg_to_rad(160.0)) * 540.0
	if not blocked(M, 44.0):
		_keep(M, 52.0)
		MeshKit.tag = MeshKit.TAG_MUD
		for k in 4:
			var c0 := Vector2(36, 36).rotated(k * PI * 0.5)
			var c1 := Vector2(36, 36).rotated((k + 1) * PI * 0.5)
			_wall(M + c0, M + c1, 3.6, 1.0, mud)
		_solid(Vector3(M.x, 5.5, M.y - 10.0), Vector3(34.0, 11.0, 30.0), Color(0.34, 0.6, 0.8, 0.6))
		MeshKit.tag = MeshKit.TAG_STONE
		MeshKit.dome(st, Vector3(M.x, 11.0, M.y - 10.0), 11.5, Color(0.37, 0.2, 0.5, 1.0))
		for s: float in [-1.0, 1.0]:
			_round(M + Vector2(24.0 * s, -27.0), 2.4, 34.0, Color(0.35, 0.3, 0.6, 1.0))
			MeshKit.dome(st, Vector3(M.x + 24.0 * s, 34.0, M.y - 27.0), 3.2, Color(0.37, 0.2, 0.5, 1.0), 3, 8)
			MeshKit.cylinder(st, Vector3(M.x + 24.0 * s, 26.0, M.y - 27.0), 3.6, 1.0, mud, mud, 10)
		MeshKit.tag = MeshKit.TAG_MUD
		for k in 7:
			_bx(M + Vector2(-27.0 + k * 9.0, 22.0), 0.0, Vector3(1.2, 4.6, 1.2), mud)
		_bx(M + Vector2(0.0, 22.0), 4.6, Vector3(56.0, 0.8, 5.0), mud)

	# the oasis: a spring, a palm grove and what is left of the fields
	var O := Vector2.from_angle(deg_to_rad(270.0)) * 840.0
	_keep(O, 46.0)
	MeshKit.tag = MeshKit.TAG_GRASS
	for k in 10:
		var f := O + Vector2.from_angle(TAU * k / 10.0 + 0.3) * rng.randf_range(100.0, 150.0)
		if not blocked(f, 30.0):
			_flat(f, Vector2(rng.randf_range(18.0, 30.0), rng.randf_range(12.0, 20.0)), Vector2.from_angle(rng.randf() * TAU), 0.05, Color(rng.randf_range(0.22, 0.26), 0.0, 0.6, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	var Oc := Vector3(O.x, 0.08, O.y)
	for k in 20:
		var a0 := TAU * k / 20.0
		var a1 := TAU * (k + 1) / 20.0
		MeshKit.tri(st, Oc, Oc + Vector3(cos(a0) * 44.0, 0, sin(a0) * 30.0), Oc + Vector3(cos(a1) * 44.0, 0, sin(a1) * 30.0), Color(0.14, 0.0, 0.3, 1.0))
	MeshKit.tag = MeshKit.TAG_AUTO
	for k in 150:
		var q := O + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(50.0, 135.0)
		if not blocked(q, 4.0):
			_tree(q, rng.randf_range(0.55, 0.8))
	MeshKit.tag = MeshKit.TAG_MUD
	_solid(Vector3(O.x + 56.0, 2.0, O.y + 8.0), Vector3(8.0, 4.0, 6.0), mud)

	# the hill fort: a crag with a ruin on top of it
	var H := Vector2.from_angle(deg_to_rad(88.0)) * 780.0
	if not blocked(H, 70.0):
		_keep(H, 80.0)
		MeshKit.tag = MeshKit.TAG_ROCK
		_solid(Vector3(H.x, 8.0, H.y), Vector3(130.0, 16.0, 104.0), Color(0.33, 0.0, 0.7, 1.0), 0.3)
		_solid(Vector3(H.x + 4.0, 22.0, H.y - 3.0), Vector3(96.0, 14.0, 76.0), Color(0.34, 0.0, 0.7, 1.0), 0.75)
		_solid(Vector3(H.x - 2.0, 33.0, H.y + 2.0), Vector3(66.0, 10.0, 54.0), Color(0.35, 0.0, 0.7, 1.0), 0.1)
		MeshKit.tag = MeshKit.TAG_MUD
		for k in 4:
			var c0 := Vector2(24, 19).rotated(0.1) * Vector2(1.0 if k % 2 == 0 else -1.0, 1.0 if k < 2 else -1.0)
			MeshKit.cylinder(st, Vector3(H.x + c0.x, 38.0, H.y + c0.y), 4.4, rng.randf_range(5.0, 11.0), mud, mud, 10)
		for seg: Array in [[Vector2(-24, -19), Vector2(24, -19), 6.0], [Vector2(24, -19), Vector2(24, 4), 4.0], [Vector2(-24, 19), Vector2(8, 19), 5.0], [Vector2(-24, -19), Vector2(-24, 19), 3.0]]:
			var a: Vector2 = seg[0]
			var b: Vector2 = seg[1]
			var mid := H + (a + b) * 0.5
			var hh: float = seg[2]
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, -(b - a).angle()), Vector3(mid.x, 38.0 + hh * 0.5, mid.y)), Vector3(a.distance_to(b), hh, 1.6), mud)
		_bx(H + Vector2(-6.0, -4.0), 38.0, Vector3(14.0, 7.0, 10.0), Color(0.34, 0.6, 0.8, 0.7), 0.1)

	# the convoy: a column of lorries burnt out nose to tail beside the highway
	for k in 22:
		var p := Vector2(-1750.0 - k * 15.0, 26.0 + rng.randf_range(-2.0, 2.0))
		if rng.randf() < 0.12:
			continue
		_big_vehicle(Vector3(p.x, 0.0, p.y), rng.randf_range(-0.12, 0.12) + (0.9 if rng.randf() < 0.1 else 0.0), true)
		if k % 7 == 3:
			fires.append(Vector3(p.x, 1.5, p.y))
	MeshKit.tag = prev


## A ship's hull along x at p (the bow toward +x), with a superstructure aft.
func _hull(p: Vector2, length: float, beam: float, h: float, col: Color, yaw := 0.0, roll := 0.0) -> Basis:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, roll)
	var c := Vector3(p.x, h * 0.5 - 1.0, p.y)
	MeshKit.box(st, Transform3D(b, c), Vector3(length * 0.8, h, beam), col)
	MeshKit.box(st, Transform3D(b * Basis(Vector3.UP, 0.32), c + b * Vector3(length * 0.44, 0, beam * 0.16)), Vector3(length * 0.2, h, beam * 0.6), col)
	MeshKit.box(st, Transform3D(b * Basis(Vector3.UP, -0.32), c + b * Vector3(length * 0.44, 0, -beam * 0.16)), Vector3(length * 0.2, h, beam * 0.6), col)
	_body(c, Vector3(length, h, beam), b)
	return b


## TRIDENT: a container ship alongside, a tanker burning in the roads, an import car lot, a dry
## dock with a hull in it and the small boats nobody got away in.
func _x_port() -> void:
	var prev := MeshKit.tag
	# container ship at the west berth
	var S := Vector2(-600.0, 84.0)
	MeshKit.tag = MeshKit.TAG_RED
	var sb := _hull(S, 300.0, 40.0, 15.0, Color(0.3, 0.2, 0.4, 1.0))
	var sc := Vector3(S.x, 14.0, S.y)
	MeshKit.tag = MeshKit.TAG_WHITE
	MeshKit.box(st, Transform3D(sb, sc + Vector3(-122.0, 13.0, 0.0)), Vector3(20.0, 26.0, 36.0), Color(0.42, 1.0, 1.0, 0.4))
	MeshKit.tag = MeshKit.TAG_DARK
	MeshKit.box(st, Transform3D(sb, sc + Vector3(-134.0, 30.0, 0.0)), Vector3(6.0, 12.0, 8.0), Color(0.5, 0.0, 0.3, 1.0))
	MeshKit.tag = MeshKit.TAG_CONTAINER
	for bay in 17:
		for row in 5:
			var n := rng.randi_range(0, 5)
			if bay > 13:
				n = mini(n, 2)
			for lv in n:
				MeshKit.box(st, Transform3D(sb, sc + Vector3(-98.0 + bay * 13.0, 1.3 + lv * 2.6, -14.0 + row * 7.0)), Vector3(12.2, 2.6, 6.6), Color(rng.randf_range(0.2, 0.32), rng.randf(), 0.6, 1.0))

	# the tanker, broken in two and burning in the roads
	var Tk := Vector2(700.0, 560.0)
	MeshKit.tag = MeshKit.TAG_BURNT
	_hull(Tk, 150.0, 40.0, 13.0, Color(0.38, 0.2, 0.3, 1.0), 0.5, 0.16)
	var tb := Basis(Vector3.UP, 0.5 + PI + 0.35) * Basis(Vector3.RIGHT, -0.22)
	var tc := Vector3(Tk.x - 150.0, 4.0, Tk.y + 52.0)
	MeshKit.box(st, Transform3D(tb, tc), Vector3(130.0, 12.0, 40.0), Color(0.35, 0.2, 0.3, 1.0))
	_body(tc, Vector3(130.0, 12.0, 40.0), tb)
	MeshKit.tag = MeshKit.TAG_WHITE
	MeshKit.box(st, Transform3D(tb, tc + tb * Vector3(-44.0, 15.0, 0.0)), Vector3(22.0, 18.0, 32.0), Color(0.55, 1.0, 1.0, 0.4))
	for k in 6:
		var fp := Tk + Vector2(rng.randf_range(-170.0, 60.0), rng.randf_range(-10.0, 70.0))
		fires.append(Vector3(fp.x, 8.0, fp.y))
	MeshKit.tag = MeshKit.TAG_DARK
	var slick := Vector3(Tk.x - 60.0, 0.12, Tk.y + 60.0)
	for k in 20:
		var a0 := TAU * k / 20.0
		var a1 := TAU * (k + 1) / 20.0
		MeshKit.tri(st, slick, slick + Vector3(cos(a0) * 330.0, 0, sin(a0) * 150.0), slick + Vector3(cos(a1) * 330.0, 0, sin(a1) * 150.0), Color(0.3, 0.0, 0.2, 1.0))

	# the import lot: a thousand new cars nobody collected
	MeshKit.tag = MeshKit.TAG_ASPHALT
	_flat(Vector2(-1045.0, -205.0), Vector2(150.0, 125.0), Vector2(1, 0), 0.04, Color(0.35, 0.0, 0.5, 1.0))
	for row in 34:
		for col in 44:
			var p := Vector2(-1188.0 + col * 6.6 + (1.6 if row % 2 == 0 else -1.6), -322.0 + row * 7.0)
			if rng.randf() < 0.86 and not blocked(p, 3.0):
				_car(Vector3(p.x, 0.72, p.y), 0.0, 0.0)

	# dry dock: a hull on the blocks and the crane over it
	var D := Vector2(1190.0, -8.0)
	_keep(D, 130.0)
	MeshKit.tag = MeshKit.TAG_CONCRETE
	for s: float in [-1.0, 1.0]:
		_solid(Vector3(D.x, 3.5, D.y + 30.0 * s), Vector3(240.0, 7.0, 7.0), Color(0.37, 0.0, 0.5, 1.0))
	_solid(Vector3(D.x - 122.0, 3.5, D.y), Vector3(7.0, 7.0, 67.0), Color(0.37, 0.0, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	_flat(D, Vector2(118.0, 26.0), Vector2(1, 0), 0.06, Color(0.24, 0.0, 0.3, 1.0))
	MeshKit.tag = MeshKit.TAG_STEEL
	var hb := _hull(D + Vector2(-8.0, 0.0), 180.0, 30.0, 16.0, Color(0.34, 0.3, 0.3, 1.0))
	for k in 12:
		MeshKit.box(st, Transform3D(hb, Vector3(D.x - 80.0 + k * 12.0, 17.0, D.y)), Vector3(1.0, 6.0, 30.0), Color(0.36, 0.4, 0.3, 1.0))
	MeshKit.tag = MeshKit.TAG_YELLOW
	for s: float in [-1.0, 1.0]:
		_bx(D + Vector2(40.0, 42.0 * s), 0.0, Vector3(6.0, 62.0, 6.0), Color(0.3, 0.4, 0.3, 1.0))
		_body(Vector3(D.x + 40.0, 31.0, D.y + 42.0 * s), Vector3(6.0, 62.0, 6.0))
	_bx(D + Vector2(40.0, 0.0), 62.0, Vector3(9.0, 7.0, 96.0), Color(0.3, 0.4, 0.3, 1.0))
	MeshKit.tag = MeshKit.TAG_STEEL
	_bx(D + Vector2(40.0, 8.0), 34.0, Vector3(0.5, 28.0, 0.5), Color(0.26, 0.2, 0.2, 1.0))
	_solid(Vector3(D.x - 40.0, 9.0, D.y - 76.0), Vector3(110.0, 18.0, 46.0), Color(0.38, 0.6, 0.8, 0.5))

	# small craft adrift in the harbour
	for k in 26:
		var p := Vector2(rng.randf_range(-1500.0, 1500.0), rng.randf_range(160.0, 1300.0))
		var yaw := rng.randf() * TAU
		var L := rng.randf_range(9.0, 26.0)
		MeshKit.tag = MeshKit.TAG_WHITE if k % 3 != 0 else MeshKit.TAG_STEEL
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0.9, p.y)), Vector3(L, 2.2, L * 0.3), Color(0.3, 0.3, 0.5, 1.0))
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 2.8, p.y) + Basis(Vector3.UP, yaw) * Vector3(-L * 0.15, 0, 0)), Vector3(L * 0.3, 1.8, L * 0.22), Color(0.34, 1.0, 1.0, 0.4))
	MeshKit.tag = prev


## GALLOWS: a dam upstream, a power station downstream, the fifth bridge that fell, and the
## river traffic that stopped where it was.
func _x_river() -> void:
	var prev := MeshKit.tag
	var conc := Color(0.37, 0.0, 0.5, 1.0)
	# the dam
	var dx := -1750.0
	var dm := 25.0 * sin(dx * 0.004)
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_solid(Vector3(dx, 17.0, dm), Vector3(18.0, 34.0, 640.0), conc)
	_solid(Vector3(dx + 14.0, 8.0, dm), Vector3(14.0, 16.0, 640.0), Color(0.36, 0.0, 0.5, 1.0))
	for k in 9:
		_bx(Vector2(dx, dm - 120.0 + k * 30.0), 34.0, Vector3(20.0, 9.0, 4.0), conc)
	MeshKit.tag = MeshKit.TAG_STEEL
	_bx(Vector2(dx, dm), 43.0, Vector3(8.0, 1.2, 250.0), Color(0.3, 0.4, 0.3, 1.0))
	MeshKit.tag = MeshKit.TAG_CONCRETE
	_solid(Vector3(dx + 46.0, 11.0, dm - 250.0), Vector3(60.0, 22.0, 90.0), Color(0.4, 1.0, 1.0, 0.4))
	# white water below the spillway
	MeshKit.tag = MeshKit.TAG_WHITE
	for k in 8:
		_flat(Vector2(dx + 40.0 + k * 22.0, dm + rng.randf_range(-20.0, 20.0)), Vector2(14.0, 110.0 - k * 9.0), Vector2(1, 0), 0.1 + k * 0.002, Color(0.4 - 0.012 * k, 0.0, 0.8, 1.0))
	_mast(Vector2(dx + 60.0, dm - 330.0), 60.0)

	# the power station
	var P := Vector2(1780.0, -600.0)
	_keep(P, 150.0)
	MeshKit.tag = MeshKit.TAG_CONCRETE
	for s: float in [-1.0, 1.0]:
		var tc := P + Vector2(70.0 * s, -60.0)
		var lv := 0.0
		for seg: Array in [[36.0, 22.0], [30.0, 24.0], [26.0, 22.0], [28.0, 16.0]]:
			MeshKit.cylinder(st, Vector3(tc.x, lv, tc.y), float(seg[0]), float(seg[1]), Color(0.42, 0.0, 0.5, 1.0), Color(0.75, 0.0, 0.3, 1.0), 22)
			lv += float(seg[1])
		_body(Vector3(tc.x, 42.0, tc.y), Vector3(56.0, 84.0, 56.0))
	_solid(Vector3(P.x, 15.0, P.y + 40.0), Vector3(150.0, 30.0, 44.0), Color(0.46, 1.0, 1.0, 0.4))
	_round(P + Vector2(96.0, 44.0), 4.6, 130.0, Color(0.44, 0.2, 0.5, 1.0))
	MeshKit.tag = MeshKit.TAG_RED
	MeshKit.cylinder(st, Vector3(P.x + 96.0, 118.0, P.y + 44.0), 4.9, 6.0, Color(0.5, 0.2, 0.4, 1.0), Color(0.5, 0.2, 0.4, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	_flat(P + Vector2(-40.0, 104.0), Vector2(70.0, 26.0), Vector2(1, 0), 0.06, Color(0.3, 0.0, 0.2, 1.0))
	MeshKit.dome(st, Vector3(P.x - 60.0, -6.0, P.y + 104.0), 22.0, Color(0.3, 0.0, 0.2, 1.0), 3, 10)
	MeshKit.tag = MeshKit.TAG_STEEL
	for gx in 6:
		for gz in 4:
			_bx(P + Vector2(-140.0 + gx * 14.0, -150.0 + gz * 14.0), 0.0, Vector3(1.0, 9.0, 1.0), Color(0.32, 0.4, 0.3, 1.0))
		_bx(P + Vector2(-140.0 + gx * 14.0, -129.0), 9.0, Vector3(0.6, 0.6, 44.0), Color(0.32, 0.4, 0.3, 1.0))

	# the bridge that went into the river on the first night
	var bd := Vector2.from_angle(deg_to_rad(135.0))
	var deck := Color(0.36, 0.0, 0.5, 1.0)
	MeshKit.tag = MeshKit.TAG_CONCRETE
	for r: float in [222.0, 272.0, 322.0, 372.0]:
		var pp := bd * r
		if is_water(pp):
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, -bd.angle()), Vector3(pp.x, 5.0, pp.y)), Vector3(5.0, 12.0, 12.0), conc)
			_body(Vector3(pp.x, 5.0, pp.y), Vector3(8.0, 12.0, 8.0))
	MeshKit.tag = MeshKit.TAG_ASPHALT
	_beam(_at(bd, 178.0, 11.4), _at(bd, 224.0, 11.4), 1.2, deck, 10.0)
	_beam(_at(bd, 224.0, 11.2), _at(bd, 262.0, -1.0), 1.2, deck, 10.0)
	_beam(_at(bd, 282.0, 0.2) + Vector3(9, 0, 4), _at(bd, 318.0, 2.4) + Vector3(5, 0, 9), 1.2, deck, 10.0)
	_beam(_at(bd, 338.0, -0.5), _at(bd, 372.0, 11.2), 1.2, deck, 10.0)
	_beam(_at(bd, 372.0, 11.4), _at(bd, 420.0, 11.4), 1.2, deck, 10.0)
	_big_vehicle(_at(bd, 240.0, 5.6), -bd.angle(), false, Basis(Vector3(-bd.y, 0, bd.x), -0.31))
	_car(_at(bd, 200.0, 12.7), -bd.angle() + 0.3)
	_car(_at(bd, 400.0, 12.7), -bd.angle() - 0.2)

	# barges, and the ferry on its side
	for bxv: float in [-1380.0, -1130.0, -880.0, -610.0, 560.0, 800.0, 1050.0, 1300.0, 1560.0]:
		var p := Vector2(bxv, 25.0 * sin(bxv * 0.004) + rng.randf_range(-190.0, 190.0))
		if not is_water(p) or blocked(p, 40.0):
			continue
		var yaw := rng.randf_range(-0.5, 0.5)
		var b := Basis(Vector3.UP, yaw)
		MeshKit.tag = MeshKit.TAG_STEEL
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 1.2, p.y)), Vector3(64.0, 3.4, 12.0), Color(0.3, 0.3, 0.4, 1.0))
		_body(Vector3(p.x, 1.2, p.y), Vector3(64.0, 3.4, 12.0), b)
		MeshKit.tag = MeshKit.TAG_CONTAINER
		for k in 4:
			if rng.randf() < 0.75:
				MeshKit.box(st, Transform3D(b, Vector3(p.x, 4.2, p.y) + b * Vector3(-21.0 + k * 13.0, 0, 0)), Vector3(12.2, 2.6, 9.0), Color(rng.randf_range(0.22, 0.32), rng.randf(), 0.6, 1.0))
		MeshKit.tag = MeshKit.TAG_WHITE
		MeshKit.box(st, Transform3D(b, Vector3(p.x, 5.0, p.y) + b * Vector3(-36.0, 0, 0)), Vector3(8.0, 7.0, 9.0), Color(0.36, 1.0, 1.0, 0.4))
	var fy := Vector2(-430.0, 25.0 * sin(-430.0 * 0.004) + 190.0)
	if is_water(fy) and not blocked(fy, 40.0):
		MeshKit.tag = MeshKit.TAG_WHITE
		var fb := _hull(fy, 78.0, 18.0, 16.0, Color(0.32, 1.0, 1.0, 0.4), 0.4, 0.9)
		MeshKit.tag = MeshKit.TAG_RED
		MeshKit.box(st, Transform3D(fb, Vector3(fy.x, 7.0, fy.y) + fb * Vector3(-10.0, 11.0, 0.0)), Vector3(8.0, 7.0, 6.0), Color(0.3, 0.2, 0.4, 1.0))
	MeshKit.tag = prev


## A three-bladed wind turbine.
func _turbine(p: Vector2, h: float, face: float) -> void:
	var prev := MeshKit.tag
	MeshKit.tag = MeshKit.TAG_WHITE
	MeshKit.cylinder(st, Vector3(p.x, 0.0, p.y), 1.7, h, Color(0.2, 0.0, 0.8, 1.0), Color(0.2, 0.0, 0.8, 1.0), 10)
	_body(Vector3(p.x, h * 0.5, p.y), Vector3(3.0, h, 3.0))
	var d := Vector3(cos(face), 0, sin(face))
	var hubp := Vector3(p.x, h, p.y) + d * 3.0
	MeshKit.box(st, Transform3D(Basis(Vector3.UP, -face), Vector3(p.x, h, p.y)), Vector3(8.0, 3.0, 3.0), Color(0.3, 0.0, 0.8, 1.0))
	var side := Vector3(-d.z, 0, d.x)
	var a0 := rng.randf() * TAU
	for k in 3:
		var a := a0 + TAU * k / 3.0
		_beam(hubp, hubp + (side * cos(a) + Vector3.UP * sin(a)) * h * 0.52, 0.5, Color(0.18, 0.0, 0.8, 1.0), 2.2)
	MeshKit.tag = prev


## FROSTBITE: radomes, a drilling derrick, three turbines, a ship locked in the ice, a crevasse
## field and the aircraft that did not make the skiway.
func _x_arctic() -> void:
	var prev := MeshKit.tag
	var ice := Color(0.13, 0.0, 0.8, 1.0)
	# the radome farm
	var R := Vector2.from_angle(deg_to_rad(47.0)) * 420.0
	if not blocked(R, 40.0):
		_keep(R, 50.0)
		for k in 3:
			var q := R + Vector2(-24.0 + k * 24.0, (k % 2) * 16.0 - 8.0)
			var rr := 12.0 - k * 2.0
			MeshKit.tag = MeshKit.TAG_CONCRETE
			_round(q, rr * 0.7, 7.0, Color(0.2, 0.2, 0.5, 1.0))
			MeshKit.tag = MeshKit.TAG_WHITE
			MeshKit.dome(st, Vector3(q.x, 7.0 + rr * 0.55, q.y), rr, Color(0.3, 0.0, 0.8, 1.0), 6, 14)
		MeshKit.tag = MeshKit.TAG_RED
		_solid(Vector3(R.x, 2.2, R.y + 28.0), Vector3(18.0, 4.4, 7.0), Color(0.6, 0.3, 0.5, 1.0))
		_mast(R + Vector2(34.0, 26.0), 46.0)

	# the drill site
	var Dp := Vector2.from_angle(deg_to_rad(241.0)) * 640.0
	if not blocked(Dp, 34.0):
		_keep(Dp, 44.0)
		var steel := Color(0.24, 0.4, 0.3, 1.0)
		MeshKit.tag = MeshKit.TAG_STEEL
		for k in 4:
			var c := Vector2(1.0 if k % 2 == 0 else -1.0, 1.0 if k < 2 else -1.0)
			_beam(Vector3(Dp.x + c.x * 9.0, 0.0, Dp.y + c.y * 9.0), Vector3(Dp.x + c.x * 1.6, 52.0, Dp.y + c.y * 1.6), 0.9, steel)
		for lv: float in [10.0, 22.0, 34.0, 44.0]:
			var w := 9.0 - 7.4 * lv / 52.0
			_bx(Dp, lv, Vector3(w * 2.0, 0.6, w * 2.0), steel)
		_bx(Dp, 52.0, Vector3(5.0, 3.0, 5.0), steel)
		_body(Vector3(Dp.x, 26.0, Dp.y), Vector3(14.0, 52.0, 14.0))
		MeshKit.tag = MeshKit.TAG_RED
		_solid(Vector3(Dp.x + 22.0, 2.5, Dp.y), Vector3(16.0, 5.0, 9.0), Color(0.7, 0.3, 0.5, 1.0))
		_solid(Vector3(Dp.x - 4.0, 2.0, Dp.y + 22.0), Vector3(9.0, 4.0, 7.0), Color(0.5, 0.3, 0.5, 1.0))
		MeshKit.tag = MeshKit.TAG_STEEL
		for k in 12:
			_bx(Dp + Vector2(-24.0, -12.0 + k * 1.1), 0.6 + (k % 3) * 0.5, Vector3(18.0, 0.45, 0.45), steel)
		MeshKit.tag = MeshKit.TAG_DARK
		_flat(Dp + Vector2(10.0, -22.0), Vector2(11.0, 6.0), Vector2(1, 0), 0.06, Color(0.4, 0.0, 0.2, 1.0))

	# wind turbines
	for k in 3:
		var tp := Vector2.from_angle(deg_to_rad(157.0)) * (470.0 + k * 95.0)
		if not blocked(tp, 12.0):
			_keep(tp, 10.0)
			_turbine(tp, 48.0, deg_to_rad(250.0))

	# the survey ship, locked in and heeled over
	var Sp := Vector2.from_angle(deg_to_rad(105.0)) * 980.0
	if not blocked(Sp, 80.0):
		_keep(Sp, 90.0)
		var syaw := 0.9
		var sd := Vector2(cos(syaw), -sin(syaw))
		MeshKit.tag = MeshKit.TAG_DARK
		_flat(Sp - sd * 330.0, Vector2(300.0, 15.0), sd, 0.05, Color(0.08, 0.0, 0.3, 1.0))
		MeshKit.tag = MeshKit.TAG_RED
		var sb := _hull(Sp, 130.0, 22.0, 13.0, Color(0.16, 0.2, 0.4, 1.0), syaw, 0.2)
		MeshKit.tag = MeshKit.TAG_WHITE
		MeshKit.box(st, Transform3D(sb, Vector3(Sp.x, 5.5, Sp.y) + sb * Vector3(-30.0, 12.0, 0.0)), Vector3(34.0, 11.0, 18.0), Color(0.2, 1.0, 1.0, 0.4))
		MeshKit.box(st, Transform3D(sb, Vector3(Sp.x, 5.5, Sp.y) + sb * Vector3(-36.0, 22.0, 0.0)), Vector3(6.0, 9.0, 6.0), Color(0.16, 0.0, 0.4, 1.0))
		MeshKit.tag = MeshKit.TAG_STEEL
		MeshKit.box(st, Transform3D(sb, Vector3(Sp.x, 5.5, Sp.y) + sb * Vector3(24.0, 16.0, 0.0)), Vector3(0.8, 22.0, 0.8), Color(0.16, 0.4, 0.3, 1.0))
		MeshKit.tag = MeshKit.TAG_SNOW
		for k in 60:
			var q := Sp - sd * rng.randf_range(-70.0, 640.0) + Vector2(-sd.y, sd.x) * rng.randf_range(-34.0, 34.0)
			var s := rng.randf_range(2.0, 9.0)
			MeshKit.box(st, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), Vector3(q.x, s * 0.2, q.y)), Vector3(s, s * 0.5, s * 0.8), ice)

	# crevasses
	MeshKit.tag = MeshKit.TAG_DARK
	for k in 22:
		var a := deg_to_rad(rng.randf_range(186.0, 199.0))
		var q := Vector2.from_angle(a) * rng.randf_range(560.0, 1900.0)
		if blocked(q, 10.0):
			continue
		var ax := Vector2.from_angle(a + PI * 0.5 + rng.randf_range(-0.5, 0.5))
		var L := rng.randf_range(50.0, 150.0)
		_flat(q, Vector2(L, rng.randf_range(1.6, 4.5)), ax, 0.05, Color(0.2, 0.0, 0.2, 1.0))
		_flat(q + ax * L * 1.3 + Vector2(-ax.y, ax.x) * 6.0, Vector2(L * 0.5, rng.randf_range(1.0, 2.6)), ax.rotated(0.12), 0.05, Color(0.2, 0.0, 0.2, 1.0))

	# the one that came in short
	var C := Vector2.from_angle(deg_to_rad(296.0)) * 1180.0
	if not blocked(C, 60.0):
		_keep(C, 70.0)
		var cd := Vector2.from_angle(deg_to_rad(20.0))
		MeshKit.tag = MeshKit.TAG_DARK
		_flat(C - cd * 190.0, Vector2(200.0, 7.0), cd, 0.05, Color(0.1, 0.0, 0.2, 1.0))
		var cb := Basis(Vector3.UP, -cd.angle())
		var c3 := Vector3(C.x, 2.6, C.y)
		MeshKit.tag = MeshKit.TAG_OLIVE
		MeshKit.box(st, Transform3D(cb * Basis(Vector3.UP, 0.2), c3 + cb * Vector3(14.0, 0, 3.0)), Vector3(22.0, 5.0, 5.0), Color(0.3, 0.2, 0.4, 1.0))
		MeshKit.box(st, Transform3D(cb * Basis(Vector3.UP, -0.5), c3 + cb * Vector3(-16.0, 0, -6.0)), Vector3(18.0, 5.0, 5.0), Color(0.24, 0.2, 0.4, 1.0))
		MeshKit.box(st, Transform3D(cb * Basis(Vector3.UP, 0.9), c3 + cb * Vector3(-4.0, -1.8, 22.0)), Vector3(26.0, 0.8, 6.0), Color(0.22, 0.2, 0.4, 1.0))
		MeshKit.box(st, Transform3D(cb * Basis(Vector3.FORWARD, 0.4), c3 + cb * Vector3(-40.0, 3.0, -12.0)), Vector3(7.0, 11.0, 0.8), Color(0.2, 0.2, 0.4, 1.0))
		MeshKit.tag = MeshKit.TAG_BURNT
		for k in 40:
			var q := C - cd * rng.randf_range(-40.0, 330.0) + Vector2(-cd.y, cd.x) * rng.randf_range(-26.0, 26.0)
			var s := rng.randf_range(0.6, 3.0)
			MeshKit.box(st, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(q.x, s * 0.2, q.y)), Vector3(s, s * 0.4, s * 0.6), Color(rng.randf_range(0.15, 0.4), 0.0, 0.3, 1.0))
		fires.append(Vector3(C.x + 8.0, 2.0, C.y + 2.0))
		fires.append(Vector3(C.x - 14.0, 2.0, C.y - 5.0))
	MeshKit.tag = prev


## The highest ground among n tries inside a sector of the highlands, clear of the airstrip.
func _high_point(a0: float, a1: float, r0: float, r1: float, n: int) -> Vector2:
	var best := Vector2.ZERO
	var bh := -1.0
	for k in n:
		var p := Vector2.from_angle(deg_to_rad(rng.randf_range(a0, a1))) * rng.randf_range(r0, r1)
		if _airstrip_clear(p) < 1.0:
			continue
		var h := terrain_h(p)
		if h > bh:
			bh = h
			best = p
	return best


## FOR GOD, FOR HEAVEN: the cross on the hill over the firebase, the graves outside the wire, fire
## towers along the ridges, a relay mast on the highest hill and a hamlet on the valley's shoulder.
func _x_heaven() -> void:
	var prev := MeshKit.tag
	# the cross
	var X := _high_point(20.0, 160.0, 620.0, 820.0, 60)
	if X != Vector2.ZERO:
		var xh := terrain_h(X)
		MeshKit.tag = MeshKit.TAG_STONE
		_bx(X, xh - 4.0, Vector3(16.0, 7.0, 16.0), Color(0.36, 0.0, 0.5, 1.0))
		MeshKit.tag = MeshKit.TAG_WHITE
		_bx(X, xh + 3.0, Vector3(5.0, 52.0, 5.0), Color(0.62, 0.0, 0.9, 1.0))
		_bx(X, xh + 36.0, Vector3(28.0, 5.0, 5.0), Color(0.62, 0.0, 0.9, 1.0))
		_body(Vector3(X.x, xh + 28.0, X.y), Vector3(6.0, 56.0, 6.0))

	# the graves
	MeshKit.tag = MeshKit.TAG_WHITE
	for row in 9:
		for k in 16:
			if row * 16 + k > 131:
				continue
			var g := Vector2(-262.0 + k * 3.4, 148.0 + row * 4.6)
			_bx(g, 0.0, Vector3(0.22, 1.3, 0.22), Color(0.32, 0.0, 0.9, 1.0))
			_bx(g, 0.8, Vector3(0.8, 0.2, 0.22), Color(0.32, 0.0, 0.9, 1.0))
	MeshKit.tag = MeshKit.TAG_DIRT
	_flat(Vector2(-236.5, 166.0), Vector2(31.0, 22.0), Vector2(1, 0), 0.05, Color(0.29, 0.0, 0.6, 1.0))
	for k in 5:
		_flat(Vector2(-200.0, 150.0 + k * 4.6), Vector2(1.1, 0.5), Vector2(1, 0), 0.07, Color(0.33, 0.0, 0.4, 1.0))

	# fire towers on the ridges
	var timber := Color(0.3, 0.4, 0.8, 1.0)
	for k in 7:
		var tp := _high_point(k * 51.0, k * 51.0 + 40.0, 1100.0, 2600.0, 40)
		if tp == Vector2.ZERO or _valley_dist(tp) < 200.0:
			continue
		var th := terrain_h(tp)
		MeshKit.tag = MeshKit.TAG_TIMBER
		for e in 4:
			var c := Vector2(1.0 if e % 2 == 0 else -1.0, 1.0 if e < 2 else -1.0)
			_beam(Vector3(tp.x + c.x * 4.0, th - 2.0, tp.y + c.y * 4.0), Vector3(tp.x + c.x * 2.2, th + 24.0, tp.y + c.y * 2.2), 0.5, timber)
		_bx(tp, th + 24.0, Vector3(6.4, 3.0, 6.4), Color(0.36, 0.6, 0.8, 0.6))
		_bx(tp, th + 27.0, Vector3(8.0, 0.5, 8.0), timber)
		_body(Vector3(tp.x, th + 14.0, tp.y), Vector3(6.0, 30.0, 6.0))

	# the relay
	var Rp := _high_point(0.0, 360.0, 900.0, 2400.0, 160)
	if Rp != Vector2.ZERO:
		_mast(Rp, 110.0, terrain_h(Rp) - 2.0)

	# Saint Jude's: a hamlet strung along the valley's western shoulder
	var built := 0
	var tries := 0
	while built < 14 and tries < 400:
		tries += 1
		var p := Vector2(rng.randf_range(-640.0, -240.0), rng.randf_range(-2100.0, -1250.0))
		var vd := _valley_dist(p)
		if vd < 34.0 or vd > 150.0 or blocked(p, 12.0):
			continue
		var h := terrain_h(p)
		var yaw := rng.randf() * TAU
		var w := rng.randf_range(8.0, 13.0)
		var dpt := rng.randf_range(6.0, 9.0)
		MeshKit.tag = MeshKit.TAG_TIMBER
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, h + 0.5, p.y)), Vector3(w, 7.0, dpt), Color(rng.randf_range(0.33, 0.4), 0.7, 0.8, 0.6))
		MeshKit.tag = MeshKit.TAG_DARK
		MeshKit.gable(st, Vector3(p.x, h + 4.0, p.y), w + 1.0, dpt + 1.0, 0.0, 3.2, yaw, Color(0.3, 0.0, 0.4, 1.0))
		_body(Vector3(p.x, h + 2.0, p.y), Vector3(w, 9.0, dpt), Basis(Vector3.UP, yaw))
		built += 1
		if built == 1:
			# the first one is the church
			MeshKit.tag = MeshKit.TAG_WHITE
			var b := Basis(Vector3.UP, yaw)
			MeshKit.box(st, Transform3D(b, Vector3(p.x, h + 9.0, p.y) + b * Vector3(w * 0.5 + 2.0, 0, 0)), Vector3(4.6, 24.0, 4.6), Color(0.38, 0.4, 0.9, 0.7))
			MeshKit.tag = MeshKit.TAG_DARK
			MeshKit.gable(st, Vector3(p.x, h + 21.0, p.y) + b * Vector3(w * 0.5 + 2.0, 0, 0), 5.2, 5.2, 0.0, 9.0, yaw, Color(0.3, 0.0, 0.4, 1.0))
	MeshKit.tag = prev


## A parked UH-60: cool airframe, hot engines, rotor blades.
func _helicopter(p: Vector2, yaw: float) -> void:
	var prev := MeshKit.tag
	var b := Basis(Vector3.UP, yaw)
	var c := Vector3(p.x, 0.0, p.y)
	MeshKit.tag = MeshKit.TAG_OLIVE
	MeshKit.box(st, Transform3D(b, c + Vector3(0, 1.7, 0)), Vector3(2.6, 2.6, 11.0), Color(0.33, 0.3, 0.4, 1.0))
	MeshKit.box(st, Transform3D(b, c + Vector3(0, 2.3, 0) + b * Vector3(0, 0, 7.5)), Vector3(0.6, 0.8, 5.0), Color(0.3, 0.3, 0.4, 1.0))
	MeshKit.box(st, Transform3D(b, c + Vector3(0, 3.3, 0) + b * Vector3(0, 0, -0.8)), Vector3(1.6, 0.9, 3.0), Color(0.85, 0.0, 0.0, 1.0))
	MeshKit.tag = MeshKit.TAG_DARK
	MeshKit.box(st, Transform3D(b, c + Vector3(0, 3.9, 0)), Vector3(16.0, 0.12, 0.5), Color(0.26, 0.0, 0.0, 1.0))
	MeshKit.box(st, Transform3D(b.rotated(Vector3.UP, PI * 0.5), c + Vector3(0, 3.9, 0)), Vector3(16.0, 0.12, 0.5), Color(0.26, 0.0, 0.0, 1.0))
	MeshKit.tag = prev
