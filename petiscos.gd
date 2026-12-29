extends RefCounted

const SALT=Vector3(-.156,0,.084)

static func clear_glass(tint,opacity):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mat.albedo_color.a=opacity
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness=.15
	return mat

# Follow the glass between the edges of the seal, too. A single triangle
# fan stretches the letters when the glass tilts close to the camera.
static func seal_point(surface,u,v):
	var p=Vector2(u*cos(v),sin(v))
	var height=.179+p.y*.037
	var radius=.047+.014*(height-.096)/.148+.0008
	var angle=p.x*.704
	surface.set_uv(Vector2(.5+.5*p.x,.5-.5*p.y))
	surface.add_vertex(Vector3(sin(angle)*radius,height,cos(angle)*radius))

static func seal(root):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 28:
		var v0=(row/28.-.5)*PI
		var v1=((row+1)/28.-.5)*PI
		for col in 16:
			var u0=col/8.-1.
			var u1=(col+1)/8.-1.
			seal_point(surface,u0,v0)
			seal_point(surface,u0,v1)
			seal_point(surface,u1,v1)
			seal_point(surface,u1,v1)
			seal_point(surface,u1,v0)
			seal_point(surface,u0,v0)
	surface.index()
	var badge=MeshInstance3D.new()
	badge.mesh=surface.commit()
	var ink=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_texture=preload("res://baralho.gd").texture("res://super_rock.png")
	ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	badge.material_override=ink
	badge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(badge)

static func beer(m,root):
	var glass=clear_glass("bcddff",.095)
	var wall=m.profile(root,[Vector2(.046,.001),Vector2(.049,.009),Vector2(.045,.044),Vector2(.047,.096),Vector2(.061,.244),Vector2(.06,.274),Vector2(.057,.274),Vector2(.058,.244),Vector2(.043,.092),Vector2(.041,.032),Vector2(0,.026)],glass)
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for detail in [[.005,.047,.0025],[.025,.042,.0018],[.274,.059,.0016]]:
		m.ring(root,Vector3.UP*detail[0],detail[1],detail[2],clear_glass("eeffff",.72))
	m.cyl(root,Vector3.UP*.014,Vector3(.09,.022,.09),clear_glass("e9eeeb",.52)).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var highlight=clear_glass("fffde1",.47)
	for angle in [.38,2.80]:
		var dir=Vector3(cos(angle),0,sin(angle))
		m.limb(root,dir*.045+.046*Vector3.UP,dir*.055+.188*Vector3.UP,.0032,highlight)
		m.limb(root,dir*.056+.198*Vector3.UP,dir*.061+.263*Vector3.UP,.0042,highlight)
	var fill=m.node(root)
	fill.name="Bebida"
	for i in 3:
		var level=m.node(fill)
		var y=[.084,.158,.236][i]
		var r=[.042,.0485,.056][i]
		var liquid=m.profile(level,[Vector2(0,.026),Vector2(.04,.026),Vector2(.041,.064),Vector2(r,y),Vector2(0,y)],"de7b06")
		var fluid=ShaderMaterial.new()
		fluid.shader=preload("res://cerveja.gdshader")
		liquid.material_override=fluid
		var thick=[.011,.019,.027][i]
		m.profile(level,[Vector2(0,y-.002),Vector2(r,y-.002),Vector2(r+.001,y+thick-.003),Vector2(r-.002,y+thick+.001),Vector2(.73*r,y+thick+.003),Vector2(0,y+thick+.004)],"ffedc5")
		for j in 9:
			var a=j*TAU/9
			var sz=.012+.004*sin(j*4.2)
			m.ball(level,Vector3(.85*r*cos(a),y+thick,.85*r*sin(a)),Vector3(sz,.008,sz),"fff3d8")
		level.visible=i==2
	seal(root)

static func bean(m,root,pos,i):
	var n=m.node(root,pos)
	n.rotation=Vector3(.35*cos(i*1.7),2.399*i,.27*sin(i*1.42))
	var husk=m.mat(["fab436","ef9d19","ffc657","e49816","ffbb34"][i%5])
	husk.roughness=.32
	m.ball(n,Vector3.ZERO,Vector3(.038,.019,.03),husk)
	m.ball(n,Vector3(.001,.0075,.0078),Vector3(.011,.0022,.0038),"9b5219")
	return n

