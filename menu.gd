extends "res://rede.gd"

const CREAM="fff4da"
const GOLD="ffcc65"
const DEEP="0a2b36"
const SOFT="bcd8d7"
const PANEL="0a303afa"
const SAVE="user://preferencias.cfg"
const BUSES=["Master","Ambiente","SFX"]
enum DisplayMode { WINDOWED, BORDERLESS, FULLSCREEN, WINDOWED_FULLSCREEN }
const DISPLAY_NAMES=["Janela normal","Borderless","Fullscreen","Windowed Fullscreen"]
const DISPLAY_HINTS=[
	"Janela com moldura e barra de título.",
	"Sem moldura. Arrasta pelo topo ou redimensiona pelos cantos.",
	"Ecrã inteiro exclusivo com imagem em 16:9.",
	"Janela sem moldura que ocupa todo o ecrã."
]
var display_mode=DisplayMode.WINDOWED
var high_detail=true
var window_size=Vector2i(1280,720)
const Scene=preload("res://Mesa.tscn")
var levels=[90,80,85]
var fonts={}
var portraits=[]
var previews={}
var ui
var page
var bg
var shade
var screen=""
var hint
var field
var join_btn
var name_field
var roster_labels=[]
var code_label
var click_sound
var room_audio
var saved_face=0
var saved_items=3

func _ready():
	setup_network()
	roster_changed.connect(refresh_room)
	names_changed.connect(refresh_names)
	failed.connect(on_error)
	start_guest.connect(begin_table)
	init_settings()
	load_backdrop()
	for i in 4: portrait(i)
	for kind in ["nata","tremocos","fino"]: previews[kind]=preview_food(kind)
	home()

func init_settings():
	var config=ConfigFile.new()
	config.load(SAVE)
	high_detail=config.get_value("video","detalhe",true)
	var preference=int(config.get_value("video","modo",DisplayMode.WINDOWED))
	if preference>0 and preference<DISPLAY_NAMES.size():
		apply_display(preference)
	saved_face=clampi(int(config.get_value("perfil","face",0)),0,3)
	saved_items=int(config.get_value("perfil","mesa",3))
	if not Extras.valid(saved_items): saved_items=3
	for i in 3:
		if AudioServer.get_bus_index(BUSES[i])<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,BUSES[i])
		set_volume(i,config.get_value("som",BUSES[i],levels[i]))
	click_sound=AudioStreamPlayer.new()
	click_sound.bus="SFX"
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	var bytes=PackedByteArray()
	bytes.resize(7200)
	for i in 3600:
		var t=i/22050.0
		bytes.encode_s16(i*2,int(4400*(sin(t*4370)+.38*sin(t*9700))*exp(-41*t)*minf(1,t*1200)))
	stream.data=bytes
	click_sound.stream=stream
	add_child(click_sound)
	room_audio=preload("res://sala.gd").new()
	add_child(room_audio)
	room_audio.room_sound()

func set_volume(i,value):
	levels[i]=clampi(roundi(value),0,100)
	var bus=AudioServer.get_bus_index(BUSES[i])
	AudioServer.set_bus_mute(bus,levels[i]==0)
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.001,levels[i]*.01)))

func save_config():
	var config=ConfigFile.new()
	config.set_value("video","modo",display_mode)
	config.set_value("video","detalhe",high_detail)
	for i in 3: config.set_value("som",BUSES[i],levels[i])
	config.set_value("perfil","face",saved_face)
	config.set_value("perfil","mesa",saved_items)
	config.save(SAVE)

