extends "res://sala.gd"

const SKIN=["be754f","ba6b42","df9565","ba714a"]
const SHIRT=["1c5269","d79224","b42d34","eae3c8"]
var styles=[0,1,2,3]
const HAIR=["33201b","311e1f","472027","b3a896"]
var actors=[null]
var cards=preload("res://baralho.gd").new()
var phase=0.0
var react=[0.0,0.0,0.0,0.0]

func round_hand(parent,id,ratio=1.0):
	var hand=node(parent)
	hand.name="Mao"
	ball(hand,Vector3.ZERO,Vector3.ONE*.18*ratio,SKIN[id])
	return hand

func actor(seat_id,pos):
	var id=styles[seat_id]
	var base=node(self,pos)
	base.rotation.y=atan2(-pos.x,-pos.z)
	var skin=SKIN[id]
	var hair=HAIR[id]
	var shirt=SHIRT[id]
	var body=node(base)
	var fabric=ShaderMaterial.new()
	fabric.shader=preload("res://camisa.gdshader")
	fabric.set_shader_parameter("tint",Color(shirt))
	fabric.set_shader_parameter("style",id)
	ball(body,Vector3(0,.16,0),Vector3(.82,.88,.51),fabric)
	cyl(body,Vector3(0,.539,0),Vector3(.226,.28,.226),skin)
	ring(body,Vector3(0,.54,0),.132,.028,shirt)
	shape(base,Vector3(0,.089,-.32),Vector3(.77,.828,.095),WOOD)
	chair(base,-.308,.77)
	ring(body,Vector3(0,.551,0),.156,.007,["daa659","915536","fff0c1","214567"][id])
	var head=node(body,Vector3(0,.805,0))
	ball(head,Vector3.ZERO,Vector3(.59 if id==1 else .54,.634 if id==3 else .61,.51),skin)
	ball(head,Vector3(0,.114,-.065),Vector3(.596,.51,.493),hair)
	var eyes=[]
	var brows=[]
	var hoops=[]
	var whiskers=[]
	if id==1:
		for i in 8:
			var a=i*TAU/8
			ball(head,Vector3(.18*cos(a),.31+.048*sin(a),.13+.075*sin(a)),Vector3(.22,.15,.19),hair)
	if id==2:
		for i in 11:
			var angle=(i-5)*.255
			ball(head,Vector3(.245*sin(angle),.143+.126*cos(angle),.216*cos(angle)),Vector3.ONE*.121,"5d2b24" if i%2 else hair)
		for j in [-1,1]:
			for i in 3:
				ball(head,Vector3(j*(.24+i*.008),.105-i*.051,.076),Vector3.ONE*.104,hair)
	if id==3:
		for j in [-1,1]:
			for i in 2:
				limb(head,Vector3(.159*j,-.015,.198),Vector3(.193*j,-.031-i*.018,.177),.008,"99563a")
	for j in [-1,1]:
		ball(head,Vector3(j*.268,-.019,0),Vector3(.113,.149,.085),skin)
		if id==2:
			var hinge=node(head,Vector3(j*.291,-.06,.049))
			hoops.append(hinge)
			ring(hinge,Vector3(0,-.061,0),.046,.012,GOLD).rotation.x=PI/2
			ball(hinge,Vector3.ZERO,Vector3.ONE*.035,GOLD)
		var eye=node(head,Vector3(.105*j,.011,.233))
		eyes.append(eye)
		ball(eye,Vector3.ZERO,Vector3(.123,.101,.063),WHITE)
		ball(eye,Vector3(0,-.006,.028),Vector3(.059,.073,.026),"41231c")
		ball(eye,Vector3(0,-.008,.039),Vector3(.036,.051,.014),"181626")
		ball(eye,Vector3(-.011,.006,.048),Vector3.ONE*.013,WHITE)
		var brow=ball(head,Vector3(.109*j,.09,.221),Vector3(.145,.033,.036),"716052" if id==3 else hair)
		brows.append(brow)
		if id==1:
			ring(head,Vector3(j*.115,.01,.28),.091,.011,INK).rotation.x=PI/2
			limb(head,Vector3(j*.195,.009,.28),Vector3(j*.279,.032,0),.016,INK)
		if id==3:
			var whisker=ball(head,Vector3(j*.063,-.11,.255),Vector3(.164,.067,.077),hair)
			whisker.rotation.z=-j*.28
			whiskers.append(whisker)
		if id==2: ball(head,Vector3(j*.172,-.066,.183),Vector3(.101,.044,.04),"d67755")
	ball(head,Vector3(0,-.044,.265),Vector3(.094 if id!=3 else .132,.114,.118),skin)
	if id==1:
		limb(head,Vector3(-.028,.018,.278),Vector3(.028,.018,.278),.017,INK)
		ball(head,Vector3(0,-.155,.076),Vector3(.51,.355,.404),hair)
	var mz=[.229,.279,.227,.232][id]
	var mouth=ball(head,Vector3(0,-.15,mz),Vector3(.12,.026,.031),"42191d")
	var teeth=ball(head,Vector3(0,-.14,mz+.016),Vector3(.08,.013,.008),"fff2d6")
	var lip=ball(head,Vector3(0,-.17,mz+.005),Vector3(.073,.017,.021),"b83736" if id==2 else "873e32")
	var corners=[]
	for j in [-1,1]:
		corners.append(ball(head,Vector3.ZERO,Vector3.ONE,"922736" if id==2 else "652427"))
	if id==3:
		ball(head,Vector3(0,.25,.016),Vector3(.729,.272,.686),"423938").rotation.z=.13
		ball(head,Vector3(0,.167,.224),Vector3(.602,.058,.368),"332d30")
	else:
		for i in 15:
			var a=i*TAU/15
			ball(head,Vector3(.248*sin(a),.218+.115*cos(a),.199*cos(a)-.014),Vector3.ONE*(.222 if id==2 else .157),hair)
		if id==2:
			ball(head,Vector3(0,.287,-.216),Vector3(.43,.412,.39),hair)
		else:
			ball(head,Vector3(.046,.289,.106),Vector3(.532,.238,.32),hair).rotation.z=.21
	var arms=[]
	for j in [-1,1]:
		var hand=round_hand(body,id)
		hand.rotation.y=PI
		arms.append([ball(body,Vector3.ZERO,Vector3.ONE,shirt),ball(body,Vector3.ZERO,Vector3.ONE,shirt if id==1 else skin),hand])
	var fan=node(body,Vector3(0,.31,.456))
	for i in 10:
		var card=node(fan,Vector3((i-4.5)*.029,0,i*.0015))
		card.rotation.z=-(i-4.5)*.11
		cards.back(card,Vector3(0,.06,0),.132,.195)
	actors.append({"base":base,"body":body,"head":head,"eyes":eyes,"brows":brows,"arms":arms,"fan":fan,"mouth":mouth,"reach":0.0,"corners":corners,"teeth":teeth,"lip":lip,"blink":id*.81,"glance":0.0,"drift":0.0,"gesture":0.0,"smile":.12,"hoops":hoops,"whiskers":whiskers,"count":10,"grip_count":10.0})

