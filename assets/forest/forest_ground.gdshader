shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 soil_dark : source_color = vec4(0.105, 0.085, 0.055, 1.0);
uniform vec4 soil_light : source_color = vec4(0.24, 0.19, 0.12, 1.0);
uniform vec4 moss_color : source_color = vec4(0.12, 0.23, 0.075, 1.0);
uniform vec4 stone_color : source_color = vec4(0.30, 0.29, 0.24, 1.0);
uniform float detail_scale = 42.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * detail_scale;
	float broad = noise(p * 0.22);
	float detail = noise(p * 1.15);
	float blend_noise = broad * 0.68 + detail * 0.32;
	float moss = smoothstep(0.48, 0.76, broad * 0.72 + detail * 0.28);
	float stone = smoothstep(0.73, 0.91, detail);
	vec3 base = mix(soil_dark.rgb, soil_light.rgb, blend_noise);
	base = mix(base, moss_color.rgb, moss * 0.34);
	base = mix(base, stone_color.rgb, stone * 0.20);
	base += (detail - 0.5) * 0.025;
	ALBEDO = base;
	ROUGHNESS = 0.96;
}