func load_backdrop():
	ui=CanvasLayer.new()
	ui.layer=5
	add_child(ui)
	bg=TextureRect.new()
	var image=Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://porto.png"))
	bg.texture=ImageTexture.create_from_image(image)
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ui.add_child(bg)
	bg.size=Vector2(1440,810)
	var river=ShaderMaterial.new()
	river.shader=preload("res://rio.gdshader")
	var water_mask=Image.new()
	water_mask.load_png_from_buffer(FileAccess.get_file_as_bytes("res://agua.png"))
	river.set_shader_parameter("water_mask",ImageTexture.create_from_image(water_mask))
	bg.material=river
	bg.add_child(preload("res://douro.gd").new())
	# Match the perspective of the plate in the illustrated foreground.
	var tart=put(bg,TextureRect.new(),1216,599,142,142)
	tart.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tart.texture=preview_food("esplanada")
	shade=TextureRect.new()
	var tex=GradientTexture2D.new()
	tex.gradient=Gradient.new()
	tex.gradient.offsets=PackedFloat32Array([0,.31,.57,1])
	tex.gradient.colors=PackedColorArray([Color("051d29ed"),Color("082735be"),Color("08273503"),Color("08273500")])
	tex.width=512
	shade.texture=tex
	shade.size=bg.size
	ui.add_child(shade)

func preview_viewport(resolution):
	var vp=SubViewport.new()
	vp.size=Vector2i(resolution,resolution)
	vp.transparent_bg=true
	vp.own_world_3d=true
	vp.msaa_3d=Viewport.MSAA_2X
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(vp)
	return vp

func preview_food(kind):
	var vp=preview_viewport(284 if kind=="esplanada" else 320 if kind=="fino" else 112)
	var model=preload("res://cafe.gd").new()
	vp.add_child(model)
	var props=preload("res://petiscos.gd")
	if kind in ["nata","esplanada"]: preload("res://nata.gd").assemble(model)
	elif kind=="fino": props.beer(model,model)
	else: props.beans(model,model)
	var camera=Camera3D.new()
	vp.add_child(camera)
	camera.fov=32
	camera.position=Vector3(0,.31,.31)
	camera.look_at(Vector3(0,.044,0))
	if kind=="esplanada":
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=.241
		camera.position=Vector3(0,.229,.46)
		camera.look_at(Vector3(0,.04,0))
	elif kind=="fino":
		camera.position=Vector3(.0,.285,.526)
		camera.look_at(Vector3(0,.141,0))
	elif kind=="tremocos":
		camera.position=Vector3(-.052,.45,.431)
		camera.look_at(Vector3(-.052,.044,0))
	light_preview(vp,camera)
	return vp.get_texture()

func portrait(id):
	var vp=preview_viewport(250)
	var model=preload("res://pessoas.gd").new()
	vp.add_child(model)
	model.actor(id,Vector3(0,0,-1))
	var a=model.actors[1]
	a.fan.hide()
	for corner in a.corners: corner.hide()
	a.teeth.hide()
	a.base.rotation.y=-.16
	for arm in a.arms:
		for part in arm: part.hide()
	var camera=Camera3D.new()
	camera.position=Vector3(0,.775,.82)
	camera.fov=33
	vp.add_child(camera)
	light_preview(vp,camera)
	portraits.append(vp.get_texture())

func light_preview(vp,camera):
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-32,-32,0)
	sun.light_energy=1.1
	vp.add_child(sun)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffeccd")
	env.ambient_light_energy=.81
	camera.environment=env

func font(weight=700,serif=false):
	var key=weight+int(serif)
	if not fonts.has(key):
		var f=SystemFont.new()
		f.font_names=["Georgia","DejaVu Serif"] if serif else ["Segoe UI","Segoe UI Symbol","DejaVu Sans"]
		f.font_weight=weight
		fonts[key]=f
	return fonts[key]

func put(parent,n,x,y,w,h):
	parent.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func box(fill,edge="",radius=18,border=2,depth=0):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(fill)
	s.set_corner_radius_all(radius)
	if edge!="":
		s.border_color=Color(edge)
		s.set_border_width_all(border)
	if depth:
		s.shadow_size=depth
		s.shadow_color=Color("02121b70")
		s.shadow_offset=Vector2(0,depth*.53)
	return s

func panel(x,y,w,h,fill=PANEL,edge="c69652",radius=26,depth=12):
	var p=put(page,Panel.new(),x,y,w,h)
	p.add_theme_stylebox_override("panel",box(fill,edge,radius,2,depth))
	return p

