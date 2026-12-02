shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 team_color : source_color = vec3(0.16, 0.36, 0.95);

void fragment() {
	vec4 texel = texture(albedo_texture, UV);
	ALBEDO = mix(texel.rgb * team_color, texel.rgb, texel.a);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.3;
}
