extends "res://lanche.gd"

var local_seats=[]
var servings=[null]
var customer=0
var next_break=0.0
var previous=0
var turn_order=[]
var table_rng=RandomNumberGenerator.new()
var cup_sound=AudioStreamPlayer.new()

func lay_places():
	table_rng.randomize()
	cup_sound.bus="SFX"
	cup_sound.stream=foley[0].stream
	cup_sound.volume_db=-8
	add_child(cup_sound)
	for id in range(1,4):
		var s={"items":[],"home":[],"liquid":null,"foam":null,"crumbs":null,"stock":[],"plan":[],"ash_count":0}
		s.action=-1
		s.queued=[]
		s.items.resize(Extras.NAMES.size())
		for k in Extras.EDIBLE:
			if not (props[id] & (1<<k)): continue
			var pos=Extras.spot(id,props[id],k)
			var angle=atan2(pos.x,-pos.z)
			var dish=saucers[k].duplicate()
			add_child(dish)
			dish.position=pos
			dish.scale=Vector3.ONE*.89
			var item=snacks[k].duplicate()
			add_child(item)
			item.position=pos+Vector3.UP*((places[k].y-.004)*.89)
			item.scale=Vector3.ONE*.89
			var local=actors[id].base.to_local(pos)
			item.rotation.y=actors[id].base.rotation.y+(PI if local.x<0 else 0)
			if k==3: item.rotation.y=-PI/2-angle
			if k==4: item.rotation.y=atan2(-pos.x,1.86-pos.z)
			if k==0:
				s.liquid=item.get_child(coffee.get_index())
				s.foam=item.get_child(crema.get_index())
			elif k==1:
				s.crumbs=dish.get_child(crumbs.get_index())
			dish.visible=bool(props[id]&(1<<k))
			item.visible=dish.visible
			s.items[k]=item
		var cig=cigarette.duplicate()
		add_child(cig)
		s.ash=[]
		if props[id]&4:
			var spot=Extras.spot(id,props[id],2)
			cig.rotation.y=atan2(spot.x,spot.z)
			cig.position=cigarette_place(spot,cig.rotation.y,s.ash)
		var tip=cig.get_child(ember.get_index())
		tip.material_override=tip.material_override.duplicate()
		tip.material_override.emission_energy_multiplier=.3
		var smoke=plume(23,1.32,.07)
		smoke.global_position=tip.global_position
		smoke.preprocess=smoke.lifetime
		cig.visible=bool(props[id]&4)
		smoke.emitting=cig.visible
		var exhale=plume(28,1.12,.19)
		exhale.one_shot=true
		exhale.explosiveness=.67
		exhale.initial_velocity_min=.19
		exhale.initial_velocity_max=.36
		exhale.spread=19
		s.tip=tip
		s.smoke=smoke
		s.exhale=exhale
		s.items[2]=cig
		for item in s.items: s.home.append(item.transform if item else Transform3D.IDENTITY)
		servings.append(s)

func apply_props():
	for i in snacks.size():
		snacks[i].visible=bool(props[0]&(1<<i))
		if i!=2: saucers[i].visible=snacks[i].visible
	haze.emitting=cigarette.visible

func start_local_breaks(seats):
	local_seats=seats
	customer=0
	previous=0
	next_break=table_rng.randf_range(1.7,3.8)
	turn_order.clear()
	for id in range(1,4):
		var s=servings[id]
		s.stock=Extras.stock(props[id])
		if not id in local_seats: continue
		s.ash_count=0
		plan_breaks(id)

func plan_breaks(id):
	var s=servings[id]
	s.plan.clear()
	var kinds=[]
	for k in Extras.NAMES.size():
		if props[id] & (1<<k): kinds.append(k)
	if kinds.size()==2 and table_rng.randi_range(0,1): kinds.reverse()
	for round_index in Extras.FULL.max():
		for k in kinds:
			if (k==2 and round_index<2) or s.stock[k]>round_index: s.plan.append(k)

# One visual track per chair. Only the local bot scheduler uses customer.
func queue_gesture(id,kind):
	if id<=0 or id>=4 or kind<0 or kind>=Extras.NAMES.size(): return
	if props[id]&(1<<kind): servings[id].queued=[kind]

func start_break(id,kind,remote=false):
	var s=servings[id]
	s.remote=remote
	s.action=kind
	s.timer=0.0
	s.duration=2.9
	if not remote:
		snack_started.emit(id,kind)
		customer=id
		previous=id
		s.duration=table_rng.randf_range(2.62,3.04)+(.32 if kind==2 else 0.0)
	var hand_x=actors[id].body.to_local(s.items[kind].global_position).x
	s.arm=1 if hand_x>0 else 0
	s.used=false
	s.interrupted=false
	s.puffed=false
	s.land=false

func choose_break(turn):
	if local_seats.is_empty(): return
	if turn_order.is_empty():
		var first=table_rng.randi_range(1,3)
		for j in 3:
			var seat=1+(first+j-1)%3
			if seat in local_seats: turn_order.append(seat)
	for id in turn_order:
		var s=servings[id]
		if s.action>=0 or service.pending[id] or id==turn or actors[id].reach>.02 or actors[id].count<1: continue
		if id==previous and turn_order.size()>1 and turn!=0: continue
		if s.plan.is_empty():
			if props[id]==4: s.plan.append(2)
			else: continue
		var k=s.plan[0]
		if k==2 and taking==2 and id==1: continue
		turn_order.erase(id)
		start_break(id,s.plan.pop_front())
		return
	next_break=.4

