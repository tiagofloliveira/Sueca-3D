extends Control

signal finished_writing

const INK=Color("193968")
var marks=[[],[]]
var pen=SystemFont.new()
var paper
var biro
var tips=[[],[]]
var strokes=[]
var step=0
var elapsed=0.0
var writing=false
var writing_team=-1
var sound=AudioStreamPlayer.new()
var samples=[]
const LIFT=.095
const CORNER=Vector2(24,22)
const ARRIVE=.52
const HOLD=.34
const RETURN_TIME=.45
var shade=ColorRect.new()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=CORNER
	paper=preload("res://baralho.gd").texture("res://folha.png")
	biro=preload("res://baralho.gd").texture("res://caneta.png")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index=2
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.color=Color("071823")
	shade.z_index=1
	shade.hide()
	size=Vector2(288,112)
	pivot_offset=size*.5
	rotation_degrees=-1.8
	pen.font_names=["Segoe Print","Comic Sans MS","DejaVu Sans"]
	pen.font_weight=700
	var rng=RandomNumberGenerator.new()
	rng.seed=739
	for index in 10:
		var x=78+index*20.8
		var top=Vector2(x+rng.randf_range(0,2),rng.randf_range(33,36))
		var bottom=Vector2(x-rng.randf_range(0,2),rng.randf_range(74,77))
		tips[0].append(top)
		tips[1].append(bottom)

	samples=[AudioStreamWAV.load_from_file("res://caneta_ponto.wav"),AudioStreamWAV.load_from_file("res://caneta_arco.wav")]
	sound.bus="SFX"
	sound.volume_db=-6
	add_child(sound)
	set_process(false)


func set_marks(values,animate=false):
	if marks==values: return
	strokes.clear()
	if animate:
		for team in 2:
			if values[team].size()!=marks[team].size()+1: continue
			writing_team=team
			var start=0
			for award in marks[team]: start+=award
			add_mark(team,start,mini(values[team].back(),10-start),true)
	marks=values.duplicate(true)
	step=0
	elapsed=-.20-ARRIVE
	writing=not strokes.is_empty()
	set_process(writing)
	queue_redraw()

func move_paper(t):
	var screen=get_viewport_rect().size
	position=CORNER.lerp((screen-size)*.5,t)-Vector2.DOWN*36*sin(PI*t)
	scale=Vector2.ONE*lerpf(1,2.85,t)
	rotation_degrees=lerpf(-1.8,0,t)+3*sin(PI*t)
	shade.size=screen
	shade.modulate.a=.46*t
	shade.visible=t>0
	queue_redraw()

func _process(dt):
	if step==strokes.size():
		elapsed+=dt
		move_paper(1-smoothstep(HOLD,HOLD+RETURN_TIME,elapsed))
		if elapsed>=HOLD+RETURN_TIME:
			move_paper(0.0)
			writing=false
			set_process(false)
			queue_redraw()
			finished_writing.emit()
		return
	if elapsed<-.20:
		elapsed=minf(-.20,elapsed+dt)
		move_paper(smoothstep(-.20-ARRIVE,-.20,elapsed))
		return
	var current=strokes[step]
	var previous=elapsed
	elapsed+=dt
	if previous<0 and elapsed>=0:
		sound.stream=samples[current.kind]
		sound.pitch_scale=sound.stream.get_length()/current.duration
		sound.play()
	if elapsed>=current.duration+LIFT:
		step+=1
		elapsed=-LIFT
		if step==strokes.size(): elapsed=0.0
	queue_redraw()

func point_path(center):
	var path=PackedVector2Array()
	for i in 45:
		var theta=i*TAU/16.0
		path.append(center+Vector2(cos(theta),sin(theta))*minf(4.2,i*.15))
	return path

func arch(a,b,side,height):
	var path=PackedVector2Array()
	for i in 25:
		var t=i*PI/24
		var point=a.lerp(b,(1-cos(t))*.5)
		point.y+=side*height*sin(t)
		path.append(point)
	return path

