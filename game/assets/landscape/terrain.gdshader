shader_type canvas_item;
render_mode unshaded;

uniform sampler2D ground_atlas : source_color, filter_linear_mipmap;
uniform int level = 1;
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
	float k = float(level - 1);
	vec2 tile = vec2(mod(k, 3.0), floor(k / 3.0));
	// Mirror each material tile at its edges to retain fine texture without hard seams.
	vec2 drift = vec2(noise(p / 108.0 + k * 4.0), noise(p / 99.0 + k * 6.0 + 9.0)) - 0.5;
	vec2 ratio = 1.0 - abs(mod((p + drift * 30.0) / 282.0 + vec2(0.38, 0.19), 2.0) - 1.0);
	vec3 grass = texture(ground_atlas, (tile + 0.023 + ratio * 0.954) / vec2(3, 2)).rgb;
	float broad = noise(p / 157.0 + k * 3.7);
	float mottles = noise(p / 32.0 + vec2(12.0, k * 4.7));
	float patches = smoothstep(0.36, 0.72, broad * 0.68 + mottles * 0.32);
	vec2 off = (p - vec2(464, 255)) / vec2(575, 340);
	float vignette = smoothstep(0.46, 1.19, length(off));
	vec3 shade = vec3(0.12, 0.24, 0.18);
	vec3 sun = vec3(0.51, 0.51, 0.25);
	if (level == 1) {
		shade = vec3(0.22, 0.36, 0.19);
		sun = vec3(0.76, 0.67, 0.31);
	} else if (level == 2) {
		shade = vec3(0.13, 0.33, 0.29);
		sun = vec3(0.43, 0.63, 0.38);
	} else if (level == 3) {
		shade = vec3(0.25, 0.30, 0.23);
		sun = vec3(0.63, 0.57, 0.37);
	} else if (level == 4) {
		shade = vec3(0.09, 0.28, 0.25);
		sun = vec3(0.37, 0.52, 0.27);
		float ravine = 1.0 - smoothstep(0.0, 110.0, water_edge(p));
		vignette = max(vignette, ravine * 0.72);
	} else if (level == 5) {
		shade = vec3(0.30, 0.44, 0.42);
		sun = vec3(0.63, 0.72, 0.58);
		float mist = exp(-pow((p.y - 64.0 - 0.16 * p.x) / 88.0, 2.0));
		patches = mix(patches, 0.83, mist * 0.50);
	} else if (level == 6) {
		shade = vec3(0.09, 0.16, 0.25);
		sun = vec3(0.36, 0.47, 0.61);
		vec2 moon = (p - vec2(335, 224)) / vec2(335.0, 235.0);
		patches = mix(patches, 0.88, exp(-dot(moon, moon)) * 0.69);
	}
	vec3 palette = mix(shade, sun, patches * (1.0 - vignette * 0.48));
	float grit = hash(floor(p * 1.55)) - 0.5;
	return mix(palette, grass, 0.55 + mottles * 0.16) * (0.90 + patches * 0.17 - vignette * 0.13) + grit * 0.023;
}

