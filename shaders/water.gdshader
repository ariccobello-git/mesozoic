shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never, blend_mix, cull_disabled;
#include "light.gdshaderinc"
// Il colore del vertice porta la profondita' in alpha: la riva sfuma nel fondale.
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
varying mediump vec3 view;
varying mediump float haze_part;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	view = normalize(CAMERA_POSITION_WORLD - world);
	haze_part = haze_amount(world, CAMERA_POSITION_WORLD);
	UV = world.xz * 0.09;
}

void fragment() {
	mediump vec2 a = texture(ripples, UV + vec2(TIME * 0.012, TIME * 0.007)).rg;
	mediump vec2 b = texture(ripples, UV * 1.7 - vec2(TIME * 0.009, -TIME * 0.011)).rg;
	mediump vec3 n = normalize(vec3((a + b - 1.0) * 0.35, 1.0).xzy);
	mediump vec3 v = normalize(view);
	mediump float mirror = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	mirror = 0.06 + 0.94 * mirror * mirror * mirror;
	mediump float spark = clamp(dot(n, normalize(v + TO_SUN)), 0.0, 1.0);
	spark *= spark; spark *= spark; spark *= spark; spark *= spark; spark *= spark;
	mediump vec3 color = mix(vec3(0.03, 0.07, 0.06), vec3(0.36, 0.5, 0.6), mirror) + SUN * spark * 0.35;
	ALBEDO = mix(color, HAZE, haze_part);
	ALPHA = clamp(COLOR.a + mirror * 0.3, 0.0, 1.0) * COLOR.a;
}
