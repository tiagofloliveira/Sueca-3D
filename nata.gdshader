shader_type spatial;
render_mode specular_disabled;

// The custard is one matte surface with a few flat, rounded caramel marks.
uniform vec4 cream : source_color = vec4(.99, .636, .265, 1.);
uniform vec4 honey : source_color = vec4(.70, .31, .06, 1.);
uniform vec4 toasted : source_color = vec4(.36, .14, .047, 1.);
varying vec2 p;
void vertex() {
	p=VERTEX.xz/.084;
}
float oval(vec2 pos, vec2 center, vec2 radius, float angle) {
	float c=cos(angle), s=sin(angle);
	vec2 local=mat2(vec2(c,s),vec2(-s,c))*(pos-center);
	return length(local/radius);
}
void fragment() {
	vec2 v=p;
	v.y+=.062*sin(6.5*v.x+1.6*v.y);
	v.x+=.04*cos(9.*v.y+3.*v.x);
	float d=oval(v,vec2(-.21,-.51),vec2(.375,.164),-.14);
	d=min(d,oval(v,vec2(.49,-.18),vec2(.144,.27),-.42));
	d=min(d,oval(v,vec2(.37,-.31),vec2(.15,.16),.14));
	d=min(d,oval(v,vec2(-.59,.08),vec2(.122,.16),.10));
	d=min(d,oval(v,vec2(-.25,.405),vec2(.34,.155),-.32));
	d=min(d,oval(v,vec2(.18,.54),vec2(.16,.092),.14));
	d=min(d,oval(v,vec2(.023,-.05),vec2(.107,.074),.30));
	float aa=clamp(fwidth(d),.015,.17);
	vec3 base=cream.rgb*(1.-.11*smoothstep(.82,1.,length(p)));
	vec3 col=mix(base,honey.rgb,1.-smoothstep(1.-aa,1.+aa,d));
	ALBEDO=mix(col,toasted.rgb,1.-smoothstep(.72-aa,.72+aa,d));
}