var gesture_type=0

func animate_people(dt,focus_point):
	phase+=dt
	var ease=1-exp(-dt*6.4)
	for id in range(1,4):
		var a=actors[id]
		a.grip_count=lerpf(a.grip_count,float(a.count),1.-exp(-dt*13))
		var f=phase+id*2.7
		var b=sin(f*(1.46+id*.16))*.72+sin(f*3.47)*.23
		var r=react[id]
		react[id]=move_toward(r,0,dt*.57)
		var emphasis=sin(PI*maxf(0,r))
		var beat=emphasis*.45
		a.smile=lerpf(a.smile,clampf(.23+r+.28*emphasis,-1,1),ease)
		var happy=maxf(0,a.smile)
		var annoyed=maxf(0,-a.smile)
		var gesture=0.0
		if r>0 and a.reach<.1:
			var u=1.0-r
			gesture=smoothstep(0,.35,u)*(1-smoothstep(.64,1,u))
		a.gesture=lerpf(a.gesture,gesture,1-exp(-dt*12))
		a.body.position.y=.007*b+beat*.009
		a.body.rotation.x=lerpf(a.body.rotation.x,.024*b+.12*a.reach+.063*emphasis-.068*happy,ease)
		a.body.rotation.z=lerpf(a.body.rotation.z,.011*sin(f*1.41)+.042*emphasis*(2.3-id),ease)
		var target=focus_point
		if a.reach>.06 or target.distance_squared_to(a.base.position)<.45:
			target=Vector3.ZERO
		var aim=a.base.to_local(target)
		var desired=clampf(atan2(aim.x,aim.z),-.83,.83)
		var yaw=desired*.81
		var nod=sin(phase*8.6+id)*.085*emphasis+.095*beat
		var shake=annoyed*sin(phase*10)*.39
		a.head.rotation.y=lerp_angle(a.head.rotation.y,yaw+shake+.023*sin(f*1.2),ease)
		a.head.rotation.x=lerpf(a.head.rotation.x,-.075-.19*a.reach-.115*float(target.y<.3)+nod+.09*happy-.08*annoyed,ease)
		a.head.rotation.z=lerpf(a.head.rotation.z,.025*sin(f*1.54)+.075*emphasis*(id-2.45)+.11*annoyed,ease)
		if phase>a.blink+.18: a.blink=phase+randf_range(1.9,5.7)
		var blink=.035+.965*smoothstep(.004,.086,abs(phase-a.blink-.081))
		if phase>a.glance:
			a.glance=phase+randf_range(.52,1.8)
			a.drift=randf_range(-.008,.008)
		var width=.113+.055*happy-.027*annoyed
		var opening=.012+.027*happy
		a.mouth.scale=Vector3(width,opening,.032)
		a.mouth.position.y=-.146-opening*.21
		a.teeth.visible=opening>.032
		a.teeth.position.y=a.mouth.position.y+opening*.235
		a.teeth.scale=Vector3(width*.78,opening*.22,.009)
		a.lip.position.y=a.mouth.position.y-opening*.43
		a.lip.scale.x=width*.69
		for j in 2:
			var side=j*2-1
			var edge=a.mouth.position+Vector3(side*width*.33,0,.005)
			var corner=edge+Vector3(side*.039,a.smile*.043+emphasis*.006*side,-.013)
			bone(a.corners[j],edge,corner,.014)
			var eye=a.eyes[j]
			eye.scale.y=blink*(1-.18*happy-.155*annoyed+.16*beat)
			var gaze=clampf((desired-a.head.rotation.y)*.055+a.drift,-.028,.028)
			for k in range(1,4):
				var pupil=eye.get_child(k)
				pupil.position.x=lerpf(pupil.position.x,gaze-(.011 if k==3 else 0.0),1-exp(-dt*22))
				pupil.position.y=lerpf(pupil.position.y,-.004-.011*float(target.y<.3)+(.013 if k==3 else 0.0),1-exp(-dt*22))
			a.brows[j].rotation.z=side*(.04+annoyed*.54-happy*.22+emphasis*.18*side)
			a.brows[j].position.y=.09+.016*happy+.028*beat+.032*emphasis*j-.009*annoyed
			if styles[id]==2: a.hoops[j].rotation.z=sin(f*5)*.11-a.head.rotation.z*1.5
			if styles[id]==3: a.whiskers[j].position.y=-.107+.012*beat+.007*happy
			var arm=a.arms[j]
			var t=a.reach if j==0 else 0.0
			var hand_action=a.gesture if j==1 else 0.0
			var elbow=Vector3(side*(.46-.18*t+.055*hand_action),.148+.09*t+.087*hand_action,.239+.331*t)
			var spread=.081+.011*a.grip_count
			var rest=Vector3(side*spread,.30+.013*b+side*spread*.036*sin(f*1.72),.487)
			rest=Vector3(side*.255,.147,.48).lerp(rest,minf(a.grip_count,1.))
			var wrist=rest.lerp(Vector3(-.11,.15,.915),t)
			var arc=sin(t*PI)
			wrist.y+=.129*arc
			wrist.x-=.081*arc
			elbow+=Vector3(-.045,.04,-.071)*arc
			var specs=a.head.transform*Vector3(.244,-.045,.35)
			var stache=a.head.transform*Vector3(.134,-.163,.353)
			var accent=[Vector3(.32,.54,.42),specs,Vector3(.39,.55+.048*beat,.48),stache][styles[id]]
			if gesture_type==1: accent=Vector3(.36+.032*sin(phase*6),.42+.04*beat,.545)
			if gesture_type==2: accent=Vector3(.2,.206+.028*beat,.67)
			wrist=wrist.lerp(accent,hand_action)
			bone(arm[0],Vector3(side*.286,.403,.016),elbow,.194)
			bone(arm[1],elbow,wrist,.141)
			arm[2].position=wrist
			arm[2].rotation.x=-1.38*t
			arm[2].rotation.z=-.13*side*(1-t)
		a.fan.position.y=.31+.013*b
		a.fan.rotation.z=.036*sin(f*1.72)-a.reach*.07
		a.fan.rotation.y=.048*sin(f*.97)+a.gesture*.08


