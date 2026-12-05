shader_type canvas_item;

float fire_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	vec4 seeds = dot(cell, vec2(127.1, 311.7)) + vec4(0.0, 127.1, 311.7, 438.8);
	vec4 values = fract(sin(seeds) * 43758.5453);
	return mix(mix(values.x, values.y, blend.x), mix(values.z, values.w, blend.x), blend.y);
}

vec3 charred_log(vec3 bed, vec2 point, vec2 start, vec2 end, float radius, float flicker) {
	vec2 axis = normalize(end - start);
	vec2 relative = point - start;
	float along = dot(relative, axis);
	float across = dot(relative, vec2(-axis.y, axis.x));
	float tip = along - clamp(along, 0.0, distance(start, end));
	float bark = fire_noise(vec2(along * 0.16, across * 0.9));
	float edge = length(vec2(tip, across)) + (bark - 0.5) * 1.8;
	float mask = 1.0 - smoothstep(radius - 0.8, radius + 0.7, edge);
	float grain = fire_noise(vec2(along * 0.24 + bark, across * 1.25));
	float cracks = smoothstep(0.53, 0.83, bark) * (1.0 - smoothstep(0.024, 0.16, abs(grain - 0.43)));
	float rim = smoothstep(-0.25, 0.82, across / radius);
	vec3 wood = vec3(0.069, 0.027, 0.014) * (0.54 + 0.65 * grain);
	wood += vec3(0.58, 0.119, 0.018) * (cracks * 0.58 + pow(rim, 3.0) * 0.22) * flicker;
	return mix(bed, wood, mask);
}

vec3 grate(vec2 pixel, float flicker) {
	float coals = fire_noise(pixel * vec2(0.37, 0.63));
	float pockets = fire_noise(pixel * vec2(0.11, 0.31) + 13.0);
	float hot = smoothstep(0.27, 0.8, coals * 0.44 + pockets * 0.56);
	vec3 bed = mix(vec3(0.076, 0.026, 0.011), vec3(0.72, 0.138, 0.014), hot * flicker);
	bed = charred_log(bed, pixel, vec2(527.0, 264.0), vec2(569.0, 260.0), 3.5, flicker);
	bed = charred_log(bed, pixel, vec2(575.0, 262.0), vec2(627.0, 266.0), 4.5, flicker);
	bed = charred_log(bed, pixel, vec2(544.0, 273.5), vec2(606.0, 269.5), 4.2, flicker);
	return charred_log(bed, pixel, vec2(591.0, 275.0), vec2(632.0, 271.0), 3.0, flicker);
}

// Advect a single turbulent field upward. The broad base folds into thinner
// tongues as it rises, so neighboring flames can merge and split.
float flame_density(vec2 point, float time) {
	float rise = point.y / 72.0;
	float taper = mix(1.0, 0.21, smoothstep(0.0, 0.95, rise));
	float lean = (fire_noise(vec2(time * 1.5 - rise * 1.9, 8.4)) - 0.5) * 24.0 * max(rise, 0.0);
	float width_fade = smoothstep(18.0, 60.0, abs(point.x - lean) / taper);
	vec2 flow = vec2((point.x - lean) * 0.071, point.y * 0.048 - time * 2.6);
	float warp = fire_noise(flow * 0.79 + vec2(27.0, 4.0)) - 0.5;
	flow.x += warp * 2.4;
	float billows = fire_noise(flow) * 0.64 + fire_noise(flow * 2.12 + 11.0) * 0.25;
	billows += fire_noise(flow * 4.07 - 6.0) * 0.11;
	float base_heat = 0.20 * (1.0 - smoothstep(0.0, 0.29, rise));
	float cooling = mix(0.27, 0.68, smoothstep(0.01, 1.0, rise));
	float density = billows + base_heat - cooling - width_fade * 0.49;
	return max(density, 0.0) * smoothstep(-5.0, 8.0, point.y)
		* (1.0 - smoothstep(0.82, 1.0, rise));
}

vec2 flame_sample(vec2 point, float time, float phase) {
	float rise = smoothstep(0.0, 62.0, point.y);
	float height = mix(0.79, 1.19, fire_noise(vec2(time * 1.9, phase)));
	vec2 flow = vec2(point.x * 0.053 + phase, point.y * 0.071 - time * 3.2);
	float curl = fire_noise(flow) - 0.5;
	float lift = fire_noise(flow * 1.27 + 12.0) - 0.5;
	return vec2(
		581.0 + point.x + curl * mix(3.0, 25.0, rise),
		279.0 - point.y / height + lift * mix(1.0, 12.0, rise)
	);
}

float painted_heat(vec3 sample_color, vec2 source) {
	float threshold = mix(0.14, 0.23, smoothstep(248.0, 274.0, source.y));
	float height_mask = smoothstep(201.0, 210.0, source.y) * (1.0 - smoothstep(277.5, 281.0, source.y));
	float width_mask = 1.0 - smoothstep(49.0, 67.0, abs(source.x - 581.0));
	return smoothstep(threshold - 0.09, 0.88, sample_color.g) * height_mask * width_mask;
}

