extends RefCounted
## The three choices that frame a sortie, and the twists that land on its waves.
##
##   VEHICLES     - the aircraft you fly. Chosen first, locked for the sortie. It decides how many
##                  weapon stations you have, which ladders of the arsenal will fit, how the
##                  aircraft flies, how much punishment it takes and what the crew is good at.
##   DIFFICULTIES - chosen second, locked for the sortie. Bigger, faster hordes and harder bosses
##                  for more requisition; from Veteran up nothing is resupplied for free.
##   EVENTS       - rolled for the next wave when a wave is cleared, so the forecast is on the
##                  prep screen. "good" help, "bad" hurt, and "odd" are just strange (the forecast
##                  won't say which strange thing is coming).
##
## "mods" are stat modifiers in the same form as perks.gd: multipliers by default, "add_" adds.

## Seconds between waves to resupply, upgrade and re-arm. Skippable.
const PREP_TIME := 120.0
## Every BOSS_EVERY-th wave is a boss wave.
const BOSS_EVERY := 3
## How many waves in a hundred come with an event (from wave 2).
const EVENT_ODDS := 0.65

# "cats" index arsenal.CATS: 0 guns, 1 cannons, 2 rockets & missiles, 3 bombs, 4 fire support,
# 5 experimental, 6 strategic, 7 shenanigans. "issue" is standard kit: aboard on that aircraft
# whether or not your career owns it. "airframe" divides every hit the aircraft takes.
const VEHICLES := [
	{"id": "ac130", "name": "AC-130J GHOSTRIDER", "role": "THE ALL-ROUNDER",
		"desc": "The gunship the arsenal was built around. Every ladder fits, nothing is exceptional, nothing is missing.",
		"slots": 10, "cats": [0, 1, 2, 3, 4, 5, 6, 7], "issue": [], "airframe": 1.0, "cards": 3,
		"speed": [55.0, 125.0], "alt": [450.0, 3600.0], "start": [72.0, 1150.0, 1350.0], "mods": {},
		"pros": ["10 weapon stations", "Carries every class of weapon", "Full flight envelope"],
		"cons": ["No specialty: master of none"]},
	{"id": "ac47", "name": "AC-47 SPOOKY", "role": "THE GUN TRUCK",
		"desc": "A 1940s transport with guns out of the left door. Low, slow and close enough to see faces. Nothing but barrels, and it pays like it.",
		"slots": 5, "cats": [0, 1], "issue": [], "airframe": 0.7, "cards": 3,
		"speed": [38.0, 78.0], "alt": [300.0, 1500.0], "start": [55.0, 700.0, 900.0],
		"mods": {"rof": 0.35, "heat": 0.6, "reload": -0.3, "disp": -0.15, "rp": 0.4},
		"pros": ["+35% rate of fire, +60% barrel heat", "30% faster reloads, tighter groups", "+40% requisition on everything"],
		"cons": ["Guns and cannons only", "5 weapon stations", "Ceiling 4,900 ft: always in reach", "Thin skin: hits hurt 43% more"]},
	{"id": "b52", "name": "B-52H STRATOFORTRESS", "role": "THE BOMB TRUCK",
		"desc": "Seventy thousand pounds of ordnance and not a single gun. It erases city blocks from seven thousand feet and can do nothing at all about the one that got through.",
		"slots": 8, "cats": [2, 3, 6], "issue": ["hydra", "gbu12"], "airframe": 1.4, "cards": 3,
		"speed": [95.0, 150.0], "alt": [2200.0, 4200.0], "start": [105.0, 2600.0, 2400.0],
		"mods": {"ammo": 1.0, "radius": 0.2, "restock": 0.3, "nuke_safe": -0.25},
		"pros": ["Double load on every rack", "+20% blast radius", "Heavy airframe, safer from its own nukes", "Issued Hydra rockets and Paveways"],
		"cons": ["No guns, no cannons, no call-ins", "Floor 7,200 ft, wide fast orbit", "Racks refill 30% slower"]},
	{"id": "mq9", "name": "MQ-9 REAPER", "role": "THE SNIPER",
		"desc": "Nobody aboard, a superb sensor and four hardpoints. It sees everything, calls in everyone else and carries almost nothing itself.",
		"slots": 4, "cats": [2, 3, 4, 5], "issue": ["apkws", "a10"], "airframe": 0.5, "cards": 4,
		"speed": [35.0, 95.0], "alt": [600.0, 4200.0], "start": [60.0, 1800.0, 1500.0],
		"mods": {"zoom": 0.6, "noise": -0.5, "support_cd": -0.35, "standoff": 0.5, "restock": -0.2, "rp": 0.15},
		"pros": ["4 field modifications to choose from, not 3", "Fire support back 35% sooner", "+60% zoom, +50% standoff bonus", "Issued APKWS and the Hawg gun run"],
		"cons": ["4 weapon stations", "No guns or cannons", "Fragile: hits hurt twice as much"]},
	{"id": "cmca", "name": "747 CMCA ARSENAL SHIP", "role": "THE WAREHOUSE",
		"desc": "A freighter with launchers where the cargo went. It carries more than anything else in the sky and takes forever to do anything with it.",
		"slots": 12, "cats": [0, 1, 2, 3, 4, 5, 6, 7], "issue": [], "airframe": 1.6, "cards": 2,
		"speed": [90.0, 140.0], "alt": [1200.0, 3600.0], "start": [100.0, 1800.0, 2200.0],
		"mods": {"reload": 0.3, "restock": 0.6, "disp": 0.25, "rp": -0.2, "ammo": 0.25},
		"pros": ["12 weapon stations", "Carries every class of weapon", "+25% ammunition, toughest airframe"],
		"cons": ["Only 2 field modifications to choose from", "30% slower reloads, racks refill 60% slower", "-20% requisition", "Wide fast orbit, looser groups"]},
]

