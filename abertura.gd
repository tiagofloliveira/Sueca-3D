extends Node
# The rules own the cards. This timeline only moves their 3D representations.
var table
var rules
var stack=[]
var marker
var retrieving=false
var sliding=false
var slide_time=0.0
var pickup_time=0.0
var slot=0
var time=0.0
var cue=0
var active=false
var opened=[false,false,false,false]
const DEAL_START=6.86
const INTERVAL=.60
const STAGGER=.009
const FLIGHT=.49
const LIFT_TIME=.69
const KEEP_START=8.65
const KEEP_END=9.43
const TIMES=[.34,.88,.99,1.10,1.21,1.32,1.43,1.77,2.77,3.54,4.16,5.04,5.62,6.42,7.23,7.83,8.43,8.64,9.03]
# Local seat order: player, Manuel, Rosa, Tio Quim. Leave the centre free for tricks.
const TRUMP_SPOTS=[
	Vector3(.56,.013,.399),
	Vector3(.792,.013,-.037),
	Vector3(.335,.013,-.53),
	Vector3(-.746,.013,-.004)
]
const TRUMP_SCALES=[1.49,1.77,1.77,1.43]
const UP=Vector3.UP
# Card thickness in the unopened deck, before fanning.
const GAP=.00155

func outward(id):
	return Vector3.BACK if id==0 else table.actors[id].base.position.normalized()

func across(id):
	return UP.cross(outward(id))

func seat(id):
	return outward(id)*.68+UP*.009

func deck_lift(t):
	return .153*smoothstep(5.13,5.63,t)

func arrival(batch):
	# A pile is ready as soon as its tenth card lands.
	return DEAL_START+batch*INTERVAL+9*STAGGER+FLIGHT

func open_packet(id,batch,t):
	var count=rules.hands[id].size()
	var first=1+batch*10
	var dealer=id==rules.dealer
	var begin=KEEP_START if dealer else arrival(batch)
	var end=KEEP_END if dealer else begin+LIFT_TIME
	var origin=seat(id)+UP*deck_lift(t) if dealer else outward(id)*.53+UP*.009
	var yaw=atan2(outward(id).x,outward(id).z) if dealer else id*PI*.5
	var u=smoothstep(begin,end,t)
	var spread=smoothstep(begin+.25,end,t)
	if id!=0: table.actors[id].grip_count=spread*count
	if id==0 and table.held.is_empty(): table.show_hand(0)
	for i in count:
		var back_card=stack[first+i]
		var start=origin+UP*(count-1-i)*GAP
		var basis_from=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-PI*.5)
		var diff=i-(count-1)*.5
		var card=back_card
		var dest
		var basis_to
		var size
		if id==0:
			back_card.hide()
			card=table.held[i]
			basis_from=basis_from*Basis(Vector3.UP,PI)
			dest=table.cam.to_global(Vector3(-.063,-.217-.035*table.focus,-.538+(count-1)*.0015))
			basis_to=table.cam.global_basis*Basis(Vector3.RIGHT,-.11)
			size=lerpf(1.15,.69,u)
		else:
			var fan=table.actors[id].fan
			var turn=Basis(Vector3.BACK,-diff*.11*spread)
			dest=fan.to_global(Vector3(diff*.029*spread,0,i*.0015)+turn*Vector3(0,.06,0))
			basis_to=fan.global_basis*turn
			size=lerpf(1.0,.81,u)
		var pos=start.lerp(dest,u)+UP*.105*sin(u*PI)
		var facing=basis_from.slerp(basis_to.orthonormalized(),u)
		if id==0:
			var middle=origin+UP*((count-1)*GAP*.5)
			pos=middle.lerp(dest,u)+UP*.105*sin(u*PI)
			pos+=facing*Vector3(diff*.048*spread,-diff*diff*.00125*spread,diff*lerpf(GAP,.003,u))
			facing=facing*Basis(Vector3.BACK,-diff*.052*spread)
		card.global_transform=Transform3D(facing.scaled(Vector3.ONE*size),pos)
	if t>=end:
		opened[id]=true
		if id!=0:
			for i in count: stack[first+i].hide()
			table.show_hand(id)

func back():
	var n=table.node(table)
	table.cards.back(n,Vector3.ZERO,.166,.238)
	return n

