shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform sampler2DArray normal_frames : hint_normal, filter_linear_mipmap, repeat_enable;
uniform int frame_count = 1;
uniform float frame_rate = 8.0;
uniform float tile = 14.0;
uniform vec4 deep_color : source_color = vec4(0.10, 0.20, 0.26, 0.82);
uniform bool vertex_tint = false;

varying vec3 world_position;
varying vec4 tint;
uniform sampler2D fog_map : filter_linear;
uniform vec4 fog_rect = vec4(-128.0, -128.0, 256.0, 256.0);
uniform float fog_enabled = 0.0;
uniform float fog_explored = 0.45;

float fog_shade(vec3 wp) {
	vec2 uv = (wp.xz - fog_rect.xy) / fog_rect.zw;
	vec2 seen = texture(fog_map, uv).rg;
	return mix(1.0, mix(seen.g * fog_explored, 1.0, seen.r), fog_enabled);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = COLOR;
}

void fragment() {
	vec2 uv = world_position.xz / tile;
	float frame = floor(mod(TIME * frame_rate, float(frame_count)));
	NORMAL_MAP = texture(normal_frames, vec3(uv, frame)).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	ALBEDO = vertex_tint ? mix(deep_color.rgb, tint.rgb, 0.7) : deep_color.rgb;
	ALPHA = vertex_tint ? clamp(tint.a, 0.55, 0.92) : deep_color.a;
	ROUGHNESS = 0.08;
	float shade = fog_shade(world_position);
	ALBEDO *= shade;
	ALPHA = mix(ALPHA, 1.0, (1.0 - shade) * fog_enabled);
	SPECULAR = 0.7 * shade;
}
