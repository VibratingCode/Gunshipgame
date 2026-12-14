shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled;

#include "res://shaders/thermal.gdshaderinc"

// The shadow a figure throws on the ground, for the daylight camera: a soft ellipse lying away
// from the sun, long at dawn and dusk and short at noon, gone inside the shadow of a building.
// It is a second surface of the figure's own mesh (MeshKit.with_shadow), so it rides the same
// instance data, and has to find the figure's feet the same way the figure's shader does.
// kind 0: the infected (zombie.gdshader: spawn time, speed, path length, seed)
// kind 1: survivors (survivor.gdshader: wander radius, pace, seed, heat)
uniform int kind = 0;

varying vec2 quv;
varying vec3 wp;
varying float vk;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float s = max(length(MODEL_MATRIX[0].xyz), 0.001);
	vec3 feet = vec3(0.0);
	if (kind == 0) {
		float travel = max(sim_time - c.x, 0.0) * c.y;
		float d = min(travel, c.z);
		float amp = 1.0 + fract(c.w * 13.7) * 2.5;
		feet = vec3(sin(d * 0.045 + c.w * 6.2831853) * amp / s, 0.0, -d / s);
	} else {
		float t = sim_time * c.y;
		vec2 off = vec2(sin(t + c.z * 10.0) + 0.5 * sin(t * 2.3 + c.z * 3.0),
				cos(t * 0.8 + c.z * 7.0) + 0.5 * cos(t * 1.7 + c.z)) * c.x;
		feet = vec3(off.x / s, 0.0, off.y / s);
	}
	vec3 b = (MODEL_MATRIX * vec4(feet, 1.0)).xyz;
	vec3 sd = normalize(sun_dir);
	vec2 away = -normalize(sd.xz + vec2(0.0001, 0.0));
	float reach = min(1.75 * s * length(sd.xz) / max(sd.y, 0.12), 7.0 * s);
	float half_len = reach * 0.5 + 0.42 * s;
	vec2 mid = b.xz + away * (reach * 0.5);
	vec2 q = mid + away * (VERTEX.x * half_len) + vec2(-away.y, away.x) * (VERTEX.z * 0.46 * s);
	wp = vec3(q.x, b.y + 0.1, q.y);
	quv = vec2(VERTEX.x, VERTEX.z);
	// how dark: the sun's strength now (nothing to speak of by moonlight)
	vk = clamp(dot(sun_col, vec3(0.42)), 0.0, 1.0) * 0.62;
	vec4 vp = VIEW_MATRIX * vec4(wp, 1.0);
	POSITION = PROJECTION_MATRIX * vp;
	if (color_mode < 0.5 || vk < 0.02 || shadow_k < 0.5) {
		// the thermal imager doesn't see shadows this fresh
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	float r = length(quv);
	float a = (1.0 - smoothstep(0.35, 1.0, r)) * vk;
	if (a > 0.01) {
		vec3 sd = normalize(sun_dir);
		a *= shade_from(wp, vec3(0.0, 1.0, 0.0), sd) * (1.0 - tv_haze(length(VERTEX)));
	}
	ALBEDO = vec3(1.0 - a);
}
