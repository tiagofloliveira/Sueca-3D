extends "res://pessoas.gd"

const REST_YAW=-PI/2
var cigarette
var ember
var haze
var breath
var smoulder=0
var ash=[]

func glass_material(color,opacity):
	var material=StandardMaterial3D.new()
	material.albedo_color=Color(color)
	material.albedo_color.a=opacity
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.roughness=.13
	material.metallic=.24
	return material

func glass_wall(parent,section,material):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 144:
		var pair=[]
		for j in 2:
			var angle=(i+j)*TAU/144
			var notch=absf(sin(angle*2))
			var dip=.033*sqrt(maxf(0,1.0-pow(notch/.227,2)))
			var profile_points=[]
			for point in section:
				profile_points.append(Vector3(cos(angle)*point.x,point.y-point.z*dip,sin(angle)*point.x))
			pair.append(profile_points)
		for j in range(1,section.size()):
			var vertices=[pair[0][j-1],pair[1][j-1],pair[1][j],pair[0][j]]
			for k in [0,1,2,0,2,3]: surface.add_vertex(vertices[k])
	surface.generate_normals()
	var wall=MeshInstance3D.new()
	wall.mesh=surface.commit()
	wall.material_override=material
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wall)

func ashtray(pos):
	var base=node(self,pos)
	var glass=glass_material("b8dde2",.31)
	var edge=glass_material("e3faff",.83)
	var dark=glass_material("455d66",.68)
	cyl(base,Vector3(0,.014,0),Vector3(.347,.024,.347),glass).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for h in [.007,.026]:
		ring(base,Vector3.UP*h,.17,.0045,edge)
		ring(base,Vector3.UP*h,.156,.003,dark)
	glass_wall(base,[Vector3(.17,.007,0),Vector3(.178,.033,0),Vector3(.178,.084,1),Vector3(.174,.095,1),Vector3(.154,.094,1),Vector3(.15,.083,1),Vector3(.147,.028,0),Vector3(.135,.021,0)],glass)
	glass_wall(base,[Vector3(.178,.086,1),Vector3(.174,.095,1),Vector3(.169,.096,1)],edge)
	glass_wall(base,[Vector3(.169,.096,1),Vector3(.154,.094,1)],dark)
	glass_wall(base,[Vector3(.154,.094,1),Vector3(.15,.086,1)],edge)
	return base

func plume(amount,duration,width):
	var particles=CPUParticles3D.new()
	add_child(particles)
	particles.amount=amount
	particles.lifetime=duration
	particles.local_coords=false
	particles.direction=Vector3.UP
	particles.spread=5
	particles.gravity=Vector3(.013,.029,0)
	particles.initial_velocity_min=.105
	particles.initial_velocity_max=.167
	particles.scale_amount_min=.65
	particles.scale_amount_max=1.28
	var ramp=Gradient.new()
	ramp.set_color(0,Color(1,1,1,.0))
	ramp.set_color(1,Color(1,1,1,0))
	ramp.add_point(.16,Color(.89,.94,1,.134))
	ramp.add_point(.48,Color(.8,.87,.94,.062))
	particles.color_ramp=ramp
	var curve=Curve.new()
	curve.add_point(Vector2(0,.11))
	curve.add_point(Vector2(1,1))
	particles.scale_amount_curve=curve
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE*width
	particles.mesh=quad
	var material=StandardMaterial3D.new()
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo=true
	var tex=GradientTexture2D.new()
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1,.5)
	var gradient=Gradient.new()
	gradient.set_color(0,Color.WHITE)
	gradient.set_color(1,Color(1,1,1,0))
	tex.gradient=gradient
	material.albedo_texture=tex
	particles.material_override=material
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.emitting=false
	return particles

func cigarette_place(pos,yaw,dust):
	var base=ashtray(pos)
	base.scale=Vector3.ONE*.74
	base.rotation.y=yaw
	for i in 18:
		var grain=ball(base,Vector3(.041*sin(i*3.1),.029,.056+.044*cos(i*4.7)),Vector3(.012,.006,.009),"766d63")
		grain.hide()
		dust.append(grain)
	return base.to_global(Vector3(0,.073,.12))

func smoking_setup(pos,selected):
	var rest=cigarette_place(pos,REST_YAW,ash) if selected else pos
	cigarette=node(self,rest)
	cigarette.rotation.y=REST_YAW
	for part in [[-.03,.172,"f6eee0"],[.086,.06,"d5994c"],[.06,.005,"fff1be"],[-.118,.012,"827b74"]]:
		cyl(cigarette,Vector3(0,0,part[0]),Vector3(.0216 if part[0]==.06 else .021,part[1],.0216 if part[0]==.06 else .021),part[2]).rotation.x=PI*.5
	ember=ball(cigarette,Vector3(0,0,-.125),Vector3(.021,.022,.013),"fa5520")
	ember.material_override=ember.material_override.duplicate()
	ember.material_override.emission_enabled=true
	ember.material_override.emission=Color("ff4d12")
	haze=plume(48,1.55,.081)
	haze.global_position=ember.global_position
	haze.preprocess=haze.lifetime
	haze.emitting=true
	breath=plume(39,1.37,.196)
	breath.one_shot=true
	breath.explosiveness=.66
	breath.direction=Vector3(.36,.34,-1)
	breath.initial_velocity_min=.39
	breath.initial_velocity_max=.62
	breath.spread=18

func draw_smoke(camera,hand,time,rest):
	var lift=smoothstep(.35,1.25,time)
	var grip=smoothstep(0,.35,time)
	var point=camera.to_global(Vector3(-.037,-.107,-.293))
	cigarette.position=rest.lerp(point,lift)+Vector3.UP*.135*sin(PI*lift)
	var at_lips=camera.global_basis*Basis.from_euler(Vector3(-.12,.72,.08))
	cigarette.quaternion=Quaternion(Vector3.UP,REST_YAW).slerp(at_lips.get_rotation_quaternion(),lift)
	var wrist=cigarette.to_global(Vector3(.054,.003,.035))
	hand.position=hand.position.lerp(camera.to_local(wrist),grip)
	ember.material_override.emission_energy_multiplier=.3+smoothstep(.97,1.34,time)*2.7

func smoke_update():
	haze.global_position=ember.global_position



