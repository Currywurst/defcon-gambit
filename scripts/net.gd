extends Node
## Online play without a server of our own.
##
## Both players meet on an MQTT relay under a topic derived from an 8-character game
## code they exchange by SMS, chat etc. By default a free public relay is used; in the
## settings a private MQTT server can be entered instead (WebSocket or plain MQTT/TCP,
## optional TLS and login). Each side keeps its full move list as a retained message
## and republishes it regularly, so a player who reconnects gets the current state.
##
## Topics:  defcon-gambit/v1/<CODE>/host   {"id", "host_color"}
##          defcon-gambit/v1/<CODE>/sync   {"id"}            (ask the other side for its state)
##          defcon-gambit/v1/<CODE>/w|b    {"id", "game", "moves": [...uci], "clock": {"w","b"} ms,
##                                          "resign", "flag" (time over), "rematch", "emote"}
##          defcon-gambit/v1/lobby/<CODE> {"name", "host_color", "tc", "ts"}   open public games
##          (only on relay 1 or the private server; the relay deletes the entry through the
##          host's MQTT "last will" if the host disappears without saying goodbye)

signal status_changed(text: String)
signal opponent_joined(my_color: String)
signal opponent_state(state: Dictionary)
signal opponent_presence(online: bool)
signal lobby_update(games: Array)   ## [{code, name, host_color, tc}]

## Public relays. The first character of a game code selects one, so both players use the same.
## Only chess moves travel through them; nothing personal is sent.
const BROKERS := [
	"wss://broker.emqx.io:8084/mqtt",
	"ws://test.mosquitto.org:8080/mqtt",
	"wss://broker.hivemq.com:8884/mqtt",
]
const ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"   # no 0/O, 1/I/L
const CUSTOM_MARK := "X"   ## codes starting with X belong to a private server
const CUSTOM := -1
const TOPIC_ROOT := "defcon-gambit/v1/"
const KEEPALIVE := 30

# private server (set from the settings screen)
var use_custom := false
var custom_url := ""
var custom_user := ""
var custom_pass := ""

var code := ""
var tc := ""              ## time control chosen by the host, e.g. "5+3" ("" = no clock)
var role := ""            ## "host" or "guest"
var my_color := ""
var my_id := ""
var opp_id := ""
var active := false
var connected := false    ## MQTT session established
var _broker := 0
var _try_broker := 0
var _rx := PackedByteArray()
var _last_tx := 0.0
var _last_opp := 0.0
var _opp_online := false
var _last_state := {}
var _connect_started := 0.0
var _retry_at := 0.0
var _republish_t := 0.0
var _host_scan := false   ## host: try other public relays until one connects
var _sent_connect := false
var _fail_reason := ""

# transport: WebSocket or TCP (+TLS)
var _ws: WebSocketPeer
var _tcp: StreamPeerTCP
var _tls: StreamPeerTLS
var _tls_host := ""
var _use_tls := false
var listed := false        ## host: game is shown in the public lobby
var public_name := ""
var lobby_mode := false    ## only browsing the lobby
var _lobby := {}           ## code -> entry
var _lobby_t := 0.0

func _ready() -> void:
	my_id = _rand_str(12)
	set_process(true)

# ---------------------------------------------------------------- public API

## Host: create a new game. Returns the code to share (formatted XXXX-XXXX).
func host(color: String, first_broker := 0, time_control := "", in_lobby := false, name := "") -> String:
	stop()
	role = "host"
	my_color = color
	tc = time_control
	listed = in_lobby
	public_name = name
	if use_custom and custom_url != "":
		_broker = CUSTOM
		_host_scan = false
		code = CUSTOM_MARK + _rand_str(7)
	else:
		_try_broker = 0 if listed else first_broker
		_host_scan = not listed   # lobby games all live on relay 1
		_new_code()
	active = true
	_open()
	return pretty(code)

## Lobby: connects to the lobby relay and reports open public games via lobby_update.
func browse_lobby() -> void:
	stop()
	lobby_mode = true
	role = "lobby"
	code = ""
	_lobby.clear()
	_broker = CUSTOM if use_custom and custom_url != "" else 0
	_host_scan = false
	active = true
	_open()

