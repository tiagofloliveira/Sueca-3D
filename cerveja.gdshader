shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
	float a=abs(dot(NORMAL,VIEW));
	float gold=clamp(.05+.56*a+.28*sin(local.y*12.),0.,1.);
	vec3 amber=mix(vec3(.67,.19,.015),vec3(1.,.78,.105),gold);
	vec2 uv=vec2(atan(local.z,local.x)*4.77465,local.y*41.);
	float column=floor(uv.x);
	uv.y-=TIME*(.6+.7*fract(sin(column*16.)*375.));
	uv.y+=sin(column*21.)*3.;
	vec2 point=fract(uv)-.5;
	float aa=clamp(fwidth(uv.y)*.55,.022,.28);
	float bubble=1.-smoothstep(.084-aa,.084+aa,length(point*vec2(.7,1.5)));
	float shine=exp(-pow(abs(a-.56)*10.,2.));
	ALBEDO=amber+vec3(.31,.24,.14)*bubble+vec3(.14,.11,.08)*shine;
}
