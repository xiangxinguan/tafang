shader_type canvas_item;

uniform float lift;
uniform bool moon;

void fragment() {
	vec3 tint = COLOR.rgb;
	vec2 p = UV;
	float x = p.x - p.y * .37;
	float streaks = .50 + .30 * cos(x * 25.0) + .20 * sin(x * 63.0);
	float glow = exp(-7.0 * distance(p, vec2(.26, .03)));
	float rays = (streaks * .115 + glow * .26) * (1.0 - p.y);
	vec3 light = moon ? vec3(.48, .75, 1.0) : vec3(1.0, .90, .48);
	vec3 bright = tint + lift * tint * (1.0 - tint);
	COLOR.rgb = bright + rays * light * (1.0 - bright);
}
