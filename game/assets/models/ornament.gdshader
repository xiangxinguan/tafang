shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	// Vertex alpha identifies cloth, polished stones and metal in one surface.
	float finish = COLOR.a;
	float cloth = 1.0 - smoothstep(0.1, 0.35, finish);
	vec3 p = local_position * 610.0;
	float grain = sin(p.y + p.z) * sin(p.x - p.z);
	float detail = 1.0 - smoothstep(0.45, 2.0, length(fwidth(p)));
	vec3 dye = COLOR.rgb * (1.0 + grain * detail * mix(0.04, 0.13, cloth));
	ALBEDO = dye;
	METALLIC = 0.58 * smoothstep(0.6, 0.95, finish);
	ROUGHNESS = 0.24 + cloth * 0.52 + METALLIC * 0.14;
	EMISSION = dye * 0.055;
	RIM = 0.12 + 0.19 * METALLIC;
	RIM_TINT = 0.6;
}
