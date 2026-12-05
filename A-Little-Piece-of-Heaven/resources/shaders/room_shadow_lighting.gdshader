shader_type canvas_item;

const int MAX_LIGHTS = 16;
uniform int source_count = 0;
// Source node position for matching the engine light, then texture center.
uniform vec4 source_positions[MAX_LIGHTS];
// Optional ground anchor relative to the texture center, for character projection only.
uniform vec2 source_shadow_offsets[MAX_LIGHTS];
// World radius on each axis, shadow softness, and opacity.
uniform vec4 source_properties[MAX_LIGHTS];
uniform float source_energies[MAX_LIGHTS];

uniform bool receive_furniture_shadows = false;
instance uniform bool character_shadow_surface = false;
instance uniform float character_shadow_surface_back_y = 0.0;

uniform int caster_count = 0;
uniform sampler2D caster_atlas_a : filter_linear, repeat_disable;
uniform sampler2D caster_atlas_b : filter_linear, repeat_disable;
// Feet in world space, width of the animation cell, and feet row in the atlas cell.
uniform vec4 caster_poses[2];
// Top left of the atlas cell in pixels, cell width, and projection height in source pixels.
uniform vec4 caster_regions[2];

varying vec2 world_position;
varying flat vec3 canvas_to_world_x;
varying flat vec3 canvas_to_world_y;
varying float distance_to_furniture;
varying vec2 sdf_units_per_pixel;
varying flat vec4 world_to_canvas_basis;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	world_to_canvas_basis = vec4(CANVAS_MATRIX[0].xy, CANVAS_MATRIX[1].xy);
	mat4 canvas_to_world = inverse(CANVAS_MATRIX);
	canvas_to_world_x = vec3(canvas_to_world[0][0], canvas_to_world[1][0], canvas_to_world[3][0]);
	canvas_to_world_y = vec3(canvas_to_world[0][1], canvas_to_world[1][1], canvas_to_world[3][1]);
}

float furniture_blockage(vec2 receiver_sdf, vec2 projection) {
	vec2 ray = mat2(world_to_canvas_basis.xy, world_to_canvas_basis.zw) * projection * sdf_units_per_pixel;
	float ray_length = length(ray);
	if (ray_length <= 6.0) {
		return 0.0;
	}

	vec2 toward_caster = -ray / ray_length;
	float travelled = 0.0;
	float blockage = 0.0;
	// Trace the projected strip back toward the feet, leaving the caster's immediate contact area alone.
	for (int i = 0; i < 16; i++) {
		if (travelled >= ray_length - 6.0 || blockage >= 0.999) {
			break;
		}
		float distance_to_edge = texture_sdf(receiver_sdf + toward_caster * travelled);
		blockage = max(blockage, 1.0 - smoothstep(-2.0, 2.0, distance_to_edge));
		travelled += max(distance_to_edge, 2.0);
	}
	return blockage;
}

float projected_occlusion(sampler2D atlas, vec4 pose, vec4 cell, vec2 center, vec2 shadow_origin, vec4 properties, float energy, vec2 receiver_sdf) {
	vec2 away = pose.xy - shadow_origin;
	float reach = length((pose.xy - center) / properties.xy);
	float distance_to_anchor = length(away);
	// Fade the projection before its direction flips across the ground anchor.
	float separation = smoothstep(0.03, 0.18, min(reach, length(away / properties.xy)));
	if (reach >= 1.0 || separation <= 0.0 || distance_to_anchor < 0.1 || pose.z <= 0.0 || cell.w <= 0.0) {
		return 0.0;
	}

	float influence = clamp(sqrt(1.0 - reach) * energy / 2.5, 0.0, 1.0);
	float maximum_length = clamp(0.80 * min(properties.x, properties.y), 70.0, 320.0);
	float projection_length = mix(24.0, mix(50.0, maximum_length, influence), separation);
	float half_width = pose.z * mix(0.36, 0.54, influence);
	vec2 direction = away / distance_to_anchor;
	// Use the footprint on the floor so painted height does not make furniture catch shadows from behind.
	float surface_strength = 1.0;
	if (character_shadow_surface) {
		float caster_depth = pose.y - character_shadow_surface_back_y;
		surface_strength = 0.65 * smoothstep(0.0, 0.3, -direction.y) * smoothstep(0.0, 12.0, caster_depth);
		if (surface_strength <= 0.0) {
			return 0.0;
		}
	}
	vec2 delta = world_position - pose.xy;
	float along = dot(delta, direction) / projection_length;
	if (character_shadow_surface) {
		if (along <= 0.0) {
			return 0.0;
		}
		surface_strength *= smoothstep(0.0, 0.065, along);
	}
	float across = dot(delta, vec2(direction.y, -direction.x)) / half_width;
	if (along < -18.0 / cell.w || along > 1.0 || abs(across) > 0.85) {
		return 0.0;
	}

	vec2 pixel_size = 1.0 / vec2(textureSize(atlas, 0));
	vec2 uv = (cell.xy + vec2(cell.z * 0.5 * (across + 1.0), pose.w - along * cell.w)) * pixel_size;
	float definition = smoothstep(0.04, 0.72, along);
	float softness = clamp(1.0 + properties.z * 0.10, 1.0, 1.7);
	vec2 spacing = pixel_size * mix(vec2(4.8, 4.0), vec2(1.20, 1.45), definition) * softness;
	float coverage = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			float weight = float((3 - abs(x)) * (3 - abs(y)));
			coverage += weight * texture(atlas, uv + vec2(float(x), float(y)) * spacing).a;
		}
	}

	float base = mix(0.72, 1.0, smoothstep(0.0, 0.30, along));
	float tip = 1.0 - 0.26 * smoothstep(0.66, 1.0, along);
	float opacity = min(4.0 * properties.w, 0.97) * smoothstep(0.0, 0.36, influence) * separation;
	float shadow = clamp(opacity * coverage * base * tip / 81.0, 0.0, 1.0);
	if (receive_furniture_shadows && !character_shadow_surface && direction.y > 0.0 && along > 0.0 && shadow > 0.0) {
		float blockage = furniture_blockage(receiver_sdf, direction * along * projection_length);
		shadow *= 1.0 - blockage * smoothstep(0.0, 0.15, direction.y);
	}
	return shadow * surface_strength;
}

