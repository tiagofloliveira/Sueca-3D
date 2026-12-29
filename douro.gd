extends Node2D
# A separate 3D layer for the moving decorations and two articulated gulls.
var age=0.0

func _ready():
	var vp=SubViewport.new()
	vp.size=Vector2i(1440,190)
	vp.transparent_bg=true
	vp.own_world_3d=true
	vp.msaa_3d=Viewport.MSAA_2X
	add_child(vp)
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=1.90
	camera.position=Vector3(0,0,6)
	vp.add_child(camera)
	var festa=preload("res://festa.gd").new()
	vp.add_child(festa)
	festa.hang(true)
	var banner=Sprite2D.new()
	banner.centered=false
	banner.texture=vp.get_texture()
	add_child(banner)

func _process(dt):
	if not is_visible_in_tree(): return
	age+=dt
	queue_redraw()

func gull(pos,span,t):
	draw_set_transform(pos,.06*sin(t*.7),Vector2.ONE*span)
	var lift=sin(t*3.4)*smoothstep(.0,.56,sin(t*.9))*.65+.16*sin(.7*t)
	for d in [-1,1]:
		var shoulder=Vector2(0,.3)
		var elbow=Vector2(16*d,-6-12*lift+2*d)
		var tip=Vector2(34*d,-3-19*lift+3*d-3*cos(t*3.4))
		draw_colored_polygon(PackedVector2Array([shoulder,elbow,tip,elbow+Vector2(-2*d,5.4),Vector2(0,6)]),Color("fff9dc"))
		draw_colored_polygon(PackedVector2Array([tip,elbow.lerp(tip,.42),elbow.lerp(tip,.42)+Vector2(0,2.4)]),Color("355874"))
	draw_colored_polygon(PackedVector2Array([Vector2(-3,4),Vector2(8,10),Vector2(7,4)]),Color("c2d6e5"))
	draw_circle(Vector2(-2,4),4,Color("fffbea"),true,-1,true)
	draw_circle(Vector2(-3,3),.85,Color("473231"))
	draw_colored_polygon(PackedVector2Array([Vector2(-5,4),Vector2(-10,6),Vector2(-4,6)]),Color("eb8428"))

func _draw():
	for i in 2:
		var x=fposmod(999+84*i-age*24,1710)-60
		var y=172-13*i+9*sin(age*.53+i)
		gull(Vector2(x,y),1.04-.23*i,age+i*1.41)
