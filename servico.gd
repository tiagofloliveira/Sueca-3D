extends Node
# Local service only. No deck, scores, RPCs or turn timers.
var table
var waiter
var tray
var prompt
var orders=[]
var pending=[0,0,0,0]
var active=-1
var cargo=[]
var patrol=1.91
var stage="idle"
var gait=0.0
var pace=0.0
var planted=[]
var stride_from=Vector3.ZERO
var stride_to=Vector3.ZERO
var step_phase=1.0
var swing=0
var step_duration=.28
var lean=.37
const FLOOR_Y=-.82
const WAIST=Vector3(0,-.80,0)
var route=[]
var speed=1.35
var item=-1
var time=0.0
var swapped=false
var delivered=false
var face=0.0
var stops=[Vector3(-1.49,1.02,.34),Vector3(1.47,1.02,.43),Vector3(.81,1.02,-1.375),Vector3(-.996,1.02,-1.26)]
var clock=0.0
var note_until=0.0
var notice=""
var bot_check=12.0

func setup(t):
	table=t
	waiter=t.server
	waiter.base.position=Vector3(2.63*cos(patrol),1.02,-2.445)
	waiter.base.rotation.y=-PI/2
	tray=t.tray
	prompt=t.label(Vector2(534,698),Vector2(372,40),"",17)
	prompt.hide()
	cargo.resize(t.Extras.NAMES.size())
	for k in t.Extras.EDIBLE:
		var obj=t.snacks[k].duplicate()
		tray.add_child(obj)
		obj.position=Vector3(0,.021,0)
		obj.scale=Vector3.ONE*.92
		obj.hide()
		cargo[k]=obj

func stock(id):
	return table.portions if id==0 else table.servings[id].stock

func items(id):
	return table.snacks if id==0 else table.servings[id].items

func home(id,k):
	return Transform3D(Basis.IDENTITY,table.places[k]) if id==0 else table.servings[id].home[k]

func notify_player(message):
	notice=message
	note_until=clock+2.25

func request(id,mask):
	if id!=0 and not id in table.local_seats: return false
	if pending[id] or (id==0 and table.taking>=0) or (id!=0 and table.customer==id): return false
	mask&=table.props[id]
	if not mask: return false
	var wanted=0
	for k in table.Extras.EDIBLE:
		if mask & (1<<k) and stock(id)[k]<table.Extras.FULL[k]: wanted|=1<<k
	if not wanted:
		if id==0: notify_player("Ainda tens a dose inteira.")
		return false
	pending[id]=wanted
	if id==0:
		orders.push_front(id)
		note_until=0
	else: orders.append(id)
	return true

func ui():
	var hint=""
	if pending[0]:
		var names=PackedStringArray()
		for k in table.Extras.EDIBLE:
			if pending[0] & (1<<k): names.append(["Café","Nata","","Tremoços","Fino"][k])
		var what=" e ".join(names)
		what=what.left(1)+what.substr(1).to_lower()
		hint=what+"   ·   "+("em fila" if active!=0 else "a servir" if stage=="serve" else "a caminho")
	if clock<note_until: hint=notice
	prompt.visible=not table.banner.visible and not hint.is_empty()
	if prompt.text!=hint:
		prompt.text=hint
		table.fit_name(prompt,356,17)

func dispatch():
	active=orders.pop_front()
	stage="collect"
	route=[Vector3(-1.45,1.02,-2.445)]

func go_to_seat():
	stage="approach"
	var order=[]
	for k in [3,0,1,4]:
		cargo[k].visible=bool(pending[active] & (1<<k))
		if cargo[k].visible: order.append(k)
	for j in order.size():
		var x=0.0 if order.size()==1 else [-.075,.145][j]
		cargo[order[j]].position=Vector3(x,.021,0)
	if active in [0,1]:
		var side=1 if active==1 else -1
		route=[Vector3(side*1.96,1.02,-2.445),Vector3(side*1.96,1.02,-1.78),Vector3(side*2.01,1.02,stops[active].z),stops[active]]
	else:
		route=[Vector3(stops[active].x,1.02,-2.38),stops[active]]

func leave():
	stage="leave"
	if active in [0,1]:
		var side=1 if active==1 else -1
		route=[Vector3(side*2.01,1.02,stops[active].z),Vector3(side*1.96,1.02,-1.78),Vector3(side*1.96,1.02,-2.445)]
	else: route=[Vector3(stops[active].x,1.02,-2.445)]
	if active!=0:
		table.plan_breaks(active)
	active=-1
	item=-1

