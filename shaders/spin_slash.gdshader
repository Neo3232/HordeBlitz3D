shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 gold_core : source_color = vec4(1.0, 0.92, 0.35, 1.0);
uniform vec4 gold_edge : source_color = vec4(1.0, 0.52, 0.08, 1.0);

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	float ring = smoothstep(0.55, 0.78, r) * (1.0 - smoothstep(0.86, 0.98, r));
	float angle = atan(uv.y, uv.x);
	float trail = smoothstep(-0.2, 1.0, sin(angle * 2.0 - TIME * 12.0) * 0.5 + 0.5);
	float alpha = ring * (0.35 + 0.65 * trail);
	ALBEDO = mix(gold_edge.rgb, gold_core.rgb, trail) * 2.2;
	ALPHA = alpha;
}
