shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

#include "res://shaders/thermal.gdshaderinc"

// Blast domes: a hemisphere of shocked, glowing or simply wrong air standing on the ground.
// The mesh is a unit hemisphere; the instance transform carries data, not a transform:
//   origin  = ground zero
//   basis.x = (start radius, end radius, heat)
//   basis.y = (style, seed, 0)
//   custom  = (spawn time, lifetime, 0, 0)
// An end radius smaller than the start is an implosion.
// styles: 0 pressure dome   a thin clean shell of compressed air, gone in a blink
//         1 energy dome     a lattice of arcs crawling over it (lightning, plasma, time)
//         2 gravity dome    bands spiralling down into the middle
//         3 radiation dome  a scintillating haze that pulses
//         4 fire dome       a boiling shell of burning fuel

varying vec3 vn;
varying float vfres;
varying float vk;
varying float vheat;
varying float vstyle;
varying float vseed;

void vertex() {
	vec3 p0 = MODEL_MATRIX[3].xyz;
	vec3 m0 = MODEL_MATRIX[0].xyz;
	vec3 m1 = MODEL_MATRIX[1].xyz;
	float life = max(INSTANCE_CUSTOM.y, 0.0001);
	float age = sim_time - INSTANCE_CUSTOM.x;
	float k = age / life;
	float alive = step(0.0, age) * step(k, 1.0);
	float kk = clamp(k, 0.0, 1.0);
	float r = mix(m0.x, m0.y, 1.0 - (1.0 - kk) * (1.0 - kk)) * alive;
	vec3 n = normalize(VERTEX + vec3(0.0, 0.0001, 0.0));
	vec3 wp = p0 + VERTEX * r;
	wp.y = max(wp.y, p0.y + 0.05);
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vfres = 1.0 - abs(dot(n, normalize(cam - wp)));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(wp, 1.0);
	vn = n;
	vk = kk;
	vheat = m0.z;
	vstyle = m1.x;
	vseed = m1.y;
}

void fragment() {
	float lon = atan(vn.z, vn.x);
	float lat = asin(clamp(vn.y, -1.0, 1.0));
	// every dome is brightest where you look along its skin, and where it meets the ground
	float rim = pow(clamp(vfres, 0.0, 1.0), 2.4);
	float foot = exp(-vn.y * 9.0);
	float a;
	float heat = vheat;
	vec3 tint = vec3(1.0);
	if (vstyle < 0.5) {
		a = rim * 0.85 + foot * 0.35 + 0.03;
		a *= pow(1.0 - vk, 1.4);
		tint = vec3(0.92, 0.95, 1.0);
	} else if (vstyle < 1.5) {
		float t = sim_time * 9.0 + vseed * 20.0;
		float l1 = smoothstep(0.86, 1.0, abs(sin(lon * 7.0 + sin(lat * 5.0 + t) * 0.6)));
		float l2 = smoothstep(0.88, 1.0, abs(sin(lat * 11.0 + sin(lon * 4.0 - t * 1.3) * 0.5)));
		float crawl = vnoise(vec2(lon * 6.0 + t, lat * 9.0 - t * 0.7));
		a = rim * 0.7 + foot * 0.3 + (l1 + l2) * (0.35 + 0.5 * crawl) + 0.05;
		a *= pow(1.0 - vk, 0.8) * (0.8 + 0.2 * sin(t * 5.0));
		heat *= 0.85 + 0.5 * (l1 + l2);
		tint = vec3(0.45, 0.75, 1.0);
	} else if (vstyle < 2.5) {
		float t = sim_time * 6.0 + vseed * 20.0;
		float band = 0.5 + 0.5 * sin(lon * 5.0 + lat * 13.0 + t);
		band = smoothstep(0.55, 1.0, band);
		a = rim * 0.9 + foot * 0.25 + band * 0.4 + 0.04;
		a *= sin(clamp(vk, 0.0, 1.0) * 3.14159) * 0.9 + 0.1 * (1.0 - vk);
		heat *= 0.7 + 0.6 * band;
		tint = vec3(0.72, 0.4, 1.0);
	} else if (vstyle < 3.5) {
		float t = sim_time * 14.0 + vseed * 20.0;
		float spk = vnoise(vec2(lon * 22.0 + t, lat * 26.0 - t * 1.4));
		spk = smoothstep(0.55, 0.95, spk);
		float pulse = 0.65 + 0.35 * sin(vk * 28.0 + vseed * 6.0);
		a = (rim * 0.55 + foot * 0.4 + spk * 0.55 + 0.06) * pulse;
		a *= pow(1.0 - vk, 0.7);
		heat *= 0.8 + 0.6 * spk;
		tint = vec3(0.5, 1.0, 0.55);
	} else {
		float t = sim_time * 2.0 + vseed * 20.0;
		float n1 = vnoise(vec2(lon * 3.0 + t, lat * 5.0 - vk * 2.0 + vseed * 9.0));
		float n2 = vnoise(vec2(lon * 8.0 - t, lat * 11.0 - vk * 4.0));
		float boil = n1 * 0.6 + n2 * 0.4;
		a = rim * 0.5 + foot * 0.3 + smoothstep(0.3, 0.8, boil) * 0.65 + 0.12;
		a *= pow(1.0 - vk, 1.1);
		heat *= (0.6 + 0.8 * boil) * (1.0 - 0.5 * vk);
		tint = vec3(1.0);
	}
	if (color_mode > 0.5) {
		// the TV camera sees what colour each kind of wrongness is
		ALBEDO = vstyle > 3.5 ? glow_rgb(heat * 1.3) : srgb_lin(tint) * clamp(heat * 0.55, 0.2, 2.0);
	} else {
		ALBEDO = heat_out(heat);
	}
	ALPHA = clamp(a, 0.0, 1.0);
}
