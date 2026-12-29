extends Control
# Small vector illustrations for the menu, drawn in a 48 x 48 space.
var kind=""
var ink=Color.WHITE
func line(points,w=3.0,col=ink):
	draw_polyline(PackedVector2Array(points),col,w,true)
func ring(p,r,w=3.0,col=ink):
	draw_arc(p,r,0,TAU,48,col,w,true)
func disc(x,y,r,col):
	draw_circle(Vector2(x,y),r,col,true,-1,true)
func _draw():
	draw_set_transform(Vector2.ZERO,0,size/48.0)
	var c=Vector2(24,24)
	match kind:
		"plus":
			ring(c,17,3.8)
			line([Vector2(14,24),Vector2(34,24)],4)
			line([Vector2(24,14),Vector2(24,34)],4)
		"enter","exit":
			line([Vector2(20,15),Vector2(29,24),Vector2(20,33)],3.7)
			line([Vector2(3,24),Vector2(28,24)],3.7)
			line([Vector2(14,14),Vector2(14,6),Vector2(39,6),Vector2(39,42),Vector2(14,42),Vector2(14,34)],3.7)
		"gear":
			ring(c,14,5)
			ring(c,6)
			for i in 8:
				var p=Vector2.RIGHT.rotated(i*PI/4)
				line([c+p*15,c+p*20],6)
		"power":
			draw_arc(c+Vector2(0,2),16,-1.03,PI+1.03,50,ink,3.8,true)
			line([Vector2(24,3),Vector2(24,25)],4)
		"check":
			line([Vector2(6,23),Vector2(19,36),Vector2(42,11)],6)
		"back":
			line([Vector2(22,9),Vector2(7,24),Vector2(22,39)],4)
			line([Vector2(7,24),Vector2(42,24)],4)
		"copy":
			draw_rect(Rect2(15,15,23,26),ink,false,3,true)
			line([Vector2(9,33),Vector2(7,33),Vector2(7,6),Vector2(30,6),Vector2(30,10)])
		"cafe":
			draw_set_transform(Vector2(24,38),0,Vector2(1,.26))
			disc(0,0,23,Color("f7dfa7"))
			disc(0,-4,22,Color("fff9e2"))
			ring(Vector2(0,-4),18,1,Color("256099"))
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			ring(Vector2(37,24),6,3,Color("fff1d2"))
			draw_colored_polygon(PackedVector2Array([Vector2(6,15),Vector2(36,15),Vector2(32,34),Vector2(28,37),Vector2(15,37),Vector2(11,34)]),Color("fff4db"))
			disc(21,27,3,Color("235186"))
			draw_set_transform(Vector2(21,15),0,Vector2(1,.38))
			disc(0,0,15,Color("ffffff"))
			disc(0,1,13,Color("b8722c"))
			disc(0,2,11,Color("46251d"))
		"fumo":
			line([Vector2(4,36),Vector2(43,20)],6,Color("fff4d8"))
			line([Vector2(4,36),Vector2(15,31.5)],6,Color("e8933c"))
			line([Vector2(41,21),Vector2(44,20)],6,Color("ef5030"))
			var points=[]
			for i in 17: points.append(Vector2(42-2.6*sin(i*.36),15-i*.87))
			line(points,2,Color("eff8f7aa"))
