shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "light.gdshaderinc"
// Pelle degli animali vicini: unico materiale con rilievo per pixel.
uniform sampler2D albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform float ground = 0.0;
varying mediump vec3 base;
varying mediump vec3 dim;
varying mediump vec3 haze;
varying mediump vec3 sun_ts;
varying mediump vec3 half_ts;
varying mediump float sun_light;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 t = normalize(mat3(MODEL_MATRIX) * TANGENT);
	vec3 b = normalize(mat3(MODEL_MATRIX) * BINORMAL);
	vec3 h = normalize(TO_SUN + normalize(CAMERA_POSITION_WORLD - world));
	sun_ts = vec3(dot(t, TO_SUN), dot(b, TO_SUN), dot(n, TO_SUN));
	half_ts = vec3(dot(t, h), dot(b, h), dot(n, h));
	float f = haze_amount(world, CAMERA_POSITION_WORLD);
	base = COLOR.rgb * (1.0 - f);
	dim = ambient(n);
	sun_light = textureLod(shade, shade_uv(world, ground), 0.0).r;
	haze = HAZE * f;
}

void fragment() {
	mediump vec2 xy = texture(relief, UV).rg * 2.0 - 1.0;
	mediump vec3 n = vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.05)));
	mediump float sun = clamp(dot(n, sun_ts), 0.0, 1.0) * sun_light;
	mediump float gloss = clamp(dot(n, half_ts), 0.0, 1.0);
	gloss *= gloss;
	gloss *= gloss;
	gloss *= gloss;
	ALBEDO = texture(albedo, UV).rgb * base * (dim * (0.55 + 0.45 * n.z) + SUN * sun) + SUN * (gloss * sun * 0.07) + haze;
}
