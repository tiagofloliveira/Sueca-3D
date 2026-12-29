extends RefCounted
# Noray control connection. Keep the UDP source port when handing off to ENet.
const HOST="foxssake.studio"
var dns=-1
var ip=""
var tcp=StreamPeerTCP.new()
var udp=PacketPeerUDP.new()
var state="dns"
var deadline=0
var retry=0
var incoming=""
var oid=""
var pid=""
var target=""
var port=0
var probes={}
var directory
var attempts=0
var retry_directory=0

func _init():
	dns=IP.resolve_hostname_queue_item(HOST,IP.TYPE_IPV4)
	deadline=Time.get_ticks_msec()+16000

func stop():
	if directory: directory.stop()
	if dns>=0:
		IP.erase_resolve_item(dns)
		dns=-1
	tcp.disconnect_from_host()
	udp.close()
	state="closed"

func send(line):
	return tcp.put_data((line+"\n").to_utf8_buffer())==OK

func poll(room):
	var now=Time.get_ticks_msec()
	if state=="closed": return false
	if state!="ready" and now>deadline: return false
	if state=="dns":
		if dns<0: return false
		var status=IP.get_resolve_item_status(dns)
		if status==IP.RESOLVER_STATUS_ERROR: return false
		if status!=IP.RESOLVER_STATUS_DONE: return true
		ip=IP.get_resolve_item_address(dns)
		IP.erase_resolve_item(dns)
		dns=-1
		state="lookup" if not room.host else "start"
	if state in ["lookup","publish"] or (room.host and state=="ready"):
		if not directory and now>=retry_directory:
			directory=preload("res://salas.gd").new()
			if not directory.start(ip): return false
		if directory:
			if not directory.poll(room.requested_code,oid):
				if state!="ready": return false
				# Keep existing peers and retry the same invitation after a directory outage.
				directory.stop()
				directory=null
				retry_directory=now+4000
			elif directory.state=="collision":
				if state!="publish" or attempts>=4: return false
				attempts+=1
				directory.stop()
				directory=null
				room.generate_code(false)
			elif directory.state=="ready":
				if state=="lookup":
					target=directory.target
					directory.stop()
					directory=null
					state="start"
				elif state=="publish":
					state="ready"
					room.connected=true
					room.connecting=false
					room.roster_changed.emit()
		if state=="lookup": return true
	if state=="start":
		if tcp.connect_to_host(ip,8890)!=OK: return false
		state="tcp"
	tcp.poll()
	if tcp.get_status()==StreamPeerTCP.STATUS_CONNECTING: return true
	if tcp.get_status()!=StreamPeerTCP.STATUS_CONNECTED: return false
	if state=="tcp":
		if not send("register-host"): return false
		state="register"
	var available=tcp.get_available_bytes()
	if available>4096: return false
	if available>0: incoming+=tcp.get_utf8_string(available)
	if incoming.length()>4096: return false
	while incoming.contains("\n"):
		var end=incoming.find("\n")
		var line=incoming.left(end).strip_edges().split(" ",false,1)
		incoming=incoming.substr(end+1)
		if line.size()!=2: continue
		match line[0]:
			"set-oid": oid=line[1]
			"set-pid": pid=line[1]
			"connect-relay":
				var relay_port=line[1].to_int()
				if relay_port<1024 or relay_port>65535: return false
				if room.host and state=="ready" and probes.size()<12:
					probes[relay_port]=now+3600
				elif not room.host and state=="join":
					room.net=ENetMultiplayerPeer.new()
					if room.net.create_client(ip,relay_port,0,0,0,port)!=OK: return false
					state="ready"
					room.multiplayer.multiplayer_peer=room.net
			"error":
				if state!="ready": return false
	if state=="register" and oid!="" and pid!="":
		if udp.bind(0,"0.0.0.0")!=OK or udp.connect_to_host(ip,8809)!=OK: return false
		port=udp.get_local_port()
		state="udp"
	if state=="udp":
		if udp.get_available_packet_count()>0:
			if udp.get_packet().get_string_from_ascii()!="OK": return false
			udp.close()
			pid=""
			if room.host:
				room.net=ENetMultiplayerPeer.new()
				if room.net.create_server(port,6)!=OK: return false
				room.multiplayer.multiplayer_peer=room.net
				state="publish"
			else:
				if not send("connect-relay "+target): return false
				state="join"
		elif now>=retry:
			udp.put_packet(pid.to_utf8_buffer())
			retry=now+350
	if room.host and state=="ready" and now>=retry and not probes.is_empty():
		# Open an outbound NAT mapping to each allocated relay port.
		for peer_port in probes.keys():
			if now>probes[peer_port]: probes.erase(peer_port)
			else: room.net.host.socket_send(ip,peer_port,PackedByteArray([0]))
		retry=now+250
	return true
