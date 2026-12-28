shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "light.gdshaderinc"
// Superfici opache: tronchi e animali lontani.
uniform sampler2D albedo : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform float ground = 0.0;
uniform float use_shade = 0.0;
varying mediump vec3 lit;
varying mediump vec3 haze;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float f = haze_amount(world, CAMERA_POSITION_WORLD);
	float sun = mix(1.0, textureLod(shade, shade_uv(world, ground), 0.0).r, use_shade);
	lit = (ambient(n) + SUN * max(dot(n, TO_SUN), 0.0) * sun) * COLOR.rgb * (1.0 - f);
	haze = HAZE * f;
}

void fragment() {
	ALBEDO = texture(albedo, UV).rgb * lit + haze;
}