func txt(msg,x,y,w,h,sz=22,col=CREAM,align=0,weight=600,serif=false,parent=null):
	var l=put(page if parent==null else parent,Label.new(),x,y,w,h)
	l.text=msg
	l.add_theme_font_override("font",font(weight,serif))
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Color(col))
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

func icon(parent,kind,x,y,sz,col):
	if kind in previews:
		var pastry=put(parent,TextureRect.new(),x,y,sz,sz)
		pastry.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		pastry.texture=previews[kind]
		return pastry
	var art=put(parent,preload("res://icone.gd").new(),x,y,sz,sz)
	art.kind=kind
	art.ink=Color(col)
	return art

func button(msg,x,y,w,h,action,primary=false,kind="",sz=22):
	var b=put(page,Button.new(),x,y,w,h)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.text=msg
	b.add_theme_font_override("font",font(700))
	b.add_theme_font_size_override("font_size",sz)
	for mode in ["normal","hover","pressed","focus","disabled"]:
		var fill=GOLD if primary else "103e48f7"
		if mode=="hover": fill="ffe19c" if primary else "1b5962"
		if mode=="pressed": fill="eda545" if primary else "0a2731"
		if mode=="disabled": fill="264750"
		b.add_theme_stylebox_override(mode,box(fill,"fff0b0" if primary else "558086",15,2,4))
		if mode!="normal": b.add_theme_color_override("font_"+mode+"_color",Color(DEEP if primary else CREAM))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	b.add_theme_color_override("font_color",Color(DEEP if primary else CREAM))
	if kind!="":
		icon(b,kind,21,(h-31)*.5,31,DEEP if primary else GOLD)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.text=("            " if sz<=21 else "          ")+msg
	b.pressed.connect(func():
		click_sound.play()
		action.call())
	return b

func reset_page(which):
	screen=which
	if is_instance_valid(page):
		ui.remove_child(page)
		page.queue_free()
	page=Control.new()
	ui.add_child(page)
	page.size=Vector2(1440,810)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.visible=which=="home"
	bg.visible=which!="quit"
	bg.get_child(0).visible=which=="home"
	ui.show()
	if which!="home": panel(0,0,1440,810,"031c2b85","",0,0)
	page.modulate.a=.1
	create_tween().tween_property(page,"modulate:a",1.0,.14)

func home():
	get_window().title="Sueca 3D  •  v"+str(ProjectSettings.get_setting("application/config/version"))
	reset_page("home")
	for i in 4:
		var card=panel(252+i*38,78+absf(i-1.5)*7,60,78,"fff4d8","dba95b",8,5)
		card.pivot_offset=Vector2(30,102)
		card.rotation=(i-1.5)*.24
		txt(["♣","♥","♠","♦"][i],1,1,58,66,40,"b7382c" if i%2 else DEEP,1,700,false,card)
	for x in [0,1]:
		var title=txt(["Sueca","3D"][x],61+x*349,153,354 if x==0 else 193,132,106,CREAM if x==0 else GOLD,1,800,true)
		title.add_theme_color_override("font_shadow_color",Color("061a27"))
		title.add_theme_constant_override("shadow_offset_y",6)
	for x in [137,357]: panel(x,307,175,2,"eac170","",0,0)
	var diamond=panel(329,302,12,12,GOLD,"",1,0)
	diamond.pivot_offset=Vector2(6,6)
	diamond.rotation=PI/4
	button("Criar uma partida",104,363,462,72,create_pressed,true,"plus",26)
	button("Entrar numa partida",104,452,462,72,join_page,false,"enter",26)
	button("Opções",104,541,462,72,options,false,"gear",26)
	button("Sair para o ambiente de trabalho",104,630,462,72,exit_desktop,false,"power",21)

func exit_desktop():
	if screen=="exit": return
	screen="exit"
	click_sound.stop()
	room_audio.room.stop()
	await get_tree().create_timer(.12).timeout
	get_tree().quit()

func title_card(title):
	panel(377,148,686,514)
	txt("SUECA 3D",416,183,608,30,16,GOLD,1)
	txt(title,400,221,640,65,41,CREAM,1,700,true)

