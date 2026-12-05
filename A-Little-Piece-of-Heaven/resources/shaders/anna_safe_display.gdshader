shader_type canvas_item;
render_mode unshaded;

float rounded_box(vec2 point, vec2 half_size, float radius) {
	vec2 edge = abs(point) - half_size + vec2(radius);
	return length(max(edge, vec2(0.0))) + min(max(edge.x, edge.y), 0.0) - radius;
}

void fragment() {
	vec2 point = (UV - vec2(0.5)) * vec2(192.0, 44.0);
	float frame_edge = rounded_box(point, vec2(95.5, 21.5), 5.0);
	float glass_edge = rounded_box(point, vec2(89.0, 16.0), 3.0);
	float frame_mask = 1.0 - smoothstep(-0.6, 0.6, frame_edge);
	float glass_mask = 1.0 - smoothstep(-0.5, 0.5, glass_edge);

	float top_light = 1.0 - UV.y;
	float brushed_grain = sin(UV.y * 104.0 + sin(UV.x * 17.0) * 0.45) * 0.016;
	vec3 steel = mix(vec3(0.16, 0.14, 0.16), vec3(0.56, 0.52, 0.54), top_light);
	steel += vec3(brushed_grain);
	steel += vec3(0.15, 0.12, 0.13) * top_light * smoothstep(-1.9, -0.45, frame_edge);
	float inset = 1.0 - smoothstep(0.0, 1.8, abs(glass_edge));
	steel *= 1.0 - inset * 0.56;

	vec2 glow_point = (UV - vec2(0.34, 0.43)) * vec2(2.3, 3.0);
	float quartz_glow = exp(-dot(glow_point, glow_point));
	float facet = 1.0 - smoothstep(0.015, 0.14, abs(UV.x + UV.y * 0.32 - 0.39));
	steel += vec3(0.065, 0.022, 0.04) * inset * quartz_glow;
	vec3 quartz = mix(vec3(0.075, 0.029, 0.054), vec3(0.26, 0.105, 0.17), quartz_glow);
	quartz += vec3(0.07, 0.04, 0.055) * facet * top_light;
	quartz *= smoothstep(-0.3, 4.0, -glass_edge) * 0.42 + 0.58;

	COLOR = vec4(mix(steel, quartz, glass_mask), frame_mask);
}