func lobby_games() -> Array:
	var out := []
	var now := Time.get_unix_time_from_system()
	for c in _lobby:
		var e: Dictionary = _lobby[c]
		if absf(now - float(e.get("ts", 0))) < 150.0:
			out.append({"code": c, "name": str(e.get("name", "?")).substr(0, 24), "host_color": str(e.get("host_color", "w")), "tc": str(e.get("tc", ""))})
	return out

func _lobby_topic() -> String:
	return TOPIC_ROOT + "lobby/" + code

func _lobby_publish(open: bool) -> void:
	if not listed or not connected:
		return
	if open:
		_publish(_lobby_topic(), JSON.stringify({"name": public_name, "host_color": my_color, "tc": tc, "ts": int(Time.get_unix_time_from_system()), "v": 1}), true)
	else:
		_publish(_lobby_topic(), "", true)

## Guest: join with a code typed or pasted by the player. Returns "" or an error text.
func join(raw: String) -> String:
	var c := normalize(raw)
	if c.length() != 8:
		return "Das ist kein gültiger Code. Er hat 8 Zeichen, z. B. 3DV2-Q974."
	var b := CUSTOM if c[0] == CUSTOM_MARK else ALPHABET.find(c[0])
	if b == CUSTOM and custom_url == "":
		return "Dieser Code gehört zu einem eigenen MQTT-Server. Trage dessen Adresse unter EINSTELLUNGEN ein."
	if b != CUSTOM and (b < 0 or b >= BROKERS.size()):
		return "Das ist kein gültiger Code."
	stop()
	role = "guest"
	tc = ""
	code = c
	_broker = b
	_host_scan = false
	my_color = ""
	active = true
	_open()
	return ""

## Publishes this side's full state (moves, clocks, flags) for the current game.
func send_state(state: Dictionary) -> void:
	if my_color == "":
		return
	_last_state = state.duplicate(true)
	_last_state["id"] = my_id
	_last_state["v"] = 2
	_publish(_topic(my_color), JSON.stringify(_last_state), true)

## Rematch: both sides swap colours and keep the connection.
func swap_colors() -> void:
	# old states stay retained but carry an older game number and are ignored
	my_color = "b" if my_color == "w" else "w"
	_last_state = {}

## Leave the game and wipe its retained messages from the relay.
func stop() -> void:
	if active and connected and role == "host" and listed:
		_lobby_publish(false)
	if active and connected:
		if role == "host":
			_publish(_topic("host"), "", true)
		if my_color != "":
			_publish(_topic(my_color), "", true)
		_send(PackedByteArray([0xE0, 0x00]))  # DISCONNECT
	_close()
	active = false
	connected = false
	opp_id = ""
	_last_state = {}
	_opp_online = false
	_retry_at = 0.0
	_rx.clear()
	lobby_mode = false
	listed = false

static func normalize(raw: String) -> String:
	var out := ""
	for ch in raw.to_upper():
		if ALPHABET.contains(ch):
			out += ch
	return out

static func pretty(c: String) -> String:
	return c.substr(0, 4) + "-" + c.substr(4) if c.length() == 8 else c

## Checks an address typed into the settings. Returns "" or an error text.
static func check_url(u: String) -> String:
	u = u.strip_edges()
	if u == "":
		return "Bitte eine Adresse eintragen."
	for s in ["ws://", "wss://", "mqtt://", "mqtts://"]:
		if u.begins_with(s) and u.length() > s.length():
			return ""
	return "Die Adresse muss mit ws://, wss://, mqtt:// oder mqtts:// beginnen."

func opponent_online() -> bool:
	return _opp_online

func server_name() -> String:
	return "dem eigenen Server" if _broker == CUSTOM else "Relais %d" % (_broker + 1)

# ---------------------------------------------------------------- connection

func _new_code() -> void:
	code = ALPHABET[_try_broker] + _rand_str(7)
	_broker = _try_broker

