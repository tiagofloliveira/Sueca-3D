extends "res://intervalos.gd"
const Rules=preload("res://sueca.gd")
var session
var play_number=0
var waiting=false
var awaiting_permission=false
const TURN_MS=30000
var deadline=0
var timer_label
var head_clock
var opening=preload("res://abertura.gd").new()
var g=Rules.new()
var environment_local=preload("res://ambiente_local.gd").new()
@export var offline_bots:Array[int]=[1,2,3]
var turn_rng=RandomNumberGenerator.new()
var canvas
func label(pos,size,txt,fs=21):
	var l=Label.new()
	canvas.add_child(l)
	l.position=pos
	l.size=size
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.text=txt
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",Color(WHITE))
	var bg=StyleBoxFlat.new()
	bg.bg_color=Color("102a30eb")
	bg.border_color=Color("c99349")
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(14)
	l.add_theme_stylebox_override("normal",bg)
	return l





var cam=Camera3D.new()
var name_tags=[null]

var focus=0.0
var focus_goal=0.0
var held=[]
var band


var card_font=SystemFont.new()
var played=[]
var left
var right
var sleeves=[]
var upper_arms=[]
var choice=4
var lift=0.0
var goal=0.0
var busy=true
var mode="deal"
var look=Vector2.ZERO
var scoreboard
var trump
var banner
var victory

var autoplay=false


var sound_pool=[]

func update_resolution():
	# Supersample only the 3D world. Keep the HUD and click coordinates native.
	var width=maxi(1,get_window().size.x)
	var quality=not session or session.high_detail
	var scale_3d=clampf(2880./width,1.,2.) if quality else 1.
	if not is_equal_approx(get_viewport().scaling_3d_scale,scale_3d):
		get_viewport().scaling_3d_scale=scale_3d

func _exit_tree():
	if get_window().size_changed.is_connected(update_resolution):
		get_window().size_changed.disconnect(update_resolution)
	get_viewport().scaling_3d_scale=1.

func _ready():
	get_window().title="Sueca 3D  •  v"+str(ProjectSettings.get_setting("application/config/version"))
	update_resolution()
	get_window().size_changed.connect(update_resolution)
	autoplay="test" in OS.get_cmdline_user_args()

	if autoplay: Engine.time_scale=16
	cafe()
	populate()
	set_table()

	actor(1,Vector3(1.39,0,-.55))
	actor(2,Vector3(0,0,-1.55))
	actor(3,Vector3(-1.39,0,-.55))
	lay_places()
	apply_props()
	for id in 4:
		for kind in Extras.NAMES.size():
			if not (props[id] & (1<<kind)): continue
			var at=Extras.spot(id,props[id],kind)+Vector3(.007,-.002,.01)
			contact(self,at,[.403,.4,.356,.303,.27][kind]*(1.0 if id==0 else .9))
	add_child(cam)
	cam.fov=61
	cam.near=.065
	cam.far=18.0
	cam.position=Vector3(0,.84,1.865)
	cam.rotation.x=-.226
	left=round_hand(cam,styles[0],.60)
	right=round_hand(cam,styles[0],.60)
	# Start at the relaxed pose so the camera never spawns inside the palms.
	left.position=Vector3(-.28,-.255,-.52)
	right.position=Vector3(.241,-.186,-.413)
	for i in 2:
		upper_arms.append(ball(cam,Vector3.ZERO,Vector3.ONE,SHIRT[styles[0]]))
		sleeves.append(ball(cam,Vector3.ZERO,Vector3.ONE,SHIRT[styles[0]]))
		sleeves.append(ball(cam,Vector3.ZERO,Vector3.ONE,SKIN[styles[0]]))
	card_font.font_names=["Segoe UI","Segoe UI Symbol","DejaVu Sans"]
	card_font.font_weight=800
	band=node(cam)
	cyl(band,Vector3.ZERO,Vector3(.099,.045,.099),SHIRT[styles[0]])
	cyl(band,Vector3(0,.018,0),Vector3(.1,.005,.1),"dfa753")
	setup_ui()
	add_child(opening)
	add_child(environment_local)
	environment_local.setup(self,offline_bots if not session or session.host else [])
	audio()
	deal()
 