func frame(t):
	time=t
	while cue<TIMES.size() and t>=TIMES[cue]:
		table.fx(0)
		cue+=1
	var sh=rules.shuffler
	var cut=rules.cutter
	var dealer=rules.dealer
	table.trump.visible=t>=5.94
	var center=seat(sh)
	var axis=across(sh)
	var yaw=atan2(outward(sh).x,outward(sh).z)
	var opening=smoothstep(.22,.74,t)
	var a=smoothstep(1.47,1.98,t)
	var pass1=smoothstep(2.04,2.86,t)
	var pass2=smoothstep(4.29,5.15,t)
	for batch in 4:
		var id=(rules.first+batch)%4
		var begin=KEEP_START if id==dealer else arrival(batch)
		if t>=begin and not opened[id]: open_packet(id,batch,t)
	for i in 40:
		var n=stack[i]
		var j=posmod(i+rules.cut_size,40)
		var side=1 if j%2 else -1
		var h=(39-j)*GAP
		var pos=center+UP*h
		var spin=yaw
		if t<2.04:
			var drop=smoothstep(.76+(39-j)*.015,1.01+(39-j)*.015,t)
			var spread=opening*(1-a)
			var offset=spread*(.123-.064*drop)
			pos+=axis*side*offset
			pos.y+=spread*(1-drop)*(.088-h*.43)+.055*sin(opening*PI)
			spin-=side*.25*spread*(1-drop)
			spin+=side*.098*spread
		elif t<2.86:
			pos=seat(sh).lerp(seat(cut),pass1)+UP*(h+.034*sin(PI*pass1))
			spin+=PI*pass1
		elif t<4.29:
			var upper=j<rules.cut_size
			var u=smoothstep(2.94,3.55,t) if upper else smoothstep(3.63,4.23,t)
			var x=.286*u
			pos=seat(cut)+across(cut)*x+UP*(lerpf(h,(39-i)*GAP,u)+.158*sin(PI*u))
			spin=yaw+PI+.09*u
		else:
			var from=seat(cut)+across(cut)*.286
			var base=from.lerp(seat(dealer),pass2)+UP*deck_lift(t)
			pos=base+UP*((39-i)*GAP+.037*sin(PI*pass2))
			spin=lerp_angle(yaw+PI+.09,atan2(outward(dealer).x,outward(dealer).z),pass2)
			if i==0 and t>=5.24:
				n.hide()
				marker.show()
				marker.get_node("Sombra").visible=t>6.63
				var flip=smoothstep(5.32,6.04,t)
				var slide=smoothstep(5.92,6.67,t)
				marker.position=pos.lerp(TRUMP_SPOTS[dealer],slide)+UP*(.207*sin(PI*flip)+.066*sin(PI*slide))
				marker.rotation=Vector3(PI*.5-PI*flip,lerp_angle(spin,0.0,flip),0)
				marker.scale=Vector3.ONE*lerpf(1.15,TRUMP_SCALES[dealer],flip)
				continue
			if i>0 and t>=DEAL_START:
				var batch=floori((i-1)/10.0)
				var id=(rules.first+batch)%4
				if t>=(KEEP_START if id==dealer else arrival(batch)): continue
				var index=(i-1)%10
				var start=DEAL_START+batch*INTERVAL+index*STAGGER
				var u=smoothstep(start,start+FLIGHT,t)
				var pile=outward(id)*.53+UP*(.009+(9-index)*GAP)
				pos=pos.lerp(pile,u)+UP*(.151*sin(u*PI))
				spin=lerp_angle(spin,id*PI*.5,u)+.18*sin(u*PI)
		n.position=pos
		n.rotation=Vector3(-PI*.5,spin,0)

func make_marker():
	marker=table.make_card(rules.up)
	var tag=table.node(marker)
	tag.name="Faixa"
	var label=table.letters(tag,Vector3(0,.113,.003),"TRUNFO",.020,table.INK)
	label.font=table.card_font
	label.scale.y=1.55
	table.shape(tag,Vector3(0,.113,.0017),Vector3(.105,.026,.001),"ffc456")
	marker.get_node("Selecao").show()
	marker.hide()

func restore(game):
	table=game
	rules=game.g
	opened.fill(true)
	if rules.exposed:
		make_marker()
		marker.position=TRUMP_SPOTS[rules.dealer]
		marker.rotation.x=-PI/2
		marker.scale=Vector3.ONE*TRUMP_SCALES[rules.dealer]
		marker.show()
		marker.get_node("Sombra").show()

func play(game):
	table=game
	rules=game.g
	cue=0
	opened.fill(false)
	active=true
	for i in 40: stack.append(back())
	make_marker()
	frame(0.0)
	var tween=create_tween()
	tween.tween_method(frame,0.0,KEEP_END,KEEP_END)
	var tween_done=tween.finished
	tween=null
	await tween_done
	active=false
	for card in stack: card.queue_free()
	stack.clear()

