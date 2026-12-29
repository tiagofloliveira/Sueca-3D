extends "res://cafe.gd"

var patrons=[]
var room:AudioStreamPlayer
var volume_index=0
var volume_fade
var clock_time=0.0
var steam=[]
var worker
var server
var tray


func room_sound():
	room=AudioStreamPlayer.new()
	room.bus="Ambiente"
	var track=AudioStreamWAV.new()
	track.data=FileAccess.get_file_as_bytes("res://ambiente.pcm")
	track.format=AudioStreamWAV.FORMAT_16_BITS
	track.mix_rate=48000
	track.stereo=true
	track.loop_mode=AudioStreamWAV.LOOP_FORWARD
	track.loop_end=track.data.size()>>2
	room.stream=track
	add_child(room)
	room.volume_db=-38
	room.play()
	volume_fade=create_tween()
	volume_fade.tween_property(room,"volume_db",-3.0,1.6)

func change_room():
	volume_index=(volume_index+1)%3
	volume_fade.kill()
	volume_fade=create_tween()
	volume_fade.tween_property(room,"volume_db",[-3.0,-12.0,-80.0][volume_index],.35)
	return ["Café normal","Café baixo","Café sem som"][volume_index]

func bica(p,pos):
	var cup=node(p,pos)
	cyl(cup,Vector3.ZERO,Vector3(.158,.136,.158),WHITE)
	cyl(cup,Vector3(0,.069,0),Vector3(.131,.004,.131),"492317")
	ring(cup,Vector3(.078,0,0),.035,.011,WHITE).rotation.x=PI/2
	ring(cup,Vector3(0,.032,0),.079,.004,"345990")
	return cup

func chair(root,seat_y,width):
	# All seats share the same floor, even at tables of different heights.
	var half_thickness=.035
	var top=seat_y-half_thickness+.006
	var floor_y=FLOOR_Y-root.position.y
	var span=width*.4
	var seat=node(root,Vector3(0,seat_y,0))
	seat.name="Assento"
	shape(seat,Vector3.ZERO,Vector3(width,half_thickness*2,.61),WOOD)
	for side in [-1,1]:
		shape(seat,Vector3(side*span,-.057,0),Vector3(.033,.055,.49),"69331d")
		shape(seat,Vector3(0,-.057,side*.245),Vector3(span*2,.055,.033),"69331d")
		for z in [-.245,.245]:
			var center=Vector3(side*span,(top+floor_y)*.5-seat_y,z)
			var leg=cyl(seat,center,Vector3(.064,top-floor_y,.064),WOOD)
			leg.name="Perna_%d_%d"%[side,int(signf(z))]
			contact(seat,Vector3(center.x,floor_y-seat_y+.001,z),.14)

func regular(pos,angle,style,role):
	var root=node(self,pos)
	root.rotation.y=angle
	var skin=["b76a43","cf8054","8c492c","e29b69","c97c50","a15b3c"][style]
	var shirt=["f5dfbd","236977","be4934","d68c29","457455","e5d7ac"][style]
	var hair=["392228","4a231e","291a20","d1b598","4a302b","301d23"][style]
	var torso=node(root)
	ball(torso,Vector3(0,-.52,0),Vector3(.64,.8,.41),shirt)
	cyl(torso,Vector3(0,-.229,0),Vector3(.173,.21,.173),skin)
	var head=node(torso)
	ball(head,Vector3.ZERO,Vector3(.425,.503,.412),skin)
	ball(head,Vector3(0,.128,-.045),Vector3(.46,.312,.436),hair)
	if style in [1,3]:
		ball(head,Vector3(0,.23,-.17),Vector3.ONE*.245,hair)
		for j in [-1,1]: ball(head,Vector3(j*.178,.014,-.073),Vector3(.14,.37,.21),hair)
	else:
		ball(head,Vector3(.033,.185,.054),Vector3(.415,.176,.318),hair).rotation.z=.22
	if role in [1,2]:
		shape(torso,Vector3(0,-.568,.194),Vector3(.387,.487,.048),"203e46")
		for j in [-1,1]:
			limb(torso,Vector3(j*.143,-.326,.209),Vector3(j*.176,-.181,.036),.035,INK)
		shape(torso,Vector3(.088,-.417,.22),Vector3(.117,.052,.012),GOLD)
	for j in [-1,1]:
		ball(head,Vector3(.205*j,-.015,0),Vector3(.066,.099,.062),skin)
		ball(head,Vector3(.078*j,.009,.184),Vector3(.081,.069,.037),WHITE)
		ball(head,Vector3(.078*j,.007,.201),Vector3(.041,.052,.019),INK)
		ball(head,Vector3(.079*j,.064,.187),Vector3(.096,.018,.019),hair).rotation.z=j*.09
		if style==3: ring(head,Vector3(j*.081,.007,.217),.063,.008,INK).rotation.x=PI/2
		if style in [0,4]: ball(head,Vector3(j*.043,-.082,.196),Vector3(.099,.045,.045),hair).rotation.z=-j*.19
	ball(head,Vector3(0,-.037,.205),Vector3(.072,.078,.073),skin)
	ball(head,Vector3(0,-.109,.185),Vector3(.084,.018,.02),"6b3128")
	var arms=[]
	for j in 2:
		arms.append([ball(torso,Vector3.ZERO,Vector3.ONE,shirt),ball(torso,Vector3.ZERO,Vector3.ONE,skin),ball(torso,Vector3.ZERO,Vector3(.115,.101,.124),skin)])
	var cup=bica(torso,Vector3.ZERO) if role==0 else null
	var guest={"base":root,"head":head,"body":torso,"arms":arms,"cup":cup,"role":role,"seed":patrons.size()*2.2}
	patrons.append(guest)
	if role==0:
		shape(root,Vector3(0,-.611,-.285),Vector3(.59,.59,.071),WOOD)
		chair(root,-.916,.61)
		var foot_y=FLOOR_Y-pos.y+.062
		for side in [-1,1]:
			var knee=Vector3(side*.135,-.798,.419)
			limb(root,Vector3(side*.132,-.791,.01),knee,.198,INK)
			limb(root,knee,Vector3(side*.135,foot_y,.41),.166,INK)
			ball(root,Vector3(side*.135,foot_y,.476),Vector3(.18,.124,.296),"3a211c")
			contact(root,Vector3(side*.135,foot_y-.061,.476),.25).scale.y=.38
	return guest