func walk(dt):
	if route.is_empty(): return
	var target=route[0]
	var pos=waiter.base.position
	pos.y=1.02
	var delta=target-pos
	if delta.length()<.025:
		route.pop_front()
		return

	face=atan2(delta.x,delta.z)
	waiter.base.position=pos.move_toward(target,speed*dt)

func begin_item():
	for k in table.Extras.EDIBLE:
		if pending[active] & (1<<k):
			item=k
			break
	time=0.0
	swapped=false
	delivered=false
	stage="serve"
	var v=home(active,item).origin-waiter.base.position
	face=atan2(v.x,v.z)+.34
	v.y=0
	lean=clampf((v.length()-.32)*.96,.21,.65)

# Rendering a fresh item in the waiter's hand is not a delivery yet.
func display_amount(id,k,amount):
	var s=table.servings[id] if id else table
	if k==0:
		var liquid=s.liquid if id else table.coffee
		var foam=s.foam if id else table.crema
		liquid.visible=amount>0
		foam.visible=amount>0
		liquid.position.y=.089 if amount==2 else .051
		foam.position.y=liquid.position.y+.002
		var width=.123 if amount==2 else .111
		liquid.scale=Vector3(width,.002,width)
		foam.scale=Vector3.ONE*(1.0 if amount==2 else .92)
	elif k==1:
		s.crumbs.visible=amount<2
		for i in 2: items(id)[1].get_child(i).visible=i>=2-amount
	elif k==2:
		for i in s.ash.size(): s.ash[i].visible=i<amount
	else: table.Food.portion(items(id)[k],k,amount)

func set_amount(id,k,amount):
	if k==2:
		if id: table.servings[id].ash_count=amount
		else: table.smoulder=amount
	else:
		stock(id)[k]=amount
	display_amount(id,k,amount)

func consume(id,k):
	var amount=stock(id)[k]-1
	if k==2:
		var grains=table.servings[id].ash_count if id else table.smoulder
		amount=mini(18,grains+3)
	set_amount(id,k,amount)
	table.item_changed.emit(id,k,amount)

# Bend the two segments towards a pole in the same space as the endpoints.
func joint(a,b,pole,length_half):
	var axis=b-a
	var bend=pole.slide(axis.normalized()).normalized()
	return (a+b)*.5+bend*sqrt(maxf(.001,length_half*length_half-axis.length_squared()*.25))

func feet(dt,velocity):
	var base=waiter.base
	var stance=[]
	for i in 2:
		var rest=base.to_global(Vector3((i*2-1)*.139,0,0))
		rest.y=FLOOR_Y+.074
		stance.append(rest)
		if planted.size()<=i: planted.append(rest)
	if step_phase>=1:
		var next=1-swing
		if planted[next].distance_to(stance[next])<.055: next=swing
		if planted[next].distance_to(stance[next])>.055:
			swing=next
			stride_from=planted[swing]
			step_duration=clampf(.36-velocity.length()*.1,.19,.33)
			stride_to=stance[swing]+velocity*step_duration*1.35
			step_phase=0
	step_phase=minf(1,step_phase+dt/step_duration)
	if stride_to!=Vector3.ZERO:
		var lift=sin(step_phase*PI)*minf(.105,stride_from.distance_to(stride_to)*.22)
		planted[swing]=stride_from.lerp(stride_to,smoothstep(0,1,step_phase))+Vector3.UP*lift
		if step_phase>=1: stride_to=Vector3.ZERO
	for i in 2:
		var leg=waiter.legs[i]
		var side=i*2-1
		var hip=WAIST+Vector3(side*.132,0,0)
		# Keep the support foot within reach when rounding a corner or braking.
		var grounded=stance[i]
		grounded.y=planted[i].y
		planted[i]=grounded.move_toward(planted[i],.315)
		var ankle=base.to_local(planted[i])
		var knee=joint(hip,ankle,Vector3(side*.09,0,1),.501)
		table.bone(leg[0],hip,knee,.205)
		table.bone(leg[1],knee,ankle,.167)
		leg[2].position=knee
		leg[3].position=ankle
		leg[3].rotation.y=side*.09