func audio():
	for n in 3:
		var s=AudioStreamWAV.new()
		s.format=AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate=22050
		var bytes=PackedByteArray()
		bytes.resize(8000)
		var prev=0.0
		for i in 4000:
			var t=i/22050.0
			prev=lerpf(prev,randf_range(-1,1),.29)
			var v=prev*exp(-t*28) if n==0 else (sin(t*620)+prev*2)*exp(-t*49) if n==1 else sin(t*2956)*exp(-t*21)
			bytes.encode_s16(i*2,int(v*8100))
		s.data=bytes
		var p=AudioStreamPlayer.new()
		add_child(p)
		p.bus="SFX"
		p.stream=s
		sound_pool.append(p)

func fx(n):
	if not autoplay:
		sound_pool[n].pitch_scale=randf_range(.89,1.14)
		sound_pool[n].play()

func setup_ui():
	canvas=preload("res://ajuda.gd").new()
	add_child(canvas)
	for i in range(1,4):
		var tag=label(Vector2.ZERO,Vector2(90,34),"",18)
		tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tag.hide()
		name_tags.append(tag)
	scoreboard=preload("res://riscos.gd").new()
	canvas.add_child(scoreboard.shade)
	canvas.add_child(scoreboard)
	trump=Control.new()
	canvas.add_child(trump)
	trump.position=Vector2(1312,22)
	trump.size=Vector2(104,112)
	trump.mouse_filter=Control.MOUSE_FILTER_IGNORE
	trump.draw.connect(draw_trump)
	timer_label=label(Vector2(1037,750),Vector2(86,48),"",23)
	timer_label.hide()
	head_clock=label(Vector2.ZERO,Vector2(60,34),"",18)
	head_clock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	head_clock.hide()
	banner=label(Vector2(363,252),Vector2(714,242),"",26)
	banner.hide()

func fit_name(l,max_width,sz):
	var typeface=l.get_theme_font("font")
	while sz>11 and typeface.get_multiline_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>max_width:
		sz-=1
	l.add_theme_font_size_override("font_size",sz)

