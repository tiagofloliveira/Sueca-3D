extends "res://cinzeiro.gd"

const Extras=preload("res://acessorios.gd")
const Food=preload("res://petiscos.gd")
var props=Extras.DEFAULTS.duplicate()
var saucers=[]
var service=preload('res://servico.gd').new()
var snacks=[]
var places=[]
var coffee
var crema
var pieces=[]
var crumbs
var portions=[]
signal snack_started(id,kind)
signal item_changed(id,kind,amount)
var taking=-1
var elapsed=0.0
var returning=false
var consumed=false
var foley=[]

func table_spot(i):
	return Extras.spot(0,props[0],i)

func set_table():
	for i in 2:
		var pos=table_spot(i)
		var dish=node(self,pos)
		saucers.append(dish)
		cyl(dish,Vector3(0,.009,0),Vector3(.302,.019,.302),WHITE)
		ring(dish,Vector3(0,.019,0),.133,.004,"285898")
		ring(dish,Vector3(0,.019,0),.119,.002,GOLD)
		var item=node(self,pos+Vector3.UP*.02)
		places.append(item.position)
		snacks.append(item)
		if i==0:
			profile(item,[Vector2(0,0),Vector2(.046,0),Vector2(.06,.018),Vector2(.07,.109),Vector2(.063,.109),Vector2(.052,.026),Vector2(0,.016)],"fff3dc")
			ring(item,Vector3(0,.11,0),.067,.004,WHITE)
			ring(item,Vector3(0,.095,0),.069,.002,"245994")
			ring(item,Vector3(.079,.063,0),.033,.01,WHITE).rotation.x=PI/2
			letters(item,Vector3(0,.062,.068),"✥",.054,"245994")
			coffee=cyl(item,Vector3(0,.089,0),Vector3(.123,.002,.123),"3b190e")
			crema=ring(coffee.get_parent(),Vector3(0,.091,0),.057,.004,"be7a37")
		else:
			pieces=preload("res://nata.gd").assemble(item)
			crumbs=node(dish)
			for k in 18:
				var crumb_pos=Vector3(.089*sin(k*2),.020,.069*cos(k*4.4))
				var size=Vector3(.004+.002*(k%3),.0025,.003+.002*(k%4))
				var flake=shape(crumbs,crumb_pos,size,["bd5c15","dd8b2a","995021"][k%3])
				flake.rotation=Vector3(.24,k*1.65,.18)
	smoking_setup(table_spot(2),bool(props[0]&4))
	places.append(cigarette.position)
	snacks.append(cigarette)
	saucers.append(null)
	for i in [3,4]:
		var place=table_spot(i)
		var dish=node(self,place)
		var obj=node(self,place)
		if i==3:
			Food.beans(self,obj)
		else:
			shape(dish,Vector3(0,.003,0),Vector3(.171,.009,.171),"cf935d")
			shape(dish,Vector3(0,.008,0),Vector3(.157,.002,.157),"efcca0")
			ring(dish,Vector3(0,.009,0),.067,.002,"923421")
			obj.position.y+=.01
			Food.beer(self,obj)
		places.append(obj.position)
		snacks.append(obj)
		saucers.append(dish)
	reset_table()
	make_effects()

func reset_table():
	portions=Extras.stock(props[0])
	for piece in pieces: piece.show()
	crumbs.hide()
	coffee.show()
	crema.show()
	coffee.position.y=.089
	crema.position.y=.091
	coffee.scale.x=.123
	coffee.scale.z=.123
	crema.scale=Vector3.ONE

func make_effects():
	var rng=RandomNumberGenerator.new()
	rng.seed=177
	for n in 3:
		var audio=AudioStreamWAV.new()
		audio.format=AudioStreamWAV.FORMAT_16_BITS
		audio.mix_rate=22050
		var bytes=PackedByteArray()
		bytes.resize(26460)
		var low=0.0
		var pulse=0.0
		for i in 13230:
			var t=i/22050.0
			var noise=rng.randf_range(-1,1)
			low=lerpf(low,noise,.14)
			var v=0.0
			if n==0:
				v=.35*sin(13790*t)*exp(-17*t)+.18*sin(21330*t)*exp(-23*t)
			elif n==1:
				v=low*sin(PI*t/.6)*(.65+.16*sin(56*t))+.061*sin(2100*t+18*sin(32*t))*sin(PI*t/.6)
			else:
				if rng.randf()<.006: pulse=rng.randf_range(.12,.75)
				pulse*=.94
				v=(noise-low)*pulse*exp(-5*t)
			bytes.encode_s16(i*2,clampi(int(v*10800),-32767,32767))
		audio.data=bytes
		var player=AudioStreamPlayer.new()
		add_child(player)
		player.bus="SFX"
		player.stream=audio
		foley.append(player)

func begin_snack(i):
	if not (props[0] & (1<<i)) or service.pending[0] & (1<<i): return
	if taking>=0 or (i!=2 and portions[i]==0): return
	taking=i
	snack_started.emit(0,i)
	elapsed=0
	consumed=false
	returning=false

func snack_step(dt,camera):
	if taking<0: return
	if returning:
		if taking==2 and consumed and elapsed<.88:
			breath.global_position=camera.to_global(Vector3(.016,-.085,-.235))
			breath.restart()
			breath.emitting=true
			consumed=false
		elapsed=maxf(0,elapsed-dt*1.17)
		if elapsed==0:
			snacks[taking].position=places[taking]
			snacks[taking].rotation=Vector3(0,REST_YAW if taking==2 else 0,0)
			taking=-1
		return
	elapsed=minf(elapsed+dt,1.7)
	if elapsed>=1.28 and not consumed:
		consumed=true
		service.consume(0,taking)
		if taking!=2: foley[1 if taking in [0,4] else 2].play()
	if elapsed>=1.7:
		elapsed=1.41
		returning=true

func move_snack(camera,hand):
	if taking<0: return
	if taking==2:
		draw_smoke(camera,hand,elapsed,places[2])
		return
	var obj=snacks[taking]
	var pick=smoothstep(.35,1.21,elapsed)
	var sip=smoothstep(1.02,1.41,elapsed)
	if taking==3:
		var mouth=camera.to_global(Vector3(.009,-.071,-.125))
		var p=Food.pinch(obj,portions[3]+int(consumed),pick,mouth,not consumed)
		var grip=camera.to_local(p)+Vector3(.049,.036,.014)
		hand.position=hand.position.lerp(grip,smoothstep(0,.35,elapsed))
		return
	var near=Vector3(-.018,-.161,-.306) if taking==0 else Vector3(.014,-.154,-.256)
	if taking==4: near=Vector3(-.017,-.284,-.411)
	var approach=places[taking].lerp(camera.to_global(near),pick)
	approach.y+=.125*sin(PI*pick)
	obj.global_position=approach
	obj.rotation.x=(.78 if taking==0 else .19)*sip
	if taking==4: obj.rotation.x=.72*sip
	var grip_pos=Vector3(.15,.063,.008) if taking==0 else Vector3(.126,.031,.009)
	if taking==4: grip_pos=Vector3(.098,.103,.015)
	var weight=smoothstep(0,.36,elapsed)
	hand.position=hand.position.lerp(camera.to_local(obj.to_global(grip_pos)),weight)
	if returning and taking in [0,4] and elapsed<=.36 and consumed:
		foley[0].play()
		consumed=false




