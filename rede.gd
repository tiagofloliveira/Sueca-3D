extends Node
# The host owns the deck, seat assignments and the order of plays.
signal roster_changed
signal names_changed
const NAME_LIMIT=16
var nicknames=["","","",""]
var chosen_name=""

static func clean_name(raw:String):
	var result=""
	for c in raw.left(64):
		var n=c.unicode_at(0)
		if n>=32 and n!=127 and not (n>=128 and n<=159) and not (n>=8203 and n<=8207) and not (n>=8232 and n<=8238) and not (n>=8288 and n<=8303) and n!=65279:
			result+=c
	return result.strip_edges().left(NAME_LIMIT)

func player_name(index):
	if players[index]!=0 and nicknames[index]!="": return nicknames[index]
	return PEOPLE[faces[index]]

func choose_name(raw):
	chosen_name=clean_name(raw)
	if playing: return
	if host: set_player_name(0,chosen_name)
	elif connected: _rename.rpc_id(1,chosen_name)

@rpc("any_peer","call_remote","reliable")
func _rename(raw:String):
	if not host or playing: return
	var idx=players.find(multiplayer.get_remote_sender_id())
	if idx>0: set_player_name(idx,clean_name(raw))

func set_player_name(idx,value):
	if nicknames[idx]==value: return
	nicknames[idx]=value
	for peer in players:
		if peer>1: _names.rpc_id(peer,nicknames)
	names_changed.emit()

@rpc("authority","call_remote","reliable")
func _names(values:Array):
	if host or playing or values.size()!=4: return
	nicknames=values
	names_changed.emit()

signal failed(reason)
signal start_guest
const Extras=preload("res://acessorios.gd")
const PEOPLE=["Joãozinho","Manuel","Rosa","Tio Quim"]
const ABC="23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const PORT=37140
var players=[1,0,0,0]
var faces=[0,1,2,3]
var items=Extras.DEFAULTS.duplicate()
var seat=0
var host_team=0
var swap_requests=[]
var ready_peers=[]
var clock_step=[]
var clock_end=0
var host=true
var connected=false
var playing=false
var connecting=false
var token=0
var port_index=0
var discovery
var next_search=0
var challenge=""
var ticket=0
var session_hand=0
var incoming=[]
var moves=[]
var permission=[]
var game
var net
var bridge
var online=false
var internet_error=false
const RETURN_FILE="user://regresso.cfg"
var requested_code=""
var seat_keys=["","","",""]
var original_names=["","","",""]
var initial_deals={}
var history=[]
var resume_cards=null
var credentials=ConfigFile.new()

@rpc("authority","call_remote","reliable")
func _ticket(secret:String):
	if host or not connecting: return
	credentials.set_value("room","code",requested_code)
	credentials.set_value("room","key",secret)
	credentials.set_value("room","target",bridge.target if online else "")
	if credentials.save(RETURN_FILE)!=OK: push_warning("Não foi possível guardar o regresso à mesa.")

func last_code():
	if not credentials.has_section("room") and FileAccess.file_exists(RETURN_FILE):
		credentials.load(RETURN_FILE)
	var code=credentials.get_value("room","code","")
	return code if valid_code(code) else ""


func stop_bridge():
	if bridge:
		bridge.stop()
		bridge=null

func _process(_delta):
	if discovery: poll_local()
	if bridge and not bridge.poll(self):
		stop_bridge()
		if playing: return
		if not host:
			_lost()
		elif players.count(0)==3:
			connecting=false
			connected=false
			internet_error=true
			if net:
				multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
				net.close()
				net=null
			roster_changed.emit()
		else:
			internet_error=true
			roster_changed.emit()

func setup_network():
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_lost)
	multiplayer.server_disconnected.connect(_lost)
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.peer_connected.connect(_arrived)
	multiplayer.server_relay=false

func close_room():
	if discovery: discovery.close()
	discovery=null
	requested_code=""
	ticket+=1
	host_team=0
	swap_requests.clear()
	ready_peers.clear()
	clock_step.clear()
	clock_end=0
	seat_keys.fill("")
	original_names.fill("")
	initial_deals.clear()
	history.clear()
	resume_cards=null
	stop_bridge()
	online=false
	internet_error=false
	playing=false
	connecting=false
	connected=false
	if net:
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		net.close()
		net=null
	players=[1,0,0,0]
	nicknames=["","","",""]
	faces=[0,1,2,3]
	items=Extras.DEFAULTS.duplicate()
	host=true
	seat=0
	session_hand=0
	incoming.clear()
	moves.clear()
	permission.clear()

