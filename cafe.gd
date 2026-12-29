extends Node3D

const WOOD="804126"
const GOLD="f2b854"
const INK="152939"
const WHITE="fff3d4"
const FLOOR_Y=-.82
var mats={}
var meshes={}
var font=SystemFont.new()

func node(p,pos=Vector3.ZERO):
	var n=Node3D.new()
	p.add_child(n)
	n.position=pos
	return n

func mat(col):
	if col is Material: return col
	if not mats.has(col):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(col)
		m.roughness=0.76
		mats[col]=m
	return mats[col]

func shape(p,pos,size,col,kind=0):
	var n=MeshInstance3D.new()
	if not meshes.has(kind):
		var m
		if kind==0: m=BoxMesh.new()
		if kind in [1,3,4]:
			m=SphereMesh.new()
			m.radial_segments={1:24,3:40,4:12}[kind]
			m.rings={1:14,3:24,4:7}[kind]
			m.height=1
		if kind==2 or kind==5:
			m=CylinderMesh.new()
			m.height=1
			m.radial_segments=160 if kind==5 else 48
		meshes[kind]=m
	n.mesh=meshes[kind]
	n.material_override=mat(col)
	p.add_child(n)
	n.position=pos
	n.scale=size
	if size.length()<.068 or (n.material_override is StandardMaterial3D and n.material_override.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED):
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func ball(p,pos,size,col):
	var span=size[size.max_axis_index()]
	return shape(p,pos,size,col,3 if span>.45 and span<=1. else 4 if span<.052 else 1)

func cyl(p,pos,size,col): return shape(p,pos,size,col,5 if size.x>1.0 else 2)

func limb(p,a,b,width,col):
	var n=ball(p,(a+b)*0.5,Vector3(width,a.distance_to(b)+width*0.68,width),col)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return n

func ring(p,pos,r,w,col):
	var n=MeshInstance3D.new()
	var m=TorusMesh.new()
	m.inner_radius=r-w
	m.outer_radius=r+w
	m.rings=192 if r>.5 else 64
	m.ring_segments=10
	n.mesh=m
	n.material_override=mat(col)
	p.add_child(n)
	n.position=pos
	if w<.005 or col is Material: n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func letters(p,pos,txt,h,col):
	var l=Label3D.new()
	p.add_child(l)
	l.font=font
	l.text=txt
	l.font_size=64
	l.pixel_size=h/64
	l.outline_size=0
	l.modulate=Color(col)
	l.position=pos
	l.double_sided=false
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return l

func contact(parent,at,diameter,rectangular=false):
	var shadow=MeshInstance3D.new()
	var key="card_shadow" if rectangular else "round_shadow"
	if not meshes.has(key):
		var quad=QuadMesh.new()
		quad.size=Vector2.ONE
		var m=ShaderMaterial.new()
		m.shader=preload("res://sombra.gdshader")
		m.set_shader_parameter("rectangular",rectangular)
		quad.material=m
		meshes[key]=quad
	shadow.mesh=meshes[key]
	parent.add_child(shadow)
	shadow.position=at
	shadow.scale=Vector3(diameter,diameter*1.36 if rectangular else diameter,1)
	if not rectangular: shadow.rotation.x=-PI/2
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shadow

func fibres():
	var im=Image.create(256,256,false,Image.FORMAT_L8)
	var rng=RandomNumberGenerator.new()
	rng.seed=1804
	for y in 256:
		for x in 256:
			var value=rng.randf()
			im.set_pixel(x,y,Color(value,value,value))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func tile():
	var m=StandardMaterial3D.new()
	m.albedo_texture=preload("res://baralho.gd").texture("res://azulejo.png")
	m.uv1_scale=Vector3(29,6,1)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_color=Color("cfccbc")
	return m

