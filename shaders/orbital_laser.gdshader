shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 cyan_outer : source_color = vec4(0.05, 0.78, 1.0, 1.0);
uniform vec4 white_core : source_color = vec4(0.85, 0.98, 1.0, 1.0);

void fragment() {
	float pulse = 0.75 + 0.25 * sin(UV.y * 36.0 - TIME * 40.0);
	float core = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = mix(cyan_outer.rgb, white_core.rgb, pow(core, 2.0)) * (2.6 * pulse);
	ALPHA = clamp(core * 1.4, 0.0, 1.0);
}
