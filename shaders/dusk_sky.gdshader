shader_type sky;
uniform vec3 zenith : source_color = vec3(0.065,0.075,0.13);
uniform vec3 horizon : source_color = vec3(0.34,0.22,0.29);
uniform vec3 afterglow : source_color = vec3(0.48,0.28,0.22);
void sky() {
	float y = max(EYEDIR.y, 0.0);
	float glow = pow(max(dot(normalize(vec3(EYEDIR.x,0.0,EYEDIR.z)),normalize(vec3(-0.7,0.0,0.4))),0.0),6.0);
	vec3 lower = mix(horizon,afterglow,glow*exp(-y*12.0));
	vec3 color = mix(lower,zenith,smoothstep(0.0,0.52,y));
	float bands = sin(EYEDIR.y*63.0+sin(EYEDIR.x*8.0)*0.9+EYEDIR.z*4.0);
	color *= 1.0 - smoothstep(0.2,0.8,bands)*0.12*exp(-y*5.0);
	COLOR = mix(vec3(0.10,0.11,0.14),color,smoothstep(-0.12,0.0,EYEDIR.y));
}