func hand(id,index,goal,w):
	if w<=0: return
	if id==0:
		var palm=table.left if index==0 else table.right
		palm.position=palm.position.lerp(table.cam.to_local(goal),w)
		return
	index=1-index
	var side=index*2-1
	var actor=table.actors[id]
	var arm=actor.arms[index]
	var wrist=arm[2].position.lerp(actor.body.to_local(goal),w)
	var shoulder=Vector3(side*.286,.403,.016)
	var elbow=shoulder.lerp(wrist,.49)+Vector3(side*.162,-.153,.014)
	table.bone(arm[0],shoulder,elbow,.194)
	table.bone(arm[1],elbow,wrist,.141)
	arm[2].position=wrist

func pose():
	var t=time
	var sh=rules.shuffler
	var cut=rules.cutter
	var dealer=rules.dealer
	var s=smoothstep(.0,.32,t)*(1-smoothstep(2.29,2.69,t))
	var progress=smoothstep(2.04,2.86,t)
	for i in 2:
		var side=i*2-1
		var p=seat(sh).lerp(seat(cut),minf(progress,.24))
		var split=smoothstep(.22,.74,t)*(1-smoothstep(1.47,1.98,t))
		p+=across(sh)*side*(.133+split*(.103-.057*smoothstep(.93,1.52,t)))
		p+=UP*(.056+.071*split*(1.-smoothstep(.85,1.63,t))+.048*sin(smoothstep(.22,.74,t)*PI))
		hand(sh,i,p,s)
	var c=smoothstep(2.44,2.99,t)*(1-smoothstep(4.54,4.93,t))
	for i in 2:
		var u=smoothstep(2.94,3.55,t) if i else smoothstep(3.63,4.23,t)
		var p=seat(cut)+across(cut)*(.286*u+(i*2-1)*.118)
		p+=UP*(.055+.158*sin(PI*u)+.033*(1-u if i else u))
		p+= (seat(dealer)-seat(cut)-across(cut)*.286)*minf(.30,smoothstep(4.29,5.15,t))
		hand(cut,i,p,c)
	var d=smoothstep(4.83,5.31,t)*(1-smoothstep(9.20,KEEP_END,t))
	var base=seat(dealer)+UP*(deck_lift(t)+.049-.034*smoothstep(6.86,KEEP_START,t))
	if opened[dealer]:
		pass
	elif t>=KEEP_START:
		var cards=table.held if dealer==0 else stack
		var first=0 if dealer==0 else stack.size()-rules.hands[dealer].size()
		for i in 2:
			var index=first if (i==0)==(dealer==0) else cards.size()-1
			var edge=cards[index].global_position
			var grip=edge+across(dealer)*(i*2-1)*lerpf(.113,.044,smoothstep(KEEP_START,KEEP_END,t))
			hand(dealer,i,grip-UP*.045*smoothstep(KEEP_START,KEEP_END,t),d)
	else:
		hand(dealer,0,base-across(dealer)*.128,d)
	var goal=base+across(dealer)*.128
	if t>=5.24 and t<6.72:
		var weight=smoothstep(5.24,5.5,t)*(1-smoothstep(6.03,6.46,t))
		goal=goal.lerp(marker.position+across(dealer)*.132+UP*.032,weight)
	if t>=6.86 and t<KEEP_START:
		var b=mini(2,floori((t-6.86)/.60))
		var u=clampf((t-6.86-b*.60)/.6,0,1)
		var aim=(outward((rules.first+b)%4)*.53-base).normalized()
		goal+=(aim*.254+UP*.107)*sin(PI*u)
	if t<KEEP_START: hand(dealer,1,goal,d)
	for batch in 3:
		var id=(rules.first+batch)%4
		if opened[id]: continue
		var elapsed=t-arrival(batch)
		var reach=smoothstep(-.29,0,elapsed)*(1-smoothstep(.57,LIFT_TIME,elapsed))
		if reach<=0: continue
		var lift=smoothstep(0,LIFT_TIME,elapsed)
		for i in 2:
			var side=i*2-1
			var edge=outward(id)*.53+UP*.053
			if elapsed>=0:
				var index=0 if (i==0)==(id==0) else 9
				var card=table.held[index] if id==0 else stack[1+batch*10+index]
				edge=card.global_position+UP*lerpf(.022,-.045,lift)
			var grip=edge+across(id)*side*lerpf(.126,.047,lift)
			hand(id,i,grip,reach)

