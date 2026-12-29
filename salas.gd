extends RefCounted
# One nohub namespace per invitation. Only the public Noray ID is registered.
var tcp=StreamPeerTCP.new()
var buffer=""
var state="connect"
var lobby=""
var found=[]
var target=""
var deadline=0

func start(ip):
	deadline=Time.get_ticks_msec()+9000
	return tcp.connect_to_host(ip,12980)==OK

func stop():
	tcp.disconnect_from_host()

func send(line,next):
	state=next
	return tcp.put_data((line+"\n").to_utf8_buffer())==OK

func read_line(line,oid):
	if state=="list":
		if line.begins_with("| "):
			var id=line.get_slice(" ",1)
			if id.is_empty() or id.length()>64 or found.size()>1: return false
			for c in id:
				if not c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-": return false
			found.append(id)
			return true
		if line!="|": return false
		if oid=="":
			return found.size()==1 and send("lobby/join? "+found[0],"join")
		if lobby=="":
			if not found.is_empty():
				state="collision"
				return true
			return send("lobby/create? noray://"+oid,"create")
		state="ready" if found==[lobby] else "collision"
		return true
	if not line.begins_with(". "): return false
	var value=line.substr(2)
	match state:
		"game": return value=="ok" and send("lobby/list?","list")
		"create":
			lobby=value
			return not lobby.is_empty() and send("lobby/list?","list")
		"join":
			if not value.begins_with("noray://"): return false
			target=value.substr(8)
			if target.length()!=21: return false
			for c in target:
				if not c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-": return false
			state="ready"
			return true
	return false

func poll(code,oid):
	tcp.poll()
	if state!="ready" and Time.get_ticks_msec()>deadline: return false
	if tcp.get_status()==StreamPeerTCP.STATUS_CONNECTING: return true
	if tcp.get_status()!=StreamPeerTCP.STATUS_CONNECTED: return false
	if state=="connect":
		var namespace_id=("sueca3d-v1-"+code).sha256_text().left(32)
		return send("session/set-game? sueca3d-"+namespace_id,"game")
	var available=tcp.get_available_bytes()
	if available>4096: return false
	if available: buffer+=tcp.get_utf8_string(available)
	if buffer.length()>4096: return false
	while buffer.contains("\n"):
		var end=buffer.find("\n")
		var line=buffer.left(end).strip_edges()
		buffer=buffer.substr(end+1)
		if not read_line(line,oid): return false
	return true
