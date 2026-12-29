shader_type spatial;
render_mode specular_disabled;
uniform sampler2D fibres : filter_linear_mipmap,repeat_enable;
void fragment(){
	vec2 point=UV*vec2(3.2,1.);
	float n=texture(fibres,point*.072).r*.52+
	        texture(fibres,point*.19).r*.27+
	        texture(fibres,point*1.35).r*.21;
	float pool=sin(point.x*3.93+1.57);
	float height=smoothstep(.15,.55,point.y)*(1.-smoothstep(.85,1.,point.y));
	ALBEDO=mix(vec3(.563,.265,.17),vec3(.895,.659,.433),.23+.46*height+.21*pool*pool);
	ALBEDO*=.917+.156*n;
}
