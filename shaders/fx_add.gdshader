shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

#include "res://shaders/fx_body.gdshaderinc"

void fragment() {
	vec2 q = (vuv - 0.5) * 2.0;
	float r = length(q);
	float a;
	float heat = vheat;
	if (vkind > 3.5) {
		// the shock front: a hard leading edge, ragged where it tears dust off the ground, and a
		// thin haze of it hanging inside the ring
		float rag = vnoise(vec2(atan(q.y, q.x) * 5.0, vseed * 9.0 + vk * 2.0));
		// (a front is a few metres deep however far it has run, so the band thins as the ring grows)
		float w = clamp(22.0 / max(vsize, 1.0), 0.035, 0.28);
		a = smoothstep(1.0 - w, 1.0 - w * 0.25, r) * smoothstep(1.0, 1.0 - w * 0.2, r) * (0.65 + 0.6 * rag);
		a += smoothstep(0.95, 0.2, r) * 0.07 * (1.0 - vk);
	} else if (vkind > 2.5) {
		a = smoothstep(1.0, 0.0, r);
	} else if (vkind > 0.5) {
		// a fireball isn't a disc: it boils. Two octaves of noise roll up through it, eat into its
		// edge as it burns out, and leave the core the hottest part.
		// It rolls: the flame turns outward from the middle as it rises, so the noise is dragged
		// round with it, and a third, finer octave breaks the surface into cauliflower.
		float sw = (1.0 - r) * vk * 1.8;
		vec2 qs = vec2(q.x * cos(sw) - q.y * sin(sw), q.x * sin(sw) + q.y * cos(sw));
		float n1 = vnoise(qs * 2.3 + vec2(vseed * 7.0, vseed * 3.0 - vk * 1.6));
		float n2 = vnoise(qs * 5.5 + vec2(-vseed * 5.0, vseed * 11.0 - vk * 2.6));
		float n3 = vnoise(qs * 11.0 + vec2(vseed * 13.0, -vseed * 6.0 - vk * 3.4));
		float turb = n1 * 0.5 + n2 * 0.32 + n3 * 0.18;
		float edge = r + (turb - 0.5) * (0.6 + 0.7 * vk);
		a = pow(clamp(1.0 - edge, 0.0, 1.0), 1.25) * (0.7 + 0.7 * turb);
		// soot closes over it in patches as it cools, the fire showing through in veins
		float veins = smoothstep(0.42, 0.62, turb);
		a *= mix(1.0, 0.35 + 0.65 * veins, smoothstep(0.25, 0.8, vk));
		heat *= 0.66 + 0.6 * turb + 0.3 * (1.0 - r) + 0.25 * veins * vk;
	} else {
		// a flash: a soft core, and the glint the optics throw off anything that bright
		float core = pow(clamp(1.0 - r, 0.0, 1.0), 1.5);
		float glint = exp(-abs(q.x) * 16.0) * exp(-abs(q.y) * 2.2) + exp(-abs(q.y) * 16.0) * exp(-abs(q.x) * 2.2);
		a = core + glint * 0.55 * clamp(1.0 - r, 0.0, 1.0);
	}
	if (color_mode > 0.5) {
		// in daylight everything that burns glows at the colour of its temperature: a cooling
		// fireball goes white, yellow, orange, dull red, then out. The shock ring is raised dust.
		// (the camera's eye is on the flame, not on the soot round it: fire reads hotter than its
		// average, yellow-white at the heart of a fresh fireball)
		float boost = vkind > 0.5 && vkind < 1.5 ? 1.42 : 1.15;
		ALBEDO = vkind > 3.5 ? srgb_lin(vec3(0.35, 0.32, 0.28) * heat) * 0.8 : glow_rgb(heat * boost) * 0.95;
	} else {
		ALBEDO = heat_out(heat);
	}
	ALPHA = clamp(a, 0.0, 1.0);
}
