extends Control

signal finished
const Rules=preload("res://sueca.gd")
const GOLD=Color("f4c473")
const CREAM=Color("fff3d4")
const PERIOD=.43
const INTRO=.32
var piles
var sums=[0,0]
var table
var index=0
var time=-INTRO
var duration
var credited=false
var panel=StyleBoxFlat.new()
var paper=StyleBoxFlat.new()
var face_sheet
var reverse

func start(view):
	table=view
	piles=table.g.captured
	duration=maxi(piles[0].size(),piles[1].size())
	mouse_filter=MOUSE_FILTER_IGNORE
	size=get_viewport_rect().size
	z_index=3
	panel.bg_color=Color("0c3339f7")
	panel.set_corner_radius_all(24)
	panel.border_color=Color("d4a657")
	panel.set_border_width_all(2)
	paper.bg_color=Color("fff6df")
	paper.set_corner_radius_all(6)
	paper.shadow_size=5
	paper.shadow_offset=Vector2(1,3)
	paper.shadow_color=Color(0,0,0,.32)
	face_sheet=table.cards.artwork("mesa")
	reverse=table.cards.artwork("verso")
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	modulate.a=0

func _process(dt):
	time+=dt
	modulate.a=smoothstep(-INTRO,0,time)
	# Count on the landing frame, even if a slow frame spans several cards.
	while index<duration:
		if time>=.235 and not credited:
			for team in 2:
				if index<piles[team].size():
					sums[team]+=Rules.VALOR[piles[team][index]%10]
			credited=true
			table.fx(0)
		if time<PERIOD: break
		index+=1
		time-=PERIOD
		credited=false
	if index==duration:
		modulate.a=1-smoothstep(.78,1.05,time)
		if time>=1.05:
			assert(sums==table.g.points)
			set_process(false)
			finished.emit()
			return
	queue_redraw()

func text_at(center,txt,px,color,width=300,typeface=null):
	if not typeface: typeface=get_theme_default_font()
	draw_string(typeface,center-Vector2(width*.5,0),txt,HORIZONTAL_ALIGNMENT_CENTER,width,px,color)

func card(pos,c,angle=0.0,stretch=1.0):
	draw_set_transform(pos,angle,Vector2(stretch,1))
	var rect=Rect2(-49,-71,98,142)
	draw_style_box(paper,rect.grow(-.7))
	if c<0:
		draw_texture_rect(reverse,rect,false)
	else:
		var cell=face_sheet.get_size()/Vector2(10,4)
		var offset=Vector2(c%10,floori(c/10.))*cell
		draw_texture_rect_region(face_sheet,rect,Rect2(offset,cell))
	draw_set_transform(Vector2.ZERO)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,.045,.06,.47))
	draw_style_box(panel,Rect2(272,181,896,448))
	draw_line(Vector2(720,218),Vector2(720,594),Color("ffffff38"),1.5)
	for team in 2:
		var pile=piles[team]
		var x=496+448*team
		var source=Vector2(x-77,410)
		var dest=Vector2(x+77,410)
		var active=index<pile.size() and time>=0
		var shown=mini(pile.size(),index+int(credited))
		var remaining=pile.size()-index-int(active)
		text_at(Vector2(x,242),["Nós","Eles"][team],34,CREAM,300,table.font)
		text_at(Vector2(x,286),"%d pontos"%sums[team],30,GOLD)
		for j in mini(5,ceili(remaining/4.0)):
			card(source+Vector2(-1,2)*j,-1,-.055+j*.012)
		for j in range(maxi(0,mini(index,pile.size())-3),mini(index,pile.size())):
			card(dest,pile[j],.044*sin(j*4.2))
		if active:
			var u=smoothstep(0,.235,time)
			var pos=source.lerp(dest,u)-Vector2.DOWN*29*sin(PI*u)
			card(pos,-1 if u<.5 else pile[index],.044*sin(index*4.2)*u,maxf(.022,absf(cos(PI*u))))
		if shown>0:
			var value=Rules.VALOR[pile[shown-1]%10]
			text_at(Vector2(dest.x,529),"+%d"%value,27,GOLD if value else Color("98bab8"))
		text_at(Vector2(x,588),"%d de %d cartas"%[shown,pile.size()] if pile.size() else "Sem vazas",20,CREAM)