# "horde" scales every wave's size, "boss_hp" boss health, "boss_n" extra bosses on a boss wave,
# "resupply" whether every wave starts with full racks for free, "patch" how much of the airframe
# the crew repair between waves, "mix" the odds of a good / bad / odd event.
const DIFFICULTIES := [
	{"id": "recruit", "name": "RECRUIT", "tag": "LEARN THE AIRCRAFT",
		"desc": "Smaller hordes and softer bosses. The pay is poor.",
		"horde": 0.7, "boss_hp": 0.8, "boss_n": 0, "resupply": true, "patch": 30.0, "mix": [0.5, 0.2, 0.3],
		"mods": {"wall_dmg": -0.3, "rp": -0.2},
		"lines": ["Hordes 30% smaller", "Walls take 30% less damage", "Bosses 20% weaker", "Free resupply every wave", "-20% requisition"]},
	{"id": "regular", "name": "REGULAR", "tag": "THE WAR AS WRITTEN",
		"desc": "The intended fight.",
		"horde": 1.0, "boss_hp": 1.0, "boss_n": 0, "resupply": true, "patch": 20.0, "mix": [0.35, 0.35, 0.3],
		"mods": {},
		"lines": ["Standard hordes and bosses", "Free resupply every wave", "Standard requisition"]},
	{"id": "veteran", "name": "VETERAN", "tag": "NOTHING IS FREE",
		"desc": "What you fire is gone until it restocks or you pay for it. Plan every rack.",
		"horde": 1.3, "boss_hp": 1.35, "boss_n": 0, "resupply": false, "patch": 10.0, "mix": [0.27, 0.43, 0.3],
		"mods": {"wall_dmg": 0.25, "horde_speed": 0.1, "rp": 0.35},
		"lines": ["Hordes 30% bigger, 10% faster", "Walls take 25% more damage", "Bosses 35% tougher", "NO free resupply between waves", "+35% requisition"]},
	{"id": "nightmare", "name": "NIGHTMARE", "tag": "YOU WILL LOSE THE REFUGE",
		"desc": "Everything is against you and every mistake stays made.",
		"horde": 1.7, "boss_hp": 1.8, "boss_n": 1, "resupply": false, "patch": 0.0, "mix": [0.18, 0.52, 0.3],
		"mods": {"wall_dmg": 0.6, "horde_speed": 0.2, "restock_cost": 0.5, "rp": 0.8},
		"lines": ["Hordes 70% bigger, 20% faster", "Walls take 60% more damage", "Bosses 80% tougher, one extra per boss wave", "NO free resupply, restocks cost 50% more", "The airframe is never patched", "+80% requisition"]},
]

