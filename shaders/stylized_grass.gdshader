shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_light : source_color = vec3(0.32, 0.64, 0.24);
uniform vec3 grass_dark : source_color = vec3(0.19, 0.44, 0.16);
uniform vec3 dirt_col : source_color = vec3(0.46, 0.37, 0.24);
uniform vec3 stone_col : source_color = vec3(0.48, 0.50, 0.52);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 world_uv = UV * 42.0;
	float n1 = noise(world_uv * 0.45);
	float n2 = noise(world_uv * 2.2);
	float tufts = smoothstep(0.55, 0.85, noise(world_uv * 6.5));

	vec3 col = mix(grass_dark, grass_light, n1 * 0.65 + n2 * 0.35);
	col = mix(col, grass_light * 1.18, tufts * 0.35);

	// Winding stylized dirt patches
	float dirt_mask = smoothstep(0.68, 0.84, noise(world_uv * 0.18 + vec2(3.1, 1.7)));
	col = mix(col, dirt_col, dirt_mask * 0.75);

	// Subtle arena stone border near edges
	vec2 edge = abs(UV - vec2(0.5)) * 2.0;
	float border = smoothstep(0.88, 0.94, max(edge.x, edge.y));
	col = mix(col, stone_col, border);

	ALBEDO = col;
	ROUGHNESS = 0.88;
}
