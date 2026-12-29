shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool rectangular=false;
void fragment(){
	vec2 q=abs(UV*2.-1.);
	float d=rectangular ? length(max(q-vec2(.67,.73),vec2(0.)))*4.5 : length(q);
	ALBEDO=vec3(.009,.047,.044);
	ALPHA=(rectangular ? .38 : .49)*(1.-smoothstep(.23,1.,d));
}