func update_breaks(dt,turn,allowed):
	for id in range(1,4):
		var s=servings[id]
		s.smoke.global_position=s.tip.global_position
		if s.action<0 and not s.queued.is_empty() and not service.pending[id] and actors[id].reach<.001:
			var kind=s.queued[0]
			s.queued=[]
			start_break(id,kind,true)
		if s.action>=0: animate_break(id,dt,turn)
	if not customer and allowed:
		next_break-=dt
		if next_break<=0: choose_break(turn)

func animate_break(id,dt,turn):
	var s=servings[id]
	var action=s.action
	var a=actors[id]
	# Humans can use a prop while deciding which card to play.
	var yield_turn=not s.remote and id==turn
	if yield_turn and not s.used and not s.interrupted:
		s.interrupted=true
		s.plan.push_front(action)
		s.timer=maxf(s.timer,s.duration-s.timer)
	s.timer+=dt*(5.0 if yield_turn else 1.0)
	if a.reach>.001: s.timer=s.duration
	var u=clampf(s.timer/s.duration,0,1)
	var hold=smoothstep(.0,.185,u)*(1-smoothstep(.827,1,u))
	var raise=smoothstep(.185,.46,u)*(1-smoothstep(.58,.827,u))
	var sip=smoothstep(.43,.51,u)*(1-smoothstep(.555,.66,u))
	var side=s.arm*2-1
	var home=s.home[action]
	var obj=s.items[action]
	var head=a.head
	var eye_aim=a.base.to_local(home.origin)
	var angle=clampf(atan2(eye_aim.x,eye_aim.z),-.62,.62)
	head.rotation.y=lerpf(head.rotation.y,angle*.45,hold)
	head.rotation.x=lerpf(head.rotation.x,-.32+.31*raise+.1*sip,hold)
	var lips=a.mouth.global_position
	var desired=head.global_basis
	var dest=lips
	var grip=Vector3.ZERO
	if action==0:
		desired=desired*Basis(Vector3.RIGHT,-.49*sip)
		dest=lips+desired*Vector3(0,-.106,.078)
		desired=desired*Basis(Vector3.UP,PI if side<0 else 0)
		grip=Vector3(.162,.057,0)
	elif action==1:
		dest=lips+desired*Vector3(0,-.037,.091-.028*sip)
		desired=desired*Basis(Vector3.UP,PI if side<0 else 0)
		grip=Vector3(.145,.014,.028)
	elif action==4:
		desired=desired*Basis(Vector3.RIGHT,-.65*sip)
		dest=lips+desired*Vector3(0,-.243,.053)
		grip=Vector3(side*.1,.114,.019)
	elif action==3:
		dest=Food.pinch(obj,s.stock[3]+int(s.used),raise,lips+desired.z*.034,not s.used and not s.interrupted)
	else:
		desired=desired*Basis(Vector3.UP,PI+side*.27)
		dest=lips-desired.z*.128
		grip=Vector3(-side*.087,0,.002)
		s.tip.material_override.emission_energy_multiplier=.3+2.6*sip
		if u>.63 and not s.puffed and not s.interrupted:
			s.puffed=true
			s.exhale.global_position=lips+head.global_basis.z*.065
			s.exhale.direction=head.global_basis.z+Vector3.UP*.28
			s.exhale.restart()
			s.exhale.emitting=true
	var hand_pos=dest+head.global_basis*Vector3(side*.046,.035,.038)
	if action!=3:
		var scale_factor=home.basis.get_scale()
		obj.global_position=home.origin.lerp(dest,raise)+Vector3.UP*.125*sin(PI*raise)
		obj.global_basis=home.basis.orthonormalized().slerp(desired.orthonormalized(),raise).scaled(scale_factor)
		hand_pos=obj.to_global(grip)
	var arm=a.arms[s.arm]
	var goal=a.body.to_local(hand_pos)
	var wrist=arm[2].position.lerp(goal,hold)
	wrist.y+=.092*sin(PI*hold)
	var elbow=Vector3(side*.47,.207+.11*raise,.239).lerp(wrist,.31)
	var pivot=Vector3(side*.286,.403,.016)
	var old_elbow=arm[0].position*2-pivot
	elbow=old_elbow.lerp(elbow,hold)
	bone(arm[0],pivot,elbow,.194)
	bone(arm[1],elbow,wrist,.141)
	arm[2].position=wrist
	# Keep the cards in the opposite hand, clear of the cup.
	a.fan.position.x=-side*.103*hold
	a.fan.position.y-=.079*hold
	a.fan.rotation.z+=side*.24*hold
	var support=a.arms[1-s.arm]
	var card_grip=a.fan.transform*Vector3(-side*(.041+.008*a.count),.006,.032)
	var resting=support[2].position.lerp(card_grip,hold)
	var support_elbow=2*support[0].position-Vector3(-side*.286,.403,.016)
	bone(support[1],support_elbow,resting,.141)
	support[2].position=resting
	if u>=(.44 if s.remote else .525) and not s.used and not s.interrupted:
		s.used=true
		if not s.remote: service.consume(id,action)
	if u>.825 and not s.land:
		s.land=true
		if not s.remote and action in [0,4]: cup_sound.play()
	if u>=1:
		obj.transform=home
		a.fan.position.x=0
		s.action=-1
		if not s.remote:
			customer=0
			next_break=table_rng.randf_range(2.4,4.2)
