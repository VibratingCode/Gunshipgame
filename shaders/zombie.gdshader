shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://shaders/thermal.gdshaderinc"

// Zombies are simulated analytically: the instance transform holds the spawn point and
// heading, INSTANCE_CUSTOM holds (spawn time, speed, path length, seed). Position along the
// path is evaluated here on the GPU; horde.gd evaluates the identical formula on the CPU
// whenever it needs to know where a zombie is (hit tests, grid buckets).
// UV.x tags body parts: 0/1 legs, 2 torso, 3 head, 4 arms.

varying float vheat;
varying float vamb;
// the operator's body-contrast trim: how far a body's heat is stretched from the ground it stands on
global uniform float body_gain;
varying vec3 vcol;
varying vec3 wn;
varying vec3 wp;

void vertex() {
	float t0 = INSTANCE_CUSTOM.x;
	float spd = INSTANCE_CUSTOM.y;
	float len = INSTANCE_CUSTOM.z;
	float seed = INSTANCE_CUSTOM.w;
	float s = max(length(MODEL_MATRIX[0].xyz), 0.001);
	// the whole part of the seed tags the strain (horde.gd): 2 = volatile, 4 = husk
	float tag = floor(seed + 0.0001);
	float vol = step(1.5, tag) * step(tag, 2.5);
	float husk = step(3.5, tag) * step(tag, 4.5);
	// two bosses with a shape of their own: 6 = the Charger, 8 = the Hive Carrier
	float charger = step(5.5, tag) * step(tag, 6.5);
	float carrier = step(7.5, tag) * step(tag, 8.5);
	// the four that hold out at range: 10 Hurler, 12 Bulwark, 14 Screamer, 16 Ashmaw
	float hurler = step(9.5, tag) * step(tag, 10.5);
	float bulwark = step(11.5, tag) * step(tag, 12.5);
	float screamer = step(13.5, tag) * step(tag, 14.5);
	float ashmaw = step(15.5, tag) * step(tag, 16.5);
	// strains: 18 plated, 20 splitter, 22 howler, 24 mite
	float plated = step(17.5, tag) * step(tag, 18.5);
	float splitter = step(19.5, tag) * step(tag, 20.5);
	float howler = step(21.5, tag) * step(tag, 22.5);
	float mite = step(23.5, tag) * step(tag, 24.5);
	// the three plain bosses and the prize: 26 Behemoth, 28 Broodmother, 30 Bloat King, 32 Golden Pinata
	float behemoth = step(25.5, tag) * step(tag, 26.5);
	float brood = step(27.5, tag) * step(tag, 28.5);
	float bloat = step(29.5, tag) * step(tag, 30.5);
	float pinata = step(31.5, tag) * step(tag, 32.5);

	float travel = max(sim_time - t0, 0.0) * spd;
	float d = min(travel, len);
	float amp = 1.0 + fract(seed * 13.7) * 2.5;
	float lat = sin(d * 0.045 + seed * 6.2831853) * amp;
	float arrived = step(len, travel);
	float runner = step(2.0, spd);
	float part = UV.x;
	// what this vertex is made of: 0 clothing, 1 bare skin, 2 hair, 3 shoes
	float mat = UV.y;
	float skinp = step(0.5, mat) * step(mat, 1.5);
	float hairp = step(1.5, mat) * step(mat, 2.5);
	float shoep = step(2.5, mat);

	vec3 p = VERTEX;
	// no two are built alike: gaunt or heavy, narrow or broad in the shoulder, long or short in the leg
	float girth = mix(0.82, 1.28, fract(seed * 11.3) * fract(seed * 11.3));
	float broad = mix(0.92, 1.12, fract(seed * 29.7));
	if (part > 1.5 && part < 2.5) {
		float belly = 1.0 - abs(p.y - 1.1) / 0.35;
		p.x *= mix(1.0, girth, 0.6) * mix(1.0, broad, smoothstep(1.15, 1.4, p.y));
		p.z *= mix(1.0, girth, 0.6) + max(belly, 0.0) * max(girth - 1.0, 0.0) * 1.6 * step(p.z, 0.0);
	} else if (part < 1.5) {
		float lx = part < 0.5 ? 0.1 : -0.1;
		p.x = lx + (p.x - lx) * mix(1.0, girth, 0.5);
	} else if (part > 3.5) {
		p.x *= broad;
	}
	// gait phase advances with distance covered, so feet never skate:
	// shuffling ~0.5 m steps (1 m cycle), jogging ~1 m steps (2 m cycle); big bodies take
	// proportionally longer strides
	float phase = d * mix(6.2, 3.2, runner) / s + seed * 40.0;
	float boss = step(3.0, s);
	float moving = (1.0 - arrived) * step(0.01, spd);
	// about one in three drags a bad leg: a short step on that side and a lurch over it
	float limp = step(0.68, fract(seed * 23.1)) * (1.0 - runner);
	float sp = sin(phase);
	if (part < 1.5) {
		float side = part < 0.5 ? 1.0 : -1.0;
		float k = clamp(1.0 - p.y / 0.9, 0.0, 1.0);
		float stride = mix(0.28, 0.5, runner) * (1.0 - 0.6 * limp * step(0.0, side));
		p.z += sp * side * stride * k * moving;
		// the swinging foot comes off the ground; a runner's comes right up behind it
		p.y += max(sp * side, 0.0) * mix(0.07, 0.2, runner) * k * moving * (1.0 - 0.7 * limp * step(0.0, side));
		// the knee: the shin folds back under the thigh as the leg comes through
		float shin = clamp(1.0 - p.y / 0.5, 0.0, 1.0);
		p.z += shin * max(cos(phase) * side, 0.0) * mix(0.16, 0.34, runner) * moving;
	} else {
		// the body rides up and down over each step, and the shoulders twist against the hips
		p.y += abs(sp) * mix(0.03, 0.08, runner) * moving;
		float tw = sp * mix(0.12, 0.22, runner) * moving;
		p = vec3(p.x + p.z * tw, p.y, p.z - p.x * tw);
	}
	// at the wall they claw and pound
	float att = arrived * sin(sim_time * (6.0 + fract(seed * 5.1) * 4.0) + seed * 30.0);
	if (part > 3.5) {
		float arm = sign(p.x);
		float reach = clamp(-p.z * 2.0, 0.0, 1.0);
		// arms saw against the legs; a runner pumps them, and some shamblers let one hang dead
		float hang = step(0.6, fract(seed * 3.3)) * step(0.0, arm) * (1.0 - runner);
		p.y += (sp * arm * mix(0.1, 0.24, runner) * moving + att * 0.25 * arm) * reach;
		p.y -= hang * reach * 0.42;
		p.z += hang * reach * 0.2;
	}
	if (part > 2.5 && part < 3.5) {
		// the head lolls
		p.x += sin(phase * 0.5 + seed * 50.0) * 0.045;
		p.z -= 0.03 + 0.03 * sin(phase + seed * 13.0);
	}
	p.x += (sin(phase * 0.5 + seed * 9.0) * 0.05 + limp * sp * 0.09) * p.y;
	// a volatile's torso is swollen tight with gas, and it shudders
	// (the swelling sits in the belly and dies away toward the shoulders and hips, so the limbs
	// still grow out of the body)
	if (vol > 0.5) {
		if (part > 1.5 && part < 2.5) {
			float vb = sqrt(max(1.0 - abs(p.y - 1.12) / 0.4, 0.0));
			float sw = 1.0 + (0.75 + 0.12 * sin(sim_time * 5.0 + seed * 30.0)) * vb;
			p.x *= sw;
			p.z *= 1.0 + (sw - 1.0) * 1.3;
		} else if (part > 3.5) {
			p.x += sign(p.x) * 0.1 * smoothstep(1.4, 1.15, p.y);
		}
	}
	// the Charger: a wedge of shoulder and arm, head down, bent almost double at a sprint
	if (charger > 0.5) {
		if (part > 1.5 && part < 2.5) {
			p.x *= 1.0 + 0.7 * smoothstep(0.9, 1.45, p.y);
			p.z *= 1.35;
		} else if (part > 3.5) {
			p.x *= 1.45;
			p.y = (p.y - 1.36) * 2.2 + 1.3;
		}
		if (p.y > 0.86) {
			p.z -= (p.y - 0.86) * 0.55;
			p.y -= (p.y - 0.86) * 0.18;
		}
	}
	// the Hive Carrier: the nest rides on its back, a swollen hump that heaves as the things inside it move
	if (carrier > 0.5 && part > 1.5 && part < 2.5) {
		float back = smoothstep(-0.05, 0.08, p.z) * sqrt(max(1.0 - abs(p.y - 1.2) / 0.42, 0.0));
		float heave = 1.0 + 0.1 * sin(sim_time * 2.3 + p.y * 5.0) + 0.06 * sin(sim_time * 3.7 + p.x * 9.0);
		p.z += back * 0.62 * heave;
		p.x *= 1.0 + back * 0.55 * heave;
		p.y += back * 0.16 * heave;
	}
	// the Hurler: a throat sack hung off the front of it that swells before each throw, head tipped back
	if (hurler > 0.5) {
		if (part > 1.5 && part < 2.5) {
			float front = step(p.z, 0.0) * smoothstep(0.8, 1.2, p.y);
			float sw = 1.0 + 0.14 * sin(sim_time * 1.7 + seed * 20.0);
			p.z -= front * 0.5 * sw;
			p.x *= 1.0 + front * 0.4 * sw;
		} else if (part > 2.5 && part < 3.5) {
			p.y += 0.08;
			p.z += 0.14;
		}
	}
	// the Bulwark: twice as wide as it has any right to be, the head sunk between the shoulders
	if (bulwark > 0.5) {
		if (part > 2.5 && part < 3.5) {
			p.x *= 0.85;
			p.y -= 0.12;
		} else if (part > 1.5) {
			p.x *= 1.7;
			p.z *= 1.55;
		} else {
			p.x *= 1.5;
			p.z *= 1.3;
		}
	}
	// the Screamer: drawn out thin and tall, with a head far too big for the neck under it
	if (screamer > 0.5) {
		p.x *= 0.72;
		p.z *= 0.8;
		if (p.y > 0.9) {
			p.y = 0.9 + (p.y - 0.9) * 1.45;
		}
		if (part > 2.5 && part < 3.5) {
			float hs = 1.9 + 0.25 * sin(sim_time * 9.0);
			p.x *= hs;
			p.z *= hs;
			p.y = (p.y - 2.0) * 1.7 + 2.15;
		}
	}
	// the Ashmaw: bent forward under a head that is mostly jaw
	if (ashmaw > 0.5) {
		if (part > 2.5 && part < 3.5) {
			p.x *= 2.2;
			p.z = p.z * 1.8 - 0.25;
		} else if (part > 1.5 && part < 2.5) {
			p.x *= 1.3;
			p.z *= 1.4;
		}
		if (p.y > 0.86) {
			p.z -= (p.y - 0.86) * 0.4;
		}
	}
	// the Behemoth: a wall of meat. A chest like a barrel, arms as thick as its legs that hang to
	// the knee, and a small head sunk into the shoulders
	if (behemoth > 0.5) {
		if (part > 2.5 && part < 3.5) {
			p.x *= 0.8;
			p.z *= 0.8;
			p.y -= 0.1;
		} else if (part > 3.5) {
			float ax = sign(p.x);
			p.x = ax * 0.33 + (p.x - ax * 0.17) * 1.9;
			p.z *= 1.8;
			p.y = (p.y - 1.4) * 1.45 + 1.4;
		} else if (part > 1.5) {
			float up2 = smoothstep(0.85, 1.4, p.y);
			p.x *= 1.25 + 0.6 * up2;
			p.z *= 1.45 + 0.25 * up2;
		} else {
			float lx2 = part < 0.5 ? 0.1 : -0.1;
			p.x = lx2 * 1.45 + (p.x - lx2) * 1.6;
			p.z *= 1.5;
		}
	}
	// the Broodmother: narrow in the shoulder, and below it a sack that hangs to the knees and
	// drags out behind, heaving with what is about to come out of it
	if (brood > 0.5) {
		if (part > 1.5 && part < 2.5) {
			float low = sqrt(max(1.0 - abs(p.y - 0.98) / 0.36, 0.0));
			float hv = 1.0 + 0.12 * sin(sim_time * 2.1 + p.x * 7.0 + seed * 20.0) + 0.08 * sin(sim_time * 3.3 + p.z * 9.0);
			p.x *= 0.85 + low * 1.5 * hv;
			p.z = p.z * (1.0 + low * 1.2 * hv) + low * 0.55 * hv;
			p.y -= low * 0.2;
		} else if (part > 3.5) {
			p.x *= 0.9;
			p.y = (p.y - 1.36) * 1.25 + 1.36;
		} else if (part < 1.5) {
			float lx3 = part < 0.5 ? 0.1 : -0.1;
			p.x += lx3 * 1.2 * smoothstep(0.1, 0.9, p.y);
		}
		if (p.y > 1.0) {
			p.z -= (p.y - 1.0) * 0.35;
		}
	}
	// the Bloat King: a ball of gas on two legs, drum tight and shuddering, with the head and
	// arms all but swallowed by it
	if (bloat > 0.5) {
		// everything above the navel rides up as the ball fills, so head and arms stay attached
		float lift = (clamp(p.y, 1.12, 1.5) - 1.12) * 0.75;
		if (part > 1.5 && part < 2.5) {
			float round = 1.0 - (p.y - 1.12) * (p.y - 1.12) / 0.15;
			float bs = 1.0 + (1.55 + 0.12 * sin(sim_time * 4.0 + seed * 30.0)) * sqrt(max(round, 0.0));
			p.x *= bs;
			p.z *= 1.0 + (bs - 1.0) * 1.1;
			p.y += min(p.y - 1.12, 0.0) * 0.55;
		} else if (part > 3.5) {
			// the arms lie out over the top of the ball
			p.x += sign(p.x) * 0.3 * smoothstep(1.42, 1.1, p.y);
		} else if (part < 1.5) {
			float lx4 = part < 0.5 ? 0.1 : -0.1;
			p.x += lx4 * 0.9 * smoothstep(0.2, 0.9, p.y);
		}
		p.y += lift * step(1.5, part);
	}
	// a splitter is one big bag of something moving; riot armour squares off the chest and shoulders
	if (splitter > 0.5) {
		if (part > 1.5 && part < 2.5) {
			float qb = sqrt(max(1.0 - abs(p.y - 1.08) / 0.42, 0.0));
			float sq = 1.0 + (0.95 + 0.2 * sin(sim_time * 2.3 + seed * 30.0 + p.y * 9.0)) * qb;
			p.x *= sq;
			p.z *= 1.0 + (sq - 1.0) * 1.25;
		} else if (part > 3.5) {
			p.x += sign(p.x) * 0.12 * smoothstep(1.4, 1.15, p.y);
		}
	}
	if (plated > 0.5) {
		if (part > 1.5 && part < 2.5) {
			p.x *= 1.3;
			p.z *= 1.35;
		} else if (part > 3.5) {
			p.x += sign(p.x) * 0.055;
		}
	}
	// a howler's head is thrown back and swollen
	if (howler > 0.5 && part > 2.5 && part < 3.5) {
		p.xz *= 1.35;
		p.y += (p.y - 1.5) * 0.3;
	}
	// freshly risen (or thrown down by a shock wave and getting up again): they climb to their feet
	float up = smoothstep(0.0, 1.1, sim_time - t0) * step(0.01, spd) + (1.0 - step(0.01, spd));
	float boss0 = step(3.0, s);
	up = mix(up, 1.0, boss0);
	p.y *= mix(0.12, 1.0, up);
	p.z -= (1.0 - up) * p.y * 1.5;
	// dummies that never walk (the dev farm) sway on the spot
	float idle = 1.0 - step(0.01, spd);
	p.x += idle * sin(sim_time * 1.3 + seed * 20.0) * 0.05 * p.y;
	p.z += idle * sin(sim_time * 0.9 + seed * 11.0) * 0.03 * p.y;
	p.z -= p.y * (mix(0.08, 0.3, runner) + att * 0.05);

	// walk: local -Z is forward, local +X is the lateral wobble axis
	p.z -= d / s;
	p.x += lat / s;
	VERTEX = p;

	// The infected run a raging fever, and each kind wears it differently on the thermal:
	//   walkers: a warm torso, a hot head, cooler legs and arms; some burn hotter than others
	//   runners: hotter all over from the exertion, the head and breath pulsing with every stride
	//   brutes:  a big slab of heat in the chest that holds it, throbbing slowly; cold limbs
	//   bosses:  hotter still, with a slow throb you can pick out across the map
	float brute = step(1.4, s) * (1.0 - boss);
	float headp = step(2.5, part) * step(part, 3.5);
	float torso = step(1.5, part) * step(part, 2.5);
	float legs = step(part, 1.5);
	float arms = step(3.5, part);
	float fever = fract(seed * 7.31);
	vheat = 0.64 + fever * 0.1 + runner * 0.1 + arrived * 0.04
		+ headp * (0.16 + runner * 0.05 + runner * 0.06 * max(sin(phase * 0.5), 0.0))
		+ torso * (0.04 + brute * 0.12 + brute * 0.04 * sin(sim_time * 1.5 + seed * 20.0))
		- legs * (0.08 + brute * 0.03)
		- arms * (0.05 + brute * 0.04)
		// bare skin shows its heat, hair and shoe leather hide it
		+ skinp * (1.0 - headp) * 0.1 - hairp * 0.07 - shoep * 0.12
		+ boss * (0.14 + 0.06 * sin(sim_time * 2.2 + seed * 20.0))
		// volatiles: a belly full of burning gas, flaring brighter and brighter
		+ vol * (0.1 + torso * (0.3 + 0.2 * sin(sim_time * 5.0 + seed * 30.0)));
	// the hump of a Hive Carrier crawls with heat; a Charger burns hot from the sprint
	vheat += carrier * torso * (0.08 + 0.1 * sin(sim_time * 3.1 + VERTEX.y * 6.0 + VERTEX.x * 4.0)) + charger * 0.07;
	// husks: long dead and stone cold, a few degrees off the ground they walk on. The IR barely sees them.
	float amb = ao_style > 3.5 && ao_style < 4.5 ? 0.12 : (ao_style > 0.5 && ao_style < 1.5 ? 0.21 : 0.29);
	vamb = amb;
	vheat = mix(vheat, amb + 0.045 + headp * 0.02 + 0.012 * sin(sim_time * 3.0 + seed * 40.0), husk);
	// a Hurler's sack is the hottest thing on it; a Screamer's head flickers; an Ashmaw is colder than the street
	vheat += hurler * torso * (0.2 + 0.15 * sin(sim_time * 1.7 + seed * 20.0)) + screamer * headp * (0.25 + 0.2 * sin(sim_time * 9.0)) + bulwark * 0.03;
	vheat = mix(vheat, amb - 0.08, ashmaw * 0.92);
	// a Behemoth's chest and arms burn like a furnace; a Broodmother's sack crawls; a Bloat King
	// is a bag of hot gas that flares; the pinata glitters
	vheat += behemoth * (torso + arms) * 0.08
		+ brood * torso * (0.06 + 0.1 * sin(sim_time * 3.1 + VERTEX.y * 6.0 + VERTEX.x * 4.0))
		- brood * (headp + arms) * 0.1
		+ bloat * torso * (0.12 + 0.1 * sin(sim_time * 4.0 + seed * 30.0)) - bloat * legs * 0.12
		+ pinata * 0.2 * sin(sim_time * 12.0 + VERTEX.y * 20.0);
	// plate hides the chest: a warm head and legs with a cold slab between. A splitter's belly squirms
	// with what is in it, a howler's head burns, and mites run hot.
	vheat = mix(vheat, amb + 0.05, plated * torso * 0.9);
	vheat += splitter * torso * (0.1 + 0.12 * sin(sim_time * 6.0 + VERTEX.y * 14.0 + VERTEX.x * 9.0 + seed * 20.0))
		+ howler * headp * (0.3 + 0.12 * sin(sim_time * 7.0 + seed * 20.0)) + mite * 0.12;

	// daylight colour: grey-green infected skin, filthy torn clothes; bosses a bloated mottled grey-red
	vec3 skin = mix(vec3(0.46, 0.5, 0.4), vec3(0.6, 0.58, 0.5), fract(seed * 4.7));
	vec3 shirt = mix(vec3(0.3, 0.28, 0.25), mix(vec3(0.32, 0.36, 0.5), vec3(0.55, 0.22, 0.18), fract(seed * 9.1)), 0.6);
	vec3 pants = mix(vec3(0.2, 0.24, 0.32), vec3(0.3, 0.27, 0.22), fract(seed * 6.3));
	vec3 hair = mix(vec3(0.1, 0.08, 0.06), vec3(0.42, 0.36, 0.28), fract(seed * 31.3) * fract(seed * 31.3));
	vcol = part < 1.5 ? pants : shirt;
	vcol = mix(vcol, skin, skinp);
	vcol = mix(vcol, hair, hairp);
	vcol = mix(vcol, vec3(0.1, 0.09, 0.08), shoep);
	// blood down the front of about half of them
	float gore = step(0.5, fract(seed * 19.9)) * (1.0 - hairp) * (1.0 - shoep) * step(VERTEX.z + d / s, -0.02) * smoothstep(0.9, 1.3, VERTEX.y);
	vcol = mix(vcol, vec3(0.3, 0.05, 0.04), gore * 0.55);
	vcol *= 0.85 + 0.25 * fract(seed * 17.9);
	vcol = mix(vcol, vec3(0.5, 0.36, 0.34), boss * 0.8);
	// volatiles are a jaundiced yellow-green; husks are bone pale and easy to pick out on the TV
	vcol = mix(vcol, vec3(0.78, 0.72, 0.18) * (0.8 + 0.3 * sin(sim_time * 5.0 + seed * 30.0) * torso), vol * 0.85);
	vcol = mix(vcol, vec3(0.86, 0.9, 0.94), husk * 0.9);
	// raw red meat; a sick pale pink with a dark sack; a bruised yellow-green; gold
	vcol = mix(vcol, vec3(0.52, 0.17, 0.15), behemoth * 0.85);
	vcol = mix(vcol, mix(vec3(0.8, 0.66, 0.68), vec3(0.42, 0.2, 0.36), torso * (1.0 - smoothstep(0.6, 1.2, VERTEX.y))), brood * 0.9);
	vcol = mix(vcol, vec3(0.6, 0.62, 0.22) * (0.85 + 0.2 * sin(sim_time * 4.0 + seed * 30.0) * torso), bloat * 0.9);
	vcol = mix(vcol, vec3(1.0, 0.78, 0.16) * (0.9 + 0.3 * sin(sim_time * 12.0 + VERTEX.y * 20.0)), pinata);
	vcol = mix(vcol, vec3(0.42, 0.55, 0.2), hurler * torso * 0.8);
	vcol = mix(vcol, vec3(0.3, 0.32, 0.36), bulwark * 0.8);
	vcol = mix(vcol, vec3(0.8, 0.76, 0.82), screamer * 0.7);
	vcol = mix(vcol, vec3(0.06, 0.06, 0.07), ashmaw * 0.9);
	vcol = mix(vcol, vec3(0.1, 0.12, 0.2), plated * torso * 0.95);
	vcol = mix(vcol, vec3(0.5, 0.3, 0.52), splitter * 0.8);
	vcol = mix(vcol, vec3(0.85, 0.3, 0.26), howler * headp * 0.9);
	vcol = mix(vcol, vec3(0.45, 0.12, 0.1), mite * 0.85);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// a little form on the thermal too: tops of heads and shoulders read a touch hotter than flanks
	ALBEDO = sensor_out_at(vamb + (vheat * (0.955 + 0.06 * wn.y) - vamb) * body_gain, vcol, wn, length(VERTEX), wp);
}