func ink_line(path,color,width):
	# A one-pixel fringe at both sizes of the paper.
	var zoom=scale.x
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE/zoom)
	draw_polyline(Transform2D.IDENTITY.scaled(Vector2.ONE*zoom)*path,color,width*zoom,true)
	draw_set_transform(Vector2.ZERO)

func stroke(path,kind,duration,prepare):
	if prepare:
		strokes.append({"path":path,"kind":kind,"duration":duration})
	else:
		ink_line(path,INK,3.2)

func add_mark(team,pos,count,prepare):
	var row=tips[team]
	var side=team*2-1
	for i in count:
		stroke(point_path(row[pos+i]),0,.205+.012*(i%2),prepare)
	if count>=2:
		stroke(arch(row[pos+count-1],row[pos],side,23 if count>2 else 15),1,.49 if count>2 else .34,prepare)
	if count==4:
		stroke(arch(row[pos+1],row[pos+2],side,13),1,.32,prepare)

func draw_pen(tip,opacity):
	var angle=(.50 if writing_team==0 else -.78)+.07*sin(elapsed*8.)
	var area=Rect2(-2,-10,100,20)
	draw_set_transform(tip+Vector2(1,3),angle+.06)
	draw_texture_rect(biro,area,false,Color(0,0,0,.17*opacity))
	draw_set_transform(tip,angle)
	draw_texture_rect(biro,area,false,Color(1,1,1,opacity))
	draw_set_transform(Vector2.ZERO)

func draw_progress():
	for i in step:
		ink_line(strokes[i].path,INK,3.2)
	var current=strokes[step]
	var path=current.path
	var u=clampf(elapsed/current.duration,0,1)*(path.size()-1)
	var index=mini(floori(u),path.size()-2)
	var tip=path[index].lerp(path[index+1],u-index)
	if elapsed>0:
		var trail=path.slice(0,index+1)
		trail.append(tip)
		ink_line(trail,INK,3.2)
	var opacity=1.0
	if elapsed<0 and step==0:
		opacity=smoothstep(-.20,0,elapsed)
		tip+=Vector2(28,-21)*(1-opacity)
	elif elapsed>current.duration and step==strokes.size()-1:
		opacity=1-smoothstep(current.duration,current.duration+LIFT,elapsed)
		tip+=Vector2(14,-12)*(1-opacity)
	elif elapsed<0 or elapsed>current.duration:
		var next=step if elapsed<0 else step+1
		var t=.5+.5*(elapsed if elapsed<0 else elapsed-current.duration)/LIFT
		tip=strokes[next-1].path[-1].lerp(strokes[next].path[0],smoothstep(0,1,t))-Vector2.DOWN*8*sin(t*PI)
	draw_pen(tip,opacity)

func _draw():
	draw_texture_rect(paper,Rect2(-8,-7,304,128),false)
	# Rasterize at the enlarged size so the handwriting stays sharp in close-up.
	var factor=4 if writing else 2
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE/factor)
	draw_string(pen,Vector2(6,39)*factor,"Nós",HORIZONTAL_ALIGNMENT_CENTER,58*factor,22*factor,INK)
	draw_string(pen,Vector2(6,88)*factor,"Eles",HORIZONTAL_ALIGNMENT_CENTER,58*factor,22*factor,INK)
	draw_set_transform(Vector2.ZERO)
	var guide=Color("476185")
	ink_line(PackedVector2Array([Vector2(9,55),Vector2(82,56),Vector2(178,54),Vector2(279,55)]),guide,2.4)
	for index in 10:
		var top=tips[0][index]
		var bottom=tips[1][index]
		ink_line(PackedVector2Array([top,Vector2(78+index*20.8,55),bottom]),guide,2.5)
	for team in 2:
		var pos=0
		for i in marks[team].size():
			var count=mini(marks[team][i],10-pos)
			if writing and step<strokes.size() and i==marks[team].size()-1 and team==writing_team: break
			add_mark(team,pos,count,false)
			pos+=count
	if writing and step<strokes.size() and elapsed>=-.20: draw_progress()
