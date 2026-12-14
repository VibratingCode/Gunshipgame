shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

#include "res://shaders/thermal.gdshaderinc"

// Every projectile is a hot body flying a real ballistic arc from its muzzle, drawn as a round
// with a glowing head and the wake it leaves, not as a bar of light.
//   origin  = muzzle position at the moment of firing
//   basis.x = launch velocity (solved by the fire-control computer)
//   basis.y = (heat, width in metres, streak length in seconds)
//   basis.z = (shape, seed, 0)
//   custom  = (fire time, time of flight)
// shapes: 0 bullet (a bright bead and a thin tracer wake)
//         1 shell (a fat incandescent slug, base burning, short wake)
//         2 energy bolt (a ball of plasma inside a pulsing halo)
//         3 re-entry body (a white-hot point dragging a long ragged plume)

varying float vheat;
varying float vu;
varying float vx;
varying float vasp;
varying float vshape;
varying float vseed;

void vertex() {
	vec3 p0 = MODEL_MATRIX[3].xyz;
	vec3 v0 = MODEL_MATRIX[0].xyz;
	vec3 m1 = MODEL_MATRIX[1].xyz;
	vec3 m2 = MODEL_MATRIX[2].xyz;
	float tf = INSTANCE_CUSTOM.y;
	float age = sim_time - INSTANCE_CUSTOM.x;
	float alive = step(0.0, age) * step(age, tf);
	float th = clamp(age, 0.0, tf);
	float streak = m1.z * (m2.x > 2.5 ? 2.2 : (m2.x > 0.5 && m2.x < 1.5 ? 0.7 : 1.0));
	float tt = clamp(age - streak, 0.0, tf);
	vec3 head = p0 + v0 * th + vec3(0.0, -4.9 * th * th, 0.0);
	vec3 tail = p0 + v0 * tt + vec3(0.0, -4.9 * tt * tt, 0.0);
	vec3 hv = (VIEW_MATRIX * vec4(head, 1.0)).xyz;
	vec3 tv = (VIEW_MATRIX * vec4(tail, 1.0)).xyz;
	vec3 mid = (hv + tv) * 0.5;
	vec3 along = hv - tv;
	float al = length(along);
	along = al > 1e-5 ? along / al : vec3(0.0, 1.0, 0.0);
	vec3 side = cross(along, mid);
	float sl = length(side);
	side = sl > 1e-6 ? side / sl : vec3(1.0, 0.0, 0.0);
	float dist = max(-mid.z, 1.0);
	float px = 2.0 * dist / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float w = max(m1.y, px * 1.4);
	// the card is three body-widths across and runs a width past the nose, so the head can be round
	float half_w = w * 3.0;
	vec3 hv2 = hv + along * half_w;
	vec3 tv2 = tv - along * half_w * 0.3;
	vec3 pv = (VERTEX.y > 0.0 ? hv2 : tv2) + side * VERTEX.x * half_w * 2.0 * alive;
	POSITION = PROJECTION_MATRIX * vec4(pv, 1.0);
	// right at the muzzle the round is metres from the lens; ease it in so it reads as a round, not a bar
	vheat = m1.x * clamp(m1.y / w, 0.35, 1.0) * alive * mix(0.25, 1.0, smoothstep(0.0, 0.1, th));
	vu = VERTEX.y + 0.5;
	vx = VERTEX.x * 2.0;
	vasp = (al + half_w * 1.3) / half_w;
	vshape = m2.x;
	vseed = m2.y;
}

void fragment() {
	// distance behind the centre of the head, in half-card-widths (the head sits one back from the front)
	float dy = (1.0 - vu) * vasp - 1.0;
	float r2 = vx * vx + dy * dy;
	float back = clamp(dy / max(vasp - 1.0, 0.001), 0.0, 1.0);
	float behind = step(0.0, dy);
	float a;
	float hot = 1.0;
	if (vshape < 0.5) {
		// ball or HEI: a bead of burning tracer compound and the thin line it draws
		float core = exp(-r2 * 11.0);
		float halo = exp(-r2 * 2.6) * 0.22;
		float prof = mix(0.2, 0.05, back);
		float wake = exp(-(vx * vx) / (prof * prof)) * pow(1.0 - back, 1.6) * 0.7 * behind;
		a = core + halo + wake;
		hot = 0.85 + 0.5 * core;
	} else if (vshape < 1.5) {
		// a shell: the body itself is hot from the bore, the base hotter, and it drags a short wake
		float ey = dy * 0.55;
		float body = exp(-(vx * vx * 7.0 + ey * ey * 7.0));
		float base = exp(-((vx * vx) * 9.0 + (dy - 0.9) * (dy - 0.9) * 5.0)) * 0.8;
		float halo = exp(-r2 * 1.4) * 0.2;
		float prof = mix(0.3, 0.1, back);
		float wake = exp(-(vx * vx) / (prof * prof)) * pow(1.0 - back, 2.2) * 0.45 * behind;
		a = body + base + halo + wake;
		hot = 0.8 + 0.45 * body + 0.3 * base;
	} else if (vshape < 2.5) {
		// plasma: a ball that is too bright to look at, a shell of glow round it that beats
		float beat = 0.75 + 0.25 * sin(sim_time * 46.0 + vseed * 40.0);
		float core = exp(-r2 * 6.0);
		float rr = sqrt(r2);
		float ring = exp(-(rr - 0.62 * beat) * (rr - 0.62 * beat) * 38.0) * 0.55;
		float halo = exp(-r2 * 1.1) * 0.3 * beat;
		float prof = mix(0.34, 0.12, back);
		float wake = exp(-(vx * vx) / (prof * prof)) * pow(1.0 - back, 1.2) * 0.4 * behind;
		a = core + ring + halo + wake;
		hot = 0.8 + 0.6 * core;
	} else {
		// re-entry: the plume flickers and tears as it goes back
		float core = exp(-r2 * 8.0);
		float halo = exp(-r2 * 1.5) * 0.35;
		float n = vnoise(vec2(dy * 1.7 - sim_time * 22.0, vseed * 31.0 + vx * 2.0));
		float prof = mix(0.42, 0.14, back) * (0.75 + 0.5 * n);
		float wake = exp(-(vx * vx) / (prof * prof)) * pow(1.0 - back, 1.1) * (0.55 + 0.45 * n) * behind;
		a = core + halo + wake;
		hot = 0.75 + 0.6 * core + 0.15 * n;
	}
	// in daylight a round glows at the colour of its temperature: tracer compound burns
	// orange-red, a re-entering rod or a pulse of light burns white
	ALBEDO = color_mode > 0.5 ? glow_rgb(vheat * hot) * 1.25 : heat_out(vheat * hot);
	ALPHA = clamp(a, 0.0, 1.0);
}
