shader_type spatial;

varying vec3 detail_position;

void vertex() {
	detail_position = VERTEX;
}

void fragment() {
	vec3 pigment = COLOR.rgb;
	vec3 p = detail_position;
	float finish = floor(UV.x * 8.0 + 0.5);
	float pixel_span = length(dFdx(p)) + length(dFdy(p));
	float grain = 0.0;
	float rough = 0.75;
	float shine = 0.24;
	float metal = 0.0;
	if (finish == 1.0) {
		float fibers = sin(p.x * 101.0 + p.z * 71.0 + p.y * 16.0 + sin(p.x * 17.0 + p.y * 21.0) * 2.7);
		float undercoat = sin(p.x * 39.0 - p.z * 55.0 + p.y * 46.0);
		grain = (fibers * 0.048 + undercoat * 0.027) * (1.0 - smoothstep(0.018, 0.067, pixel_span));
		rough = 0.86;
	} else if (finish == 2.0) {
		rough = 0.59;
		shine = 0.31;
	} else if (finish == 3.0) {
		float weave = sin((p.x + p.z * 0.73) * 83.0) * sin((p.y - p.z * 0.28) * 92.0);
		grain = weave * 0.085 * (1.0 - smoothstep(0.02, 0.062, pixel_span));
		rough = 0.81;
	} else if (finish == 4.0) {
		float veins = sin((p.x + p.z * 0.61 + 0.024 * sin(p.y * 5.5)) * 51.0);
		grain = (0.058 * veins + 0.057 * sin(p.x * 15.0 + p.z * 11.0))
			* (1.0 - smoothstep(0.043, 0.13, pixel_span));
		rough = 0.64;
		shine = 0.31;
	} else if (finish == 5.0) {
		grain = sin((p.x + p.y) * 54.0) * sin((p.z - p.y) * 46.0)
			* 0.14 * (1.0 - smoothstep(0.025, 0.081, pixel_span));
		rough = 0.65;
		shine = 0.34;
	} else if (finish == 6.0) {
		rough = 0.47;
		shine = 0.43;
		metal = 0.35;
	} else if (finish == 7.0) {
		rough = 0.22;
		shine = 0.54;
	} else if (finish == 8.0) {
		grain = sin(p.z * 26.0 + cos(p.x * 9.0) * 1.4) * 0.085;
		rough = 0.32;
		shine = 0.49;
		metal = 0.14;
	}
	pigment *= 1.0 + grain;
	if (OUTPUT_IS_SRGB) {
		pigment = mix(12.92 * pigment, 1.055 * pow(max(pigment, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055,
			step(vec3(0.0031308), pigment));
	}
	ALBEDO = pigment;
	ROUGHNESS = rough;
	SPECULAR = shine;
	METALLIC = metal;
}
