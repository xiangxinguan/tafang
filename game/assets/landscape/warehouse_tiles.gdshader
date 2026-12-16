shader_type canvas_item;

uniform vec4 glaze : source_color;
uniform vec2 roof_band;

void fragment() {
	// Keep the highlights, grooves and weathering of each tier's original tiles.
	if (TEXTURE_PIXEL_SIZE.x < 0.001 && UV.y > roof_band.x && UV.y < roof_band.y) {
		float value = dot(COLOR.rgb, vec3(0.32, 0.56, 0.12));
		vec3 ceramic = glaze.rgb * (value * 1.56);
		ceramic += vec3(smoothstep(0.55, 0.95, value)) * 0.28;
		float edge = min(UV.y - roof_band.x, roof_band.y - UV.y);
		COLOR.rgb = mix(COLOR.rgb, ceramic, 0.83 * smoothstep(0.0, 0.025, edge));
	}
}