func cafe():
	font.font_names=["Georgia","Segoe UI Symbol","DejaVu Serif"]
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("91d3e2")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff1e2")
	env.ambient_light_energy=.57
	env.fog_enabled=true
	env.fog_light_color=Color("e7aa7a")
	env.fog_light_energy=.67
	env.fog_density=.014
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-46,-32,0)
	sun.light_energy=.315
	sun.light_color=Color("ffebce")
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=8.5
	sun.shadow_opacity=.57
	sun.shadow_blur=1.6
	var fill=DirectionalLight3D.new()
	add_child(fill)
	fill.rotation_degrees=Vector3(-24,136,0)
	fill.light_energy=.17
	fill.light_color=Color("ffe0b5")
	var m=tile()
	var grain=fibres()
	var plaster=ShaderMaterial.new()
	plaster.shader=preload("res://reboco.gdshader")
	plaster.set_shader_parameter("fibres",grain)
	var cloth=ShaderMaterial.new()
	cloth.shader=preload("res://pano.gdshader")
	cloth.set_shader_parameter("fibres",grain)
	shape(self,Vector3(0,FLOOR_Y-.05,0),Vector3(9,.1,14),"8b5236")
	var bottles={}
	for i in 4:
		var wall=node(self)
		wall.rotation.y=i*PI/2
		if i==0: wall.position.z=-2.3
		if i%2: wall.scale.x=1.35; wall.position.z=-1.15
		shape(wall,Vector3(0,.05,-4),Vector3(8,1.7,.1),m)
		shape(wall,Vector3(0,2.1,-4),Vector3(8,2.5,.1),plaster)
		shape(wall,Vector3(0,.9,-3.91),Vector3(8,.095,.15),WOOD)
		if i%2: continue
		for j in [-1,1]:
			var shelf=node(wall,Vector3(j*2.52,0,-3.75))
			shape(shelf,Vector3(0,1.49,0),Vector3(2.12,1.07,.1),"4d2a22")
			for side in [-1,1]:
				shape(shelf,Vector3(side*1.04,1.53,.1),Vector3(.09,1.1,.3),"713421")
			shape(shelf,Vector3(0,2.063,.1),Vector3(2.25,.075,.36),WOOD)
			for k in 2:
				var y=1.03+k*.5
				shape(shelf,Vector3(0,y,.07),Vector3(2.2,.06,.36),WOOD)
				for b in 9:
					var x=(b-4)*.21
					var co=["20544b","963e22","523047"][(b+k)%3]
					var bottle=node(shelf,Vector3(x,y+.03,.12))
					bottle.scale.y=[1.,.84,.85,1.07][(b+k*2)%4]
					if bottles.has(co):
						bottle.add_child(bottles[co].duplicate())
					else:
						bottles[co]=profile(bottle,[Vector2(.058,0),Vector2(.058,.209),Vector2(.052,.238),Vector2(.026,.27),Vector2(.026,.375),Vector2(0,.375)],co)
					cyl(bottle,Vector3(0,.37,0),Vector3(.062,.04,.062),"bd823e")
					cyl(bottle,Vector3(0,.125,0),Vector3(.119,.09,.119),WHITE if b%2 else GOLD)
		shape(wall,Vector3(0,1.86,-3.84),Vector3(2.57,.82,.16),WOOD)
		shape(wall,Vector3(0,1.86,-3.74),Vector3(2.44,.69,.06),INK)
		letters(wall,Vector3(0,1.93,-3.69),"Sueca 3D",.27,WHITE)
		letters(wall,Vector3(0,1.68,-3.69),"✦   ✦   ✦",.095,GOLD)
	shape(self,Vector3(0,3.35,0),Vector3(8,.12,14),WOOD).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-2,0,2]:
		cyl(self,Vector3(x,2.7,-2),Vector3(.025,1.2,.025),INK)
		ball(self,Vector3(x,2.11,-2),Vector3(.63,.39,.63),"216858")
		cyl(self,Vector3(x,2,-2),Vector3(.58,.065,.58),GOLD)
		var lamp=OmniLight3D.new()
		add_child(lamp)
		lamp.position=Vector3(x,1.86,-2)
		lamp.light_color=Color("ffba62")
		lamp.light_energy=.43
		lamp.omni_range=3.5
	cyl(self,Vector3(0,-.105,0),Vector3(2.75,.17,2.75),WOOD)
	shape(self,Vector3(0,-.031,0),Vector3(2.57,.062,2.57),cloth,5)
	ring(self,Vector3(0,-.037,0),1.32,.055,"88472a")
	ring(self,Vector3(0,.006,0),1.286,.006,"d79a52")
func bone(n,a,b,w):
	n.position=(a+b)*.5
	n.scale=Vector3(w,a.distance_to(b)+w*.67,w)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())


# Revolve the profile of the cup around its vertical axis.
func profile(parent,points,shade,start=0.0,span=TAU):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a=start+span*i/48
		var b=start+span*(i+1)/48
		var u=Vector3(cos(a),0,sin(a))
		var v=Vector3(cos(b),0,sin(b))
		for j in range(1,points.size()):
			var r=points[j-1]
			var s=points[j]
			var quad=[u*r.x+Vector3.UP*r.y,v*r.x+Vector3.UP*r.y,v*s.x+Vector3.UP*s.y,u*s.x+Vector3.UP*s.y]
			for k in [0,1,2,0,2,3]: surface.add_vertex(quad[k])
	surface.generate_normals()
	var mesh=MeshInstance3D.new()
	mesh.mesh=surface.commit()
	var material=mat(shade).duplicate()
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=material
	parent.add_child(mesh)
	return mesh