func apply_display(mode):
	var win=get_window()
	var area=DisplayServer.screen_get_usable_rect(win.current_screen)
	if win.mode==Window.MODE_WINDOWED:
		window_size=win.size
	display_mode=mode
	match mode:
		DisplayMode.FULLSCREEN,DisplayMode.WINDOWED_FULLSCREEN:
			win.borderless=false
			win.mode=Window.MODE_EXCLUSIVE_FULLSCREEN if mode==DisplayMode.FULLSCREEN else Window.MODE_FULLSCREEN
		_:
			win.mode=Window.MODE_WINDOWED
			win.borderless=mode==DisplayMode.BORDERLESS
			var available=area.size-Vector2i(32,64)
			var scale_factor=minf(1.0,minf(float(available.x)/window_size.x,float(available.y)/window_size.y))
			win.size=Vector2i(Vector2(window_size)*scale_factor)
			win.position=area.position+(area.size-win.size)/2

func select_display(mode):
	if display_mode==mode: return
	apply_display(mode)
	save_config()
	options()

func borderless_handle():
	var win=get_window()
	var pos=DisplayServer.mouse_get_position()-win.position
	var left=pos.x<12
	var right=pos.x>=win.size.x-12
	var top=pos.y<12
	var bottom=pos.y>=win.size.y-12
	if top and left: win.start_resize(DisplayServer.WINDOW_EDGE_TOP_LEFT)
	elif top and right: win.start_resize(DisplayServer.WINDOW_EDGE_TOP_RIGHT)
	elif bottom and left: win.start_resize(DisplayServer.WINDOW_EDGE_BOTTOM_LEFT)
	elif bottom and right: win.start_resize(DisplayServer.WINDOW_EDGE_BOTTOM_RIGHT)
	elif pos.y<28: win.start_drag()
	else: return false
	return true

func select_detail(value):
	high_detail=value
	save_config()
	options()

func options():
	reset_page("options")
	panel(364,38,712,734)
	txt("Opções",400,53,640,65,41,CREAM,1,700,true)
	txt("MODO DE ECRÃ",420,125,600,30,17,GOLD)
	for mode in DISPLAY_NAMES.size():
		button(DISPLAY_NAMES[mode],420+306*(mode%2),165+65*(mode/2),294,54,select_display.bind(mode),display_mode==mode,"",21)
	txt(DISPLAY_HINTS[display_mode],420,291,600,38,18,SOFT,1)
	txt("QUALIDADE 3D",420,352,200,40,17,GOLD)
	button("Normal",626,345,191,53,select_detail.bind(false),not high_detail,"",20)
	button("Alta",829,345,191,53,select_detail.bind(true),high_detail,"",20)
	panel(420,425,600,2,"44646b","",0,0)
	txt("SOM",420,445,600,30,17,GOLD)
	for i in 3:
		var y=479+i*57
		txt(["Volume geral","Ambiente","Efeitos (SFX)"][i],432,y,192,42,21)
		var value=txt(str(levels[i])+"%",918,y,90,42,21,GOLD,2)
		var slider=put(page,HSlider.new(),626,y+3,288,36)
		slider.mouse_filter=Control.MOUSE_FILTER_STOP
		slider.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		slider.max_value=100
		slider.step=1
		slider.value=levels[i]
		slider.add_theme_stylebox_override("slider",box("325560","",5))
		slider.get_theme_stylebox("slider").content_margin_top=5
		slider.get_theme_stylebox("slider").content_margin_bottom=5
		for style in ["grabber_area","grabber_area_highlight"]:
			slider.add_theme_stylebox_override(style,box(GOLD,"",5))
		slider.value_changed.connect(adjust.bind(i,value))
		slider.drag_ended.connect(func(_changed): click_sound.play())
	button("Voltar",420,674,600,60,home,true)

func adjust(level,i,label):
	set_volume(i,level)
	label.text=str(levels[i])+"%"
	save_config()