func counter():
	var bar=node(self,Vector3(-1.6,0,-4.05))
	shape(bar,Vector3(0,-.285,0),Vector3(4.5,1.1,.71),"773824")
	for i in 18: shape(bar,Vector3(i*.242-2.06,-.27,.361),Vector3(.201,.96,.025),"99502c")
	shape(bar,Vector3(0,.285,0),Vector3(4.68,.104,.874),"46261d")
	shape(bar,Vector3(0,.245,.44),Vector3(4.63,.023,.02),GOLD)
	worker=regular(Vector3(-1.81,1.068,-4.83),.09,0,1)
	var machine=node(bar,Vector3(.68,.34,0))
	shape(machine,Vector3(0,.28,0),Vector3(1,.54,.426),"8f2922")
	shape(machine,Vector3(0,.43,.236),Vector3(1.02,.198,.096),"dbbb86")
	shape(machine,Vector3(0,.07,.29),Vector3(1.04,.074,.21),"bea085")
	for j in [-1,1]:
		var x=.236*j
		cyl(machine,Vector3(x,.306,.283),Vector3(.096,.09,.09),INK)
		limb(machine,Vector3(x,.319,.28),Vector3(x+.128,.316,.399),.042,INK)
		bica(machine,Vector3(x,.177,.29))
	for i in 5: bica(machine,Vector3(i*.175-.35,.621,0))
	for j in 3:
		var puff=ball(machine,Vector3.ZERO,Vector3.ONE,"fff5dd")
		var sm=StandardMaterial3D.new()
		sm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color=Color(1,.95,.9,.13)
		puff.material_override=sm
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steam.append(puff)
	for i in 4:
		cyl(bar,Vector3(-1.53+i*.218,.35,.27),Vector3(.193,.02,.193),WHITE)
		bica(bar,Vector3(-1.53+i*.218,.426,.27))
	var case_root=node(bar,Vector3(-1.47,.36,-.093))
	for k in 2:
		shape(case_root,Vector3(0,.25*k,0),Vector3(1.22,.037,.36),WHITE)
		for i in 5:
			ball(case_root,Vector3(.227*i-.456,.077+.25*k,0),Vector3(.207,.132,.227),"d58b39")
			ball(case_root,Vector3(.227*i-.456,.122+.25*k,0),Vector3(.16,.06,.17),"ffbc48")
	for i in [-1,1]: cyl(case_root,Vector3(i*.6,.25,0),Vector3(.03,.5,.03),GOLD)
	shape(case_root,Vector3(0,.51,0),Vector3(1.28,.036,.4),WOOD)