func create_room(local=false):
	close_room()
	nicknames[0]=chosen_name
	if not local:
		online=true
		connecting=true
		generate_code(false)
		bridge=preload("res://ponte.gd").new()
		return
	var first=randi_range(0,15)
	for i in 16:
		port_index=(i+first)%16
		net=ENetMultiplayerPeer.new()
		if net.create_server(PORT+port_index,6)!=OK: continue
		discovery=PacketPeerUDP.new()
		if discovery.bind(PORT+16+port_index,"0.0.0.0")==OK:
			generate_code(true)
			multiplayer.multiplayer_peer=net
			connected=true
			return
		net.close()
		discovery=null
	net=null

static func valid_code(code):
	if code.length()!=6: return false
	for c in code:
		if not c in ABC: return false
	return true

func generate_code(local):
	var bytes=Crypto.new().generate_random_bytes(6)
	# L identifies LAN invites. The next symbol selects the discovery port.
	if local:
		requested_code="L"+ABC[port_index+16*(bytes[1]&1)]
	else:
		var initials=ABC.replace("L","")
		requested_code=initials[bytes[0]%initials.length()]
	for i in range(requested_code.length(),6):
		requested_code+=ABC[bytes[i]&31]
	token=("invite-"+requested_code).sha256_text().left(8).hex_to_int()

func room_code():
	if connecting: return "A ligar…"
	if not connected: return "Offline"
	if online and not bridge: return "Sala fechada"
	return requested_code

func join_room(raw):
	var code=raw.strip_edges().to_upper()
	if not valid_code(code): return "Confirma os 6 caracteres do código da sala."
	close_room()
	requested_code=code
	token=("invite-"+code).sha256_text().left(8).hex_to_int()
	host=false
	connecting=true
	online=not code.begins_with("L")
	if online:
		bridge=preload("res://ponte.gd").new()
	else:
		port_index=ABC.find(code[1])&15
		discovery=PacketPeerUDP.new()
		if discovery.bind(0,"0.0.0.0")!=OK:
			close_room()
			return "Não foi possível procurar a sala na rede local."
		discovery.set_broadcast_enabled(true)
		challenge="SUECA54-"+Crypto.new().generate_random_bytes(12).hex_encode()
		next_search=0
	_timeout(ticket)
	return ""

func poll_local():
	# Match a fresh challenge without broadcasting the invitation or the seat key.
	for i in mini(16,discovery.get_available_packet_count()):
		var message=discovery.get_packet().get_string_from_ascii()
		var ip=discovery.get_packet_ip()
		if host:
			if message.length()!=32 or not message.begins_with("SUECA54-"): continue
			discovery.set_dest_address(ip,discovery.get_packet_port())
			discovery.put_packet((message+requested_code).sha256_text().left(32).to_ascii_buffer())
		elif message==(challenge+requested_code).sha256_text().left(32):
			discovery.close()
			discovery=null
			net=ENetMultiplayerPeer.new()
			if net.create_client(ip,PORT+port_index)!=OK:
				_lost()
				return
			multiplayer.multiplayer_peer=net
			return
	if not host and Time.get_ticks_msec()>=next_search:
		next_search=Time.get_ticks_msec()+500
		for dest in ["127.0.0.1","255.255.255.255"]:
			discovery.set_dest_address(dest,PORT+16+port_index)
			discovery.put_packet(challenge.to_ascii_buffer())

func _timeout(attempt):
	await get_tree().create_timer(18 if online else 7).timeout
	if ticket==attempt and connecting: _lost()

func _lost():
	if host or (not connecting and not connected): return
	var msg="Ligação perdida. Volta a entrar com o mesmo código." if connected else "Sala indisponível, cheia ou já em jogo. Confirma o código."
	close_room()
	failed.emit(msg)

func _connected():
	if connecting:
		var same_room=last_code()==requested_code and (not online or credentials.get_value("room","target","")==bridge.target)
		var secret=credentials.get_value("room","key","") if same_room else ""
		_knock.rpc_id(1,token,secret)

func _arrived(id):
	if not host: return
	var attempt=ticket
	await get_tree().create_timer(5).timeout
	if ticket==attempt and id not in players and id in multiplayer.get_peers(): net.disconnect_peer(id)

