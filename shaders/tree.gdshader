shader_type spatial;
render_mode unshaded;

#include "res://shaders/thermal.gdshaderinc"

// Foliage is cooler than the ground at night: dark blobs in white-hot.
// In daylight colour each canopy gets its own shade of green (dusty olive in the desert).
varying float vh;
varying vec3 vcol;
varying vec3 wn;
varying vec3 wp;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float r = hash12(o.xz);
	// a crown is not a ball: boughs push out here and leave hollows there, differently on every tree
	vec3 dir = normalize(VERTEX);
	float lump = vnoise(dir.xz * 2.3 + dir.y * 1.7 + o.xz * 0.37) * 0.6 + vnoise(dir.xz * 5.1 - dir.y * 3.0 + o.zx * 0.71) * 0.4;
	VERTEX *= 0.78 + 0.5 * lump;
	// broader at the skirt than at the top
	VERTEX.xz *= 1.0 + 0.18 * clamp(-VERTEX.y, 0.0, 1.0);
	vh = 0.16 + r * 0.06 + VERTEX.y * 0.016 + (lump - 0.5) * 0.035;
	vec3 green = mix(vec3(0.17, 0.3, 0.12), vec3(0.3, 0.42, 0.16), r);
	if (ao_style > 0.5 && ao_style < 1.5) {
		green = mix(vec3(0.36, 0.38, 0.22), vec3(0.45, 0.44, 0.28), r);
	}
	// sunlit crown, shaded underside
	vcol = green * (0.72 + 0.3 * clamp(VERTEX.y, -1.0, 1.0)) * (0.7 + 0.6 * lump);
	// some are turning: a yellowing or rusty crown among the green
	float turn = step(0.82, fract(r * 17.3)) * step(ao_style, 0.5);
	vcol = mix(vcol, vcol.r * vec3(2.6, 1.7, 0.5), turn * 0.6);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// trees in a burnt-out block are bare and black
	float sc = scorch_at(wp.xz);
	vcol = mix(vcol, vec3(0.08, 0.07, 0.06), sc * 0.85);
	vh = mix(vh, 0.24, sc * 0.6);
}

void fragment() {
	ALBEDO = sensor_out_at(vh, vcol, wn, length(VERTEX), wp);
}
