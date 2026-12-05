shader_type canvas_item;
render_mode unshaded, blend_mul;

void fragment() {
	vec3 attenuation = mix(vec3(1.0), COLOR.rgb, COLOR.a);
	COLOR = vec4(attenuation, 1.0);
}
