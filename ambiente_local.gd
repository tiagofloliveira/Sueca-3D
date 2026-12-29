extends Node
# One instance per local viewport. Seat 0 is always the viewer.
# Only offline bots may simulate additional environmental interactions.
var view

func setup(table,offline_seats):
	view=table
	view.add_child(view.service)
	view.service.setup(view)
	view.start_local_breaks(offline_seats.duplicate())
	if not view.autoplay: view.room_sound()

func click(ray,can_use):
	var origin=view.cam.global_position
	if can_use:
		# Test the crockery and cigarette in table coordinates, even when looking around.
		var nearest=INF
		var selected=-1
		for i in view.Extras.EDIBLE:
			if not (view.props[0] & (1<<i)): continue
			var p=view.places[i]
			var footprint=[Vector3(.19,.13,.16),Vector3(.218,.07,.218),Vector3.ZERO,Vector3(.224,.088,.224),Vector3(.125,.278,.125)][i]
			var box=AABB(p-Vector3(footprint.x*.5,0,footprint.z*.5),footprint)
			var hit=box.intersects_ray(origin,ray)
			if hit==null and i==3: hit=AABB(p+view.Food.SALT-Vector3(.05,0,.05),Vector3(.1,.04,.1)).intersects_ray(origin,ray)
			if hit==null:
				hit=Plane(Vector3.UP,p.y).intersects_ray(origin,ray)
				if hit==null or hit.distance_to(p)>[.151,.151,0,.114,.09][i]: continue
			var d=hit.distance_to(origin)
			if d<nearest:
				nearest=d
				selected=i
		if selected>=0:
			if view.portions[selected]==0: view.service.request(0,1<<selected)
			else: view.begin_snack(selected)
			return
		var cig=AABB(view.places[2]-Vector3(.16,.04,.065),Vector3(.32,.08,.13))
		if view.props[0]&4 and cig.intersects_ray(origin,ray)!=null:
			view.begin_snack(2)
			return
	var waiter=view.server.base.global_position
	var body=AABB(waiter-Vector3(.255,.87,.23),Vector3(.51,1.15,.46))
	var contact=body.intersects_ray(origin,ray)
	# Do not call a waiter hidden behind a seated player.
	for id in range(1,4):
		var head=view.actors[id].head.global_position
		var blocker=AABB(head-Vector3(.35,.91,.33),Vector3(.70,1.28,.66))
		var hit=blocker.intersects_ray(origin,ray)
		if hit!=null and (contact==null or hit.distance_to(origin)<contact.distance_to(origin)): return
	if contact!=null:
		view.service.request(0,view.props[0])
		return
	if not view.autoplay:
		var sign=Plane(Vector3.BACK,-3.69).intersects_ray(origin,ray)
		if sign!=null and absf(sign.x)<1.285 and absf(sign.y-1.86)<.41:
			view.service.notify_player(view.change_room())

func look_around(e):
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			view.look.x=clampf(view.look.x-e.relative.x*.003,-1.3,1.3)
			view.look.y=clampf(view.look.y-e.relative.y*.003,-.45,.52)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and not e.pressed:
		view.look=Vector2.ZERO

func tick(d):
	view.update_room(d)
	view.service.tick(d)
	view.snack_step(d,view.cam)

func after_poses(d,turn,allowed):
	view.update_breaks(d,turn,allowed)
	view.move_snack(view.cam,view.right)
	view.smoke_update()