func join_page(reason=""):
	reset_page("join")
	title_card("Entrar numa partida")
	txt("Escreve ou cola os 6 caracteres do código da sala.",400,298,640,42,21,SOFT,1)
	field=put(page,LineEdit.new(),430,363,414,71)
	field.mouse_filter=Control.MOUSE_FILTER_STOP
	field.placeholder_text="Código da sala"
	field.alignment=HORIZONTAL_ALIGNMENT_CENTER
	field.max_length=6
	field.text_changed.connect(normalize_code)
	field.add_theme_font_override("font",font(700))
	field.add_theme_font_size_override("font_size",26)
	field.add_theme_stylebox_override("normal",box("07252e","46707a",13))
	field.add_theme_stylebox_override("focus",box("00000000",GOLD,13))
	field.text_submitted.connect(func(_v): connect_pressed())
	field.text=last_code()
	field.grab_focus()
	field.select_all()
	button("Colar",856,363,154,71,paste)
	hint=txt(reason,406,452,628,70,19,"ffcf94",1)
	button("Voltar",430,551,206,63,back_home)
	join_btn=button("Entrar",652,551,358,63,connect_pressed,true)

func normalize_code(value):
	var normalized=""
	for c in value.to_upper():
		if c in ABC: normalized+=c
	if normalized==value: return
	var caret=field.caret_column
	field.text=normalized
	field.caret_column=caret

func paste():
	if connecting: return
	var code=DisplayServer.clipboard_get().strip_edges().to_upper()
	if not valid_code(code):
		hint.text="Confirma os 6 caracteres do código da sala."
		return
	field.text=code
	hint.text=""
	field.grab_focus()
	field.caret_column=field.text.length()

func connect_pressed():
	if connecting: return
	var reason=join_room(field.text)
	if reason!="":
		hint.text=reason
		return
	hint.text="A ligar à sala…"
	join_btn.disabled=true

func create_pressed(local=false):
	create_room(local)
	_change(0,saved_face,saved_items)

func back_home():
	close_room()
	home()

func on_error(reason):
	if is_instance_valid(game): remove_table()
	join_page(reason)

func face_pic(parent,id,x,y,size_px):
	var pic=put(parent,TextureRect.new(),x,y,size_px,size_px)
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.texture=portraits[id]
	return pic

func copy_code():
	DisplayServer.clipboard_set(room_code())
	hint.text="Código copiado. Partilha-o com os teus amigos."

func toggle_item(i):
	var next=items[seat]^(1<<i)
	if not Extras.valid(next):
		hint.text="Retira um acessório antes de escolher outro."
		return
	choose_items(next)

func refresh_names():
	if screen!="room" or roster_labels.size()!=4: return
	for i in 4:
		var l=roster_labels[i]
		l.text=player_name(i) if players[i]!=0 else "Lugar livre"
		l.tooltip_text=l.text
		var sz=21
		while sz>13 and font().get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>194: sz-=1
		l.add_theme_font_size_override("font_size",sz)

func edit_name(raw):
	choose_name(raw)

