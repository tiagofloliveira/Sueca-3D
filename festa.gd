extends Node3D
# A suspended garland. The paper shade and its fringes turn on separate pivots.
var shades=[]
var outside=false
var clock=0.0

func paper():
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func point(a,latitude):
	var lat=clampf(latitude,-PI*.5,PI*.5)
	return Vector3(sin(a)*cos(lat),sin(lat),cos(a)*cos(lat))*.5

func triangle(st,a,b,c,ca,cb,cc):
	for pair in [[a,ca],[b,cb],[c,cc]]:
		st.set_color(pair[1])
		st.add_vertex(pair[0])

func globe():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(paper())
	# Broad paper facets, with a single colour per fold and a soft light falloff.
	var cells=9
	var step=TAU/cells
	var arc=PI/6
	for row in range(-3,4):
		for j in cells:
			var a=(j+.5*posmod(row,2))*step
			var lat=row*arc
			var center=point(a,lat)*.91
			var vertices=[point(a,lat+arc),point(a+step/2,lat),point(a,lat-arc),point(a-step/2,lat)]
			var light=clampf(.42+center.y-center.x*.65+center.z*.23,0,1)
			var tone=Color("008176").lerp(Color("20ceb0"),light)
			for i in 4:
				var col=tone.darkened([.09,.22,.13,.0][i])
				triangle(st,vertices[i],vertices[(i+1)%4],center,col,col,col)
	return st.commit()

func fringe():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(paper())
	for i in 14:
		var a=i*TAU/14
		var b=(i+1)*TAU/14
		var u=Vector3(sin(a),0,cos(a))
		var v=Vector3(sin(b),0,cos(b))
		var r=.18 if i%2 else .142
		var s=.142 if i%2 else .18
		var low=Vector3.DOWN*(.45+.017*cos(4*a))
		var red=Color("d83419") if i%2 else Color("fa5822")
		var tip=red.lightened(.055)
		var left=u*r*1.17+.125*Vector3.DOWN
		var right=v*s*1.17+.125*Vector3.DOWN
		triangle(st,Vector3.ZERO,left,right,Color("ba311a"),tip,red)
		triangle(st,left,right,u*r+low,red,red,tip)
		triangle(st,u*r+low,right,v*s+low,tip,red,tip)
	return st.commit()

func piece(parent,mesh,pos):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	parent.add_child(n)
	n.position=pos
	return n

func hang(is_menu):
	outside=is_menu
	var round_paper=globe()
	var tassel=fringe()
	var line=StandardMaterial3D.new()
	line.albedo_color=Color("b12a16")
	line.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var prev
	var count=7 if outside else 12
	for i in range(-1,count+1):
		var t=float(i+1)/(count+1)
		var pin=Vector3(4.02*t*2-4.02,2.77-.48*sin(PI*t),0)
		if outside: pin=Vector3(-2.33+i*1.40,1.19-.53*sin(PI*t),0)
		if i>=0:
			var cord=CylinderMesh.new()
			cord.height=pin.distance_to(prev)+.009
			cord.top_radius=.012 if outside else .008
			cord.bottom_radius=cord.top_radius
			cord.material=line
			var rod=piece(self,cord,(pin+prev)*.5)
			rod.quaternion=Quaternion(Vector3.UP,(pin-prev).normalized())
		prev=pin
		if i<0 or i>=count: continue
		var anchor=Node3D.new()
		add_child(anchor)
		anchor.position=pin
		anchor.scale=Vector3.ONE*(.67 if outside else .243)
		var loop=CylinderMesh.new()
		loop.height=.115
		loop.top_radius=.016
		loop.bottom_radius=.016
		loop.material=line
		piece(anchor,loop,Vector3.DOWN*.056)
		var shade=piece(anchor,round_paper,Vector3.DOWN*.592)
		var tail=piece(anchor,tassel,Vector3.DOWN*1.031)
		shades.append([anchor,shade,tail])

func _process(dt):
	if outside and not get_parent().get_parent().is_visible_in_tree(): return
	clock+=dt
	for i in shades.size():
		var a=shades[i]
		var wind=clock*1.72-i*.65
		var breeze=sin(wind)*.102+.053*cos(1.47*wind+.2*i)+.072*sin(clock*.69)
		var gain=1.0 if outside else .43
		a[0].rotation.z=breeze*gain
		a[0].rotation.x=.06*cos(wind)*gain
		a[1].rotation.y=.53*i+.18*sin(wind*.82)*gain
		a[2].rotation.z=(.1*sin(3*wind)+breeze*.47)*gain
