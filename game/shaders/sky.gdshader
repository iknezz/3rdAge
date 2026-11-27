shader_type sky;

uniform vec3 top_color : source_color = vec3(0.35, 0.52, 0.78);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.78, 0.82);
uniform vec3 ground_color : source_color = vec3(0.32, 0.33, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 moon_color : source_color = vec3(0.75, 0.8, 0.95);
uniform vec3 sun_direction = vec3(0.0, 0.7, 0.7);
uniform vec3 moon_direction = vec3(0.0, -0.7, -0.7);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.3;
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float cloud_darkness : hint_range(0.0, 1.0) = 0.0;
uniform float star_strength : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_speed = 0.006;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float hash_stable(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), u.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 5; i++) {
		total += noise(p) * amplitude;
		p *= 2.03;
		amplitude *= 0.5;
	}
	return total;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = dir.y;
	vec3 color = mix(horizon_color, top_color, smoothstep(0.0, 0.6, up));
	color = mix(color, ground_color, smoothstep(0.0, -0.15, up));
	vec3 sun = normalize(sun_direction);
	float sun_dot = max(dot(dir, sun), 0.0);
	color += sun_color * pow(sun_dot, 900.0) * 6.0 * step(-0.05, sun.y);
	color += sun_color * pow(sun_dot, 12.0) * 0.25 * clamp(sun.y + 0.2, 0.0, 1.0);
	vec3 moon = normalize(moon_direction);
	float moon_dot = max(dot(dir, moon), 0.0);
	color += moon_color * smoothstep(0.9994, 0.9997, moon_dot) * step(0.0, moon.y) * 1.2;
	if (up > 0.0 && star_strength > 0.001) {
		vec2 grid = dir.xz / (up + 0.35) * 140.0;
		vec2 cell = floor(grid);
		if (hash_stable(cell) > 0.987) {
			vec2 spot = 0.2 + 0.6 * vec2(hash_stable(cell + 17.0), hash_stable(cell + 41.0));
			float pixel = max(fwidth(grid.x), fwidth(grid.y));
			float radius = pixel * mix(0.8, 1.5, hash_stable(cell + 5.0));
			float dot_shape = 1.0 - smoothstep(radius * 0.35, radius, length(fract(grid) - spot));
			float brightness = mix(0.35, 1.0, hash_stable(cell + 7.0));
			float twinkle = 0.85 + 0.15 * sin(TIME * (1.0 + 2.5 * hash_stable(cell + 11.0)) + 6.28 * hash_stable(cell + 13.0));
			color += vec3(dot_shape * brightness * twinkle) * star_strength * smoothstep(0.0, 0.2, up);
		}
	}
	if (up > 0.01) {
		vec2 plane = dir.xz / (up + 0.08) * 1.4 + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float density = fbm(plane);
		float cover = smoothstep(1.0 - cloud_coverage, 1.05 - cloud_coverage * 0.6, density);
		vec3 lit = cloud_color * mix(1.0, 0.35, cloud_darkness) * (0.85 + 0.15 * fbm(plane * 2.0 + 3.0));
		color = mix(color, lit, cover * smoothstep(0.01, 0.15, up));
	}
	COLOR = color;
}