void fragment() {
	if (receive_furniture_shadows && !character_shadow_surface) {
		sdf_units_per_pixel = screen_uv_to_sdf(SCREEN_PIXEL_SIZE);
		distance_to_furniture = texture_sdf(screen_uv_to_sdf(SCREEN_UV));
	}
}

float furniture_occlusion(vec2 sdf_position, vec2 light_delta, float distance_to_edge) {
	float light_distance = length(light_delta);
	if (distance_to_edge <= 0.0 || distance_to_edge >= 72.0 || light_distance < 1.0) {
		return 0.0;
	}
	vec2 toward_light = light_delta / light_distance;
	float near_sample = texture_sdf(sdf_position + toward_light * min(light_distance, 18.0));
	float far_sample = texture_sdf(sdf_position + toward_light * min(light_distance, 48.0));
	float near_shadow = 0.26 * (1.0 - smoothstep(-3.0, 15.0, near_sample));
	float far_shadow = 0.15 * (1.0 - smoothstep(-9.0, 22.0, far_sample));
	float edge_fade = smoothstep(0.0, 10.0, distance_to_edge);
	float extent_fade = 1.0 - smoothstep(28.0, 72.0, distance_to_edge);
	return max(near_shadow, far_shadow) * edge_fade * extent_fade;
}

void light() {
	float visibility = 1.0;
	vec2 sdf_position = screen_uv_to_sdf(SCREEN_UV);
	if (receive_furniture_shadows && !character_shadow_surface && !LIGHT_IS_DIRECTIONAL) {
		vec2 source = LIGHT_POSITION.xy * sdf_units_per_pixel;
		visibility -= furniture_occlusion(sdf_position, source - sdf_position, distance_to_furniture);
	}
	if (!LIGHT_IS_DIRECTIONAL && caster_count > 0) {
		vec3 canvas_position = vec3(LIGHT_POSITION.xy, 1.0);
		vec2 light_origin = vec2(dot(canvas_to_world_x, canvas_position), dot(canvas_to_world_y, canvas_position));
		int source_index = -1;
		float best_match = 1e10;
		for (int i = 0; i < source_count; i++) {
			float origin_difference = distance(light_origin, source_positions[i].xy);
			if (origin_difference <= 1.0) {
				// Coincident lights can have different radii and flicker independently.
				float match_score = origin_difference + abs(LIGHT_ENERGY - source_energies[i]);
				if (match_score < best_match) {
					best_match = match_score;
					source_index = i;
				}
			}
		}
		if (source_index >= 0) {
			vec2 center = source_positions[source_index].zw;
			vec2 shadow_origin = center + source_shadow_offsets[source_index];
			vec4 properties = source_properties[source_index];
			float first = projected_occlusion(caster_atlas_a, caster_poses[0], caster_regions[0], center, shadow_origin, properties, LIGHT_ENERGY, sdf_position);
			visibility *= 1.0 - first;
			if (caster_count > 1) {
				float second = projected_occlusion(caster_atlas_b, caster_poses[1], caster_regions[1], center, shadow_origin, properties, LIGHT_ENERGY, sdf_position);
				visibility *= 1.0 - second;
			}
		}
	}
	// Change only this light's weight in Godot's Mix blend. Ambient and other lights remain available.
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a * visibility);
	// Keep the surface color and light falloff in areas occluded by the collision geometry.
	SHADOW_MODULATE = vec4(LIGHT.rgb, 1.0);
}
