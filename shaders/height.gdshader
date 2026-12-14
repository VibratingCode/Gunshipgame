shader_type spatial;
render_mode unshaded, cull_disabled;

// Looking straight down on the AO once at load: every surface writes its own height, and the
// result is the height map the sun shadows are marched through (thermal.gdshaderinc).
varying float wy;

void vertex() {
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	ALBEDO = vec3(max(wy, 0.0) / 256.0);
}
