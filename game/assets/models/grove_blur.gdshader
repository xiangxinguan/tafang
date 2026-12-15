shader_type canvas_item;
uniform sampler2D backdrop : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	vec3 color = textureLod(backdrop, SCREEN_UV, 3.2).rgb;
	float halo = 1.0 - smoothstep(0.08, 0.72, length(UV - vec2(0.5, 0.48)));
	COLOR = vec4(mix(color * 0.76, vec3(0.9, 0.96, 0.72), halo * 0.48), 1.0);
}
