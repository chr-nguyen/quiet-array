shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool computer = false;

// Original tiny software/game displays, rasterized in screen UV space.
void fragment() {
	vec2 p = floor(UV * vec2(160.0,120.0));
	vec3 color = vec3(0.025,0.075,0.085);
	if (computer) {
		if (p.y < 10.0) color = vec3(0.14,0.40,0.35);
		float row = floor((p.y-17.0)/7.0);
		float col = floor((p.x-10.0)/4.0);
		float line_length = 10.0+mod(row*13.0,23.0);
		bool text = p.y>17.0 && p.y<100.0 && p.x>10.0 && col<line_length && mod(p.x,4.0)<2.0 && mod(p.y-17.0,7.0)<4.0;
		if (text) color = mod(row,4.0)<1.0 ? vec3(0.83,0.65,0.34) : vec3(0.42,0.79,0.62);
		if (p.y>105.0 && p.y<111.0 && p.x>12.0 && p.x<16.0 && sin(TIME*2.0)>0.0) color=vec3(0.65,0.9,0.65);
	} else {
		color = mix(vec3(0.04,0.07,0.20),vec3(0.35,0.29,0.48),UV.y);
		if (distance(p,vec2(122.0,25.0))<12.0) color=vec3(0.90,0.79,0.48);
		float mountain = 70.0-abs(mod(p.x,58.0)-29.0)*0.65;
		if(p.y>mountain) color=vec3(0.12,0.27,0.32);
		if(p.y>86.0) color=vec3(0.18,0.34,0.28);
		if(p.y>96.0) color=vec3(0.09,0.18,0.22);
		if(p.y>89.0 && p.y<94.0) color=vec3(0.53,0.52,0.31);
		float actor = 64.0+floor(sin(TIME*0.5)*8.0);
		if(abs(p.x-actor)<3.0 && p.y>75.0 && p.y<88.0) color=vec3(0.84,0.44,0.26);
		if(abs(p.x-actor)<2.0 && p.y>71.0 && p.y<76.0) color=vec3(0.92,0.77,0.56);
		if(p.y<6.0 && p.x<42.0 && mod(p.x,7.0)<4.0) color=vec3(0.89,0.70,0.43);
	}
	float scanline = mod(p.y,2.0)<1.0 ? 0.83 : 1.0;
	float edge = 1.0-0.30*pow(length((UV-0.5)*1.5),2.0);
	ALBEDO = color*scanline*edge;
}