# "kind": good / bad / odd. "from": first wave it can land on. "dur": seconds it runs (0 = a
# one-off, -1 = the whole wave). "mods" apply while it runs. Anything else is handled by name
# in main._start_event().
const EVENTS := [
	# ---------------------------------------------------------------- helpful
	{"id": "gold", "kind": "good", "from": 2, "dur": 45.0, "name": "GOLD RUSH", "line": "x3 REQUISITION"},
	{"id": "meteors", "kind": "good", "from": 2, "dur": 30.0, "name": "METEOR SHOWER", "line": "NORAD SENDS ITS REGARDS"},
	{"id": "supply", "kind": "good", "from": 2, "dur": 0.0, "name": "SUPPLY DROP", "line": "EVERY RACK FULL"},
	{"id": "militia", "kind": "good", "from": 2, "dur": -1.0, "name": "MILITIA MUSTER", "line": "GARRISON x3 THIS WAVE",
		"mods": {"garrison": 2.0}},
	{"id": "engineers", "kind": "good", "from": 3, "dur": -1.0, "name": "ENGINEER AIRLIFT", "line": "WALLS +15%, REPAIRING ALL WAVE",
		"mods": {"add_regen": 0.08}},
	{"id": "overclock", "kind": "good", "from": 2, "dur": -1.0, "name": "DEPOT HOT LOADS", "line": "+30% RATE OF FIRE, 30% FASTER RELOADS",
		"mods": {"rof": 0.3, "reload": -0.3}},
	{"id": "airbridge", "kind": "good", "from": 3, "dur": -1.0, "name": "AIR BRIDGE", "line": "RACKS REFILL 3x FASTER THIS WAVE",
		"mods": {"restock": -0.67}},
	{"id": "crate", "kind": "good", "from": 2, "dur": 0.0, "name": "UNMARKED CRATE", "line": "A FREE FIELD MODIFICATION"},
	# ---------------------------------------------------------------- harmful
	{"id": "blood", "kind": "bad", "from": 2, "dur": -1.0, "name": "BLOOD MOON", "line": "THEY'RE 40% FASTER  //  x2 REQUISITION"},
	{"id": "stampede", "kind": "bad", "from": 2, "dur": 90.0, "name": "STAMPEDE", "line": "RUNNERS BREAKING OUT  //  x2 REQUISITION"},
	{"id": "icing", "kind": "bad", "from": 2, "dur": -1.0, "name": "SENSOR ICING", "line": "30% LESS ZOOM, A NOISY PICTURE",
		"mods": {"zoom": -0.3, "noise": 2.5}},
	{"id": "shortage", "kind": "bad", "from": 3, "dur": -1.0, "name": "SUPPLY LINE CUT", "line": "RACKS REFILL AT HALF SPEED",
		"mods": {"restock": 1.0}},
	{"id": "front", "kind": "bad", "from": 3, "dur": -1.0, "name": "SECOND FRONT", "line": "EVERY APPROACH, 40% MORE OF THEM"},
	{"id": "brutes", "kind": "bad", "from": 3, "dur": -1.0, "name": "BRUTE COLUMN", "line": "A COLUMN OF BRUTES ON ONE APPROACH"},
	{"id": "aftershock", "kind": "bad", "from": 2, "dur": -1.0, "name": "AFTERSHOCK", "line": "WALLS CRACKED: -8%, AND 25% WEAKER THIS WAVE",
		"mods": {"wall_dmg": 0.25}},
	{"id": "jammed", "kind": "bad", "from": 3, "dur": -1.0, "name": "COMMS JAMMED", "line": "FIRE SUPPORT TAKES TWICE AS LONG",
		"mods": {"support_cd": 1.0}},
	{"id": "friend", "kind": "bad", "from": 4, "dur": -1.0, "name": "IT BROUGHT A FRIEND", "line": "AN EXTRA BOSS IS OUT THERE"},
	# ---------------------------------------------------------------- strange
	{"id": "keg", "kind": "odd", "from": 2, "dur": -1.0, "name": "POWDER KEG", "line": "ONE IN FIVE IS VOLATILE"},
	{"id": "pinata", "kind": "odd", "from": 2, "dur": 0.0, "name": "GOLDEN PINATA", "line": "POP IT BEFORE IT REACHES THE WALL"},
	{"id": "disco", "kind": "odd", "from": 2, "dur": -1.0, "name": "SATURDAY NIGHT", "line": "THE SENSOR HAS OPINIONS  //  x1.5 REQUISITION"},
	{"id": "conga", "kind": "odd", "from": 2, "dur": -1.0, "name": "CONGA LINE", "line": "THE WHOLE WAVE, ONE APPROACH"},
	{"id": "cold", "kind": "odd", "from": 4, "dur": -1.0, "name": "COLD SNAP", "line": "MOST OF THEM ARE COLD ON THE IR"},
	{"id": "molasses", "kind": "odd", "from": 2, "dur": -1.0, "name": "MOLASSES", "line": "THEY'RE 40% SLOWER  //  HALF REQUISITION"},
	{"id": "audit", "kind": "odd", "from": 3, "dur": 0.0, "name": "THE AUDIT", "line": "ACCOUNTING HAS FOUND SOMETHING"},
	{"id": "quiet", "kind": "odd", "from": 3, "dur": -1.0, "name": "THE QUIET", "line": "NOTHING FOR HALF A MINUTE. THEN ALL OF IT"},
]


static func vehicle(id: String) -> Dictionary:
	for v in VEHICLES:
		if v["id"] == id:
			return v
	return VEHICLES[0]


static func difficulty(id: String) -> Dictionary:
	for d in DIFFICULTIES:
		if d["id"] == id:
			return d
	return DIFFICULTIES[1]


static func event(id: String) -> Dictionary:
	for e in EVENTS:
		if e["id"] == id:
			return e
	return {}


static func is_boss_wave(wave: int) -> bool:
	return wave > 0 and wave % BOSS_EVERY == 0


## The event for a coming wave, or "" for none: the difficulty's mix picks good, bad or odd,
## then one of that kind the wave is far enough along for.
static func roll_event(wave: int, diff: Dictionary) -> String:
	if wave < 2 or randf() >= EVENT_ODDS:
		return ""
	var mix: Array = diff["mix"]
	var roll := randf()
	var kind := "good" if roll < float(mix[0]) else ("bad" if roll < float(mix[0]) + float(mix[1]) else "odd")
	var pool: Array = []
	for e in EVENTS:
		if e["kind"] == kind and wave >= int(e["from"]):
			if e["id"] == "friend" and not is_boss_wave(wave):
				continue
			pool.append(e["id"])
	if pool.is_empty():
		return ""
	return String(pool[randi() % pool.size()])
