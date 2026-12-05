@tool
extends Sprite2D

const MAX_LIGHTS := 16
const MAX_CASTERS := 2
const LIGHT_GROUP: StringName = &"character_shadow_lights"
const CASTER_GROUP: StringName = &"character_shadow_casters"


func configure_furniture_shadow_receiver(surface: CanvasItem, footprint: CollisionPolygon2D) -> void:
	if material is ShaderMaterial and not footprint.polygon.is_empty():
		var back_y := INF
		for point in footprint.polygon:
			back_y = minf(back_y, footprint.to_global(point).y)
		surface.material = material
		surface.set_instance_shader_parameter(&"character_shadow_surface", true)
		surface.set_instance_shader_parameter(&"character_shadow_surface_back_y", back_y)


func _process(_delta: float) -> void:
	var receiver := material as ShaderMaterial
	if receiver == null:
		return

	_update_sources(receiver)
	_update_casters(receiver)


func _update_sources(receiver: ShaderMaterial) -> void:
	var positions := PackedVector4Array()
	var shadow_offsets := PackedVector2Array()
	var properties := PackedVector4Array()
	var energies := PackedFloat32Array()
	positions.resize(MAX_LIGHTS)
	shadow_offsets.resize(MAX_LIGHTS)
	properties.resize(MAX_LIGHTS)
	energies.resize(MAX_LIGHTS)
	var count := 0

	for node in get_tree().get_nodes_in_group(LIGHT_GROUP):
		var light := node as PointLight2D
		if light == null or not light.enabled or not light.is_visible_in_tree():
			continue
		if not light.shadow_enabled or light.texture == null or light.texture_scale <= 0.0:
			continue
		if count == MAX_LIGHTS:
			break

		var origin := light.global_position
		var center := light.to_global(light.offset)
		var radius := light.texture.get_size() * light.texture_scale * light.global_scale.abs() * 0.5
		if radius.x <= 0.0 or radius.y <= 0.0:
			continue
		positions[count] = Vector4(origin.x, origin.y, center.x, center.y)
		var anchor := light.get_node_or_null(^"ShadowAnchor") as Marker2D
		if anchor != null:
			shadow_offsets[count] = anchor.global_position - center
		properties[count] = Vector4(radius.x, radius.y, light.shadow_filter_smooth, light.shadow_color.a)
		energies[count] = light.energy * light.color.a
		count += 1

	receiver.set_shader_parameter("source_positions", positions)
	receiver.set_shader_parameter("source_shadow_offsets", shadow_offsets)
	receiver.set_shader_parameter("source_properties", properties)
	receiver.set_shader_parameter("source_energies", energies)
	receiver.set_shader_parameter("source_count", count)


func _update_casters(receiver: ShaderMaterial) -> void:
	var poses := PackedVector4Array()
	var regions := PackedVector4Array()
	poses.resize(MAX_CASTERS)
	regions.resize(MAX_CASTERS)
	var count := 0

	for caster in get_tree().get_nodes_in_group(CASTER_GROUP):
		var sprite := caster.get_node_or_null(^"../AnimatedSprite2D") as AnimatedSprite2D
		if sprite == null or not sprite.is_visible_in_tree() or not caster.is_visible_in_tree():
			continue
		var frames := sprite.sprite_frames
		if frames == null or not frames.has_animation(sprite.animation):
			continue
		if sprite.frame >= frames.get_frame_count(sprite.animation):
			continue
		var frame := frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
		if frame == null or frame.atlas == null:
			continue
		if count == MAX_CASTERS:
			break

		var feet := sprite.global_position
		var width := frame.region.size.x * absf(sprite.global_scale.x)
		var pivot := frame.region.size.y * 0.5 - sprite.offset.y
		var top := maxf(0.5, pivot - 146.0)
		var region := frame.region
		poses[count] = Vector4(feet.x, feet.y, width, pivot)
		regions[count] = Vector4(region.position.x, region.position.y, region.size.x, pivot - top)
		var sampler := &"caster_atlas_a" if count == 0 else &"caster_atlas_b"
		if receiver.get_shader_parameter(sampler) != frame.atlas:
			receiver.set_shader_parameter(sampler, frame.atlas)
		count += 1

	receiver.set_shader_parameter("caster_poses", poses)
	receiver.set_shader_parameter("caster_regions", regions)
	receiver.set_shader_parameter("caster_count", count)
