shader_type spatial;
render_mode unshaded;

instance uniform vec4 gem_color : source_color = vec4(0.18, 1.0, 0.38, 1.0);

void fragment() {
	float pulse = 0.85 + 0.35 * sin(TIME * 7.0);
	ALBEDO = gem_color.rgb * (1.5 * pulse);
}
