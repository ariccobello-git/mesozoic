shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "light.gdshaderinc"
uniform sampler2D albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable;
varying mediump vec3 lit;
varying mediump vec3 dim;
varying mediump vec3 haze;
varying highp vec2 map;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float f = haze_amount(world, CAMERA_POSITION_WORLD);
	dim = ambient(NORMAL) * COLOR.rgb * (1.0 - f);
	lit = SUN * max(dot(NORMAL, TO_SUN), 0.0) * COLOR.rgb * (1.0 - f);
	haze = HAZE * f;
	map = world.xz / WORLD_SIZE + 0.5;
}

void fragment() {
	ALBEDO = texture(albedo, UV).rgb * (dim + lit * texture(shade, map).r) + haze;
}