@rpc("any_peer","call_remote","reliable")
func _knock(key:int,secret:String):
	if not host: return
	var id=multiplayer.get_remote_sender_id()
	if id in players: return
	if playing and key==token and secret!="":
		var idx=seat_keys.find(secret)
		if idx>0 and initial_deals.has(idx):
			reclaim(idx,id)
			return
	var free=players.find(0)
	if key!=token or playing or free<0:
		net.disconnect_peer(id)
		return
	nicknames[free]=""
	players[free]=id
	seat_keys[free]=Crypto.new().generate_random_bytes(24).hex_encode()
	_ticket.rpc_id(id,seat_keys[free])
	items[free]=3
	broadcast_roster()

func reclaim(idx,id):
	# A fresh connection may arrive before the previous socket times out.
	var old=players[idx]
	if game.g.turn==idx: moves.clear()
	var nickname=original_names[idx] if old==0 else nicknames[idx]
	_returned(idx,id,nickname)
	if old>1: net.disconnect_peer(old)
	for peer in players:
		if peer>1 and peer!=id: _returned.rpc_id(peer,idx,id,nickname)
	_restore.rpc_id(id,players,faces,items,nicknames,initial_deals[idx],history,table_stock())
	if game.deadline>0: allow_move(id)

@rpc("authority","call_remote","reliable")
func _returned(idx:int,id:int,nickname:String):
	players[idx]=id
	nicknames[idx]=nickname
	var relative=posmod(idx-seat,4)
	game.offline_bots.erase(relative)
	game.local_seats.erase(relative)
	game.turn_order.erase(relative)
	game.g.NOMES[relative]=player_name(idx)
	game.service.notify_player(player_name(idx)+" voltou à mesa.")

@rpc("authority","call_remote","reliable")
func _restore(ids:Array,avatars:Array,props:Array,names:Array,data:Array,cards:Array,stock:Array):
	if host or not connecting: return
	seat=ids.find(multiplayer.get_unique_id())
	if seat<=0: return
	players=ids
	faces=avatars
	items=props
	nicknames=names
	chosen_name=names[seat]
	connecting=false
	connected=true
	playing=true
	incoming.append(data)
	resume_cards=cards
	start_guest.emit()
	for idx in 4:
		for kind in Extras.NAMES.size():
			if items[idx]&(1<<kind): game.service.set_amount(posmod(idx-seat,4),kind,stock[idx][kind])

func _left(id):
	if not host or not connected: return
	var idx=players.find(id)
	if idx<=0: return
	if playing:
		original_names[idx]=nicknames[idx]
		if game and game.g.turn==idx: moves.clear()
	else:
		seat_keys[idx]=""
		swap_requests.erase(id)
		ready_peers.erase(id)
	var previous=player_name(idx)
	players[idx]=0
	nicknames[idx]=""
	if playing and game:
		if idx not in game.offline_bots: game.offline_bots.append(idx)
		game.g.NOMES[idx]=player_name(idx)
		broadcast_bot.call_deferred(ticket,idx,players.duplicate())
		notify_substitution(previous)
		return
	for peer in swap_requests:
		var waiting=players.find(peer)
		if waiting>=0 and team_of(waiting)!=team_of(idx):
			swap_places(waiting,idx)
			break
	broadcast_roster.call_deferred()

# Wait for ENet to finish processing simultaneous disconnects.
func broadcast_bot(attempt,idx,recipients):
	if ticket!=attempt or not playing or players[idx]!=0: return
	for peer in recipients:
		if peer>1 and peer in players and peer in multiplayer.get_peers(): _bot.rpc_id(peer,idx)

@rpc("authority","call_remote","reliable")
func _bot(idx:int):
	if host or idx<=0 or idx>=4: return
	var previous=player_name(idx)
	players[idx]=0
	nicknames[idx]=""
	if game:
		game.g.NOMES[posmod(idx-seat,4)]=player_name(idx)
		notify_substitution(previous)

func notify_substitution(previous):
	game.service.notify_player("Um Bot substituiu "+previous)

func broadcast_roster():
	if not host or playing: return
	if not connected:
		roster_changed.emit()
		return
	for id in players:
		if id>1: _roster.rpc_id(id,players,faces,items,nicknames,host_team,swap_requests,ready_peers)
	roster_changed.emit()

@rpc("authority","call_remote","reliable")
func _roster(ids:Array,avatars:Array,props:Array,names:Array,team:int,requests:Array,confirmed:Array):
	if host: return
	ready_peers=confirmed
	host_team=team
	swap_requests=requests
	nicknames=names
	players=ids
	faces=avatars
	items=props
	seat=players.find(multiplayer.get_unique_id())
	if seat<0: return
	connecting=false
	connected=true
	roster_changed.emit()