func _url() -> String:
	return custom_url.strip_edges() if _broker == CUSTOM else BROKERS[_broker]

func _open() -> void:
	_close()
	_rx.clear()
	connected = false
	_sent_connect = false
	_connect_started = _now()
	var url := _url()
	status_changed.emit("Verbinde mit %s …" % server_name())
	var err := OK
	if url.begins_with("ws"):
		_ws = WebSocketPeer.new()
		_ws.supported_protocols = PackedStringArray(["mqtt"])
		_ws.inbound_buffer_size = 1 << 18
		err = _ws.connect_to_url(url)
	else:
		# mqtt://host[:port] or mqtts://host[:port]
		_use_tls = url.begins_with("mqtts://")
		var rest := url.substr(8 if _use_tls else 7).get_slice("/", 0)
		var host_name := rest
		var port := 8883 if _use_tls else 1883
		if ":" in rest:
			host_name = rest.get_slice(":", 0)
			port = int(rest.get_slice(":", 1))
		_tls_host = host_name
		_tcp = StreamPeerTCP.new()
		err = _tcp.connect_to_host(host_name, port)
	if err != OK:
		_fail_reason = "Adresse ungültig oder nicht erreichbar."
		_fail()

func _close() -> void:
	if _ws and _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_ws.close()
	if _tls:
		_tls.disconnect_from_stream()
	if _tcp:
		_tcp.disconnect_from_host()
	_ws = null
	_tls = null
	_tcp = null

## 0 = connecting, 1 = open, 2 = closed
func _transport_state() -> int:
	if _ws:
		_ws.poll()
		match _ws.get_ready_state():
			WebSocketPeer.STATE_CONNECTING:
				return 0
			WebSocketPeer.STATE_OPEN:
				return 1
		return 2
	if _tcp:
		_tcp.poll()
		var ts := _tcp.get_status()
		if ts == StreamPeerTCP.STATUS_CONNECTING:
			return 0
		if ts != StreamPeerTCP.STATUS_CONNECTED:
			return 2
		if not _use_tls:
			return 1
		if _tls == null:
			_tls = StreamPeerTLS.new()
			if _tls.connect_to_stream(_tcp, _tls_host, TLSOptions.client()) != OK:
				return 2
		_tls.poll()
		match _tls.get_status():
			StreamPeerTLS.STATUS_HANDSHAKING:
				return 0
			StreamPeerTLS.STATUS_CONNECTED:
				return 1
		_fail_reason = "TLS-Verbindung fehlgeschlagen (Zertifikat?)."
		return 2
	return 2

func _read() -> void:
	if _ws:
		while _ws.get_available_packet_count() > 0:
			_rx.append_array(_ws.get_packet())
		return
	var s: StreamPeer = _tls if _use_tls else _tcp
	var n := s.get_available_bytes()
	if n > 0:
		var r := s.get_partial_data(n)
		if r[0] == OK:
			_rx.append_array(r[1])

func _send(p: PackedByteArray) -> void:
	if _ws:
		if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_ws.send(p, WebSocketPeer.WRITE_MODE_BINARY)
			_last_tx = _now()
		return
	var s: StreamPeer = _tls if _use_tls else _tcp
	if s:
		s.put_data(p)
		_last_tx = _now()

func _fail() -> void:
	connected = false
	_sent_connect = false
	_close()
	if _host_scan and my_color != "" and opp_id == "":
		# host has not shared anything that depends on this relay yet → try the next one
		_try_broker = (_try_broker + 1) % BROKERS.size()
		_new_code()
		status_changed.emit("Relais nicht erreichbar – versuche ein anderes …")
		_retry_at = _now() + 0.5
	else:
		var why := (" (" + _fail_reason + ")") if _fail_reason != "" else ""
		status_changed.emit("Keine Verbindung zu %s%s – neuer Versuch …" % [server_name(), why])
		_retry_at = _now() + 3.0
	_fail_reason = ""

