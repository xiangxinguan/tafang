shader_type canvas_item;
render_mode unshaded;

uniform sampler2D garden : source_color, filter_linear;
uniform int level = 1;
uniform float lift = 0.0;
uniform float road_radius = 43.0;
uniform vec2 route[64];
uniform int route_count = 0;
uniform vec2 stream[7];
uniform vec4 pond;
uniform int water_type = 0;

varying vec2 pixel;

void vertex() {
	pixel = VERTEX;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 v = b - a;
	return length(p - a - v * clamp(dot(p - a, v) / max(dot(v, v), 0.001), 0.0, 1.0));
}

// x is distance to the centerline, yz are surface coordinates along and across the route.
vec3 road_at(vec2 p) {
	vec3 near = vec3(1500.0, 0, 0);
	float start = 0.0;
	for (int i = 0; i + 1 < route_count; i++) {
		vec2 v = route[i + 1] - route[i];
		float width = length(v);
		vec2 u = v / max(width, 0.001);
		vec2 rel = p - route[i];
		float t = clamp(dot(rel, u), 0.0, width);
		float d = length(rel - u * t);
		if (d < near.x) {
			near = vec3(d, start + t, dot(rel, vec2(-u.y, u.x)));
		}
		start += width;
	}
	return near;
}

float water_edge(vec2 p) {
	if (water_type == 1 || water_type == 2) {
		float distance_to_bank = 1500.0;
		for (int i = 0; i < 6; i++) {
			distance_to_bank = min(distance_to_bank, segment(p, stream[i], stream[i+1]));
		}
		return distance_to_bank - (water_type == 1 ? 25.0 : 38.0);
	}
	vec2 r = (p - pond.xy) / pond.zw;
	return (length(r) - 1.0) * pond.w;
}

vec3 turf(vec2 p) {
	vec2 uv = p / vec2(968.0, 536.0);
	vec3 grass = texture(garden, uv).rgb;
	// Calm central grass contrasts with the warm fur, leave the framed corners saturated.
	float edge = smoothstep(.35, .66, length(uv - .5));
	float grey = dot(grass, vec3(.26,.62,.12));
	vec3 tone = vec3(grey) * vec3(.90, 1.0, 1.05);
	float softness = level == 1 ? .35 : .18;
	grass = mix(grass, tone, softness * (1.0-edge));
	float shadow = smoothstep(.54,.79,noise(p/107.0) + noise(p/27.0)*.12);
	return grass * (1.0 - edge * .10 - shadow * .075);
}

// Irregular cobbles, each with its own lit bevel and shadow.
vec3 stones(vec2 p, vec3 base, vec3 soil, float wear) {
	vec2 id = floor(p);
	float first = 4.0, second = 4.0;
	vec2 delta = vec2(0.0);
	float seed = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 tile = id + vec2(float(i), float(j));
			vec2 v = p - tile - .15 - vec2(hash(tile),hash(tile+28.0))*.7;
			float d = dot(v,v);
			if (d < first) {
				second = first;
				first = d;
				delta = v;
				seed = hash(tile+9.2);
			} else {
				second = min(second,d);
			}
		}
	}
	float border = sqrt(second) - sqrt(first);
	float bevel = 1.0-smoothstep(.04,.25,border);
	float light = clamp(-dot(delta,vec2(.22,.25)), -.19,.21);
	vec3 stone = base * (.87+.20*seed + light*bevel);
	return mix(soil,stone,smoothstep(.012,.09+wear,border));
}

vec3 water(vec2 p, vec3 background) {
	float ed = water_edge(p);
	ed += 5.8 * (noise(p / 29.0) - 0.5) + 2.0 * (noise(p / 8.0) - 0.5);
	if (ed > 17.0) {
		return background;
	}
	float grit = 0.84 + noise(p * 0.33) * 0.20 + hash(floor(p)) * 0.07;
	vec3 bank = level == 6 ? vec3(0.29, 0.36, 0.40) : vec3(0.52, 0.49, 0.32);
	float wet = 1.0 - smoothstep(5.0, 16.0, ed);
	if (level == 4) bank = vec3(.60,.39,.26);
	if (level == 5) bank = vec3(.48,.55,.49);
	if (ed > -4.0) {
		vec2 rock = p / (level == 4 ? vec2(16.0,13.0) : vec2(10.0,7.0));
		bank = stones(rock,bank*1.27,bank*.63,.08);
	}
	vec3 shade = mix(background, bank * grit, wet * 0.86);
	shade += bank * 0.15 * (1.0 - smoothstep(1.0, 4.0, abs(ed - 5.0))) * noise(p / 8.0);
	float deep = smoothstep(-1.0, water_type == 1 ? 22.0 : 37.0, -ed);
	vec3 shallows = vec3(0.41, 0.72, 0.61);
	vec3 depths = vec3(0.03, 0.51, 0.60);
	if (level == 4) {
		depths = vec3(0.015, 0.37, 0.48);
	} else if (level == 5) {
		shallows = vec3(0.45, 0.69, 0.69);
		depths = vec3(0.12, 0.45, 0.52);
	}
	if (level == 6) {
		shallows = vec3(0.29, 0.50, 0.63);
		depths = vec3(0.025, 0.18, 0.37);
	}
	float bend = noise(p / vec2(29.0, 11.0));
	float long_wave = sin(p.y * 0.30 + p.x * 0.026 + bend * 3.1);
	float lights = smoothstep(0.61, 0.88, noise(p / vec2(44.0, 9.0))) *
		smoothstep(0.67, 0.97, long_wave);
	float foam = smoothstep(1.0, 4.0, -ed) * (1.0 - smoothstep(6.0, 10.5, -ed));
	foam *= smoothstep(0.42, 0.81, noise(p / vec2(12.0, 8.0)));
	vec3 wet_surface = mix(shallows, depths, deep) * (0.87 + 0.21 * bend);
	float gravel = smoothstep(0.57, 0.84, noise(p / 5.5)) * (1.0 - deep);
	wet_surface = mix(wet_surface, bank * (0.80 + grit * 0.32), gravel * 0.46);
	float ripples = smoothstep(0.93, 1.0, long_wave) * smoothstep(0.38, 0.76, noise(p / vec2(26.0, 9.0)));
	float lace = abs(noise(p / vec2(15,9)+bend*2.0)-.51);
	wet_surface += vec3(.12,.19,.15) * (1.0-smoothstep(.01,.054,lace)) * (1.0-deep*.74);
	wet_surface += vec3(0.39, 0.52, 0.51) * (foam * 0.46 + lights * 0.38 + ripples * (0.22 - deep * 0.12));
	return mix(shade, wet_surface, 1.0 - smoothstep(-1.3, 1.4, ed));
}