func refresh_room():
	if playing: return
	var typing=screen=="room" and is_instance_valid(name_field) and name_field.has_focus()
	var draft=name_field.text if typing else chosen_name
	var caret=name_field.caret_column if typing else 0
	if screen=="join" and not host:
		choose_name(chosen_name)
		var preferred=saved_face if players[faces.find(saved_face)] in [0,players[seat]] else faces[seat]
		_pick.rpc_id(1,preferred,saved_items)
	saved_face=faces[seat]
	saved_items=items[seat]
	save_config()
	reset_page("room")
	page.modulate.a=1
	roster_labels.clear()
	button("Voltar",94,60,172,54,back_home,false,"back",19)
	txt("Sala de jogo",349,38,742,92,50,CREAM,1,700,true)
	panel(94,159,475,582)
	panel(591,159,755,582)
	txt("SEM LIGAÇÃO" if internet_error else "SALA ONLINE" if online else "REDE LOCAL",129,189,402,30,17,GOLD)
	code_label=txt(room_code(),129,226,341,54,36 if connected and not internet_error else 28,CREAM,0,700)
	if connected:
		var mono=SystemFont.new()
		mono.font_names=["Consolas","DejaVu Sans Mono"]
		code_label.add_theme_font_override("font",mono)
	if host and players.count(0)==3:
		if internet_error:
			button("Tentar de novo",386,180,148,42,create_pressed,false,"",15)
			button("Rede local",386,231,148,42,create_pressed.bind(true),false,"",15)
		else:
			button("Usar rede local" if online else "Jogar online",386,180,148,42,create_pressed.bind(online),false,"",15)
	if connected and not internet_error:
		var copy=button("",472,224,62,54,copy_code)
		icon(copy,"copy",14,10,34,GOLD)
		copy.tooltip_text="Copiar código"
		if online:
			txt("Partilha o código em privado com até 3 amigos.",129,282,420,39,16,SOFT)
		else: txt("Partilha apenas com quem está na mesma rede.",129,282,420,39,17,SOFT)
	elif internet_error and connected: txt("Convites indisponíveis. Podem começar a jogar.",129,282,420,39,16,SOFT)
	elif connecting: txt("A preparar o código pela Internet…",129,282,410,39,17,SOFT)
	else: txt("Sem ligação. Podes jogar com a IA.",129,282,410,39,17,SOFT)
	panel(129,334,405,2,"37626a","",0,0)
	txt("Escolhe a tua equipa",129,342,350,40,25,CREAM,0,700,true)
	txt(str(4-players.count(0))+" / 4",456,342,78,40,18,GOLD,2)
	roster_labels.resize(4)
	var waiting=players[seat] in swap_requests
	var offered=false
	for team in 2:
		var y=395+team*144
		var mine=team_of(seat)==team
		var places=[posmod(team-host_team,2),posmod(team-host_team,2)+2]
		var full=players[places[0]]!=0 and players[places[1]]!=0
		var accept=not mine and (players[places[0]] in swap_requests or players[places[1]] in swap_requests)
		offered=offered or accept
		var title="Equipa "+["A","B"][team]
		txt(title,129,y,175,36,21,GOLD if mine else CREAM,0,700)
		if mine:
			txt("A tua equipa",329,y,205,36,16,GOLD,2,700)
		else:
			var action="Cancelar pedido" if waiting else "Aceitar troca" if accept else "Pedir troca" if full else "Entrar"
			button(action,356,y-2,178,38,choose_team.bind(team_of(seat) if waiting else team),true,"",16)
		for j in 2:
			var i=places[j]
			var row=y+41+j*44
			var taken=players[i]!=0
			panel(130,row,39,39,"245561" if taken else "103d47","50747b",20,0)
			if taken: face_pic(page,faces[i],131,row,38)
			else: txt("+",130,row-2,39,39,24,SOFT,1)
			var l=txt("",181,row,198,39,20,CREAM if taken else SOFT,0,700)
			l.clip_text=true
			l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			roster_labels[i]=l
			var role="Pronto" if players[i] in ready_peers else "A aguardar"
			if i==seat: role="Tu · "+role
			elif i==0: role="Anfitrião · "+role.to_lower()
			if players[i] in swap_requests: role="Pediu troca" if i!=seat else "Tu   ·   A aguardar"
			txt(role if taken else "",380,row,154,39,15,GOLD if i==seat or players[i] in swap_requests else SOFT,2)
	panel(129,680,405,2,"37626a","",0,0)
	txt("À espera de uma troca com a outra equipa." if waiting else "Aceita a troca para mudar de equipa." if offered else "O teu parceiro fica sentado à tua frente.",129,689,405,34,16,SOFT,1)
	refresh_names()
	txt("A tua personagem",632,189,302,43,29,CREAM,0,700,true)
	txt("O teu nome",935,189,113,43,17,GOLD,2,700)
	name_field=put(page,LineEdit.new(),1062,184,239,52)
	name_field.mouse_filter=Control.MOUSE_FILTER_STOP
	name_field.max_length=NAME_LIMIT
	name_field.placeholder_text=PEOPLE[faces[seat]]
	name_field.text=draft
	name_field.clear_button_enabled=true
	name_field.tooltip_text="Até 16 caracteres. Em branco, usas o nome da personagem."
	name_field.add_theme_font_size_override("font_size",19)
	for state in ["normal","focus"]:
		var skin=box("07252e",GOLD if state=="focus" else "558086",12,2,0)
		skin.content_margin_left=12
		skin.content_margin_right=9
		name_field.add_theme_stylebox_override(state,skin)
	name_field.text_changed.connect(edit_name)
	name_field.text_submitted.connect(func(_value): name_field.release_focus())
	if typing:
		name_field.grab_focus()
		name_field.caret_column=caret
	for id in 4:
		var other=faces.find(id)
		var locked=players[other]!=0 and other!=seat
		var selected=faces[seat]==id
		var b=button("",632+id*170,252,159,168,choose_face.bind(id),selected)
		b.disabled=locked
		face_pic(b,id,18,1,123)
		txt(PEOPLE[id],0,123,159,39,19,DEEP if selected else CREAM,1,700,false,b)
		if locked:
			b.modulate=Color("ffffff72")
			b.tooltip_text="Personagem já escolhida"
		if selected: icon(b,"check",128,8,22,DEEP)
	txt("Acessórios de mesa",632,445,447,45,28,CREAM,0,700,true)
	txt("Escolhe até dois",1090,445,209,45,18,SOFT,2)
	for i in Extras.NAMES.size():
		var picked=bool(items[seat]&(1<<i))
		var b=button("",632+136*i,497,125,110,toggle_item.bind(i))
		if picked:
			for state in ["normal","hover","pressed"]:
				b.add_theme_stylebox_override(state,box("23565b" if state=="normal" else "2c6969",GOLD,16,3))
			icon(b,"check",99,8,18,GOLD)
		icon(b,["cafe","nata","fumo","tremocos","fino"][i],32,6,61,CREAM)
		txt(Extras.NAMES[i],0,68,125,31,16,CREAM,1,700,false,b)
	var confirmed=players[seat] in ready_peers
	var info="%d de %d prontos"%[ready_peers.size(),4-players.count(0)]
	if all_ready(): info="Todos prontos!"+(" A aguardar o anfitrião." if not host else "")
	elif players.count(0)>0: info+="   ·   A IA ocupa os lugares livres."
	hint=txt(info,620,617,697,38,18,SOFT,1)
	var ready_btn=button("Retirar confirmação" if confirmed else "Pronto",632,660,292,56,toggle_ready,not confirmed,"",19)
	if confirmed: icon(ready_btn,"check",20,16,24,GOLD)
	if host:
		var start=button("Iniciar partida",936,660,365,56,begin_table,all_ready(),"",22)
		start.disabled=not all_ready()
		if start.disabled:
			start.add_theme_color_override("font_disabled_color",Color("92adb1"))
			start.tooltip_text="Todos os jogadores têm de confirmar primeiro."
	else: button("Sair da sala",936,660,365,56,back_home)