func all_ready():
	for peer in players:
		if peer!=0 and peer not in ready_peers: return false
	return true

func toggle_ready():
	if playing: return
	var value=players[seat] not in ready_peers
	if host: set_ready(1,value)
	elif connected: _ready_request.rpc_id(1,value)

@rpc("any_peer","call_remote","reliable")
func _ready_request(value:bool):
	if host and not playing:
		set_ready(multiplayer.get_remote_sender_id(),value)

func set_ready(peer,value):
	if playing or peer<=0 or peer not in players: return
	ready_peers.erase(peer)
	if value: ready_peers.append(peer)
	broadcast_roster()

func team_of(idx):
	return (idx+host_team)%2

func choose_team(team):
	if playing: return
	if host: request_team(0,team)
	elif connected: _team.rpc_id(1,team)

@rpc("any_peer","call_remote","reliable")
func _team(team:int):
	if host and not playing:
		request_team(players.find(multiplayer.get_remote_sender_id()),team)

func request_team(idx,team):
	if idx<0 or team not in [0,1] or playing: return
	var peer=players[idx]
	swap_requests.erase(peer)
	if team!=team_of(idx):
		var target=-1
		for i in 4:
			if team_of(i)==team and players[i]==0:
				target=i
				break
		if target<0:
			for other in swap_requests:
				var pos=players.find(other)
				if pos>=0 and team_of(pos)==team:
					target=pos
					break
		if target<0: swap_requests.append(peer)
		else: swap_places(idx,target)
	broadcast_roster()

func swap_places(a,b):
	ready_peers.erase(players[a])
	ready_peers.erase(players[b])
	swap_requests.erase(players[a])
	swap_requests.erase(players[b])
	# Seat zero stays with the host. Rotate the whole table when the host moves.
	var offset=b if a==0 else a if b==0 else 0
	for row in [players,faces,items,nicknames,seat_keys,original_names]:
		var value=row[a]
		row[a]=row[b]
		row[b]=value
		for i in offset: row.push_back(row.pop_front())
	host_team=(host_team+offset)%2

func choose_face(face):
	if host: _change(0,face,items[0])
	else: _pick.rpc_id(1,face,items[seat])

func choose_items(mask):
	if host: _change(0,faces[0],mask)
	else: _pick.rpc_id(1,faces[seat],mask)

@rpc("any_peer","call_remote","reliable")
func _pick(face:int,mask:int):
	if host: _change(players.find(multiplayer.get_remote_sender_id()),face,mask)

func _change(idx,face,mask):
	if playing or idx<0 or not Extras.valid(mask) or face not in faces: return
	var other=faces.find(face)
	if other!=idx and players[other]!=0: return
	faces[other]=faces[idx]
	faces[idx]=face
	items[idx]=mask
	broadcast_roster()

func configure(view):
	game=view
	view.session=self
	view.snack_started.connect(send_gesture)
	view.item_changed.connect(send_amount)
	view.offline_bots.clear()
	for i in 4:
		var idx=(i+seat)%4
		view.styles[i]=faces[idx]
		view.props[i]=items[idx]
		if i!=0: view.g.NOMES[i]=player_name(idx)
		if players[idx]==0: view.offline_bots.append(i)

# The host snapshots committed portions, never tray contents or pending orders.
func table_stock():
	var result=[]
	for idx in 4:
		var row=game.service.stock(idx).duplicate()
		row[2]=game.servings[idx].ash_count if idx else game.smoulder
		result.append(row)
	return result

func send_gesture(idx,kind):
	if not playing or not connected: return
	if host: broadcast_item(idx,kind,-1)
	else: _item_request.rpc_id(1,kind,-1)

func send_amount(idx,kind,amount):
	if not playing or not connected: return
	if host: broadcast_item(idx,kind,amount)
	else: _item_request.rpc_id(1,kind,amount)

func valid_item(idx,kind,amount):
	if idx<0 or idx>=4 or kind<0 or kind>=Extras.NAMES.size(): return false
	if not (items[idx]&(1<<kind)): return false
	return amount>=-1 and amount<=(18 if kind==2 else Extras.FULL[kind])