func follow_heads():
	for id in range(1,4):
		var tag=name_tags[id]
		var timed=head_clock.visible and g.turn==id
		var head=actors[id].head.global_position
		var point=head+Vector3.UP*[.425,.472,.435,.425][styles[id]]
		if cam.is_position_behind(point) or banner.visible or scoreboard.writing or mode=="count":
			tag.hide()
			if timed: head_clock.hide()
			continue
		if tag.text!=g.NOMES[id]:
			tag.text=g.NOMES[id]
			tag.size.x=ceil(tag.get_theme_font("font").get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+28
		var pos=cam.unproject_position(point)
		var center=cam.unproject_position(head)
		tag.visible=center.x>0 and center.x<1440 and center.y>38 and pos.y<810
		var width=tag.size.x+(head_clock.size.x+4 if timed else 0)
		var x=clampf(pos.x-width*.5,6,1434-width)
		var y=maxf(6,pos.y-41)
		# Keep the café sign behind the partner legible.
		if id==2:
			var sign_pos=cam.unproject_position(Vector3(0,1.93,-5.99))
			if absf(sign_pos.x-pos.x)<116 and y+34>sign_pos.y-18 and y<sign_pos.y+18:
				y=maxf(6,sign_pos.y-57)
		if y<144 and trump.visible: x=minf(x,trump.position.x-width-10)
		if y<144:
			x=maxf(x,scoreboard.position.x+scoreboard.size.x+10)
		tag.position=Vector2(x,y).round()
		if timed:
			head_clock.visible=tag.visible
			head_clock.position=tag.position+Vector2(tag.size.x+4,0)

func update_ui():
	scoreboard.set_marks(g.marks)

func draw_trump():
	var suit=g.NAIPES[g.suit(g.up)]
	var ink=Color("b2192d" if g.suit(g.up)%2 else INK)
	var paper=StyleBoxFlat.new()
	paper.bg_color=Color("fff6df")
	paper.set_corner_radius_all(5)
	paper.shadow_color=Color(0,0,0,.32)
	paper.shadow_size=5
	paper.shadow_offset=Vector2(0,3)
	trump.draw_style_box(paper,Rect2(Vector2.ZERO,trump.size))
	trump.draw_string(ThemeDB.fallback_font,Vector2(0,27),"Trunfo:",HORIZONTAL_ALIGNMENT_CENTER,trump.size.x,21,Color(INK))
	trump.draw_string(card_font,Vector2(0,91),suit,HORIZONTAL_ALIGNMENT_CENTER,trump.size.x,62,ink)

func make_card(c):
	var n=cards.build(node(self),c)
	var shade=contact(n,Vector3(.003,-.003,-.003),.189,true)
	shade.name="Sombra"
	shade.hide()
	return n

func deal():
	if victory:
		victory.queue_free()
		victory=null
	mode="deal"
	busy=true
	banner.hide()
	play_number=0
	waiting=false
	if session and not session.host: session.load_deal(g)
	else:
		g.deal()
		if session: session.send_deal(g)
	update_ui()
	for id in range(1,4):
		actors[id].count=0
		for n in actors[id].fan.get_children(): n.hide()
	if session and session.resume_cards!=null:
		var cards=session.resume_cards
		session.resume_cards=null
		restore_hand(cards)
		return
	trump.hide()
	trump.queue_redraw()
	await opening.play(self)
	choice=4
	await wait(.41)
	next_turn()

const TABLE_SPOTS=[Vector3(0,.009,.215),Vector3( .418,.009,0),Vector3(0,.009,-.286),Vector3(-.411,.009,0)]

func restore_hand(cards):
	# Replay committed moves without animations, including a card still in flight.
	for c in cards:
		g.play(c,g.turn!=0)
		play_number+=1
		if g.trick.size()==4:
			g.collect()
	trump.show()
	trump.queue_redraw()
	opening.restore(self)
	for id in 4: show_hand(id)
	choice=0
	for entry in g.trick:
		var n=make_card(entry[1])
		n.position=TABLE_SPOTS[entry[0]]
		n.rotation.x=-PI/2
		n.get_node("Sombra").show()
		n.scale=Vector3.ONE*1.98
		played.append(n)
	if play_number==40: finish_hand(false)
	else: next_turn()

func show_hand(id):
	if id!=0:
		var a=actors[id]
		a.count=g.hands[id].size()
		a.grip_count=float(a.count)
		for i in a.count:
			var tile=a.fan.get_child(i)
			var diff=i-(a.count-1)*.5
			tile.show()
			tile.position.x=diff*.029
			tile.rotation.z=-diff*.11
		return
	for i in g.hands[0].size():
		var n=make_card(g.hands[0][i])
		n.reparent(cam,false)
		n.position=Vector3(0,-.224,-.55+i*.001)
		n.rotation=Vector3.ZERO
		n.scale=Vector3.ONE*.69
		held.append(n)

func wait(s):
	await get_tree().create_timer(s,false).timeout

func start_clock():
	deadline=0
	if autoplay or (session and not session.host) or g.turn in offline_bots: return
	deadline=Time.get_ticks_msec()+TURN_MS
	if session: session.allow_move()

func notify_timeout():
	service.notify_player("Tempo esgotado · Carta automática")

func update_clock():
	var end=deadline
	if session and not session.host:
		end=session.clock_end if waiting and session.clock_step==[session.session_hand,play_number] else 0
	timer_label.visible=end>0 and g.turn==0
	head_clock.visible=end>0 and g.turn!=0
	if not end: return
	var remaining=end-Time.get_ticks_msec()
	var seconds=maxi(0,ceili(remaining/1000.0))
	var clock=timer_label if g.turn==0 else head_clock
	clock.text="%d s"%seconds
	clock.add_theme_color_override("font_color",Color("ff897c" if seconds<=5 else GOLD))
	if remaining<=0 and deadline>0:
		waiting=false
		notify_timeout()
		launch(g.choose(),true)

func next_turn():
	update_ui()
	start_clock()
	mode="play"
	if g.turn==0 and not autoplay:
		waiting=session!=null and not session.host
		if session and not session.can_play():
			awaiting_permission=true
			busy=true
			return
		busy=false
		var valid=g.legal()
		if not g.hands[0][choice] in valid: choice=g.hands[0].find(valid[0])
		return
	busy=true
	if session and (not session.host or g.turn not in offline_bots):
		waiting=true
		return
	await wait([.65,.57,.72,.86][g.turn]+turn_rng.randf_range(-.09,.22))
	if session and session.host and g.turn not in offline_bots and g.turn!=0:
		next_turn()
		return
	var c=g.choose()
	if g.turn==0 and not (g.exposed and c==g.up): choice=g.hands[0].find(c)
	launch(c)

func pose_card(i):
	var diff=i-(held.size()-1)*.5
	var active=i==choice and mode=="throw" and goal>0
	var h=smoothstep(.29,1.0,lift) if active else 0.0
	var x=-.063+diff*.048
	var y=-.217-diff*diff*.00125+(.034*smoothstep(0,.48,lift) if active else 0.0)-focus*.035
	var pos=Vector3(x,y,-.538+i*.003+.029*h)
	return pos.lerp(Vector3(.109,-.096,-.47),h)+Vector3.UP*.021*sin(h*PI)

func poll_room():
	if not session: return
	if mode=="end" and not scoreboard.writing and not session.host and not session.incoming.is_empty():
		deal()
		return
	if awaiting_permission and session.can_play():
		awaiting_permission=false
		next_turn()
		return
	if not waiting: return
	if session.host and g.turn in offline_bots:
		waiting=false
		next_turn()
		return
	var c=session.next_move()
	if c>=0:
		awaiting_permission=false
		waiting=false
		launch(c)

func _process(dt):
	if actors.size()<4: return
	poll_room()
	update_clock()
	var d=minf(dt,.05)
	environment_local.tick(d)
	var snacking=smoothstep(0,.35,elapsed)
	var k=1-exp(-d*15)
	var target=Vector3(0,.06,0) if g.turn==0 else actors[g.turn].base.position+Vector3.UP*.5
	if opening.active: target=Vector3.ZERO
	if opening.retrieving: target=opening.marker.position
	animate_people(d,Vector3(0,.84,1.8) if g.turn==0 and not busy else target)
	var resting_focus=.63 if g.dealer==0 and is_instance_valid(opening.marker) else 0.0
	# Ease into the camera move as well as out of it, even if a trick is interrupted.
	var view_target=1.0 if opening.active or opening.retrieving or played.size() else resting_focus
	focus_goal=lerpf(focus_goal,view_target,1.-exp(-d*7.))
	focus=lerpf(focus,focus_goal,1.-exp(-d*8.))
	cam.position.y=.84+.31*focus
	cam.position.z=1.865-.15*focus
	cam.rotation.y=lerpf(cam.rotation.y,look.x,k)
	cam.rotation.x=lerpf(cam.rotation.x,-.226-.186*focus+look.y+.00065*sin(phase*1.6),k)
	
	lift=move_toward(lift,goal,d*3.1)
	var hovered=-1
	if not busy and taking<0:
		hovered=card_at(cam.project_ray_normal(get_viewport().get_mouse_position()))
		if hovered>=0 and not g.hands[0][hovered] in g.legal(): hovered=-1
	for i in held.size():
		if opening.active and not opening.opened[0]: break
		var n=held[i]
		n.get_node("Selecao").visible=i==hovered
		var follow=1.-exp(-d*31.) if i==choice and goal>0 else k
		n.position=n.position.lerp(pose_card(i)-Vector3.UP*.163*snacking,follow)
		var diff=i-(held.size()-1)*.5
		n.rotation.z=lerpf(n.rotation.z,-diff*.052,k)
		n.rotation.x=lerpf(n.rotation.x,-.11,k)
	var edge=Vector3(-.28,-.255,-.52)
	if held.size()>0:
		edge=pose_card(0)+Vector3(-.074,-.039,.02)
		if choice==0 and goal>0: edge=Vector3(-.137-(held.size()-1)*.024,-.256-.035*focus,-.515)
	left.position=left.position.lerp(edge-Vector3.UP*.163*snacking,k)
	var rest=Vector3(.241,-.186+.003*sin(phase*2),-.413)
	if held.size()>0 and taking<0:
		rest=Vector3(.013+(held.size()-1)*.024,-.233-.019*focus,-.485)
	var dest=rest
	if held.size()>0 and goal>0:
		var grip=held[choice].position+Vector3(.065,-.036,.022)
		dest=rest.lerp(grip,smoothstep(.0,.32,lift))
		dest.y+=.043*sin(PI*smoothstep(.0,.35,lift))
	elif mode=="throw": dest=Vector3(.102,-.116,-.625)
	right.position=right.position.lerp(dest,1-exp(-d*25))
	environment_local.after_poses(d,g.dealer if mode=="pickup" else g.turn,mode=="play" and g.hands[0].size()>0 and g.trick.size()<4)
	if opening.active: opening.pose()
	if opening.retrieving: opening.pickup_pose()
	if opening.sliding: opening.slide_pose()
	for j in 2:
		var hand=left if j==0 else right
		var origin=Vector3((j*2-1)*.329,-.356,-.22)
		var wrist=hand.position+Vector3(-.012,-.018,.01) if j==0 else hand.position+Vector3(.014,-.01,.012)
		var extension=smoothstep(.57,1.32,-hand.position.z)
		var elbow=origin.lerp(wrist,.49*extension)+Vector3((j*2-1)*.149,-.217,.041)*extension
		upper_arms[j].visible=extension>.001
		if upper_arms[j].visible: bone(upper_arms[j],origin,elbow,.132)
		var cuff=wrist.move_toward(elbow,.066+.103*extension)
		bone(sleeves[j*2],elbow,cuff,.099+.01*extension)
		bone(sleeves[j*2+1],cuff,wrist,.069+.019*extension)
		if j==1:
			band.position=cuff
			band.quaternion=Quaternion(Vector3.UP,(wrist-elbow).normalized())
	follow_heads()


# Draw from the outside of the fan. Transfer the card to the wrist before
# extending the arm, so it leaves from exactly the same place at any FPS.
func draw_from_fan(id,c):
	var a=actors[id]
	var count=g.hands[id].size()-1
	var tile=a.fan.get_child(0)
	var n=make_card(c)
	n.reparent(a.body,false)
	n.position=a.body.to_local(tile.to_global(Vector3(0,.06,0)))
	n.basis=a.fan.basis*tile.basis*Basis(Vector3.UP,PI)
	n.scale=Vector3.ONE*.93
	var origin=n.position
	var initial=n.quaternion
	a.count=count
	a.fan.get_child(count).hide()
	for j in count:
		var tile_left=a.fan.get_child(j)
		var diff=j+1-count*.5
		tile_left.position.x=diff*.029
		tile_left.rotation.z=-diff*.11
	var duration=[0.,.55,.59,.63][id]
	var motion=create_tween()
	motion.tween_method(func(u):
		var withdraw=smoothstep(.03,.51,u)
		var play=smoothstep(.19,1.,u)
		var spread=smoothstep(.18,.84,u)
		for j in count:
			var diff=j+1-count*.5-.5*spread
			var other=a.fan.get_child(j)
			other.position.x=diff*.029
			other.rotation.z=-diff*.11
		a.reach=.17*withdraw+.83*play
		var grip=a.arms[0][2].position
		var curl=sin(PI*play)
		var held_at=grip+Vector3(.048+.04*play,.082-.048*play,.012+.091*play)
		n.position=origin.lerp(held_at,withdraw)+Vector3(-.052,.065,-.009)*sin(PI*withdraw)
		var tilt=Basis(Vector3.RIGHT,1.14*play)*Basis(Vector3.UP,PI-.27*curl)*Basis(Vector3.BACK,-.24*curl)
		n.quaternion=initial.slerp(tilt.get_rotation_quaternion(),withdraw)
		n.scale=Vector3.ONE*lerpf(.93,1.,withdraw)
		,0.,1.,duration)
	var done=motion.finished
	motion=null
	await done
	n.reparent(self)
	var retract=create_tween()
	retract.tween_method(func(u): a.reach=1.-smoothstep(.06,1.,u),0.,1.,.51)
	return n

func launch(c,expired=false):
	deadline=0
	timer_label.hide()
	head_clock.hide()
	if session and session.host: session.announce(c,expired)
	if g.turn==0 and not (g.exposed and c==g.up):
		choice=g.hands[0].find(c)
	busy=true
	var id=g.turn
	var n
	if g.exposed and c==g.up:
		mode="exposed"
		choice=maxi(0,choice)
		n=await opening.play_exposed()
	elif id==0:
		mode="throw"
		if not autoplay:
			goal=1
			await wait(maxf(.02,(1-lift)*.34))
		n=held.pop_at(choice)
		n.get_node("Selecao").hide()
		n.reparent(self)
		choice=maxi(0,mini(held.size()-1,choice))
		goal=0
		lift=0
	else:
		n=await draw_from_fan(id,c)
	fx(0)
	g.play(c,session!=null and not session.host and id!=0)
	play_number+=1
	played.append(n)
	var end=TABLE_SPOTS[id]
	var start=n.global_position
	var rot=n.quaternion
	var target=Quaternion.from_euler(Vector3(-PI/2,turn_rng.randf_range(-.047,.047),0))
	var sc=n.scale
	var tween=create_tween()
	tween.tween_method(func(t):
		# A shallow arc, slowing to a short slide as the leading edge meets the cloth.
		var u=1.-pow(1.-t,1.65)
		var fall=minf(1.,t/.89)
		var height=lerpf(start.y,end.y,fall*fall)
		n.position=start.lerp(end,u)
		n.position.y=height+.075*sin(fall*PI)
		if t>.89: n.get_node("Sombra").show()
		n.quaternion=rot.slerp(target,smoothstep(0,.84,t))
		n.scale=sc.lerp(Vector3.ONE*1.98,smoothstep(.09,.93,t))
		,0.0,1.0,.43)
	var tween_done=tween.finished
	tween=null
	await tween_done
	n.get_node("Sombra").show()
	mode="play"
	fx(1)
	if g.trick.size()==4: finish_trick()
	else: next_turn()

func finish_trick():
	var winner=g.winner()
	var p=winner[0]
	var index=g.trick.find(winner)
	played[index].get_node("Selecao").show()
	var pickup=g.exposed and g.wins[0]+g.wins[1]==2
	g.collect()
	if pickup:
		mode="pickup"
		if g.dealer==0 and taking>=0:
			returning=true
	for id in range(1,4): react[id]=1.0 if id%2==p%2 else -.8
	if p%2==0: fx(2)
	await wait(2.15)
	var to=Vector3(0,.18,1.35) if p==0 else actors[p].base.position*.82+Vector3.UP*.24
	for i in played.size():
		var card=played[i]
		card.get_node("Selecao").hide()
		card.get_node("Sombra").hide()
		var tw=create_tween()
		tw.tween_interval(.026*i)
		tw.tween_property(card,"position",Vector3(0,.012+i*.005,0),.27).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(card,"position",to,.37).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(card,"scale",Vector3.ONE*.1,.37)
		tw.tween_callback(card.queue_free)
	fx(0)
	await wait(.76)

	played.clear()
	if pickup:
		await opening.take_trump()
	if not g.hands[0].is_empty():
		next_turn()
		return
	finish_hand()

func winning_pair():
	var team=g.score.find(Rules.GOAL)
	if session:
		# Translate the local team to the same seat order on every client.
		var first=(session.seat+team)%2
		return [session.player_name(first),session.player_name(first+2)]
	return [g.NOMES[team] if team else "Joãozinho",g.NOMES[team+2]]

func victory_line(txt,y,height,fs,ink):
	var line=Label.new()
	victory.add_child(line)
	line.position=Vector2(20,y)
	line.size=Vector2(674,height)
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.add_theme_color_override("font_color",Color(ink))
	line.text=txt
	fit_name(line,665,fs)
	return line

func show_victory(hint):
	banner.text=""
	banner.position.y=236
	banner.size.y=314
	victory=Control.new()
	banner.add_child(victory)
	var heading=victory_line("Vitória",17,76,57,GOLD)
	heading.add_theme_font_override("font",font)
	var pair=winning_pair()
	victory_line("%s   e   %s"%pair,97,53,35,WHITE)
	victory_line("Última mão    ·    Nós  %d   –   %d  Eles"%g.points,162,36,21,"c3dcd4")
	var rule=ColorRect.new()
	victory.add_child(rule)
	rule.position=Vector2(77,222)
	rule.size=Vector2(560,1)
	rule.color=Color("c9934980")
	victory_line(hint,237,53,22,GOLD)

func finish_hand(animate=true):
	banner.hide()
	if animate:
		mode="count"
		var count=preload("res://contagem.gd").new()
		canvas.add_child(count)
		count.start(self)
		await count.finished
		count.queue_free()
	mode="end"
	banner.position.y=252
	banner.size.y=242
	var result=g.tally()
	scoreboard.set_marks(g.marks,animate)
	if scoreboard.writing:
		await scoreboard.finished_writing
	if autoplay:
		# Accelerated hands can finish before the real-time audio mixer does.
		if cup_sound.playing: await cup_sound.finished
		if scoreboard.sound.playing: await scoreboard.sound.finished
		assert(play_number==40 and held.is_empty())
		assert(g.points[0]+g.points[1]==120)
		print("TESTE OK ",g.points," ",g.wins)
		get_tree().quit()
		return
	var over=g.match_over()
	var hint="Clica para continuar   ·   "+("Nova partida" if over else "Dar cartas")
	if session and not session.host: hint="À espera de quem criou a sala…"
	var summary=result+"\nPontos   ·   Nós  %d   –   %d  Eles\n\n"%g.points
	if over: show_victory(hint)
	else: banner.text=summary+hint
	banner.show()

# Test the visible face of each card, front to back, rather than a screen-space radius.
func hits_card(card,ray):
	var inv=card.global_transform.affine_inverse()
	var hit=Plane(Vector3.BACK,0).intersects_ray(inv*cam.global_position,inv.basis*ray)
	return hit!=null and absf(hit.x)<=.072 and absf(hit.y)<=.105

func card_at(ray):
	for i in range(held.size()-1,-1,-1):
		if hits_card(held[i],ray): return i
	return -1

func _input(e):
	if session and session.screen!="game": return
	environment_local.look_around(e)
	if mode=="end":
		if scoreboard.writing or (session and not session.host): return
		if (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ENTER) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and banner.get_rect().has_point(e.position)):
			if g.match_over(): g.marks=[[],[]]
			deal()
		return
	if not (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT): return
	if banner.visible or taking>=0 or goal>0 or mode!="play": return
	var ray=cam.project_ray_normal(e.position)
	var index=card_at(ray)
	var exposed=g.exposed and g.dealer==0 and is_instance_valid(opening.marker) and hits_card(opening.marker,ray)
	if index>=0 or exposed:
		if busy or (deadline>0 and Time.get_ticks_msec()>=deadline): return
		var c=g.hands[0][index] if index>=0 else g.up
		if not c in g.legal():
			service.notify_player("Tens de assistir a "+g.TEXTO[g.suit(g.trick[0][1])].to_lower())
			return
		if index>=0: choice=index
		if session and not session.host:
			busy=true
			waiting=true
			session.submit(c)
		else: launch(c)
		return
	environment_local.click(ray,not g.hands[0].is_empty())