func begin_table():
	if host and not all_ready(): return
	if is_instance_valid(game): return
	if host and players.count(0)==3:
		stop_bridge()
		connecting=false
	playing=true
	if host and net: net.refuse_new_connections=players.count(0)==3
	room_audio.room.stop()
	ui.hide()
	screen="game"
	var view=Scene.instantiate()
	configure(view)
	add_child(view)

func remove_table():
	get_tree().paused=false
	if is_instance_valid(game):
		remove_child(game)
		game.queue_free()
	game=null
	room_audio.room.play()

func leave_game():
	remove_table()
	back_home()

func resume():
	ui.hide()
	screen="game"

func _input(e):
	if screen=="exit": return
	if display_mode==DisplayMode.BORDERLESS and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if borderless_handle():
			get_viewport().set_input_as_handled()
			return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		if screen=="game":
			if game.banner.visible and game.mode!="end": return
			reset_page("quit")
			panel(417,254,606,304)
			txt("Sair da partida?",420,289,600,62,36,CREAM,1,700,true)
			txt("A sala será encerrada para todos." if host else "A IA vai ocupar o teu lugar.",430,359,580,46,21,SOFT,1)
			button("Continuar",459,449,244,64,resume,true)
			button("Sair para o menu",718,449,262,64,leave_game)
		elif screen=="quit": resume()
		elif screen!="home": back_home()
		get_viewport().set_input_as_handled()
