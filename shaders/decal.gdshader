shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

#include "res://shaders/thermal.gdshaderinc"

// Ground heat marks: scorched craters and blood that cool over time.
// custom = (time created, start heat, residual heat, cooling time)

varying float vheat;
varying vec2 vseed;
// 1 for blood (fx.decal with a residual heat under 0.3), 0 for a crater or a scorch
varying float vblood;

void vertex() {
	float age = max(sim_time - INSTANCE_CUSTOM.x, 0.0);
	vheat = mix(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, smoothstep(0.0, max(INSTANCE_CUSTOM.w, 0.01), age));
	vseed = MODEL_MATRIX[3].xz;
	vblood = step(INSTANCE_CUSTOM.z, 0.295);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float n = vnoise(UV * 6.0 + vseed * 0.13);
	float a = smoothstep(1.0, 0.5, r + (n - 0.5) * 0.6);
	if (color_mode > 0.5) {
		// scorched earth and blood: dark, with embers glowing while it's still hot
		vec3 scorch = mix(vec3(0.1, 0.08, 0.07), vec3(0.24, 0.07, 0.05), 0.65);
		if (vblood < 0.5) {
			// a crater: burnt black in the middle, a paler rim of thrown-out earth and ash, and
			// rays of it streaking away between the scorch marks
			float ang = atan(UV.y - 0.5, UV.x - 0.5);
			float rays = vnoise(vec2(ang * 3.5, vseed.x * 0.7)) * 0.6 + vnoise(vec2(ang * 9.0, vseed.y * 0.9)) * 0.4;
			vec3 soil = ao_style > 3.5 && ao_style < 4.5 ? vec3(0.62, 0.64, 0.68) : (ao_style > 0.5 && ao_style < 1.5 ? vec3(0.5, 0.42, 0.32) : vec3(0.3, 0.27, 0.23));
			scorch = mix(vec3(0.045, 0.04, 0.04), soil, smoothstep(0.3, 0.75, r) * (0.35 + 0.65 * smoothstep(0.35, 0.7, rays)));
		}
		// embers glow at their temperature while the ground is still that hot
		vec3 ember = glow_rgb(vheat * (0.9 + n * 0.2)) * (1.0 - r);
		ALBEDO = srgb_lin(scorch * (0.8 + n * 0.4)) + ember;
		ALPHA = a * 0.85;
	} else {
		// hottest in the middle, the edge already cooling
		ALBEDO = heat_out(mix(vheat, min(vheat, 0.42), smoothstep(0.25, 0.95, r) * (1.0 - vblood) * 0.75) * (0.9 + n * 0.2));
		ALPHA = a * 0.95;
	}
}
