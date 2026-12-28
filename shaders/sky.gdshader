shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_front, depth_draw_never;
uniform sampler2D panorama : source_color, filter_linear, repeat_enable;

void fragment() {
	ALBEDO = texture(panorama, UV).rgb;
}
