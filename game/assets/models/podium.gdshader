shader_type spatial;

varying vec2 plane;

void vertex() {
	plane = VERTEX.xz;
}

void fragment() {
	float r = length(plane);
	float angle = atan(plane.y, plane.x);
	float leaf = abs(sin(angle * 16.0));
	float rim = abs(r - .845) + .048 * leaf;
	float line = min(abs(r - .767), abs(r - .918));
	float gilt = 1.0 - smoothstep(.004, .010, min(line, abs(rim - .047)));
	float shadow = smoothstep(.06, .76, length(plane * vec2(1.0, 1.73)));
	vec3 jade = mix(vec3(.045,.116,.085), vec3(.16,.35,.26), shadow);
	ALBEDO = mix(jade, vec3(.88,.56,.19), gilt);
	ROUGHNESS = .64 - .23 * gilt;
	METALLIC = .28 * gilt;
}