vec3 water(vec2 p, vec3 background) {
	float ed = water_edge(p);
	ed += 5.8 * (noise(p / 29.0) - 0.5) + 2.0 * (noise(p / 8.0) - 0.5);
	if (ed > 17.0) {
		return background;
	}
	float grit = 0.84 + noise(p * 0.33) * 0.20 + hash(floor(p)) * 0.07;
	vec3 bank = level == 6 ? vec3(0.29, 0.36, 0.40) : vec3(0.52, 0.49, 0.32);
	float wet = 1.0 - smoothstep(1.0, 13.0, ed);
	vec3 shade = mix(background, bank * grit, wet * 0.86);
	shade += bank * 0.15 * (1.0 - smoothstep(1.0, 4.0, abs(ed - 5.0))) * noise(p / 8.0);
	float deep = smoothstep(-1.0, water_type == 1 ? 22.0 : 37.0, -ed);
	vec3 shallows = vec3(0.41, 0.72, 0.61);
	vec3 depths = vec3(0.07, 0.37, 0.43);
	if (level == 4) {
		depths = vec3(0.06, 0.31, 0.38);
	} else if (level == 5) {
		shallows = vec3(0.45, 0.69, 0.69);
		depths = vec3(0.15, 0.38, 0.46);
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
	wet_surface += vec3(0.39, 0.52, 0.51) * (foam * 0.46 + lights * 0.38 + ripples * (0.22 - deep * 0.12));
	return mix(shade, wet_surface, 1.0 - smoothstep(-1.3, 1.4, ed));
}

vec3 pathway(vec2 p, vec3 background) {
	vec3 track = road_at(p);
	float d = track.x;
	float grain = noise(p * 0.43) - 0.5;
	float edge = d + (noise(p * 0.12) - 0.5) * 5.0;
	vec3 ground = background * (0.66 + smoothstep(28.0, 42.0, edge) * 0.34);
	if (edge > 33.0) {
		return ground;
	}

	vec3 inner = vec3(0.70, 0.56, 0.38);
	vec3 curb = vec3(0.42, 0.38, 0.24);
	if (level == 2 || level == 4) {
		inner = vec3(0.60, 0.54, 0.39);
		curb = vec3(0.33, 0.38, 0.30);
	} else if (level == 3) {
		inner = vec3(0.61, 0.58, 0.48);
		curb = vec3(0.36, 0.36, 0.30);
	} else if (level == 5) {
		inner = vec3(0.57, 0.61, 0.54);
		curb = vec3(0.32, 0.39, 0.36);
	} else if (level == 6) {
		inner = vec3(0.43, 0.48, 0.54);
		curb = vec3(0.24, 0.31, 0.40);
	}

	float variation = (noise(p / 14.0) - 0.5) * 0.24 + grain * 0.13 + (hash(floor(p * 1.3)) - 0.5) * 0.059;
	vec3 center = inner * (0.96 + 0.16 * (1.0 - smoothstep(7.0, 22.0, d)) + variation);
	if (level >= 3) {
		vec2 size = vec2(29.0, 22.0);
		if (level == 3) { size = vec2(36.0, 22.0); }
		if (level == 5) { size = vec2(25.0, 15.0); }
		if (level == 6) { size = vec2(34.0, 22.0); }
		vec2 joints = track.yz / size;
		joints.x += mod(floor(joints.y), 2.0) * 0.43;
		vec2 tile = floor(joints);
		vec2 seam = abs(fract(joints + grain * 0.043) - 0.5);
		float recess = smoothstep(0.448, 0.495, max(seam.x, seam.y));
		float bevel = (1.0 - recess) * smoothstep(0.412, 0.464, max(seam.x, seam.y));
		center *= 0.91 + hash(tile) * 0.19 - 0.29 * recess + 0.15 * bevel;
		if (level == 5 || level == 3) {
			float moss = recess * smoothstep(0.42, 0.72, noise(p / 13.0));
			center = mix(center, background, moss * 0.72);
		}
	} else {
		float tread = exp(-pow((abs(track.z) - 9.0) / 4.9, 2.0));
		center *= 1.0 - tread * 0.09 + step(0.88, hash(floor(p * 0.46))) * 0.09;
	}
	float border = smoothstep(21.6, 23.9, edge);
	float joint = fract((track.y + step(0.0, track.z) * 8.0) / 19.0);
	float blocks = 0.85 + 0.25 * hash(vec2(floor(track.y / 19.0), sign(track.z)));
	blocks += 0.23 * (1.0 - smoothstep(25.3, 28.5, edge)) - 0.28 * (1.0 - smoothstep(0.045, 0.11, joint));
	vec3 dirt = mix(center, curb * (blocks + variation), border);
	return mix(ground, dirt, 1.0 - smoothstep(29.0, 32.0, edge));
}

void fragment() {
	vec2 p = pixel;
	vec3 result = turf(p);
	if (water_type != 0) {
		result = water(p, result);
	}
	result = pathway(p, result);
	float frame = min(min(p.x, 968.0 - p.x), min(p.y, 536.0 - p.y));
	result *= 0.72 + smoothstep(0.0, 16.0, frame) * 0.28;
	COLOR = vec4(result, 1.0);
}
