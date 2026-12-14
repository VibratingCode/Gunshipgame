shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

#include "res://shaders/fx_body.gdshaderinc"

float billow(vec2 q) {
	// big slow lumps with finer ones rolling through them, each puff its own
	float n1 = vnoise(q * 1.7 + vec2(vseed * 5.0, vseed * 2.0 - vk * 1.1));
	float n2 = vnoise(q * 4.3 + vec2(-vseed * 9.0, vseed * 4.0 - vk * 2.3));
	return n1 * 0.6 + n2 * 0.4;
}

void fragment() {
	vec2 q = (vuv - 0.5) * 2.0;
	float r = length(q);
	if (vkind > 2.5) {
		// a clod of thrown earth: a dark speck, cold on the thermal, gone when it lands
		vec3 soil = ao_style > 3.5 && ao_style < 4.5 ? vec3(0.8, 0.83, 0.88) : (ao_style > 0.5 && ao_style < 1.5 ? vec3(0.5, 0.42, 0.32) : vec3(0.2, 0.17, 0.14));
		ALBEDO = color_mode > 0.5 ? tv_light(soil, vec3(0.0, 1.0, 0.0), length(VERTEX)) : heat_out(0.17);
		ALPHA = smoothstep(1.0, 0.45, r) * (1.0 - vk * vk * vk) * 0.9;
	} else {
		float n = billow(q);
		float a = smoothstep(1.0, 0.15, r + (n - 0.5) * 0.85) * (1.0 - vk) * 0.66 * smoothstep(0.0, 0.05, vk);
		if (color_mode > 0.5) {
			// smoke: sooty black over a fire, greying as it rises and thins; dust takes the ground's colour
			vec3 dust = ao_style > 3.5 && ao_style < 4.5 ? vec3(0.85, 0.88, 0.92) : (ao_style > 0.5 && ao_style < 1.5 ? vec3(0.72, 0.62, 0.48) : vec3(0.52, 0.48, 0.42));
			vec3 smoke = mix(vec3(0.14, 0.13, 0.12), dust, clamp(vk * 1.2 + (1.0 - vheat) * 0.6 - 0.12, 0.0, 1.0));
			// lit from the sun's side, each lump shading the one behind it, so a column has body
			float lump = clamp(0.5 + (n - billow(q + vlight * 0.28)) * 2.4 + dot(q, vlight) * 0.3, 0.0, 1.0);
			ALBEDO = tv_light(smoke * (0.8 + 0.35 * n) * mix(0.5, 1.2, lump), vec3(0.0, 1.0, 0.0), length(VERTEX));
			// fresh out of the fireball it's still lit from within, orange through the black
			float fresh = clamp(1.0 - vk / 0.22, 0.0, 1.0) * smoothstep(0.6, 0.7, vheat);
			ALBEDO += glow_rgb(1.2 + 0.25 * n) * fresh * fresh * smoothstep(0.45, 0.8, n) * 0.55;
		} else {
			ALBEDO = heat_out(vheat * (0.9 + 0.22 * n));
		}
		ALPHA = a;
	}
}
