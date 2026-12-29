extends RefCounted

# The tray, the table and the accessory picker share these two meshes.
# Each bite hides a whole half, including its cross-section.
static var halves: Array[ArrayMesh] = []
const STEPS = 24
const FILL = 10
# Simple rounded profile. The outer lip and one fold suggest puff pastry
# without the tiny highlights and grooves that flicker at table distance.
const SHELL = [
	[85,58,"c26723"],[88,63,"f0a240"],[94,65,"f6b24e"],
	[101,63,"eda035"],[105,58,"dd7925"],[105,53,"ce6721"],
	[101,48,"b5561e"],[98,47,"a94918"],[98,43,"e18a30"],
	[94,36,"d97b2c"],[78,6,"bb581d"],[73,1,"a1471b"],[68,0,"9f4519"]
]

static func assemble(parent):
	var parts=[]
	for side in 2:
		if halves.size()<=side: halves.append(bake(side))
		var part=MeshInstance3D.new()
		part.mesh=halves[side]
		parent.add_child(part)
		parts.append(part)
	return parts

static func material(roughness:float):
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=roughness
	return m

# Both portions meet along the same scalloped bite.
static func bite(p:Vector3):
	var z=absf(p.z)
	var depth=.012+.004*cos(155*z)
	p.x+=depth*(1-smoothstep(0,.04,absf(p.x)))*(1-smoothstep(.02,.066,z))
	return p

static func column(a:float):
	var axis=Vector3(cos(a),0,sin(a))
	var fold=1.18*cos(9*a)+.68*sin(4*a)
	var points=PackedVector3Array()
	var colors=PackedColorArray()
	for k in FILL+1:
		var t=float(k)/FILL
		var height=51+4*t*t
		points.append(bite((axis*84*t+Vector3.UP*height)*.001))
		colors.append(Color("f0aa3c"))
	for band in SHELL:
		var r=band[0]
		var y=band[1]
		var ripple=fold*smoothstep(40,64,y)
		points.append(bite((axis*(r+ripple)+Vector3.UP*(y+ripple))*.001))
		colors.append(Color(band[2]))
	return [points,colors]

static func bake(side:int):
	var mesh=ArrayMesh.new()
	# Sample beyond the cut to keep the highlights continuous across it.
	var columns=[]
	for k in range(-1,STEPS+2):
		columns.append(column(PI*(.5+side+float(k)/STEPS)))
	var count=columns[0][0].size()
	for section in 2:
		var start=0 if section==0 else FILL
		var end=FILL if section==0 else count-1
		var surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		if section==0:
			var cream=ShaderMaterial.new()
			cream.shader=preload("res://nata.gdshader")
			surface.set_material(cream)
		else:
			surface.set_material(material(.94))
		for k in STEPS+1:
			var points=columns[k+1][0]
			for j in range(start,end+1):
				var tangent=columns[k+2][0][j]-columns[k][0][j]
				var outward=points[mini(j+1,end)]-points[maxi(j-1,start)]
				var normal=tangent.cross(outward).normalized()
				if j==0: normal=Vector3.UP
				surface.set_normal(normal)
				surface.set_color(columns[k+1][1][j])
				surface.add_vertex(points[j])
				if k==STEPS or j==end: continue
				var width=end-start+1
				var i=k*width+j-start
				for n in [i,i+1,i+width,i+width,i+1,i+width+1]:
					surface.add_index(n)
		if section==1: base(surface,columns,side,(end-start+1)*(STEPS+1))
		surface.commit(mesh)
	# Seal the exposed custard and the thin baked shell after the first bite.
	var cut=SurfaceTool.new()
	cut.begin(Mesh.PRIMITIVE_TRIANGLES)
	cut.set_material(material(.92))
	for k in [1,STEPS+1]:
		slice(cut,columns[k][0],columns[k][1],side)
	cut.commit(mesh)
	return mesh

static func base(surface,columns,side,offset):
	var border=PackedVector3Array()
	for k in range(1,STEPS+2): border.append(columns[k][0][-1])
	for k in range(1,2*FILL):
		var t=float(k-FILL)/FILL
		border.append(bite(Vector3(0,0,t*(.068 if side==0 else -.068))))
	var center=Vector3(-.037 if side==0 else .037,0,0)
	surface.set_normal(Vector3.DOWN)
	surface.set_color(Color("aa4d18"))
	surface.add_vertex(center)
	for j in border.size():
		surface.add_vertex(border[j])
		for i in [offset,offset+(j+1)%border.size()+1,offset+j+1]:
			surface.add_index(i)

static func slice(cut:SurfaceTool,points,colors,side:int):
	var direction=signf(points[FILL].z)
	var previous=[]
	var palette=[Color("944111"),Color("e58932"),Color("ffd76a"),Color("ffde83"),Color("f7ba39"),Color.WHITE]
	for j in FILL+1:
		var t=float(j)/FILL
		var z=direction*t
		var row=[bite(Vector3(0,0,.068*z)),bite(Vector3(0,.007,.064*z)),
			bite(Vector3(0,.009,.063*z)),bite(Vector3(0,.027,.071*z)),
			bite(Vector3(0,points[j].y-.003,points[j].z*.97)),points[j]]
		if j>0:
			for i in row.size()-1:
				var vertices=[previous[i],row[i],row[i+1],previous[i+1]]
				var shades=[palette[i],palette[i],palette[i+1],palette[i+1]]
				if i==row.size()-2:
					shades[2]=colors[j]
					shades[3]=colors[j-1]
				face(cut,vertices,shades,[0,1,2,0,2,3],side)
		previous=row
	# The folded rim is concave. Triangulate it separately from the soft filling.
	var outline=points.slice(FILL)
	var shades=colors.slice(FILL)
	for i in range(1,previous.size()-1):
		outline.append(previous[i])
		shades.append(palette[i])
	var polygon=PackedVector2Array()
	for p in outline: polygon.append(Vector2(p.z,p.y)*1000)
	face(cut,outline,shades,Geometry2D.triangulate_polygon(polygon),side)

static func face(cut,vertices,shades,indices,side):
	for i in range(0,indices.size(),3):
		var a=indices[i]
		var b=indices[i+1]
		var c=indices[i+2]
		var n=(vertices[c]-vertices[a]).cross(vertices[b]-vertices[a]).normalized()
		var flip=n.x<0 if side==0 else n.x>0
		for index in ([a,c,b] if flip else [a,b,c]):
			var z=vertices[index].z
			var along=bite(Vector3(0,0,z+.002))-bite(Vector3(0,0,z-.002))
			var normal=Vector3(along.z,0,-along.x).normalized()
			cut.set_normal(normal if side==0 else -normal)
			cut.set_color(shades[index])
			cut.add_vertex(vertices[index])
