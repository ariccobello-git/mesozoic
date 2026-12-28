shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "light.gdshaderinc"
uniform sampler2D albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable;
// 1 per le felci, che stanno all'ombra degli alberi; 0 per gli alberi.
uniform float use_shade = 0.0;
// Punto guardato dalla telecamera: le fronde che lo coprono spariscono.
uniform vec3 focus = vec3(0.0);
varying mediump float cut;
varying mediump vec3 lit;
varying mediump vec3 haze;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float f = haze_amount(world, CAMERA_POSITION_WORLD);
	float sun = mix(1.0, textureLod(shade, world.xz / WORLD_SIZE + 0.5, 0.0).r, use_shade);
	// Le foglie lasciano passare parte della luce: il lato in ombra non e' mai nero.
	float wrap = max(dot(n, TO_SUN) * 0.75 + 0.25, 0.08);
	lit = (ambient(n) + SUN * wrap * sun) * COLOR.rgb * (1.0 - f);
	haze = HAZE * f;
	vec3 ray = focus - CAMERA_POSITION_WORLD;
	vec3 to = world - CAMERA_POSITION_WORLD;
	float along = clamp(dot(to, ray) / dot(ray, ray), 0.0, 1.0);
	float aside = distance(to, ray * along);
	float hides = (1.0 - smoothstep(2.2, 4.2, aside)) * (1.0 - smoothstep(0.85, 1.0, along));
	hides = max(hides, 1.0 - smoothstep(3.0, 6.0, length(to)));
	cut = mix(0.35, 1.1, hides);
}

void fragment() {
	mediump vec4 leaf = texture(albedo, UV);
	if (leaf.a < cut) {
		discard;
	}
	ALBEDO = leaf.rgb * lit + haze;
}