float rising_embers(vec2 point, float time) {
	float glow = 0.0;
	for (int i = 0; i < 5; i++) {
		float seed = float(i);
		float age = fract(time * (0.37 + seed * 0.023) + seed * 0.382);
		float cycle = floor(time * (0.37 + seed * 0.023) + seed * 0.382);
		float origin = (fire_noise(vec2(cycle, seed * 9.1)) - 0.5) * 71.0;
		vec2 ember = vec2(origin + age * sin(age * 5.0 + seed) * 12.0, 8.0 + age * (48.0 + seed * 3.0));
		vec2 delta = (point - ember) * vec2(1.0, 0.75);
		float fade = smoothstep(0.08, 0.27, age) * (1.0 - smoothstep(0.56, 0.98, age));
		glow += exp(-dot(delta, delta) * 1.6) * fade;
	}
	return glow;
}

void fragment() {
	// Sample the original stone and grate edges in background texture pixels.
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 point = vec2(pixel.x - 581.0, 279.0 - pixel.y);
	float flicker = mix(0.72, 1.13, fire_noise(vec2(TIME * 3.3, 12.8)));
	float plate_width = smoothstep(513.0, 541.0, pixel.x) * (1.0 - smoothstep(621.0, 647.0, pixel.x));
	float wall_mask = plate_width * smoothstep(201.0, 206.0, pixel.y) * (1.0 - smoothstep(255.0, 265.0, pixel.y));
	float left_x = 506.0 + clamp((pixel.x - 513.0) * 0.11, 0.0, 9.0);
	float right_x = 650.0 - clamp((646.0 - pixel.x) * 0.08, 0.0, 5.0);
	float wall_y = min(pixel.y, 254.0) * TEXTURE_PIXEL_SIZE.y;
	vec3 left_wall = texture(TEXTURE, vec2(left_x * TEXTURE_PIXEL_SIZE.x, wall_y)).rgb;
	vec3 right_wall = texture(TEXTURE, vec2(right_x * TEXTURE_PIXEL_SIZE.x, wall_y)).rgb;
	vec3 wall = mix(left_wall, right_wall, smoothstep(513.0, 647.0, pixel.x));
	vec3 color = mix(COLOR.rgb, wall * vec3(0.81, 0.83, 0.88), wall_mask);

	float bed_width = mix(54.0, 66.0, smoothstep(254.0, 281.0, pixel.y));
	float bed_mask = (1.0 - smoothstep(bed_width - 5.0, bed_width, abs(point.x)));
	bed_mask *= smoothstep(250.0, 261.0, pixel.y) * (1.0 - smoothstep(278.0, 282.0, pixel.y));
	color = mix(color, grate(pixel, flicker), bed_mask);

	// Reuse the painted flame's soft falloff as an emission map. Both samples are
	// advected independently over the freshly composited wall and logs.
	vec2 sample_a = flame_sample(point, TIME, 2.3);
	vec2 sample_b = flame_sample(point + vec2(1.5, -1.0), TIME + 0.3, 7.9);
	float heat_a = painted_heat(texture(TEXTURE, sample_a * TEXTURE_PIXEL_SIZE).rgb, sample_a);
	float heat_b = painted_heat(texture(TEXTURE, sample_b * TEXTURE_PIXEL_SIZE).rgb, sample_b);
	float blend = mix(0.28, 0.66, fire_noise(vec2(point.x * 0.034, TIME * 2.4)));
	float heat = mix(heat_a, heat_b, blend);
	heat *= smoothstep(-3.0, 4.0, point.y) * (1.0 - smoothstep(67.0, 84.0, point.y));
	float density = flame_density(point, TIME);
	float broad_glow = exp(-dot(point / vec2(53.0, 41.0), point / vec2(53.0, 41.0)) * 1.3);
	float opening = smoothstep(193.0, 206.0, pixel.y) * (1.0 - smoothstep(278.0, 304.0, pixel.y));
	float pulse = broad_glow * opening * flicker;
	color += vec3(0.45, 0.127, 0.016) * pulse * 0.52;

	float body = heat * mix(0.89, 1.16, smoothstep(0.02, 0.29, density)) + density * 0.27;
	vec3 emission = vec3(0.94, 0.23, 0.016) * smoothstep(0.005, 0.53, body);
	emission += vec3(0.08, 0.53, 0.19) * smoothstep(0.12, 0.83, body);
	emission += vec3(0.02, 0.14, 0.49) * smoothstep(0.45, 1.12, body);
	emission += vec3(1.0, 0.42, 0.09) * rising_embers(point, TIME) * 0.54;
	COLOR.rgb = color + (1.0 - color) * clamp(emission, vec3(0.0), vec3(1.0));
}