func take_trump():
	var id=rules.dealer
	slot=rules.hands[id].find(rules.up)
	retrieving=true
	pickup_time=0.0
	var motion=create_tween()
	motion.tween_property(self,"pickup_time",.46,.46).from(0.0)
	motion.tween_callback(table.fx.bind(0))
	motion.tween_property(self,"pickup_time",1.35,.89)
	var motion_done=motion.finished
	motion=null
	await motion_done
	pickup_pose()
	retrieving=false
	if id==0:
		marker.reparent(table.cam)
		table.held.insert(slot,marker)
		if table.choice>=slot: table.choice+=1
	else:
		var actor=table.actors[id]
		actor.count+=1
		actor.fan.get_child(slot).show()
		marker.queue_free()
	marker=null
	table.fx(0)
	await table.wait(.23)

func pickup_pose():
	var id=rules.dealer
	var t=pickup_time
	var lift=smoothstep(.43,1.31,t)
	var reach=smoothstep(0,.42,t)*(1-smoothstep(1.13,1.35,t))
	var spread=smoothstep(.78,1.25,t)
	var turn=smoothstep(.53,1.14,t) if id==0 else smoothstep(.83,1.23,t)
	var start=TRUMP_SPOTS[id]
	var dest
	var facing
	var side=1
	var size=.69
	var count=rules.hands[id].size()
	if id==0:
		# Open the sorted slot, keeping the other cards in the left hand.
		for i in table.held.size():
			var index=i+int(i>=slot)
			var card=table.held[i]
			card.position=card.position.lerp(local_slot(index,count),spread)
			card.rotation.z=lerpf(card.rotation.z,-(index-(count-1)*.5)*.052,spread)
		dest=table.cam.to_global(local_slot(slot,count))
		facing=table.cam.global_basis*Basis.from_euler(Vector3(-.11,0,-(slot-(count-1)*.5)*.052))
	else:
		var actor=table.actors[id]
		side=1 if across(id).dot(start)>0 else -1
		var fan=actor.fan
		for i in count:
			var tile=fan.get_child(i)
			var diff=i-(count-2+spread)*.5
			tile.position.x=diff*.029
			tile.rotation.z=-diff*.11
		var last=fan.get_child(slot)
		dest=last.to_global(Vector3(0,.06,0))
		facing=last.global_basis*Basis(Vector3.UP,PI)
		size=.93
	var arc=sin(lift*PI)
	marker.position=start.lerp(dest,lift)+UP*(.226*arc)+across(id)*side*.068*arc
	if id!=0: marker.position-=outward(id)*.178*arc
	var pitch=-PI*.5+(.47*arc if id!=0 else 0.0)
	marker.basis=Basis(Vector3.RIGHT,pitch).slerp(facing.orthonormalized(),turn)
	marker.scale=Vector3.ONE*lerpf(TRUMP_SCALES[id],size,turn)
	var flat=t<(.68 if id==0 else .92)
	marker.get_node("Sombra").visible=lift<.01
	marker.get_node("Faixa").visible=flat
	marker.get_node("Selecao").visible=flat
	var grip=marker.position+across(id)*side*lerpf(.117,.075,lift)+UP*(.064-.087*lift)
	if id!=0: grip+=outward(id)*(.094*arc)
	hand(id,1 if side>0 else 0,grip,reach)

func local_slot(index,count):
	var diff=index-(count-1)*.5
	return Vector3(-.063+diff*.048,-.217-diff*diff*.00125-table.focus*.035,-.538+index*.003)

# Move the actual exposed card into the normal play animation, leaving the fan intact.
func play_exposed():
	sliding=true
	slide_time=0.0
	var motion=create_tween()
	motion.tween_property(self,"slide_time",.58,.58)
	var motion_done=motion.finished
	motion=null
	await motion_done
	slide_pose()
	sliding=false
	var card=marker
	marker=null
	card.get_node("Faixa").hide()
	card.get_node("Selecao").hide()
	return card

func slide_pose():
	var id=rules.dealer
	var start=TRUMP_SPOTS[id]
	var side=1 if id==0 or across(id).dot(start)>0 else -1
	var u=smoothstep(.31,.58,slide_time)
	marker.get_node("Sombra").visible=u<.01
	marker.position=start.lerp(start*.72+UP*.093,u)
	var grip=marker.position+UP*.059+across(id)*side*.106
	hand(id,1 if side>0 else 0,grip,smoothstep(0,.31,slide_time)*(1-smoothstep(.48,.58,slide_time)))
