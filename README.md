# Gunship: Overwatch

**You are the sensor operator of an AC-130 gunship, orbiting the last safe place in a dead city. Up to 80,000 infected are walking toward it. Hold them off.**

A thermal-camera horde defence game built in Godot 4.7. You start with two machine guns and work up through 82 weapon systems, from a twin .50 to a lunar strike, across 17 hand-built maps and two challenge maps.

![A JDAM going off in a crowd on the thermal camera](docs/shot_jdam.jpg)

| | |
| --- | --- |
| ![The thermal imager: a crowd on a city street](docs/shot_thermal.jpg) | ![The same fight on the colour TV camera](docs/shot_colour_tv.jpg) |
| **Thermal imager.** White-hot, black-hot, ironbow or disco. | **Colour TV camera.** Every map in real colour under its own sun. |
| ![The city at night on the colour camera](docs/shot_night.jpg) | ![A MOAB's shock ring crossing the city](docs/shot_moab.jpg) |
| **A 24-hour clock.** Waves 4 and 5 of each day are fought in the dark. | **Big ordnance.** A MOAB's shock ring runs out about 730 m. |
| ![AO Causeway: a fort on an island with five bridges](docs/shot_causeway.jpg) | ![AO Starfall: an observatory in an impact crater](docs/shot_starfall.jpg) |
| **AO Causeway.** An island fort; five bridges are the only way in. | **AO Starfall.** An observatory on the floor of a crater. |
| ![The title screen with the list of maps](docs/shot_title.jpg) | ![The armory in the prep between waves](docs/shot_armory.jpg) |
| **Title screen.** The live map plays behind the menu. | **The armory.** Eight ladders, each bought rung by rung. |

## What's in it

- **A horde that is really that big.** Up to 80,000 infected alive at once, animated on the GPU, massing 1 to 3 km out and walking in at human pace.
- **82 weapon systems on eight ladders:** guns, cannons, rockets and missiles, bombs, fire support, experimental, strategic and shenanigans. Each has a signature of its own, and each rung is unlocked by buying and qualifying on the one below.
- **17 maps, each a different place:** a stadium in a gridded city, a prison on a river island, a fort in a lake reached by five bridges, an observatory in a crater, a walled medieval town, a solar tower on a salt pan and more. Two challenge maps on top.
- **Two cameras.** A thermal imager with real thermal behaviour (bodies cool, shadows stay cold, dawn and dusk wash the picture out) and a daylight colour camera. Weather and a day and night cycle change what each can see.
- **Roguelite sorties, permanent career.** Pick an aircraft (five of them), a difficulty and a loadout. Take one of three perks after every wave, from a pool of 61. Requisition, weapons and upgrades are kept for good.
- **Eight zombie strains and six bosses**, plus four creatures that hold out at range and fight the aircraft itself.
- **A war on the ground.** Rescues, convoys, medevacs, nests to demolish, danger-close calls, and a three-day campaign on every map that ends in an evacuation.
- **CAS mode.** Swap seats and hand-fly an A-10 while the AI flies the gunship.
- **Save and exit.** Leave a sortie from the pause menu and resume it from the title screen.
- Keyboard and mouse or a controller, with rebindable keys. Every sound is synthesised; nothing is spoken.

### Recently added

- **Donate:** 100,000 RP to the greater good for a full restock and 90 seconds at five times every stat.
- **Rebuilt infected:** one joined body instead of separate limbs, and distinct shapes for every boss.
- **Save and exit**, with RESUME RUN on the title screen.
- **Path indicator:** weapons that work along a line (gun runs, bomb lanes, the railgun, the Boulder) draw that line on the ground before you fire.
- **Lead diamond:** shows where a walking crowd will be when a slow round lands.
- **Body contrast** (O / P): fade the horde into the thermal picture or make it stand out.
- **Browse-only armory** during a wave: read everything, buy nothing.
- **LRAD siren pod**, a full rework: a loudspeaker on a parachute that calls everything nearby to it, then blows.
- **New strains** (plated, splitter and its mites, howler) and **new weapons** (cryo projector, incendiary 40 mm, sticky foam).
- **No weapon pushes the horde around any more.** Crowd control is slows, stuns and pins.
- **AO Causeway**, and every other map rebuilt as its own place.
- A tidier controls table in the pause menu and the F1 help.

## Running it

1. Install [Godot 4.7](https://godotengine.org/download) (the standard build; no .NET needed).
2. Clone this repository, or download it as a ZIP and unpack it.
3. Open the folder in Godot (import `project.godot`) and press **F5**.

Your career is saved to `%APPDATA%\Godot\app_userdata\Gunship Overwatch\pilot.cfg` on Windows.

## Contents

[The sortie loop](#the-sortie-loop) · [Sensor](#sensor-ir-and-colour-tv) · [Strains](#strains) · [Areas of operations](#areas-of-operations) · [Controls](#controls) · [Career and the arsenal](#career-the-ladders-and-the-arsenal) · [Waves](#waves) · [Missions](#missions) · [Threats](#threats-the-ones-that-hold-out-at-range) · [Bosses](#bosses) · [CAS mode](#cas-mode-hawg-1-1) · [FPS mode (shelved)](#fps-mode-ranger-6-shelved) · [Automated test](#automated-test)

The rest of this page is the manual.

## The sortie loop

Every sortie is framed by three choices, made in this order. The data is in `scripts/campaign.gd`.

1. **Aircraft** (locked for the sortie). It sets the weapon stations, which ladders of the arsenal will
   fit, the flight envelope, how hard hits land on the airframe and how many perk cards you are offered.

   | Aircraft | Stations | Carries | What it is |
   | --- | --- | --- | --- |
   | AC-130J Ghostrider | 10 | everything | The all-rounder. No bonuses, no gaps |
   | AC-47 Spooky | 5 | guns, cannons | +35% rate of fire, +60% heat, 30% faster reloads, +40% requisition. Ceiling 4,900 ft, hits hurt 43% more |
   | B-52H Stratofortress | 8 | rockets & missiles, bombs, strategic | Double load, +20% blast, heavy airframe. No guns at all, floor 7,200 ft, 30% slower restock. Issued Hydras and Paveways |
   | MQ-9 Reaper | 4 | missiles, bombs, fire support, experimental | Four perk cards instead of three, fire support 35% sooner, +60% zoom, +50% standoff. Hits hurt twice as much. Issued APKWS and the Hawg |
   | 747 CMCA Arsenal Ship | 12 | everything | +25% ammunition, toughest airframe. Two perk cards, 30% slower reloads, 60% slower restock, -20% requisition |

   Issued kit is aboard on that aircraft whether or not your career owns it. Each aircraft remembers its
   own last loadout. Systems that won't fit can still be bought; they wait in the hangar.
2. **Difficulty** (locked for the sortie): Recruit (hordes -30%, x0.8 RP), Regular, Veteran (hordes +30%,
   bosses +35%, x1.35 RP, **no free resupply between waves**) and Nightmare (hordes +70%, bosses +80% and
   one extra per boss wave, restocks cost 50% more, the airframe is never patched, x1.8 RP). Harder
   difficulties also tilt the wave events toward the harmful ones.
3. **Loadout.** Once you launch, **the armory sells nothing while a wave is on**: no buying, no swapping, no paid
   restocks (racks still refill on their own timers). B still opens it to **browse**: every tab, ladder and card
   can be read while the battle pauses. The A-10 quick call needs the Hawg aboard.

Clear a wave and you pick a perk, then get **two minutes of prep**: the armory with a clock on it, and the
forecast for the next wave (its size, whether it is a boss wave, and the event coming, except that a
strange event is only ever "something strange on the wire"). Enter starts the wave early; B leaves the
armory to fly and look around with the clock still running, and B again goes back in.

**Every third wave is a boss wave**: one boss at first, another every nine waves, each 25% tougher than a
stray and scaled by the difficulty. The wave can't end while one lives, and breaking it pays 1,500 RP x
the boss wave's number. Past wave 10 a stray boss can turn up in between.

**Events** land on about 65% of waves from wave 2. There are 25 of them: helpful (gold rush, meteor shower,
supply drop, militia muster, engineer airlift, depot hot loads, air bridge, unmarked crate), harmful (blood
moon, stampede, sensor icing, supply line cut, second front, brute column, aftershock, comms jammed, it
brought a friend) and strange (powder keg, golden pinata, Saturday night, conga line, cold snap, molasses,
the audit, the quiet).

## Title screen

The live AO plays out behind the menu. **Deploy** (Enter) takes you to the pre-sortie loadout, **Fly CAS**
(C) puts you in the A-10 (see CAS mode), and **Settings** (Esc) opens sensitivity, invert Y, volume, sensor,
palette, the dev farm and the career wipe. On the right
is the list of areas of operations (W / S or click) with each one's threat rating and your best day and wave,
and a briefing for the selected AO with a live plan view of its approaches and the horde already on them.
Along the bottom: your requisition, rank and progress to the next promotion, systems owned and upgrade levels.

## Sensor: IR and colour TV

The turret carries two cameras. **X** switches between them (also in Settings):

- **IR**: the thermal imager the game was built around: white-hot, black-hot, ironbow or disco (F).
- **Colour TV**: the daylight camera. Every AO in real colour under its own sun and sky: brick, render and
  glass in the city with blue windows and tar or clay roofs, a farm patchwork with red barns and silos
  beyond it, sand, mud brick and HESCO at Anvil, a white hospital ship with red crosses, yellow gantry cranes
  and stacks of coloured containers at Trident, red modules on the ice at Kepler, forested hills at Gabriel.
  Smoke rises black, then grey.

**Glow is the colour of its temperature,** not of the weapon that made it. Everything hot is coloured by a
blackbody curve. A dying fire is dull red, a fresh one orange-yellow, and a fireball or a laser bolt
white-hot. Tracers, embers and molten metal follow the same rule. Streetlights are sodium orange, lamps
in windows are a warm 3,300 K, and beacons blink red.

### Light and shadow

At load an overhead camera draws the height of everything standing in the AO into a texture
(`main.gd` `_bake_height`), and every surface marches through it toward the sun
(`thermal.gdshaderinc` `shade_from`):

- **Sun shadows** on the TV camera from buildings, walls, trees, vehicles and hills, short at
  noon and long at dawn and dusk, with a soft edge that widens with distance.
- **Thermal shadows** on the IR: ground a building keeps the sun off stays cooler, by day and
  on into the night.
- **Figures throw their own shadow** (a soft ellipse lying away from the sun, a second surface
  of the figure's mesh), gone inside a building's shadow.
- **Cloud shadows** drift over the AO on the wind; less sky reaches the foot of a wall or an alley.
- **Water** gives back the sky and a broken path of sun glitter; solar panels, glass roofs and
  car paint flash when the angle is right.
- Streets carry worn centre lines and crossings, asphalt is patched and cracked, trees have
  lumpy crowns, a few of them turning.
- The TV picture goes through an exposure and tone curve; the IR gets the detail enhancement a
  real imager applies.

`SHADOWS` in the graphics options turns the march off for slower machines.

### Explosions

Every blast is built from layers (`fx.gd`), scaled by its size:

- a flash and a white-hot heart, then fireballs that roll and break up as soot closes over them;
- the fire turning to black smoke that boils up, and from a 105 upward a column that climbs
  into a cap, each lump shaded on the side away from the sun;
- burning fragments arcing out, each dragging its own smoke trail;
- clods of earth thrown up and falling back, and a low wave of dust stripped off the ground;
- embers carried up on the heat, and a crater that goes on burning and smoking for a while;
- the crater itself: burnt black in the middle with a paler rim and rays of thrown-out earth
  (blood pools stay red); on the IR it is hottest in the middle;
- a shock ring whose band stays a few metres deep however far it has run.

`EXPLOSION DETAIL` in the graphics options (low / normal / high) sets how much of the secondary
detail each blast gets.

**Blast domes** (`shaders/dome.gdshader`): some blasts stand up off the ground as a hemisphere, so
the stranger weapons read as what they are even on the thermal, where everything is one palette.
Each kind has its own pattern on the IR and its own colour on the TV camera:

| Dome | Looks like | Who makes it |
| --- | --- | --- |
| Pressure | a thin clean shell, gone in a blink | every JDAM-and-up bomb, THOR, Titan's landing; about one ordinary large blast in four |
| Energy | a lattice of arcs crawling over it (blue) | Chrono cannon (it collapses inward), the plasma lance, now and then a Tesla or Bell strike |
| Gravity | bands spiralling into the middle (violet) | Graviton wells and the Singularity, falling in on themselves, then bursting out at the collapse |
| Radiation | a scintillating, pulsing haze (green) | the neutron bomb's dose, Davy Crockett fallout, the Atomic Gatling, the microwave cone |
| Fire | a boiling shell of burning fuel | nuclear fireballs, thermobarics, the heart of the heavy bombs |

**Projectiles** are drawn as rounds, not bars of light (`shaders/tracer.gdshader`): a bullet is a
bright bead with a thin tracer wake, a shell a fat incandescent slug with a burning base, an energy
weapon a ball of plasma in a pulsing halo, and anything from orbit a white-hot point dragging a
ragged plume. Missiles, rockets, bombs, canisters, the cruise missile and the loitering drones are
real models (`MeshKit.munition`): noses, fins, wings, a cool casing and a hot motor.

### The horde on the thermal

- **The kinds glow differently:**
  - Walkers have a warm torso, a hot head and cooler limbs.
  - Runners are hotter all over, and their heads pulse with every stride.
  - Brutes carry a big, slowly throbbing slab of heat in the chest, with cold limbs.
- **The dead cool.** A body loses heat fast for a few seconds, then slowly over a couple of minutes,
  limbs before the trunk. It never quite reaches ground temperature, so a fight's trail stays readable
  long after it ends.
- **Burnt bodies** are charred black on the TV and smoulder hot for longer.
- **They move like bodies.** Arms saw against the legs, shoulders twist, heads loll. About one in
  three drags a bad leg, and some let an arm hang dead. Anything newly risen, or thrown down by a
  shock wave, climbs to its feet before it walks on.
- **They fall like bodies.** Shot where it stands, one buckles at the knees, goes over and bounces
  once. A puff of warm mist comes off it on the thermal.

### Strains

Five strains change how you shoot (and a splitter leaves a sixth behind, the mite):

| Strain | From | On the sensor | What to do |
| --- | --- | --- | --- |
| **Volatile** | wave 3 (a few in a hundred, up to 5%) | Swollen, shuddering, glowing white on the IR; jaundice yellow on the TV | Kill one and it bursts: everything within 5 m dies and fragments reach 11 m. Other volatiles in reach go off a beat later, so a chain ripples through a pack. One round in the right place clears a street |
| **Husk** | wave 5 (packs of up to 60) | Stone cold: a few degrees off the ground, so the IR barely shows them. Bone white on the TV. The radar still paints them | Switch to the colour TV (**X**) to see them. They walk at 1.7–2.2 m/s, quicker than the herd |
| **Plated** | wave 4 (a block of up to 45) | Riot armour: a cold slab of chest between a warm head and legs; dark blue on the TV | Every hit loses 0.6 to the plate (it never stops more than 80%), six hit points. The .50s and miniguns ring off it: use 30 mm or bigger. Beams and fire do half |
| **Splitter** | wave 5 (one to four in a hundred) | Half again the size, a belly that squirms on the IR; purple on the TV | Kill it and three **mites** come out: half size, 4 to 5 m/s, one hit each. Use something with a blast or leave a fire where it falls |
| **Howler** | wave 3 (up to 2.5%) | A swollen head burning white-hot; red on the TV | It dies screaming and everything within 28 m breaks into a run (1.8 times its pace, up to 3.6 m/s). Kill it a long way out, or take the whole crowd with it |

## Areas of operations

Pick an AO on the title screen. The world behind the menu is the live AO.

| AO | Refuge | Terrain | How it plays |
| --- | --- | --- | --- |
| **HOMEFIELD** | Stadium | Gridded city, farmland | Eight avenues and two parks funnel the horde inward |
| **ANVIL** | FOB Anvil (HESCO octagon) | Desert valley, wadis, mud-brick village, mountains | Broad waves across open sand plus a highway; very little cover for them |
| **TRIDENT** | Port terminal and hospital ship | Container yards, gantry cranes, tank farm, sea | Attacks from the landward half only; containers block low shots |
| **GALLOWS** | Blackwater Prison | Island in a wide river, towns on both banks | Four bridges are the only way in, so the horde jams into chokepoints |
| **FROSTBITE** | Kepler Station | Ice sheet, frozen lake, mountains, LC-130 on the skiway | Near-black cold terrain, infected glow white-hot, blowing-snow haze |
| **FOR GOD, FOR HEAVEN** | Firebase Gabriel (walled base, chapel at its heart) | Forested hills with real terrain collision, a single valley from the north | The entire horde comes down one valley in huge numbers (2.4× waves, a mega-horde every wave, doubled garrison); the hills block your shots |

Each of the six also has landmarks nothing else has, to navigate by and to give the ground a story:

| AO | Landmarks |
| --- | --- |
| **HOMEFIELD** | Floodlight masts over the stadium car park, a fairground with a Ferris wheel and big top on the edge of town, a grain elevator out in the fields, a 230 m TV mast |
| **ANVIL** | A mosque with a dome and two minarets, an oasis with a palm grove, a ruined fort on a crag, a column of burnt-out lorries beside the highway |
| **TRIDENT** | A loaded container ship at the west berth, a tanker broken in two and burning offshore, an import lot of a thousand cars, a dry dock with a hull under a gantry crane, small craft adrift |
| **GALLOWS** | A dam and powerhouse upstream, a power station with two cooling towers downstream, a fifth bridge collapsed into the river, barges and a capsized ferry |
| **FROSTBITE** | A radome farm, a drilling derrick, three wind turbines, a survey ship locked in the ice, a crevasse field, the wreck of an aircraft that came in short |
| **FOR GOD, FOR HEAVEN** | A 50 m white cross on the hill above the firebase, a graveyard outside the wire, fire towers on the ridges, a relay mast on the highest hill, a hamlet and church on the valley's shoulder |

Every AO keeps the same rule: the infected walk straight lines toward the refuge, down corridors that buildings, water and terrain never block.

The title screen groups the AOs by how many ways in they have. Besides the six above, eleven more, each
a place of its own with its own refuge, layout and landmarks (`scripts/world_builder.gd`):

| Category | AO | Refuge | What it is |
| --- | --- | --- | --- |
| One path | **Needle** | Meridian Tower | Downtown. One boulevard down a canyon of glass towers to a skyscraper in a walled plaza; toppled towers shut the other streets and an elevated railway crosses overhead |
| One path | **Chute** | Fort Chute | Canyon country. A dry riverbed between two tiers of rock wall is the only way through, with mesas across the badlands and a stone fort at its mouth. The walls mask the riverbed from parts of the orbit |
| 2–4 paths | **Pincer** | Delta Refinery | A refinery in the open desert: tank farm, columns, lit flare stacks, a pipeline out to a field of pumpjacks with some wells burning, and a workers' town |
| 2–4 paths | **Twin Gates** | Halden Pass | A mountain pass. Ridges wall in one road, and the station has a wall and gate across it at each end |
| 2–4 paths | **Salt Flats** | Helios One | A 110 m solar tower with a glowing head on a flat salt pan, concentric rings of mirrors round it, coloured brine ponds further out |
| 2–4 paths | **Old Town** | The Citadel | A walled medieval town: star-cornered citadel and cathedral, pitched roofs inside a round town wall with four gates, orchards and farms outside |
| 5–7 paths | **Causeway** | Fort Solace | A five-sided fort on an island in the middle of a lake. Five 450 m cable-stayed bridges are the only way over, each from a town on the shore. Missions can drop them |
| 5–7 paths | **Sprawl** | Northgate Mall | The suburbs. A mall walled with lorries in a sea of car park, houses to the horizon, big-box stores and a ring road on stilts |
| 8+ paths | **Starfall** | Tycho Observatory | An observatory on the floor of an impact crater. The rim is a ring of rock with a gap for every road, rays of ejecta run out across the ice, and one fragment is still hot |
| 8+ paths | **Gridlock** | Grand Central | The middle of the city. A rail terminus with train sheds, three viaducts of stopped trains, and twelve streets of solid traffic |
| 8+ paths | **The Open** | The Ziggurat | A stepped pyramid with a dig camp on its terraces, broken colonnades and a buried city round it, and open sand in every direction |

They keep their base AO's weather and sensor look. Causeway has its own campaign text; the other ten get
theirs made from the refuge name and the briefing.

### Challenge: Smoke of Their Torment

A burnt, still-burning plain. Each wave comes over the horizon as **one tide**: 30,000 infected
on wave 1 (30% more every wave), packed shoulder to shoulder in a 140 m deep band across a 70° front about 2 km out, every one walking at
the blood moon's pace. The rest of the wave keeps pouring in behind as you make room. **Three bosses**
ride in every tide from wave 1. There's no story, no evacuation and no side jobs: hold the Last Light
for as long as you can. Your best wave is your score.

**Iron Torment** is the same map with nothing but a GAU-8. Your career stays outside: no owned
systems, no upgrades, 0 RP. You earn requisition wave by wave and buy everything on the ladders as you
go. When the sortie ends, all of it is gone. The only thing you keep is the XP (lifetime RP, toward
your rank) and your best wave.

### A lived-in world

- **Buildings:**
  - Shopfronts with awnings, weathered facades, and windows both lit and dark.
  - Gabled houses.
  - Rooftops with parapets, stair and lift housings, AC units, water tanks, solar panels, and masts with
    blinking beacons.
  - Burnt-out shells and rubble lots.
  - Rooftop holdouts: tents, a cooking fire, and sometimes an SOS painted on the roof.
- **Streets:**
  - Abandoned traffic jams down the avenues: cars, buses and lorries. Some are burnt out and some are
    still burning.
  - Streetlights, power lines, barricades and military checkpoints.
- **Landmarks:** each AO has three or four named buildings, such as the Old Hospital, Central Mall,
  Warehouse Nine, the Cannery and the Sawmill. Any of them can become a nest (see Missions).
- **An airstrip** on every AO, with a runway, apron, hangar, tower, fuel bowsers, a windsock and edge
  lights. It's the FARP in CAS mode.
- **The grid fails day by day.** Streetlights and lit windows run on mains power, and districts go dark
  as the days pass: everything is lit on day one, and by day five it's candles.
- **Illumination flares.** After dark, when the infected press the walls, the refuge fires parachute
  flares over the worst sector. Each burns for about half a minute and lights the ground for the TV
  camera. On the IR it's just a blinding point.
- **Scars stay.** Every blast and every fire leaves a scorch mark on the ground for the rest of the
  sortie.

## Controls

| Input | Action |
| --- | --- |
| Mouse / arrow keys | Slew the sensor (it stays locked on a ground point while you orbit); arrows for fine holds |
| T / middle mouse | Point track: follow the infected under the crosshair; the fire-control computer leads it by each weapon's time of flight |
| TAB | Tactical map of the whole AO with horde density: left-click slews the sensor, right-click moves your orbit |
| C / H | Fly the orbit over the sensor point / back over the refuge |
| , / . | Time compression ×1, ×2, ×4, ×8 (drops to ×1 when anything reaches the wall) |
| V | HUD declutter: full / minimal / clean |
| F1 | Help overlay |
| LMB (hold) | Fire. Hold to charge the railgun, or to give nuclear release consent |
| RMB / Z / Space | Step zoom: wide 30°, medium 9°, narrow 2.6° |
| Mouse wheel | Fine zoom |
| 1-9, 0, - = / Q E | Select a loadout slot (- and = need the Weapon Stations upgrade) |
| R | Reload the current gun, or buy a full restock of the selected system (see Ammunition) |
| Y | Fuze: impact / airburst / delay, on the cannons, missiles and bombs that have a choice (see Fuzes) |
| G | Call an A-10 gun run through the crosshair (once owned, even if not in the loadout) |
| B | Armory, loadout and aircraft upgrades (pauses the battle) |
| 1-3 / R (between waves) | Pick a perk / reroll the offer for requisition |
| W / S | Throttle (107–243 kt) |
| Shift / Ctrl | Climb / descend (1,500–11,800 ft) |
| A / D | Tighten / widen the orbit (limited to 45° of bank) |
| F | Palette: white-hot / black-hot / ironbow false colour / DISCO |
| O / P (LB + D-pad left / right) | Body contrast down / up: seven steps (-3 to +3) that fade the horde into the thermal picture or make it stand out. Saved with your settings |
| X | Sensor: the IR imager or the daylight colour TV camera |
| [ ] | Mouse sensitivity |
| Esc | Pause and settings: sensitivity, invert Y, volume, palette, dev farm, reset progress (saved with your career) |
| F9 | Dev: zombie farm on/off (see Dev switches) |

**Lead diamond.** With a slow round selected (1.2 s or more to land) and a walking crowd under the crosshair, a green diamond marks where that crowd will be when the round arrives. Put the crosshair on the diamond. It hides while a point track is leading for you.

**Save and exit.** The pause menu has SAVE AND EXIT (gunship sorties, not Iron Torment). The title screen then shows RESUME RUN with the AO and the next wave. A run is saved as it stood when the current wave began, so resuming opens in the prep before that wave, and anything earned or lost inside an unfinished wave is not kept. Resuming uses the save up.

**Donate.** The pause menu has DONATE: give 100,000 RP to the greater good and every system aboard is restocked, then for 90 seconds every stat is five times better (damage, blast, rate of fire, ammunition, requisition and the rest are multiplied by five; reload, dispersion, cooldowns and the like are cut to a fifth). Gunship sorties only, one at a time.

**Path indicator.** Weapons that work along a line draw it on the ground before you fire: a bar where the effect starts, dashes along it and an arrowhead where it ends. It covers the Beehive lane, the NTW-20's punch-through, Mk-77 napalm, the F-16 two-ship's two bomb lanes, both railgun trenches, the Boulder's roll, the Tomahawk's final approach and the B-52's carpet (the A-10 has its own line). It dims while the weapon is reloading or empty.

## Standoff

The hordes mass **1.2–2.8 km out** and walk in at human pace (0.9–1.4 m/s, with runners at 2.4–3.4 m/s), so
you engage them on the approach, as a real gunship would. About one clump in seven emerges from buildings
closer in. Mega-hordes gather 2.3–2.9 km out.

- **Standoff bonus:** kills earn up to **2× RP** the further they are from the refuge (×1 inside 600 m, ×2 beyond 2.4 km).
- **Lead contact:** the HUD shows how far out the leading edge of the horde is and its ETA to the wall.
- **Radar:** the bottom-right radar shows horde density out to 3.2 km, with threat bars by sector.
- **Weapon view:** guided munitions (Hellfire, bombs, Tomahawk, Switchblades) open a
  picture-in-picture seeker camera that rides the weapon into the target.

## Kill feedback

- **Hit marker:** four ticks snap in around the crosshair whenever your fire drops something, with
  a click. Bigger kills, bigger ticks; amber from 25 up.
- **Kill streak:** every kill from your own fire, or from support you called, adds to a streak
  shown on the left of the HUD. Go four seconds without a kill and it ends. The refuge's passive
  defences don't count. Each tier adds 5% to the requisition of every kill while the streak holds:

  | Streak | Tier | Requisition |
  | --- | --- | --- |
  | 25 | Killing spree | +5% |
  | 100 | Rampage | +10% |
  | 300 | Slaughter | +15% |
  | 800 | Massacre | +20% |
  | 2,000 | Carnage | +25% |
  | 5,000 | Annihilation | +30% |
  | 12,000 | Extinction event | +35% |

- **One-blast callouts:** a single detonation that kills 40, 150, 500, 1,500 or 5,000 gets a line
  under the reticle (`PACK WIPED`, `MASS CASUALTY` and so on). From 500 up the game drops into
  slow motion for half a second, at most once every 25 s and never under time compression.
- **Blasts jolt the picture:** anything 105 mm-sized or bigger going off in view shakes the turret
  and punches the zoom in for an instant, harder the nearer it is to the crosshair.
- **Kill numbers** pop out of the hit and grow with the count. The requisition readout counts up.
- **Explosions light the ground** for the colour TV. After dark a fireball is the only light on
  the street.

The callouts are text and sound effects. Nothing is spoken.

## Fuzes and blast

Press **Y** to step the selected weapon's fuze. The setting shows under the reticle and as a tag in the
weapon list (PD / AB / DLY), and the blast footprint on the ground changes with it.

| Fuze | What it does | Use it on |
| --- | --- | --- |
| **Impact** (PD) | Point detonating: the all-rounder | Anything |
| **Airburst** (AB) | Goes off a few metres up. Fragments rain over a circle about 1.5× wider, but each one is light: half the kill radius, a quarter of the damage to buildings | Crowds in the open |
| **Delay** (DLY) | Goes in before it goes off. Little blast escapes sideways, but bodies are thrown hard, it does 3× damage to a boss it's buried in, and 3.5× to a building | Bosses and nests |

The fuzes are on the Bofors and L/70, the Bushmaster (it comes set to airburst), the 105s (Willie Pete:
impact or airburst), Hydra and APKWS, Griffin, Hellfire (impact or delay), JAGM, Tomahawk, the SDB,
Paveway, StormBreaker and JDAM. The Daisy Cutter and MOAB come set to airburst, and the MOP to delay.

**Shock waves.** Every explosive throws a ground shock ring sized by its TNT equivalent, using
Hopkinson's cube-root scaling (R ∝ W^⅓). The kinetic weapons are sized by their impact energy as TNT.
The scale is pinned so that a 30 mm HEI round makes a 13 m ring:

- a Hydra makes about 37 m
- a 500 lb bomb about 160 m
- a MOAB about 730 m
- big rings expand faster and carry a fainter second overpressure ring

## Line of fire

Shells and missiles leave the aircraft and fly real paths, so buildings, terrain and hills get in the way.
When the line of fire for a gun, cannon, rocket, missile, the laser or the railgun is blocked, the reticle
warns you:

- `TRACK MASKED` means the line from the aircraft is blocked.
- `TARGET BEHIND STRUCTURE` means the aim point is on a wall in front of the target.

A red cross marks where the line of fire hits. The warning also tells you how long until the orbit
carries you clear (`CLEAR IN 12 S`), or says `REPOSITION THE ORBIT` when nothing on this orbit can see
the target.

The radar's orbit ring is coloured by the same test: green where the target can be seen from that point
of the orbit, red where it can't.

## How the weapons fly

- **Hellfire, JAGM and Griffin** loft before their terminal dive, climbing about a third of the ground range
  (a quarter for the Griffin) so they come down steep, over the rooftops instead of into them.
- **Tomahawk** comes in from the sea down whichever avenue lines up best with the target. It flies low
  between the buildings, cuts across the rooftops if the target is off the street, then pops up and
  dives. Its route is drawn on the tactical map.
- **Switchblades** cruise to the mark and circle over it, searching. Each one picks a crowd none of the
  others has claimed, then they dive one after another. The seeker view reads `SWITCHBLADE SEARCHING`
  while they loiter.
- **The A-10 and the F-16s** fly a real attack pattern, in the order below. The status line reads
  `IP INBOUND`, `IN HOT` and `EGRESS` as they go, and the tactical map shows their tracks.
  1. Check in at a holding point.
  2. Run to an initial point (IP).
  3. Roll in on a run-in heading that keeps overs and shorts away from friendlies. That's outbound when
     the target is well out, and parallel to the wall when it's close.
  4. Walk the burst or the bombs through the mark. The F-16 wingman follows a few seconds in trail.
  5. Pull off away from the refuge and egress.

## Career, the ladders and the arsenal

- **Persistent career:** requisition (RP), lifetime RP, owned systems, your loadout, your pinned goal and
  your best wave on each AO are saved to `%APPDATA%\Godot\app_userdata\Gunship Overwatch\pilot.cfg`. They save on every
  purchase, every wave, every game over, and every 20 s in flight. Delete that file to start a new pilot.
- **The ladders:** the 82 systems sit on eight ladders, one per armory tab, each running from the
  down-to-earth to the absurd. **You can only buy a rung once you own the one below it and have qualified
  on it** (see Mastery below). The next rung on each ladder pulses in the armory; everything above it says
  what it still needs, e.g. `NEEDS 150 / 250 KILLS WITH THE 7.62`. The last rung of
  every ladder is its **capstone**, and the most outrageous things in the game (the Atomic Gatling, the B61,
  the lunar strike) are all at the top. Each tab shows how far up its ladder you are.
- **The unlock:** every purchase gets a full-screen card with a fanfare: the system, rung *n* of *m*, how much
  more firepower it has than the rung below it (guns, cannons, rockets and bombs), its damage, blast, rate of
  fire and capacity against the rest of its ladder, whether it went straight aboard, and what's next up. The
  crew chief has something to say about most of them. Click or press anything to carry on.
- **Saving for something:** click the rung number on any armory row to **pin** it. In flight, the HUD under
  your requisition shows what you're saving for (the pinned system, or else the cheapest next rung on any
  ladder) with a progress bar, and flashes `READY` when you can afford it.
- **Rank:** lifetime RP earns promotions, Second Lieutenant to Major General, at 1.5k / 4k / 9k / 16k / 26k /
  40k / 60k lifetime RP. A promotion comes with a banner and a word from TOC. Rank is honour only: the ladders
  decide what you can buy.
- **Loadout:** after picking an AO you choose up to **10** owned systems for the aircraft (keys 1–9, 0),
  or 12 with the Weapon Stations upgrade (keys - and =). Swap them between waves in the armory (B → tab 9, LOADOUT).
- Kills earn 1 RP each, plus 400 × wave for clearing a wave.

### Ammunition

Nothing runs dry for good.

- **Guns** reload from the magazine and the **laser** recharges, forever and free.
- **Everything else restocks on its own**, in game time, even while it isn't selected. The HUD shows
  `RESTOCK 23S` and a filling bar on an empty system. Full load from empty: cannons 2.5 min, rockets and
  missiles 2 min, bombs 2.5 min, fire support 3 min, experimental 2.5 min. Big single items come back one at
  a time: MOAB / Daisy Cutter 3 min, B-52 4 min, Davy Crockett 4 min, B61 7 min, W70 9 min, THOR
  constellation 8 min.
- **Buy a restock** to skip the wait: press **R** with the system selected (the HUD shows the price), click
  **RESTOCK** on its armory row, or **RESTOCK ALL ABOARD** next to Deploy. A full load costs 15–30% of
  the system's purchase price, pro-rated for what's missing.
- Every new wave still brings a full resupply.

### Aircraft upgrades (permanent)

Armory tab 0 (the tenth), **UPGRADES**, left column. Bought with requisition, saved with your career, applied on every AO. Each level
costs more than the last (base × level^1.6).

| Upgrade | Levels | Base RP | Per level |
| --- | --- | --- | --- |
| T56-A-427 engines | 5 | 900 | +8% top speed, +20% climb rate |
| Airframe armor | 4 | 1,500 | Survive your own nukes 12% closer |
| MX-25D sensor turret | 4 | 1,100 | +20% zoom depth, −15% detector noise |
| Fire-control computer | 5 | 1,200 | −8% dispersion on guns and cannons |
| Autoloaders | 5 | 1,500 | −7% reload, +5% rate of fire |
| Magazines | 5 | 1,000 | +12% ammunition on every system |
| Barrel cooling | 5 | 700 | +15% sustained fire before a rotary overheats |
| Weapon stations | 2 | 6,000 | +1 loadout slot |
| Link-16 datalink | 4 | 2,000 | −10% fire-support cooldowns, +4% requisition |
| Quartermaster | 5 | 1,100 | Ordnance restocks 12% faster, bought restocks 8% cheaper |
| AN/APQ-180 radar | 4 | 1,800 | +10% standoff bonus, +10% muzzle velocity |
| Battle management system | 4 | 2,400 | −8% fire-support cooldowns, +5% blast radius, +5% requisition |

### Perks (roguelite, per sortie)

Every time you clear a wave the battle freezes and you're offered **three perks**: click one or press 1–3.
Press R to reroll the offer (400 RP, then 60% more each time). Perks last until the sortie ends and they
stack, so taking Hardened Tips three times is +52% damage. There are 61 of them in three rarities,
including restock perks (Speedball, Haggler, Air Bridge, Black Market, Bottomless Racks):

- **Common (70%)**, e.g. Hot Loads (+15% muzzle velocity), Sandbags (the walls slowly repair), Veteran Garrison,
  Accelerant (longer fires), Crippling Fear (new hordes walk slower), Extra Pods (+6 rockets per salvo).
- **Rare (25%)**, e.g. Incendiary Rounds (gun impacts start fires), Field Medics (kills repair the walls),
  Swarm Logic (+4 drones or micro-missiles), Lucky Rounds (some blasts are double size), Napalm Summer.
- **Legendary (5%)**, e.g. Volatile Infected (kills detonate and set off their neighbours), Chain Reaction,
  Divine Wind, Bullet Hell, Second Coming (double ammo, −40% reload), Time Dilation, Lucky Star.

### Fire

Every fire (napalm, white phosphorus, thermite, incendiary rounds) **cools as it burns**: damage falls with
(1 − age/duration)^1.5, the flames shrink and dim on the thermal sensor, and the ground fades back to ambient.
A fresh strip kills everything walking in; an old one only singes them.

### Mastery: level a system before you move on

Every system on a ladder levels up with the kills it makes (sub-munitions, fires and call-ins count for the
system that delivered them). Five levels; **level 3 is QUALIFIED, and the next rung of that ladder cannot be
bought until you reach it.** The kills needed scale with the price of the next rung: 100 with the GAU-19
for the minigun, 250 with the minigun for the M197, about 1,050 with the Vulcan for the Avenger, capped at
6,000 near the top of a ladder. Each level is also a small permanent bonus for that system:

| Level | At | Bonus |
| --- | --- | --- |
| 1 | 25% of qualification | +10% ammunition |
| 2 | 60% | 10% faster cycle and reload |
| 3 | 100% | **Qualified**: next rung unlocked, +8% blast radius |
| 4 | 200% | +15% damage |
| 5 | 400% | **Mastered**: +10% radius, +10% ammunition |

Three systems that slow instead of kill level on what they stop: the **cryo projector** counts every infected it freezes, the **Thumper** every one it stuns and the **sticky foam** one for every four it glues down. One already at a crawl cannot be counted again. The cryo projector also qualifies at 2,500 instead of 6,000.

(The radius and damage bonuses apply to anything that lands as a round, rocket, missile or bomb; beams and
call-ins get the ammunition and cycle bonuses only.) The selected system's level, progress and signature are
shown under the weapon list; the armory shows them on every owned row. A level-up is a line in the feed and a
tone, and qualifying gets a word from Overwatch. Mastery is saved with the career. A career from before
mastery keeps everything it owns and counts as qualified on every rung it had already moved past.

### Signatures

Every one of the 82 systems has one thing of its own. It shows under the weapon list in flight, and
on the card that appears when you point at a system in the armory (which also carries the whole
description: the rows only have room for a line of it).

| System | Signature |
| --- | --- |
| M2HB | **API-T belt**: every sixth round is incendiary and leaves a small fire |
| GAU-19 | **Steady spin**: the cone tightens through the burst, to a third of its width after 2 s |
| M134 | **Suppression**: every sixth round pins what it does not kill: survivors within 5 m drop to half pace (never under 0.4 m/s) and stay where they are, so the crowd bunches up instead of scattering |
| M197 | **Controlled burst**: the first 15 rounds of each trigger pull are pinpoint and hit twice as hard |
| GAU-12 | **Hot barrels**: damage and blast grow with barrel heat, up to double just short of overheat |
| M61 Vulcan | **Kill-cooled**: every kill sheds barrel heat |
| GAU-8 | **Depleted uranium**: triple damage to bosses |
| GSh-6-30 | **Gas operated**: no spin-up, and 50% more rate while the barrels are cold |
| L/60 Bofors | **Clip closer**: the fourth round of each clip has a bigger blast and double damage |
| Bushmaster | **Run-up**: hold the trigger and the rate climbs from 200 to 400 rounds a minute |
| L/70 Bofors | **3P fuze**: on IMPACT it bursts over a crowd and punches into a boss on its own |
| L/70 incendiary | **Zirconium**: every shell leaves a fire burning for six seconds |
| M102 | **Crew rhythm**: a fresh trigger pull within 0.5 s of the ready tone (`FIRE NOW`) loads the next round 11% faster, stacking four times |
| Hydra | **Mixed pod**: every fifth rocket is white phosphorus |
| APKWS | **Precision pays**: a rocket that kills six or more is given back |
| Griffin | **Pairs**: two per trigger pull, straddling the laser spot |
| Hellfire | **Tank killer**: triple damage to bosses on any fuze |
| JAGM | **Fire and forget**: follows the crowd it was launched at, no laser needed |
| GBU-39 SDB | **Focused lethality**: almost no damage to the refuge |
| GBU-12 | **Laser guided**: steers in flight toward the crosshair |
| JDAM | **Ground shock**: everything left standing out to twice its blast is knocked flat and gets up slow |
| MK 19 | **Skip fuze**: every grenade skips once, a second smaller burst a few metres on |
| Metal Storm | **Stacked volley**: 36 rounds in a tenth of a second, then 1.5 s to swap tubes |
| EXACTO | **No wasted rounds**: a round with nothing to steer onto stays in the belt |
| Ricochet gun | **Gathering speed**: every bounce hits 30% harder than the last |
| Scattershot | **Patient loader**: the first shell after a pause carries twenty bomblets over a wider circle |
| Ripsaw | **Return cut**: a blade that kills eight or more comes back down its track |
| Dragon | **Line of fire**: every other slug leaves a burning patch |
| Cryo projector | **Flash freeze**: every slug cuts the pace of everything within 6 m to under a third, again and again |
| Pulse laser MG | **Dwell**: held on one spot, double damage and a wider burn after 1.5 s |
| Thumper | **Concussion**: survivors in the dome are stunned where they stand and walk at a third of their pace |
| Tesla | **The storm builds**: each half second on the trigger adds a jump, six up to twelve |
| Auric | **Gold rush**: the payout climbs from 4x to 8x over a four-second burst |
| Chrono | **Echo**: a second later the hit happens again |
| Graviton | **Merger**: a round into a living well feeds it: longer life, bigger collapse |
| God's Gatling | **First word**: the first rod of each trigger pull has double the blast |
| Atomic Gatling | **Fallout**: every other round leaves the ground burning for six seconds |
| NTW-20 | **One round, one problem**: 8x damage to a boss, and it goes on through the 30 m behind |
| AMOS | **MRSI**: all four bombs of a pull land in the same instant |
| 105 + PGK | **Registered**: each round into the same 30 m comes in 15% bigger, up to 60% |
| Beehive | **Pinned**: survivors in the lane go to ground and come on at half pace |
| Willie Pete | **Stoke**: a round into a burning field feeds it and restarts its clock |
| Plasma lance | **Star core**: the dome burns for eight seconds; double damage to bosses |
| Micro-missiles | **No overkill**: a missile with nothing to chase goes back in the rack |
| Switchblade | **Patience**: each drone of the swarm hits 5% harder than the one before |
| Tomahawk | **TLAM-D**: 24 bomblets scattered over the 75 m around the hit |
| StormBreaker | **Buddy lase**: crosshair within 20 m of the impact makes the blast half again as wide |
| Sticky foam | **Stuck fast**: everything within 60 m is slowed to a fifth of its pace and stays bunched for the next bomb |
| Lazy Dog | **Terminal velocity**: released higher, the darts hit up to 60% harder |
| Mk-77 | **Fed by the dead**: every kill in the fire extends it, up to double |
| Thermite | **Burns through**: bosses take five times the heat |
| Gator | **Patient**: a mine's blast grows 10% per ten seconds waiting, up to double |
| CBU-97 | **Sensor fuzed**: each skeet picks an infected to land on |
| Daisy Cutter | **Flat ground**: everything inside the fragment ring dies |
| MOAB | **Firestorm**: the crater burns for fourteen seconds |
| A-10 | **Re-attack**: a run that kills forty or more comes round again, free |
| M777 | **Adjust fire**: unfired rounds follow the crosshair, up to 150 m |
| F-16s | **Shack**: the second Viper bombs where the crowd went |
| Apaches | **On your mark**: they work whatever the crosshair is on |
| HIMARS | **Time on target**: all six arrive together |
| Spectre 2-2 | **Follow my lead**: while you hold the trigger it shoots what you are shooting |
| TOS-1A | **Afterburn**: every rocket leaves six seconds of fire |
| B-52 | **Rolling thunder**: each bomb heavier than the last, the far end half again as big |
| AHEL | **Kill-fed**: every kill puts charge back |
| HPM | **Cooks from inside**: three times the kill rate after four seconds held on |
| LRAD siren pod | **Dinner bell**: it calls them off the wall too; anything already at the refuge within reach lets go and comes to the noise |
| Railgun | **Primed bank**: a slug that kills thirty makes the next charge three times faster |
| Die Glocke | **Resonance**: strikes twice as fast by the end |
| THOR | **Aftershock**: a second, wider wave 1.5 s later |
| SOL | **Bloom**: held still, the spot doubles in width |
| Singularity | **Feeding**: every hundred eaten adds a second, and the collapse grows |
| Dark Eagle | **Sonic wake**: everything under its last 450 m dies before the warhead lands |
| Davy Crockett | **Fallout**: the ground stays lethal for twelve seconds |
| MOP | **Camouflet**: on DELAY the ground heaves a second time, wider |
| Constellation | **Steerable**: rods still in orbit follow the crosshair |
| Neutron bomb | **No shelter**: every boss in the radius takes a heavy dose |
| B61 | **Firestorm**: the inner half of the blast burns for thirty seconds |
| Cow | **Bounce**: twice |
| Piano | **Crescendo**: each one within 2.5 s of the last is 20% bigger, up to double |
| Boulder | **Gathers no moss**: grows as it kills, twice the size after 400 |
| Titan | **Final salute**: goes off like a JDAM when its time is up |
| Moon | **Debris field**: a dozen meteors follow it down |

### The arsenal, ladder by ladder

Prices in RP. Each rung needs the one above it in the table. ★ marks the capstone; **+** marks the newest additions, which sit on the ladder at that point.

**Guns** (you start with the first two)

| # | System | RP | What makes it different |
| --- | --- | --- | --- |
| 1 | M2HB twin .50 | free | Inaccurate from altitude; fly low |
| 2 | GAU-19/A .50 Gatling | free | Three-barrel .50 at 1,300 rpm, far steadier than the twin M2s |
| 3 | M134 Minigun | 400 | A 6,000 rpm hose of 7.62 |
| 4 | MK 19 grenade machine gun | 650 | 40 mm grenades lobbed in slow, six a second; lead the crowd |
| 5 | M197 20 mm | 900 | Your first real cannon: three-barrel 20 mm HE, 1,100 well-aimed rounds a minute |
| 6 | GAU-12/U Equalizer 25 mm | 1,600 | The AC-130U's five-barrel workhorse, 1,800 rpm |
| 7 | M61A1 Vulcan 20 mm | 2,600 | A fighter's gun on a gunship: 6,000 rpm |
| 8 | GAU-8/A Avenger 30 mm | 4,200 | 3,900 rpm; every HEI round's blast kills all within 3 m |
| 9 | GSh-6-30 30 mm | 6,500 | 4,800 rpm of bigger 30 mm; overheats fast, so fire in bursts |
| 10 | Metal Storm 36 | 7,800 | 36 stacked barrels: a whole volley in a tenth of a second |
| 11 | EXACTO smart Gatling | 9,000 | Every round picks its own infected near the crosshair. It does not miss |
| 12 | M-ARC ricochet gun | 12,000 | Each round caroms off its victim into five more |
| 13 | Scattershot 40 | 16,000 | Eight shells a second, each bursting into ten bomblets |
| 14 | Ripsaw blade launcher | 21,000 | Saw blades that skip 110 m through the crowd, six a second |
| 15 | Dragon flame projector | 24,000 | Slugs of burning gel, twelve a second; what they land on keeps burning |
| + | **Cryo projector** | 25,500 | Slugs of liquid nitrogen. Little damage, but every slug cuts everything within 6 m to under a third of its pace, again and again |
| 16 | Pulse laser machine gun | 27,000 | Sixty light-speed bolts a second; no drop, no lead |
| 17 | Thumper concussion cannon | 30,500 | A wall of air: kills little, but everything within 22 m is stunned and gets up at a crawl |
| 18 | Tesla arc projector | 34,000 | Ten bolts of lightning a second, each jumping through six more of them |
| 19 | Auric Gatling | 42,000 | Turns them to gold: every kill pays 4× requisition |
| 20 | Chrono cannon | 52,000 | Erases the heart of every hit and slows everything around it to a quarter of its pace |
| 21 | Graviton repeater | 64,000 | Five black holes a second; each eats the crowd around it, then collapses |
| 22 | God's Gatling | 80,000 | An orbital tungsten gatling: twelve rods a second from space |
| 23 ★ | Atomic Gatling | 100,000 | Four micro-nukes a second |

**Cannons**

| # | System | RP | What makes it different |
| --- | --- | --- | --- |
| 1 | L/60 Bofors 40 mm | 500 | Four-round hand-fed clips |
| 2 | NTW-20 anti-materiel rifle | 800 | One 20 mm round a second, exactly where you put it; made for bosses |
| 3 | Mk44 Bushmaster II 30 mm | 1,200 | The AC-130J's gun: 200 rpm proximity airburst |
| 4 | L/70 Bofors 40 mm 3P | 2,400 | Belt-fed, 240 rpm, programmable proximity rounds |
| + | **L/70 40 mm incendiary** | 3,200 | The same gun with zirconium shells: every one leaves a fire burning for six seconds |
| 5 | M102 105 mm | 4,000 | THE gunship gun: 3–4 s shell flight, throws bodies |
| 6 | AMOS 120 mm twin mortar | 5,200 | Four bombs per pull on four arcs, a 30 m pattern on the mark |
| 7 | M102 105 mm + PGK | 6,500 | GPS-steered 105: lands within a metre of the crosshair |
| 8 | M546 Beehive | 10,000 | Flechette airburst rakes a 100 m lane down the line of fire |
| 9 | M60 Willie Pete 105 | 15,000 | White phosphorus: a blinding burst, then a burning field that cools over 18 s |
| 10 ★ | Helios plasma lance | 21,000 | A slow ball of plasma; where it lands a dome of star stands and burns |

**Rockets**

| # | System | RP | What makes it different |
| --- | --- | --- | --- |
| 1 | Hydra 70 pod | 700 | 19 unguided rockets rippled in 1.4 s |
| 2 | APKWS II | 1,500 | Laser-guided Hydra: cheap, plentiful, precise |
| 3 | AGM-176 Griffin | 2,500 | Light laser-guided missile, 16 per sortie |
| 4 | AGM-114 Hellfire | 4,000 | Flies to whatever is under your crosshair |
| 5 | AGM-179 JAGM | 6,500 | Hellfire's heavier successor, 12 on the rails |
| 6 | Merlin micro-missile swarm | 10,000 | 48 micro-missiles, each picking its own infected |
| 7 | Switchblade 600 swarm | 15,000 | 14 drones that find the densest crowds near your mark and dive |
| 8 ★ | BGM-109 Tomahawk | 22,000 | From a destroyer offshore: rooftop-skimming, pop-up, dive |

**Bombs**

| # | System | RP | What makes it different |
| --- | --- | --- | --- |
| 1 | GBU-39 SDB | 1,200 | 250 lb GPS glide bombs off the ramp |
| 2 | GBU-12 Paveway II | 2,000 | 500 lb laser-guided. The workhorse |
| 3 | GBU-53/B StormBreaker | 3,200 | Follows a moving target: the point-tracked infected, or the nearest one to the mark |
| + | **BLU-119 sticky foam** | 3,800 | Barely kills, but glues everything within 60 m to a fifth of its pace. Four a sortie |
| 4 | Lazy Dog darts | 4,500 | Kinetic dart rain over a block |
| 5 | Mk-77 incendiary | 6,000 | 160 m strip of fire that kills what walks in while it's hot, then cools |
| 6 | Thermite rain | 8,000 | 50 burning pellets across a block, each a small cooling fire |
| 7 | CBU-89 Gator | 10,500 | 72 mines that wait for the horde to walk into them |
| 8 | CBU-97 SFW | 13,500 | 40 sensor-fuzed skeets across a block |
| 9 | GBU-31 JDAM | 17,500 | 2,000 lb. Deletes an intersection |
| 10 | BLU-82 Daisy Cutter | 24,000 | 15,000 lb of slurry explosive off a pallet |
| 11 ★ | GBU-43/B MOAB | 33,000 | 11 tons out the ramp |

**Fire support**

| # | System | RP | What makes it different |
| --- | --- | --- | --- |
| 1 | A-10C gun run (also G) | 1,500 | Strafes the column; BRRRT arrives after the impacts. A dashed line under the crosshair shows where the burst would go before you call it. Once called it turns green with a countdown, and the pilot follows the crowd you marked (any crowd within 85 m of the mark, up to 220 m from it) until he opens fire. The burst is walked 140 m |
| 2 | M777 155 mm fire mission | 3,000 | 18 rounds from a battery 12 km away. "Shot, over" … "Splash, over" |
| 3 | F-16 CAS two-ship | 4,800 | Two Vipers walk eight GBU-38s through your mark along the approach |
| 4 | AH-64 Apache pair | 7,500 | Two Apaches hover over your mark for 45 s with chain guns and rockets |
| 5 | M142 HIMARS GMLRS | 11,000 | Six GPS rockets from 70 km, one on the mark and five around it |
| 6 | Spectre 2-2 wingman | 15,000 | A second gunship on the far side of the orbit, hunting crowds for 50 s |
| 7 | TOS-1A salvo | 20,000 | 24 thermobaric rockets saturate a grid square |
| 8 ★ | B-52 Arc Light | 28,000 | 51 bombs carpet 1.2 km of the approach through your mark |

**Experimental**

| # | System | RP | What makes it different |
| --- | --- | --- | --- |
| 1 | AHEL laser | 5,000 | Speed of light, no spread; sweep it; the capacitor drains and recharges. An 8 m bubble of superheated air round the spot burns at a third of the beam's strength, and the ground it crosses stays alight for about 3.5 s |
| 2 | High-power microwave | 8,000 | An invisible 30 m cone: hold it on a crowd and everything inside cooks |
| + | **LRAD siren pod** | 9,500 | A loudspeaker on a parachute (3 aboard). For 14 s everything within 75 m, including anything already at the wall, leaves its path and runs to it; then the pod blows (18 m) and survivors turn back for the refuge |
| 3 | EM railgun | 11,500 | Hold 1.2 s to charge; the slug ploughs a 260 m trench |
| 4 | Die Glocke | 16,000 | A humming bell rises over your mark for 22 s and calls down chain lightning; steer it with the crosshair |
| 5 | THOR rod | 22,000 | Orbital tungsten rod 8 s after designation |
| 6 | SOL orbital laser | 30,000 | A 12 s beam from orbit that follows your crosshair |
| 7 ★ | Singularity projector | 40,000 | A pinprick black hole drags the crowd in for 8 s, then collapses |

**Strategic**

| # | System | RP | What makes it different |
| --- | --- | --- | --- |
| 1 | LRHW Dark Eagle | 20,000 | Hypersonic glide vehicle, Mach 17 onto the mark in six seconds |
| 2 | M388 Davy Crockett | 28,000 | 0.02 kt micro-nuke out of the howitzer tube; hold 1 s |
| 3 | GBU-57 MOP | 36,000 | 30,000 lb, off the ramp. The ground itself goes up |
| 4 | THOR constellation | 46,000 | Twelve rods walked down the approach through your mark, 30 m apart |
| 5 | W70 neutron bomb | 58,000 | Small blast; then everything alive within 1.1 km drops while buildings stand |
| 6 ★ | B61-12 | 75,000 | 10 kt; hold 2.5 s for consent. The shock wave rolls out at the speed of sound and flattens everything within 900 m and nearly everything to 1.6 km |

**Shenanigans**

| # | System | RP | What makes it different |
| --- | --- | --- | --- |
| 1 | Cow catapult | 1,000 | Live cattle out of the ramp, tumbling on a ballistic arc. Warm-blooded, so they glow |
| 2 | Grand piano drop | 3,000 | A concert grand, dead on the crosshair. It lands on a chord |
| 3 | The Boulder | 8,000 | 15 m of granite that lands on the mark, then rolls 900 m outward, flattening the approach |
| 4 | Titan mech | 25,000 | A 40 m friendly giant falls on your mark and stomps toward the thickest crowd for 40 s |
| 5 ★ | Lunar strike | 120,000 | Hold fire 2 s. Twelve seconds later a 300 m moon arrives: nothing lives within 1.4 km, almost nothing to 2.6 km. Keep it 1.5 km from the refuge |

The armory also sells **Reinforce the Walls** (+25% integrity) for 1,500 RP.

## Waves

Wave 1 is a couple of hundred infected. Every wave is ~55% bigger than the last: about 1,300 by wave 5,
11,000 by wave 10, and from wave 12 or so the horde hits the engine's cap of **80,000 alive at once**. From
then on the spawner holds the rest of the wave back and feeds it in as fast as you kill, so every approach
stays packed from the edge of town to the edge of the map. After wave 6 the hordes also spread wider and
closer in, until by wave 13 the whole AO is crawling. Clearing a wave pays 600 + 400 × wave RP.

From wave 4 (every wave on the big AOs), a **mega-horde** of about a third of the wave masses 2.3–2.9 km
out on one approach, a target worth heavy ordnance.

## Night and weather

Every day runs a full 24-hour clock across its five waves, starting at dawn: wave 1 is morning, wave 2
midday, wave 3 runs into dusk, waves 4 and 5 are fought in the dark, and surviving the day brings the next
dawn. The left of the HUD shows local time and the weather.

- **At night** the colour TV is close to useless: dark, grainy, lit only by fires, floodlights and lit
  windows. The HUD warns you, and the IR imager owns the dark.
- **At dawn and dusk** there's thermal crossover: for an hour or so the ground and everything on it sit at
  the same temperature, and the IR picture goes flat.
- **Weather** is rolled for each wave, and the radio calls it:

| Weather | Where | IR | TV | Also |
| --- | --- | --- | --- | --- |
| Clear | everywhere | full | full | |
| Overcast | everywhere | slightly softer | flat light, shorter range | |
| Rain | city, port, river, highlands | soft, short range | short range | streaks on the lens; fires burn 40% weaker |
| Fog | city, port, river, arctic, highlands | cuts through | blind beyond a few hundred metres | |
| Snow | arctic | soft | short range | flakes on the lens; fires 30% weaker |
| Sandstorm | desert | badly degraded | badly degraded | blowing dust on the lens |

## Ground operations

While you hold the refuge, the rest of the war happens on the ground below you:

- **Rescues** (from wave 2): survivors stranded out on an approach pop flares. A Black Hawk lifts from the
  refuge, flies out, lands and loads them. Keep the infected off them: the HUD shows a danger meter, and
  if too many reach them for too long, they're lost. Bring them home for 250 RP each (more in later waves).
- **Convoys** (usually during the third wave of every day): five supply trucks fight their way in
  down an avenue. They crush whatever's in the road, but every body hurts them and a crowd will tear one
  apart. Clear the road ahead. Each truck that makes it pays 1,200 RP and brings 25 people; three or more
  and every rack aboard is restocked.
- **The refuge's population** grows with everyone you bring in: a bigger, faster-shooting garrison, faster
  repairs, and more people visible inside the walls. Every day it survives the refuge also builds out:
  more shelters, prefab housing and floodlights.

## Missions

From wave 2, a new job comes in every minute or two while a wave is on. It's announced on the radio and
the banner, then tracked under the reticle and on the tactical map. Pay rises 5% a wave.

| Mission | The job | Pays |
| --- | --- | --- |
| **Hold** | Ranger 6 holds a bridge (or an overpass on an avenue) with six men and enough demo to drop it. Keep them alive for three minutes while the infected come down the road at them in numbers. When the time is up the charges blow, and the bridge goes down with everything on it | 3,000 + 300 a survivor |
| **Medevac** | Dustoff 3-1 collects wounded from two outposts 0.8–1.5 km out, against a clock (3 min 40 s). It won't set down on a hot LZ: it holds short until no more than two infected are within 60 m. Loading takes ten seconds, and if three get within 22 m it lifts without them. The rotor noise draws a crowd to every LZ | 150 a wounded man brought in |
| **Nest** | The infected have taken one of the AO's landmarks. It glows on the thermal and pours out a crowd every seven seconds. Bring the building down. Delay fuzes do 3.5× structural damage, airbursts a quarter, and gunfire barely chips it; a STRUCTURE % readout pops up as you hit it. It collapses on whatever is round it | 4,000 |
| **Engineers** | A team outside the wire rebuilds a wall section on the worst-hit side. Keep them alive for ninety seconds | 1,500, +20% integrity, and the walls take 10% less damage for the rest of the sortie |

If a team is wiped out, the job fails and the refuge loses six people.

### Danger close

Teams in contact call for fire on a crowd 18–45 m from their own position. The garrison does too when 30 or
more infected are at the wall. The banner gives the distance, and a 50 m ring is drawn round the
friendlies. You have 40 seconds to put 20 + 2 × wave of them down. It pays 1,500 + 50 a kill, and 2,000
more if your closest hit landed within 50 m of the friendlies.

Hit the friendlies and it's **blue on blue**: wounded, −1,000 RP, and the call is off. That means a gun
round within 3 m, or anything else within 60% of its fragment radius, so leave the JDAM on the rail.

### The campaign

Each AO's first three days are a short story. A card at each dawn tells you where things stand, and the
radio adds a line in the middle of each day. The wave after day three (wave 16) is the **evacuation**:

- Three Chinooks come in one at a time from the quietest bearing and land inside the refuge.
- Everything left on the AO comes for them, at least 40,000 infected.
- Each bird needs 25 seconds on the ground to load. Loading stops while 60 or more infected are at the
  wall, so keep the wall clear.
- The wave can't end until the last bird is out.

When it is, the sortie ends in **CAMPAIGN COMPLETE** with a 25,000 RP bonus, and the AO is marked
**EVACUATED** on the title screen. You can fly it again any time.

## Settings, controls and controller

Settings (Esc on the title or the pause menu) has three tabs:

- **General:** sensitivity, invert Y, volume, sensor, IR palette, tutorial, dev farm, reset progress.
- **Graphics:** windowed or fullscreen, vsync, frame limit (30 to 144 or none; 60 by default, never above 60 in menus, 15 when the window is in the background), render scale (below 100% uses FSR upscaling), MSAA
  off / 2× / 4×, the maximum infected alive (30,000 / 50,000 / 80,000; lower it if the late waves stutter),
  weather effects on the lens.
- **Controls:** click any action and press the key you want for it; a key already in use swaps over.
  Number keys, Space, Esc, F1 and F9 stay fixed.

**Controller:** left stick look, right stick fly (up/down altitude, left/right orbit), right trigger fire,
left trigger zoom in, A point track, B zoom out, X reload / restock, Y tactical map, bumpers previous / next
weapon, D-pad up/down throttle and left/right time compression, Back armory, Start pause, stick clicks
orbit over the sensor / orbit home. In menus the left stick moves the pointer and A clicks. On the aircraft and difficulty screens the D-pad or the bumpers move the highlight and A or Start takes it (B goes back). On the perk screen the bumpers or D-pad choose a card, A or Start takes it and X rerolls. In the armory the bumpers or D-pad change tab, X restocks everything aboard, B leaves it to look around and Start begins the wave; in flight during the prep, Back reopens it. Hold LB and press a face button for the actions that had no button: A calls the A-10, X changes the fuze, Y switches IR / TV, B changes the palette, Back declutters the HUD (a tap of LB alone is still previous weapon). With a controller plugged in, every prompt, the F1 help and Settings > Controls show the controller layout by default; touching the keyboard or mouse switches the prompts back, and the SHOWING button on the Controls tab flips that screen by hand.

**Tutorial:** your first sortie walks you through it one step at a time, ticking over as you do each
thing: slew, zoom, fire, weapons, point track, the map, the sensors, the armory, flying, ground ops. Turn
it off or replay it under Settings > General.

## Days

Every five waves is a **day**. The HUD shows `DAY 2   WAVE 7  (2/5)`. Every wave you clear pays out, and
the debrief on the perk screen shows how:

| Reward | When | What |
| --- | --- | --- |
| Wave cleared | every wave | 600 + 400 × wave RP |
| Flawless defence | the refuge lost less than 1% this wave | +50% of that |
| Refuge above 75% | otherwise, if the walls are still mostly standing | +20% |
| Day survived | waves 5, 10, 15... | 2,500 × day RP, **the refuge repaired by 20%**, every system you own restocked, and better perk odds: the first card is rare or better and legendaries are three times as likely |

## The refuge: fortifications and passive defences

The armory's **UPGRADES** tab (key 0) has two columns: the aircraft on the left, the refuge on the right.
Refuge upgrades are permanent and go up at every refuge you defend. The passive defences are built where you
can see them, and pick their own targets, fire real rounds and pay requisition for their kills. Their
kill-feed lines tell you how they're doing.

| Upgrade | Levels | Base RP | Per level |
| --- | --- | --- | --- |
| Fortified walls | 5 | 1,200 | −12% damage from infected at the wall |
| Garrison training | 5 | 1,000 | +25% garrison rate of fire |
| Combat engineers | 4 | 1,500 | +0.04% integrity a second |
| M2 guard towers | 4 | 2,000 | +2 crewed .50 cal towers on the wall, leading the nearest infected inside 650 m |
| Claymore belt | 3 | 2,500 | Mines in front of the wall fire on whatever reaches it, more often per level |
| 81 mm mortar section | 3 | 3,500 | +1 tube dropping HE on the thickest crowd inside 1.6 km |
| Fire trench | 2 | 5,000 | A ring of burning fuel just outside the wall that everything has to cross |
| C-RAM Phalanx | 2 | 8,000 | +1 20 mm Centurion shredding anything inside 450 m |
| M777 battery | 2 | 9,000 | +1 155 mm gun inside the wire, firing on the biggest crowd 1–3 km out |
| Fire direction centre | 3 | 3,000 | Every passive defence fires 15% faster |

Some perks add defences or harden the walls for one sortie: Sandbagged, Fire Control Orders, Counter-Battery
Radar, Engineer Corps, Emergency Towers, Borrowed Mortars, Hold the Line, Fortress and Dawn Patrol (twice
the day-end repair).

## Wave events

From wave 2, about two waves in three come with a twist, announced on the radio and the banner. There are 25; these are a few of them:

| Event | What happens |
| --- | --- |
| Gold rush | Every kill pays ×3 requisition for 45 s |
| Meteor shower | 30 s of meteors smashing into the horde, 2–3 a second, all credited to you |
| Supply drop | Every system you own is instantly restocked |
| Blood moon | The whole wave walks 40% faster, and pays ×2 |
| Golden piñata | A golden infected sprints for the wall. Pop it for 5,000 RP (more in later waves); let it reach the wall and it escapes with the lot |
| Stampede | A pack of runners (200 to 1,400, more in later waves) breaks out on one approach at half again a runner's pace. Kills pay ×2 for 90 s |
| Powder keg | One in five of the whole wave is a volatile |

## Threats: the ones that hold out at range

From wave 2 the horde has an answer to the gunship (`scripts/threats.gd`). Four large creatures walk in
to somewhere between 900 m and 1.5 km from the refuge and stop there. They never come to the wall and
never hold up the end of a wave: when the wave around them is dead they pull back, and the bounty goes
with them. Each one makes a way of fighting worse for as long as it lives.

| Threat | From wave | What it does | What to do about it |
| --- | --- | --- | --- |
| **Hurler** | 2 | Throws at the aircraft every few seconds, aimed at where a steady orbit will be when the glob gets there. A burst within 70 m costs 5 to 18% of the airframe (more in later waves) | `INCOMING` and a countdown show while one is in the air: change speed or altitude and it bursts behind you. Then kill it |
| **Bulwark** | 4 | Carries an 80 m dome. Rounds that land inside burst on the dome and do nothing | Put a round within about 13 m of its feet, where the dome stands off the ground, or keep hitting the dome: it wears down, drops for 14 s, and comes back at half. Beams, arcs and fire pass through; anything with a kill radius over 60 m ignores it |
| **Screamer** | 5 | The sensor's aim wanders by up to 18 m anywhere within 420 m of it | Precise fire lands wide. Use something with a blast big enough not to care |
| **Ashmaw** | 6 | Colder than the street, so nearly black on the IR. Burning ground within 170 m goes out in two seconds and heals it | Anything but fire |

**The airframe.** The aircraft now has its own health (`AIRFRAME`, beside the refuge bar once it has been
hit). At zero you are shot down and the sortie is over. The crew patch 20% after every wave and all of it
at the end of a day.

## Bosses

From wave 3, a boss joins the horde now and then, more often later, and two or three at once after wave 7.
Each one walks in like the rest, but huge, slow and glowing hotter than anything else on the sensor. It
has hundreds of hit points and armour that shrugs off most of each small-arms hit, so bring heavy weapons.
The HUD brackets it with a health bar, an edge arrow points to it when it's off-screen, and it blinks on the
radar and tactical map. A wave can't end while a boss is alive or still due.

| Boss | From wave | What it does | Bounty |
| --- | --- | --- | --- |
| Behemoth | 3 | 260 HP. A walking wall of meat | 2,500 RP |
| Broodmother | 4 | Sheds 30 fresh infected every 8 s while she walks | 3,000 RP |
| Bloat King | 5 | Kill it in the field and it bursts, killing the crowd around it. Let it reach the wall and it takes 14% of the refuge with it | 2,500 RP |
| The Colossus | 9 | 30 m tall, 1,400 HP. Rare | 15,000 RP |
| Charger | 6 | 130 HP at a dead sprint (4.2 m/s), bent double. It reaches the wall long before the herd does: point track it | 3,500 RP |
| Hive Carrier | 7 | 230 HP, with a nest heaving on its back. Kill it and ninety runners come out, so kill it a long way out | 3,200 RP |

Boss HP grows 15% per wave past its first, and bounties 10% per wave. At the wall a boss pounds as hard as
150 to 500 ordinary infected. The garrison's rifles only chip at it. A neutron bomb's radiation burns it
down rather than dropping it outright.

### Nuclear weapons

- Hold fire for release consent. The HUD shows your aircraft's clearance and the refuge's distance first.
- On detonation the thermal sensor whites out and the HUD glitches. The blast wave kills ring by ring as it expands.
- Minimum safe distance for your aircraft: Davy Crockett 450 m, B61 900 m, W70 750 m (radiation incapacitates the crew). Airframe Armor and the Armored Hull perk shrink these.
- Shock fronts (B61, Davy Crockett): nothing inside the inner radius survives (B61 900 m, Davy 220 m), and
  past it the odds of living only climb near the outer edge (1.6 km, 420 m). Bodies are thrown outward as
  the front passes. A boss takes a huge hit instead of dropping outright, so a Colossus can walk out of
  one. A B61 within 1.1 km of the refuge costs it integrity.
- Detonating near the refuge kills survivors.

## Flying

Altitude, speed and orbit radius all affect the fight:

- **Low and slow:** shorter range, faster shells and tighter groups. The .50 cal only really works here.
- **High and wide:** a bigger view and safer separation from your own heavy weapons, but every round takes longer to arrive.
- **Bank limit:** the minimum orbit radius grows with the square of your speed.

## CAS mode: Hawg 1-1

**Fly CAS** (C on the title screen) swaps seats. You're Hawg 1-1, an A-10C flying close air support, and
**Spectre 2-1** is flown by the AI:

- It orbits the refuge working the big hordes with its 40 mm, 105 and 25 mm, starting with whatever is at
  the wall.
- It hands you the jobs it can't do. Every half-minute or so you get a **tasking**, shown on the HUD with
  a marker and on the tactical map:
  - a boss its guns barely scratch
  - a nest to bring down
  - a team on the ground to cover, or a dustoff's LZ to clear
  - a crowd in streets it can't see into past the buildings
  - runners slipping past toward the wall
  - a crowd massing out on an approach
- Taskings pay 1,500–4,000 RP. Everything else (waves, missions, danger close, the campaign and the
  evacuation) runs as it does in the gunship.

**Flying.** You go where you look. The mouse turns your head, and the aircraft rolls toward wherever
you're looking and pulls, then levels its wings when you're close. A / D roll it yourself, and holding C
looks around without steering. Underneath it's a real flight model, with lift up to the stall, drag, thrust
and gravity. Pull too hard and slow and it stalls, and the nose drops until it's flying again. Firing the
gun slows you down.

| Input | Action |
| --- | --- |
| Mouse | Look: the A-10 flies where you look |
| LMB | Fire the selected store |
| RMB | Lock a Maverick |
| Mouse wheel | Zoom |
| W / S | Throttle |
| A / D | Roll |
| Space | Speed brakes in the air, wheel brakes on the ground |
| C (hold) | Free look: look around without steering |
| 1–5 / Q E | Select a store |
| Y | Fuze |
| TAB | Tactical map, with Spectre, your tasking and the FARP |
| X | IR / colour TV |

**Stores:**

| Key | Store | Load | How it works |
| --- | --- | --- | --- |
| 1 | GAU-8/A Avenger | 1,150 rounds | 3,900 rpm through the gun cross; the pipper shows where they'll land |
| 2 | Mk-82 500 lb | 4 | Unguided; the CCIP cue shows where a bomb let go now would land |
| 3 | GBU-12 Paveway II | 2 | Laser-guided onto wherever you're looking |
| 4 | AGM-65 Maverick | 2 | Right-click to lock a boss or the thickest crowd under your look, then fire and forget |
| 5 | Hydra 70 | 14 | Unguided rockets down the boresight |

The bombs, Mavericks and rockets have fuzes (Y), as in the gunship.

**The threats.** Nobody is shooting back. What kills Hogs here is:

- **Running out of ammunition.** Call `WINCHESTER` and go home.
- **The ground.** Hills, buildings and masts end the sortie on contact. The nose and both wingtips are
  checked, and the HUD flashes `PULL UP` when the flight path meets something within four seconds.
- **Fuel.** A full tank lasts seven minutes at full throttle, longer throttled back. `BINGO` means you
  have just enough to get home. Run dry and the engines flame out, and you glide.

**The FARP.** One place does everything: the airstrip on the edge of the AO, marked on the HUD and the
map.

- The gear comes down by itself when you're low, slow and descending.
- Land on the runway, wings level and not too steep (the HUD's landing aid outlines the strip and calls
  the glide path), then stop on the runway or apron. Hot pits rearm and refuel you in 18 seconds.
- To take off, open the throttle and look up once you're past 140 kt.
- Touching down anywhere else, or too hard, is a crash, and so is flying into anything.

## How it scales

- **Zombies:** each zombie's position is a pure function of time. The GPU animates up to 80,000 of them, and the CPU only evaluates positions for hit tests and a spatial grid it refreshes a slice at a time. 30,000 zombies cost about 1 ms of CPU per frame.
- **Speeds are human-scale:** shamblers 0.6–1.1 m/s, runners 2.6–3.6 m/s, brutes 0.5–0.8 m/s.
- **Projectiles:** every round leaves a real mount on the aircraft and flies a gravity arc. Bombs fall from the ramp on guided paths to the coordinate you designated at release.

## Sound

Every sound in `sfx/` is synthesised by `tools/gen_sfx.py` (pure Python). To regenerate everything, or only the names you list:

```
python tools/gen_sfx.py sfx
python tools/gen_sfx.py sfx nuke exp_huge
```

To use real recordings instead, drop a file with the same name over the generated one.

## FPS mode: Ranger 6 (shelved)

> **Shelved for now.** FPS mode and its maps are still in the game but off the title screen. Launch with
> `godot --path . -- --fps-enable` to get the menu entry, the G key and the ON FOOT maps back.

**Fight on foot** (G on the title screen, or Deploy on an ON FOOT map) puts you on the ground out on the
approach, a couple of hundred metres from where the horde masses, and the AI flies Spectre 2-1 overhead
(`scripts/fps.gd`, weapon models in `scripts/gun_kit.gd`). It is the hard seat.

- **They hunt you.** Anything that sees you leaves its line and comes for you, worked up to a jog (runners
  to a sprint). Shooting, sprinting and driving carry further. Break line of sight for five seconds and
  they give up and go back to the wall. Up to 240 can be on you at once.
- **Two or three rounds to the body, one to the head.** Small arms barely scratch a boss.
- **You don't heal.** Health creeps back to a third and stops. The rest is a **medkit** (H, 2.4 s with your
  hands full) and **plates**, which soak 60% of a hit until they're gone. Go down and the sortie is over.
- **Nothing is free.** You walk out with an M4, six magazines, one medkit and two fire missions. Kills pay
  requisition, a cleared wave pays a bounty, and **B** at the Humvee or the supply crate opens the store:
  ammunition, medkits, plates, fire missions, the **M870**, **M320** and **M249**, and a repair that brings
  the Humvee to you. The world doesn't pause while you shop.
- **The Humvee** (F to get in or out): 86 km/h down the lane, and it runs down what's in front of the
  bumper, at a cost in speed and bodywork. Sit still in a crowd and they tear it apart; walls and bosses
  wreck it. You can't shoot from the wheel.
- The **designator** spends a fire mission: one 105 on the spot, and Spectre's 40 mm follows it in while
  you keep painting. It refuses anything within 35 m of you and can be masked by buildings.
- Wave sizes are cut to what a rifle and a gunship can hold, and 45 seconds separate waves (Enter calls
  the next one early).
- WASD move / drive, Shift sprint, Space jump / handbrake, LMB fire, RMB sights, wheel / 1-5 / Q E weapon,
  R reload, H medkit, F Humvee, B supply, Tab map, X IR / TV. No controller support on foot yet.

### Maps built for it

The **ON FOOT** group in the AO list. Deploy on one and you go in on foot.

- **AO Gauntlet**: one long street canyon to Checkpoint Zulu, with staggered concrete barriers and
  sandbag positions to fall back through.
- **AO Crossfire**: a checkpoint on a junction with three streets into it.
- **AO Trenchline**: open ground in front of an outpost, three lines of HESCO with gaps in them, a
  bunker on each you can get on top of.

Each checkpoint has a fighting platform in every corner with a ramp up to it. FPS mode still works on
every other AO: the horde's start line is pulled in to a few hundred metres there.

`godot --path . --audio-driver Dummy -- --autotest --fps --ao=gauntlet` runs the store, the Humvee and
every weapon; `--fps-guns` photographs each model side on, at the hip and down the sights.

## Dev switches

- **Zombie farm** (title screen bottom-right, the pause menu, or **F9** in flight): keeps **10,000 dummies**
  standing still on the approaches, 0.5–2.6 km out, topping them back up as fast as you kill them. They pay
  requisition like any kill, standoff bonus included. They never move, never reach the wall, never count as
  the lead contact and never hold up a wave clear. Turning it off removes them all without a trace. The
  switch is saved with your settings.
- **Reset all progress** (title screen bottom-right, or the pause menu): click once to arm it, then again
  within four seconds. It wipes requisition, rank, owned systems, loadout, best waves and aircraft
  upgrades, keeps your settings, and returns to the title screen.

## Automated test

```
godot --path . --audio-driver Dummy -- --autotest --stress
```

This runs a roughly 12-minute scripted session with 30,000 zombies plus two 2,500-strong mega-hordes. It maxes the refuge
defences, takes colour-TV shots, and fires every
system one by one, spawns a Colossus and a Broodmother in view, opens the loadout, armory, perk screen and
aircraft tab, and saves screenshots to `user://autotest/`. It uses its own
save file, so your career is untouched. Add `--quick` to test only the guns and the laser.

Add `--ao=desert` (or `city`, `port`, `river`, `arctic`, `heaven`, `isles`, `needle`, `chute`, `pincer`, `twingates`, `saltflats`, `oldtown`, `sprawl`, `starfall`, `gridlock`, `theopen`) to choose the AO. Other modes take the
place of `--stress`:

| Flag | What it runs |
| --- | --- |
| `--loop` | The whole sortie loop from a fresh career: aircraft, difficulty, loadout, the locked armory, a perk, the prep and its forecast, a boss wave, then all 25 events in turn |
| `--armory` | A B-52 carpet on the ordnance panel, then the purchase ceremony for the GAU-8 and the Atomic Gatling |
| `--missions` | Hold, nest, engineers and medevac in turn, a danger-close call, the evacuation and the campaign victory screen |
| `--cas` | An A-10 sortie: every store, the tactical map, an automatic approach to the FARP, hot pits, takeoff, and a deliberate dive into the ground |
| `--cas-land` | Just the FARP: a long final, the landing, hot pits and the takeoff |
| `--mastery` | The unlock gate from a fresh career: the minigun refused, then bought once the GAU-19 has 100 kills; armory rows, unlock card and HUD mastery line |
| `--sigs` | Fires each of the first 20 signature weapons into a crowd in turn (use with `--stress`) |
| `--sigs2` | Fires the rest of the arsenal in turn, with screenshots of the domes (use with `--stress`) |
| `--threats` | Spawns a Bulwark, Hurler, Ashmaw and Screamer and fires at each (use with `--stress`) |
| `--dodge` | A Hurler against a steady orbit, then against one that changes speed and height: prints each hit and miss (use with `--stress`) |
| `--boom` | Explosions on their own: a 40 mm, a 105 and a JDAM side by side, on the TV at noon and on the IR |
| `--look` | The picture itself: both sensors wide, mid and close, at noon, with the sun low, and at night |
| `--feel` | A crowd salted with volatiles and husks under guns, a 105 and a JDAM, both new bosses, a night TV blast and daylight close-ups |
| `--tour` | A 20-second visual tour of one AO: the title, wide, an approach, the refuge, a town and a city block. Add `--tv` for the colour camera, `--noon` or `--night` to hold the clock, and `--day=N` to see the power grid as it is on day N |
| `--tour --peek=x,z,fov;x,z,fov` | The tour looks at those spots instead (metres from the refuge, field of view in degrees) and saves one shot each: `<ao>_p0.png`, `<ao>_p1.png`, ... |
| `--pin` | Checks the M134's suppression: spawns a knot of infected, pins them and prints how far any moved (must be 0) and their pace before and after |
| `--qol` | Screenshots the lead diamond, plated and splitter deaths, the browse-only armory and the pause-menu controls table |
| `--saverun` | Saves a run mid-wave, reloads, resumes it and checks it comes back in the prep before that wave |
| `--paths` | Screenshots the path indicator of every weapon that lays its effect along a line |
| `--contrast` | Screenshots the same crowd at body contrast -3, 0 and +3 |
| `--donate` | The donation: refused without the RP, then bought; prints the stats before, during and after |
| `--lineup` | Photographs every infected type alone, on the IR and the colour TV |
| `--browse` | Opens the armory mid-wave and tries to restock, buy and swap: all three must be refused |
| `--strains2` | Plated, splitters and howlers: prints that small hits bounce, that mites come out, and the crowd's pace before and after a howl |
| `--newguns` | The cryo projector, incendiary 40 mm, sticky foam and siren pod, each on a crowd of its own, with the pace before and after |
| `--hel` | The laser's burn bubble on a 400-strong crowd wider than the beam |
| `--a10` | A gun run called on a column that keeps walking: prints the mark as the pilot follows it, and the kills |
