shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_never, blend_mix;
stencil_mode read, write, compare_not_equal, 1;
#include "light.gdshaderinc"
// Ombra dell'animale: il corpo schiacciato sul piano del terreno lungo i raggi del sole.
// Lo stencil evita che le parti sovrapposte scuriscano due volte.
uniform vec4 plane = vec4(0.0, 1.0, 0.0, 0.0);
varying mediump float strength;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float drop = (dot(plane.xyz, world) - plane.w) / dot(plane.xyz, TO_SUN);
	world -= TO_SUN * max(drop, 0.0);
	world += plane.xyz * 0.07;
	strength = 0.62 * (1.0 - haze_amount(world, CAMERA_POSITION_WORLD));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.015, 0.02, 0.025);
	ALPHA = strength;
}