vec3 pathway(vec2 p, vec3 background) {
	vec3 track = road_at(p);
	// Expand the walking surface while keeping the curb stones at their original scale.
	float d = max(0.0, track.x - (road_radius - 32.0));
	float grain = noise(p * 0.43) - 0.5;
	float edge = d + (noise(p * 0.12) - 0.5) * 5.0;
	vec3 ground = background * (0.66 + smoothstep(28.0, 42.0, edge) * 0.34);
	if (edge > 33.0) {
		return ground;
	}

	vec3 inner = vec3(0.85, 0.66, 0.41);
	vec3 curb = vec3(0.42, 0.38, 0.24);
	if (level == 2 || level == 4) {
		inner = vec3(0.79, 0.69, 0.53);
		curb = vec3(0.33, 0.38, 0.30);
	} else if (level == 3) {
		inner = vec3(0.66, 0.62, 0.57);
		curb = vec3(0.36, 0.36, 0.30);
	} else if (level == 5) {
		inner = vec3(0.55, 0.62, 0.62);
		curb = vec3(0.32, 0.39, 0.36);
	} else if (level == 6) {
		inner = vec3(0.52, 0.57, 0.72);
		curb = vec3(0.24, 0.31, 0.40);
	}

	float variation = (noise(p / 14.0) - 0.5) * 0.24 + grain * 0.13 + (hash(floor(p * 1.3)) - 0.5) * 0.059;
	vec3 center = inner * (0.96 + 0.16 * (1.0 - smoothstep(7.0, 22.0, d)) + variation);
	if (level == 2 || level == 3) {
		vec2 scale = level == 2 ? vec2(19,13) : vec2(31,21);
		vec3 rock = stones((p + grain*1.1) / scale, center*1.10, center*.61, .03);
		center = mix(center, rock, level == 3 ? .94 : .24+.65*smoothstep(.4,.72,noise(p/42.0)));
	} else if (level >= 4) {
		vec2 size = vec2(29.0, 22.0);
		if (level == 4) { size = vec2(42.0, 17.0); }
		if (level == 5) { size = vec2(25.0, 15.0); }
		if (level == 6) { size = vec2(34.0, 22.0); }
		vec2 joints = track.yz / size;
		joints.x += mod(floor(joints.y), 2.0) * 0.43;
		vec2 tile = floor(joints);
		vec2 seam = abs(fract(joints + grain * 0.043) - 0.5);
		float recess = smoothstep(0.448, 0.495, max(seam.x, seam.y));
		float bevel = (1.0 - recess) * smoothstep(0.412, 0.464, max(seam.x, seam.y));
		center *= 0.91 + hash(tile) * 0.19 - 0.29 * recess + 0.15 * bevel;
		if (level == 5) {
			float moss = recess * smoothstep(0.42, 0.72, noise(p / 13.0));
			center = mix(center, background, moss * 0.72);
		}
	} else {
		float rut = (abs(track.z) - 14.0) / 4.9;
		float tread = exp(-rut * rut);
		center *= 1.0 - tread * 0.09 + step(0.88, hash(floor(p * 0.46))) * 0.09;
	}
	float border = smoothstep(21.6, 23.9, edge);
	float joint = fract((track.y + step(0.0, track.z) * 8.0) / 19.0);
	float blocks = 0.85 + 0.25 * hash(vec2(floor(track.y / 19.0), sign(track.z)));
	blocks += 0.23 * (1.0 - smoothstep(25.3, 28.5, edge)) - 0.28 * (1.0 - smoothstep(0.045, 0.11, joint));
	vec3 dirt = mix(center, curb * (blocks + variation), border);
	if (level == 1 || level == 2 || level == 3) {
		vec3 rim = stones(p / vec2(12,8),inner*.86,curb*.88,.04);
		float brim = smoothstep(20.0,25.0,edge);
		dirt = mix(center,rim,brim*(level==1 ? .46:.95));
	} else if (level == 6) {
		float thread = 1.0-smoothstep(.3,1.2,abs(d-21.0));
		dirt = mix(dirt,vec3(1.0,.83,.49),.84*thread);
	}
	return mix(ground,dirt,1.0-smoothstep(level==1 ? 23.0:28.0,32.0,edge));
}

void fragment() {
	vec2 p = pixel;
	vec3 result = turf(p);
	if (water_type != 0) {
		result = water(p, result);
	}
	result = pathway(p, result);
	float frame = min(min(p.x, 968.0 - p.x), min(p.y, 536.0 - p.y));
	result *= 0.87 + smoothstep(0.0, 18.0, frame) * 0.13;
	COLOR = vec4(result + lift * result * (1.0 - result), 1.0);
}