func terrace():
	for side in [-1,1]:
		var window=node(self,Vector3(3.91*side,0,.33))
		window.rotation.y=-side*PI/2
		var sky=mat("86d8e6")
		sky.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		shape(window,Vector3(0,1.04,.085),Vector3(3.71,2.52,.055),sky)
		for i in 6:
			var x=(i-2.5)*.599
			var h=[1.12,1.5,1.27,1.67,1.39,1.05][i]
			shape(window,Vector3(x,h*.5,.144),Vector3(.60,h,.025),["ffdf94","fff2d6","db9074"][i%3])
			shape(window,Vector3(x,h,.176),Vector3(.61,.086,.055),"b94c32")
			for j in 2:
				for k in 3:
					shape(window,Vector3(x+.25*j-.125,h-.24-.345*k,.18),Vector3(.126,.219,.027),"397081")
		for x in [-1.87,0,1.87]: shape(window,Vector3(x,1.095,.222),Vector3(.093,2.48,.104),WOOD)
		for y in [-.12,1.9,2.32]: shape(window,Vector3(0,y,.226),Vector3(3.86,.098,.125),WOOD)
		shape(window,Vector3(0,-.06,.22),Vector3(3.98,.105,.42),WOOD)
		for i in 4:
			cyl(window,Vector3(i*.85-1.3,.104,.328),Vector3(.238,.224,.238),"b95831")
			for j in 5:
				ball(window,Vector3(i*.85-1.3+.107*cos(j*2.4),.27+.055*sin(j),.328+.064*sin(j*2.4)),Vector3(.103,.225,.124),"38834c").rotation.z=cos(j)*.83
		var x=side*2.68
		cyl(self,Vector3(x,-.115,.22),Vector3(1.22,.084,1.22),WOOD)
		cyl(self,Vector3(x,-.52,.22),Vector3(.16,.8,.16),INK)
		regular(Vector3(x,.621,-.56),-side*.37,4 if side<0 else 3,0)
		regular(Vector3(x,.621,1.02),PI+side*.42,2 if side<0 else 1,0)
		cyl(self,Vector3(x,-.06,.22),Vector3(.25,.023,.25),WHITE)
		ball(self,Vector3(x,.021,.22),Vector3(.19,.132,.182),"d68435")

func bunting():
	var festa=preload("res://festa.gd").new()
	add_child(festa)
	festa.position.z=-4.61
	festa.hang(false)

func populate():
	bunting()
	counter()
	terrace()
	cyl(self,Vector3(2.24,-.02,-3.52),Vector3(1.59,.094,1.59),WOOD)
	cyl(self,Vector3(2.24,-.438,-3.52),Vector3(.17,.8,.17),INK)
	regular(Vector3(1.56,.74,-3.93),.98,1,0)
	regular(Vector3(2.88,.742,-3.86),-1.02,2,0)
	server=regular(Vector3(0,1.03,-2.445),0,5,2)
	tray=node(server.base,Vector3(.34,-.535,.48))
	cyl(tray,Vector3.ZERO,Vector3(.64,.033,.64),"cfa86b")

	server.legs=[]
	ball(server.base,Vector3(0,-.806,0),Vector3(.505,.293,.386),INK)
	for side in [-1,1]:
		var thigh=ball(server.base,Vector3.ZERO,Vector3.ONE,INK)
		var shin=ball(server.base,Vector3.ZERO,Vector3.ONE,INK)
		var knee=ball(server.base,Vector3.ZERO,Vector3.ONE*.173,INK)
		var foot=node(server.base,Vector3(side*.139,-1.77,0))
		ball(foot,Vector3(0,0,.054),Vector3(.192,.141,.327),"392522")
		ball(foot,Vector3(0,-.038,.052),Vector3(.195,.072,.335),"231d1d")
		server.legs.append([thigh,shin,knee,foot])
		var arm=server.arms[server.legs.size()-1]
		arm.append(ball(server.body,Vector3.ZERO,Vector3.ONE*.145,"e5d7ac"))
		arm[2].scale=Vector3(.127,.119,.13)

func update_room(dt):
	clock_time+=dt
	var t=clock_time
	worker.base.position.x=-1.87+.28*sin(.64*t)
	for a in patrons:
		if a.role==2: continue
		var q=t+a.seed
		var sip=pow(maxf(0,sin(.68*q)),6.0)
		a.head.rotation.y=.27*sin(q*1.013)+.09*sin(q*2.86)
		a.head.rotation.x=-.088+.054*sin(q*2.68)+.17*sip
		a.body.rotation.z=.034*cos(q*1.37)
		a.body.rotation.x=.066*sin(q*.8)
		if a.role==1:
			a.head.rotation.x-=.27
			a.body.rotation.y=.43*cos(q*.68)
		if a.cup:
			a.cup.position=Vector3(.151,-.561,.393).lerp(Vector3(.021,-.131,.254),sip)
			a.cup.rotation.x=.48*sip
		for i in 2:
			var sign_x=i*2-1
			var wrist=Vector3(sign_x*.198,-.61+.067*sin(2*q+i),.403)
			if a.role==0:
				if i: wrist=a.cup.position+Vector3(.088,0,0)
				else: wrist.y+=.21*pow(maxf(0,sin(1.76*q)),4)
			var elbow=Vector3(sign_x*.341,-.642,.139)
			if a.role==0 and i: elbow.y+=.19*sip
			var arm=a.arms[i]
			bone(arm[0],Vector3(sign_x*.209,-.314,0),elbow,.146)
			bone(arm[1],elbow,wrist,.106)
			arm[2].position=wrist
	for i in steam.size():
		var u=fmod(t*.64+i*.333,1.0)
		steam[i].position=Vector3(-.38+.064*sin(t+u*5),.26+u*.64,.362)
		steam[i].scale=Vector3(.047+u*.096,.157,.052)
		steam[i].material_override.albedo_color=Color(1,.956,.88,.17*sin(PI*u))

