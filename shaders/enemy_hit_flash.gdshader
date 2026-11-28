shader_type spatial;

instance uniform vec4 albedo_tint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
instance uniform vec4 glow_tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
instance uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 base_col = mix(albedo_tint.rgb, vec3(1.0, 1.0, 1.0), flash_amount);
	ALBEDO = base_col;
	EMISSION = mix(glow_tint.rgb * 1.6, vec3(1.0, 1.0, 1.0) * 2.2, flash_amount);
	ROUGHNESS = 0.65;
}
