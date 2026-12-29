extends RefCounted

# The fan, the deck and the played cards share the same rolled corners.
# Faces are coplanar with the paper instead of a pile of boxes and glyphs.
static var textures={}
var surfaces={}
var mesh

static func texture(path):
	var image=Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func rounded_face():
	var points=PackedVector2Array()
	var coords=PackedVector2Array()
	var indices=PackedInt32Array()
	for k in 4:
		var corner=Vector2(1 if k in [0,3] else -1,1 if k<2 else -1)
		for i in 7:
			var q=corner*Vector2(.44,.459)+Vector2.from_angle((k+i/6.)*PI/2)*Vector2(.06,.041)
			points.append(q)
			coords.append(Vector2(q.x+.5,.5-q.y))
	for i in range(1,points.size()-1):
		indices.append_array(PackedInt32Array([0,i+1,i]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices=PackedVector3Array()
	for p in points: vertices.append(Vector3(p.x,p.y,0))
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=indices
	var face=ArrayMesh.new()
	face.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return face

func artwork(style):
	if not textures.has(style):
		textures[style]=texture("res://"+style+".png")
	return textures[style]

func print_material(style,code):
	var key=style+str(code)
	if surfaces.has(key): return surfaces[key]
	var ink=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if style=="Selecao":
		ink.albedo_color=Color("ffb025")
	else:
		ink.albedo_texture=artwork(style)
		ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if style=="verso":
			ink.cull_mode=BaseMaterial3D.CULL_DISABLED
		else:
			ink.uv1_scale=Vector3(.1,.25,1)
			ink.uv1_offset=Vector3((code%10)*.1,floori(code/10.)*.25,0)
	surfaces[key]=ink
	return ink

func face(parent,style,code,at,width,height):
	if not mesh: mesh=rounded_face()
	var part=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=print_material(style,code)
	part.position=at
	part.scale=Vector3(width,height,1)
	parent.add_child(part)
	return part

func back(parent,at,width,height):
	return face(parent,"verso",-1,at,width,height)

func build(root,code):
	back(root,Vector3(0,0,-.00035),.143,.208).rotation.y=PI
	# One printed face stays on the card throughout the entire animation.
	face(root,"mesa",code,Vector3.ZERO,.143,.208).name="Frente"
	var rim=face(root,"Selecao",-1,Vector3(0,0,-.00018),.154,.219)
	rim.name="Selecao"
	rim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.hide()
	return root