static func beans(m,root):
	# A glazed earthenware bowl with a separate little dish of coarse salt.
	m.profile(root,[Vector2(0,.001),Vector2(.08,.001),Vector2(.096,.012),Vector2(.112,.06),Vector2(.104,.066),Vector2(.094,.042),Vector2(.08,.013),Vector2(0,.011)],"8c351c")
	m.ring(root,Vector3.UP*.062,.108,.007,"ab4521")
	m.ring(root,Vector3.UP*.059,.112,.002,"662210")
	m.ring(root,Vector3.UP*.067,.108,.0014,"d9854a")
	var contents=m.node(root)
	contents.name="Doses"
	for i in 4:
		var layer=m.node(contents)
		var h=.021+i*.014
		var r=.08+i*.005
		var count=25+i*2
		# Yellow beans in brine. A few bay leaves and slices of garlic on top.
		m.cyl(layer,Vector3.UP*(h-.003),Vector3(r*2,.005,r*2),"79400e")
		for k in count:
			var dist=sqrt((k+.42)/count)*(r-.008)
			var angle=k*2.39996+i*.93
			bean(m,layer,Vector3(cos(angle)*dist,h+.0042*sin(k*1.2),sin(angle)*dist),k+i*23)
		if i==3:
			for j in 2:
				var leaf=m.node(layer,Vector3(.058-j*.095,.076,-.023-j*.009))
				leaf.rotation=Vector3(.22,j*1.46-.23,.11)
				m.ball(leaf,Vector3.ZERO,Vector3(.028,.004,.067),"64642b")
				m.limb(leaf,Vector3(0,.002,-.033),Vector3(0,.002,.034),.002,"b1a052")
				m.ball(layer,Vector3(.046-j*.069,.075,.037),Vector3(.027,.009,.014),"ffdfaa").rotation.z=.28
	var salt=m.node(root,SALT)
	salt.name="Sal"
	m.profile(salt,[Vector2(0,.001),Vector2(.029,.001),Vector2(.045,.022),Vector2(.043,.025),Vector2(.029,.011),Vector2(0,.009)],"bd9164")
	m.ring(salt,Vector3.UP*.024,.044,.002,"efce98")
	m.ball(salt,Vector3.UP*.015,Vector3(.067,.019,.064),"eee6de")
	for i in 37:
		var radius=.031*sqrt(i/37.0)
		var p=Vector3(radius*cos(i*2.4),.026-.008*i/37,radius*sin(i*2.4))
		m.shape(salt,p,Vector3(.007,.006,.008),["fffefa","d7dce1","ffefda"][i%3]).rotation=Vector3(i*.65,i,.33*i)
	var morsel=bean(m,root,Vector3.ZERO,1)
	morsel.name="Petisco"
	morsel.scale=Vector3.ONE*1.28
	morsel.hide()

static func portion(obj,k,left):
	if k==4:
		for level in obj.get_node("Bebida").get_children(): level.visible=level.get_index()==left-1
	elif k==3:
		for layer in obj.get_node("Doses").get_children(): layer.visible=layer.get_index()<left
		obj.get_node("Petisco").hide()

# Lift a bean, touch it to the salt, then bring it to the mouth.
static func pinch(obj,amount,u,dest,show_food):
	var start=obj.to_global(Vector3(0,.016+.014*amount,.012))
	var salt=obj.to_global(SALT+Vector3.UP*.037)
	var dip=smoothstep(.0,.37,u)
	var lift=smoothstep(.37,1.0,u)
	var p=start.lerp(salt,dip).lerp(dest,lift)
	p.y+=.084*sin(PI*dip)+.118*sin(PI*lift)
	var bean_in_hand=obj.get_node("Petisco")
	bean_in_hand.visible=show_food and u>.02
	bean_in_hand.global_position=p
	return p