func pose_arm(i,point):
	var side=i*2-1
	var arm=waiter.arms[i]
	var shoulder=Vector3(side*.215,-.332,0)
	# Let the shoulder follow the last few centimetres of a long reach.
	shoulder=shoulder.move_toward(point,clampf(shoulder.distance_to(point)-.704,0,.086))
	var elbow=joint(shoulder,point,Vector3(side*.62,-1,-.48),.356)
	table.bone(arm[0],shoulder,elbow,.157)
	table.bone(arm[1],elbow,point,.115)
	arm[2].position=point
	arm[3].position=elbow

func pose_body(reach):
	var body=waiter.body
	body.rotation.x=lean*reach
	body.position=WAIST-body.basis*WAIST
	waiter.head.rotation.x=-.07+.035*sin(clock*2.7)+.09*reach
	waiter.head.rotation.y=.18*sin(clock*1.13)*(1-reach)
	var transfer=0.0
	if stage=="serve":
		transfer=smoothstep(.57,.98,time)*(1-smoothstep(1.13,1.56,time))
		if item==1 and not swapped and stock(active)[1]==0: transfer=reach
	tray.position=Vector3(.29+.035*reach-.145*transfer,-.535-.045*reach,.53+.065*reach)
	pose_arm(1,body.to_local(tray.to_global(Vector3(-.018,-.069,-.049))))
	pose_arm(0,Vector3(-.37,-.91,.083+.16*pace*sin(gait)))

func serve(dt):
	time+=dt
	var t=time
	var obj=items(active)[item]
	var target=home(active,item)
	var source=cargo[item]
	var reach=smoothstep(.04,.44,t)*(1-smoothstep(1.86,2.18,t))
	pose_body(reach)
	var pos=source.global_position
	var pickup=target.origin
	var hand=pos
	if t<1.02 and item==1 and stock(active)[1]==0:
		hand=pos
	elif t<1.02:
		# Pick up the used cup or remains before putting down the fresh order.
		var u=smoothstep(.48,.91,t)
		var dest=tray.to_global(Vector3(-.20,.035,-.115))
		hand=pickup.lerp(dest,u)+Vector3.UP*.135*sin(u*PI)
		hand=hand.lerp(pos,smoothstep(.91,1.02,t))
		obj.global_position=hand
		if t>.91: obj.hide()
	else:
		var u=smoothstep(1.09,1.83,t)
		hand=pos.lerp(pickup,u)+Vector3.UP*.14*sin(u*PI)
		if not swapped:
			swapped=true
			display_amount(active,item,table.Extras.FULL[item])
			obj.show()
			source.hide()
		obj.global_position=hand
	var grip=waiter.body.to_local(hand+Vector3.UP*.068)-Vector3.RIGHT*.093
	pose_arm(0,waiter.arms[0][2].position.lerp(grip,reach))
	if t>=1.83 and not delivered:
		delivered=true
		var full=table.Extras.FULL[item]
		set_amount(active,item,full)
		table.item_changed.emit(active,item,full)
	if t>=2.18:
		obj.transform=target
		table.cup_sound.play()
		pending[active]&=~(1<<item)
		if pending[active]: begin_item()
		else: leave()

func tick(dt):
	clock+=dt
	ui()
	bot_check-=dt
	if bot_check<=0:
		bot_check=5.0
		for id in table.local_seats:
			if stock(id).max()==0 and not pending[id] and (table.props[id]&~4): request(id,table.props[id])
	var before=waiter.base.position
	if stage=="idle":
		if orders.size(): dispatch()
		else:
			patrol+=dt*.264
			waiter.base.position.x=2.63*cos(patrol)
			waiter.base.position.z=-2.445
			face=-1.57*tanh(6*sin(patrol))
		
	elif stage!="serve":
		walk(dt)
		if route.is_empty():
			if stage=="collect": go_to_seat()
			elif stage=="approach": begin_item()
			elif stage=="leave":
				patrol=acos(clampf(waiter.base.position.x/2.63,-1,1))
				stage="idle"
	waiter.base.rotation.y=lerp_angle(waiter.base.rotation.y,face,1-exp(-dt*8))
	var velocity=(waiter.base.position-before)/maxf(.001,dt)
	velocity.y=0
	pace=lerpf(pace,minf(1,velocity.length()),1-exp(-dt*12))
	gait+=velocity.length()*dt*8
	waiter.base.position.y=1.02-.017*pace*absf(sin(gait))
	feet(dt,velocity)
	if stage=="serve": serve(dt)
	else: pose_body(0)