func _process(delta: float) -> void:
	if not active:
		return
	if _retry_at > 0.0:
		if _now() >= _retry_at:
			_retry_at = 0.0
			_open()
		return
	var st := _transport_state()
	if st == 1:
		_read()
		_parse()
		if not active:
			return
		if not connected:
			if not _sent_connect:
				_send_connect()
			elif _now() - _connect_started > 8.0:
				_fail_reason = "Server antwortet nicht."
				_fail()
				return
		if connected:
			if _now() - _last_tx > KEEPALIVE * 0.6:
				_send(PackedByteArray([0xC0, 0x00]))  # PINGREQ
			_republish_t += delta
			if listed and role == "host" and opp_id == "":
				_lobby_t += delta
				if _lobby_t > 8.0:
					_lobby_t = 0.0
					_lobby_publish(true)
			if role == "lobby":
				if _republish_t > 5.0:
					_republish_t = 0.0
					lobby_update.emit(lobby_games())   # drops stale entries
			elif role == "host" and opp_id == "" and _republish_t > 3.0:
				_republish_t = 0.0
				_announce()
			elif _republish_t > 10.0:
				_republish_t = 0.0
				if not _last_state.is_empty():
					_publish(_topic(my_color), JSON.stringify(_last_state), true)
				elif role == "guest" and my_color != "":
					send_state({"game": 0, "moves": []})
	elif st == 2:
		_fail()
		return
	elif _now() - _connect_started > 8.0:
		_fail_reason = "Zeitüberschreitung."
		_fail()
		return
	# presence: the opponent republishes at least every 10 s
	var on := opp_id != "" and _now() - _last_opp < 50.0
	if on != _opp_online:
		_opp_online = on
		opponent_presence.emit(on)

func _send_connect() -> void:
	_sent_connect = true
	var use_login := _broker == CUSTOM and custom_user != ""
	var flags := 0x02
	var will := role == "host" and listed
	if will:
		flags |= 0x04 | 0x20   # last will (retained, empty) clears the lobby entry
	if use_login:
		flags |= 0x80
		if custom_pass != "":
			flags |= 0x40
	var vh := PackedByteArray([0x00, 0x04]) + "MQTT".to_utf8_buffer() + PackedByteArray([0x04, flags, 0x00, KEEPALIVE])
	var pl := _mqtt_str("dg-" + my_id)
	if will:
		pl += _mqtt_str(_lobby_topic()) + PackedByteArray([0x00, 0x00])
	if use_login:
		pl += _mqtt_str(custom_user)
		if custom_pass != "":
			pl += _mqtt_str(custom_pass)
	_send(_packet(0x10, vh + pl))

func _on_connack(rc: int) -> void:
	if rc != 0:
		_fail_reason = {4: "Benutzername oder Passwort falsch", 5: "Zugang verweigert"}.get(rc, "Server lehnt ab (Code %d)" % rc)
		_fail()
		return
	connected = true
	_connect_started = 0.0
	if lobby_mode:
		var lb := PackedByteArray([0x00, 0x01]) + _mqtt_str(TOPIC_ROOT + "lobby/+") + PackedByteArray([0x00])
		_send(_packet(0x82, lb))
		status_changed.emit("Lobby verbunden.")
		lobby_update.emit(lobby_games())
		return
	# subscribe to everything under this game
	var body := PackedByteArray([0x00, 0x01]) + _mqtt_str(TOPIC_ROOT + code + "/#") + PackedByteArray([0x00])
	_send(_packet(0x82, body))
	# not every relay keeps retained messages → ask the other side for its state
	_publish(_topic("sync"), JSON.stringify({"id": my_id, "v": 1}), false)
	if role == "host":
		_announce()
		_lobby_publish(true)
		status_changed.emit("Warte auf Gegner … Code: %s" % pretty(code))
	else:
		status_changed.emit("Verbunden – suche Spiel %s …" % pretty(code))
	if not _last_state.is_empty():
		_publish(_topic(my_color), JSON.stringify(_last_state), true)

func _announce() -> void:
	_publish(_topic("host"), JSON.stringify({"id": my_id, "host_color": my_color, "tc": tc, "v": 2}), true)

