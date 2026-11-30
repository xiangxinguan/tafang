shader_type spatial;

void fragment() {
	vec3 pigment = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		pigment = mix(12.92 * pigment, 1.055 * pow(max(pigment, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055,
			step(vec3(0.0031308), pigment));
	}
	ALBEDO = pigment;
	ROUGHNESS = 0.77;
	SPECULAR = 0.24;
}
