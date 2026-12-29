shader_type spatial;
render_mode specular_disabled;
varying vec2 cloth;
uniform sampler2D fibres : filter_linear_mipmap_anisotropic, repeat_enable;

void vertex(){
	cloth=VERTEX.xz*2.;
}

float line(float d,float w,float aa){
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}

void fragment(){
	vec2 p=cloth;
	float r=length(p);
	float aa=max(.00025,.65*fwidth(r));
	float a=atan(p.y,p.x);
	float light=1.-smoothstep(.2,1.05,r);
	vec3 felt=mix(vec3(.019,.249,.202),vec3(.039,.409,.298),light);
	vec3 brass=vec3(.89,.67,.308);
	// Fine baize nap, with a prefiltered repeat texture so that it stays put.
	felt*=.92+.16*texture(fibres,p*3.1).r;
	float border=line(r-.931,.0025,aa)+line(r-.916,.00095,aa);
	float inner=line(r-.479,.00175,aa);
	vec2 leaf=vec2((r-.891)*1.25,sin(a*8.)*.078);
	float diamonds=1.-smoothstep(.012-aa,.012+aa,abs(leaf.x)+abs(leaf.y));
	vec3 result=mix(felt,brass,clamp(border+inner*.72+diamonds*.88,0.,1.));
	ALBEDO=result;
}