func _on_message(topic: String, payload: PackedByteArray) -> void:
	if lobby_mode:
		if topic.begins_with(TOPIC_ROOT + "lobby/"):
			var lc := topic.get_slice("/", 3)
			var ld = JSON.parse_string(payload.get_string_from_utf8()) if not payload.is_empty() else null
			if typeof(ld) == TYPE_DICTIONARY:
				_lobby[lc] = ld
			else:
				_lobby.erase(lc)
			lobby_update.emit(lobby_games())
		return
	if not topic.begins_with(TOPIC_ROOT + code + "/"):
		return
	var leaf := topic.get_slice("/", 3)
	if payload.is_empty():
		return
	var d = JSON.parse_string(payload.get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY or str(d.get("id", "")) == my_id:
		return
	if leaf == "sync":
		if role == "host":
			_announce()
		if not _last_state.is_empty():
			_publish(_topic(my_color), JSON.stringify(_last_state), true)
		return
	if leaf == "host":
		if role == "guest" and my_color == "":
			var hc := str(d.get("host_color", "w"))
			if hc != "w" and hc != "b":
				return
			opp_id = str(d.id)
			my_color = "b" if hc == "w" else "w"
			tc = str(d.get("tc", ""))
			_last_opp = _now()
			send_state({"game": 0, "moves": []})
			status_changed.emit("Gegner gefunden!")
			opponent_joined.emit(my_color)
		return
	if leaf != "w" and leaf != "b" or leaf == my_color:
		return
	if opp_id == "":
		if role != "host":
			return
		opp_id = str(d.id)
		_host_scan = false
		_last_opp = _now()
		_lobby_publish(false)
		status_changed.emit("Gegner ist da!")
		opponent_joined.emit(my_color)
	elif str(d.id) != opp_id:
		return  # someone else on this code – ignore
	_last_opp = _now()
	if typeof(d.get("moves", [])) == TYPE_ARRAY:
		opponent_state.emit(d)

# ---------------------------------------------------------------- MQTT framing

func _parse() -> void:
	while _rx.size() >= 2:
		var mult := 1
		var length := 0
		var i := 1
		while true:
			if i >= _rx.size():
				return
			var b := _rx[i]
			length += (b & 0x7F) * mult
			mult *= 128
			i += 1
			if b & 0x80 == 0:
				break
			if i > 4:
				_rx.clear()
				return
		if _rx.size() < i + length:
			return
		var head := _rx[0]
		var body := _rx.slice(i, i + length)
		_rx = _rx.slice(i + length)
		match head >> 4:
			2:  # CONNACK
				_on_connack(body[1] if body.size() >= 2 else 255)
				if not active or not connected:
					return
			3:  # PUBLISH
				var tl := (body[0] << 8) | body[1]
				var topic := body.slice(2, 2 + tl).get_string_from_utf8()
				var off := 2 + tl
				if (head >> 1) & 0x03 > 0:
					off += 2  # packet id (QoS > 0)
				_on_message(topic, body.slice(off))
			_:
				pass  # SUBACK, PINGRESP

func _publish(topic: String, payload: String, retain: bool) -> void:
	if not connected:
		return
	_send(_packet(0x30 | (0x01 if retain else 0x00), _mqtt_str(topic) + payload.to_utf8_buffer()))

static func _packet(head: int, body: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray([head])
	var n := body.size()
	while true:
		var b := n % 128
		n = n / 128
		if n > 0:
			b |= 0x80
		out.append(b)
		if n == 0:
			break
	return out + body

static func _mqtt_str(s: String) -> PackedByteArray:
	var u := s.to_utf8_buffer()
	return PackedByteArray([u.size() >> 8, u.size() & 0xFF]) + u

func _topic(leaf: String) -> String:
	return TOPIC_ROOT + code + "/" + leaf

static func _rand_str(n: int) -> String:
	var bytes := Crypto.new().generate_random_bytes(n)
	var s := ""
	for b in bytes:
		s += ALPHABET[b % ALPHABET.length()]
	return s

static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