# A gesture starts at pickup. Only the owner's actual bite, sip or delivery changes stock.
@rpc("any_peer","call_remote","reliable")
func _item_request(kind:int,amount:int):
	if not host or not playing or not game: return
	var idx=players.find(multiplayer.get_remote_sender_id())
	if idx<=0 or not valid_item(idx,kind,amount): return
	if amount==-1: game.queue_gesture(idx,kind)
	else: game.service.set_amount(idx,kind,amount)
	broadcast_item(idx,kind,amount)

func broadcast_item(idx,kind,amount):
	for peer in players:
		if peer>1 and peer!=players[idx]:
			_item_update.rpc_id(peer,idx,kind,amount)

@rpc("authority","call_remote","reliable")
func _item_update(idx:int,kind:int,amount:int):
	if host or not playing or not game or idx==seat or not valid_item(idx,kind,amount): return
	var relative=posmod(idx-seat,4)
	if amount==-1: game.queue_gesture(relative,kind)
	else: game.service.set_amount(relative,kind,amount)

func send_deal(rules):
	session_hand+=1
	history.clear()
	for i in range(1,4):
		if seat_keys[i]=="": continue
		var marks=rules.marks.duplicate(true)
		if i%2: marks.reverse()
		initial_deals[i]=[session_hand,posmod(rules.first-i,4),rules.up,rules.cut_size,rules.hands[i].duplicate(),marks]
		if players[i]==0: continue
		_begin.rpc_id(players[i],session_hand,posmod(rules.first-i,4),rules.up,rules.cut_size,rules.hands[i],marks)

@rpc("authority","call_remote","reliable")
func _begin(number:int,first:int,up:int,cut:int,cards:Array,marks:Array):
	if host or not connected: return
	incoming.append([number,first,up,cut,cards,marks])
	if not playing:
		playing=true
		start_guest.emit()

func load_deal(rules):
	var data=incoming.pop_front()
	session_hand=data[0]
	rules.first=data[1]
	rules.up=data[2]
	rules.cut_size=data[3]
	rules.marks=data[5]
	rules.turn=rules.first
	rules.shuffler=rules.first
	rules.dealer=(rules.first+3)%4
	rules.cutter=(rules.first+2)%4
	rules.exposed=true
	rules.captured=[[],[]]
	rules.points=[0,0]
	rules.wins=[0,0]
	rules.trick.clear()
	rules.hands=[data[4],[],[],[]]
	rules.hands[0].sort()
	rules.hands[0].reverse()
	for i in range(1,4):
		rules.hands[i].resize(9 if rules.dealer==i else 10)
		rules.hands[i].fill(-1)

# Wait for the host's turn before enabling input even if a guest finishes an animation first.
func allow_move(only_peer=0):
	var remaining=maxi(0,game.deadline-Time.get_ticks_msec())
	for peer in players:
		if peer>1 and (only_peer==0 or peer==only_peer):
			_allow.rpc_id(peer,session_hand,game.play_number,remaining,peer==players[game.g.turn])

@rpc("authority","call_remote","reliable")
func _allow(number:int,step:int,remaining:int,mine:bool):
	if host or not playing: return
	clock_step=[number,step]
	clock_end=Time.get_ticks_msec()+remaining
	if mine: permission=[number,step]

func can_play():
	return host or permission==[session_hand,game.play_number]

func submit(card):
	permission=[]
	_propose.rpc_id(1,session_hand,game.play_number,card)

@rpc("any_peer","call_remote","reliable")
func _propose(number:int,step:int,card:int):
	if not host or not playing or not game or number!=session_hand: return
	var idx=players.find(multiplayer.get_remote_sender_id())
	if idx<=0 or not game.waiting or game.g.turn!=idx or step!=game.play_number or game.mode=="end": return
	if game.deadline<=Time.get_ticks_msec(): return
	if not moves.is_empty() or card not in game.g.legal(): return
	moves.append([number,step,card])

func announce(card,expired):
	history.append(card)
	for id in players:
		if id>1: _played.rpc_id(id,session_hand,game.play_number,card,expired)

@rpc("authority","call_remote","reliable")
func _played(number:int,step:int,card:int,expired:bool):
	if not host and playing: moves.append([number,step,card,expired])

func next_move():
	while not moves.is_empty():
		var entry=moves[0]
		if entry[0]>session_hand or (entry[0]==session_hand and entry[1]>game.play_number): break
		moves.pop_front()
		if entry[0]==session_hand and entry[1]==game.play_number:
			if entry.size()>3 and entry[3]: game.notify_timeout()
			return entry[2]
	return -1

