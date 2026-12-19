extends Node
## Online play without a server of our own.
##
## Both players meet on a free public MQTT relay (over secure WebSockets) under a
## topic derived from an 8-character game code they exchange by SMS, chat etc.
## Each side keeps its full move list as a *retained* message, so a player who
## reconnects (or joins late) gets the current game state immediately.
##
## Topics:  defcon-gambit/v1/<CODE>/host   {"id", "host_color"}
##          defcon-gambit/v1/<CODE>/w|b    {"id", "moves": [...uci], "resign"}

signal status_changed(text: String)
signal opponent_joined(my_color: String)
signal opponent_state(moves: Array, resigned: bool)
signal opponent_presence(online: bool)

## The first character of a game code selects the relay, so both players use the same one.
## Only chess moves travel through them; nothing personal is sent.
const BROKERS := [
	"wss://broker.emqx.io:8084/mqtt",
	"ws://test.mosquitto.org:8080/mqtt",
	"wss://broker.hivemq.com:8884/mqtt",
]
const ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"   # no 0/O, 1/I/L
const TOPIC_ROOT := "defcon-gambit/v1/"
const KEEPALIVE := 30

var ws := WebSocketPeer.new()
var code := ""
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
var _host_scan := false   ## host: try other relays until one connects

func _ready() -> void:
	my_id = _rand_str(12)
	set_process(true)

# ---------------------------------------------------------------- public API

## Host: create a new game. Returns the code to share (formatted XXXX-XXXX).
func host(color: String, first_broker := 0) -> String:
	stop()
	role = "host"
	my_color = color
	_try_broker = first_broker
	_host_scan = true
	_new_code()
	active = true
	_open()
	return pretty(code)

## Guest: join with a code typed or pasted by the player. Returns false if malformed.
func join(raw: String) -> bool:
	var c := normalize(raw)
	if c.length() != 8 or ALPHABET.find(c[0]) < 0 or ALPHABET.find(c[0]) >= BROKERS.size():
		return false
	stop()
	role = "guest"
	code = c
	_broker = ALPHABET.find(c[0])
	_try_broker = _broker
	_host_scan = false
	my_color = ""
	active = true
	_open()
	return true

func send_moves(moves: Array, resigned := false) -> void:
	if my_color == "":
		return
	_last_state = {"id": my_id, "moves": moves, "resign": resigned, "v": 1}
	_publish(_topic(my_color), JSON.stringify(_last_state), true)

## Leave the game and wipe its retained messages from the relay.
func stop() -> void:
	if active and connected:
		if role == "host":
			_publish(_topic("host"), "", true)
		if my_color != "":
			_publish(_topic(my_color), "", true)
		_send(PackedByteArray([0xE0, 0x00]))  # DISCONNECT
	if ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		ws.close()
	active = false
	connected = false
	opp_id = ""
	_last_state = {}
	_opp_online = false
	_rx.clear()

static func normalize(raw: String) -> String:
	var out := ""
	for ch in raw.to_upper():
		if ch == "O":
			ch = "0"
		if ALPHABET.contains(ch):
			out += ch
	return out

static func pretty(c: String) -> String:
	return c.substr(0, 4) + "-" + c.substr(4) if c.length() == 8 else c

func opponent_online() -> bool:
	return _opp_online

# ---------------------------------------------------------------- connection

func _new_code() -> void:
	code = ALPHABET[_try_broker] + _rand_str(7)
	_broker = _try_broker

func _open() -> void:
	ws = WebSocketPeer.new()
	ws.supported_protocols = PackedStringArray(["mqtt"])
	ws.inbound_buffer_size = 1 << 18
	_rx.clear()
	connected = false
	_connect_started = _now()
	var err := ws.connect_to_url(BROKERS[_broker])
	status_changed.emit("Verbinde mit Relais %d …" % (_broker + 1))
	if err != OK:
		_fail()

func _fail() -> void:
	connected = false
	if ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		ws.close()
	if _host_scan and my_color != "" and opp_id == "":
		# host has not shared anything that depends on this relay yet → try the next one
		_try_broker = (_try_broker + 1) % BROKERS.size()
		_new_code()
		status_changed.emit("Relais nicht erreichbar – versuche ein anderes …")
		_retry_at = _now() + 0.5
	else:
		status_changed.emit("Verbindung unterbrochen – verbinde neu …")
		_retry_at = _now() + 3.0

func _process(delta: float) -> void:
	if not active:
		return
	if _retry_at > 0.0:
		if _now() >= _retry_at:
			_retry_at = 0.0
			_open()
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		while ws.get_available_packet_count() > 0:
			_rx.append_array(ws.get_packet())
		_parse()
		if _connect_started > 0.0 and not connected:
			if not _sent_connect:
				_send_connect()
			elif _now() - _connect_started > 8.0:
				_fail()
		if connected:
			if _now() - _last_tx > KEEPALIVE * 0.6:
				_send(PackedByteArray([0xC0, 0x00]))  # PINGREQ
			_republish_t += delta
			if role == "host" and opp_id == "" and _republish_t > 3.0:
				_republish_t = 0.0
				_announce()
			elif _republish_t > 10.0:
				_republish_t = 0.0
				if not _last_state.is_empty():
					_publish(_topic(my_color), JSON.stringify(_last_state), true)
				elif role == "guest" and my_color != "":
					send_moves([])
	elif st == WebSocketPeer.STATE_CLOSED:
		_sent_connect = false
		_fail()
	elif st == WebSocketPeer.STATE_CONNECTING and _now() - _connect_started > 8.0:
		_sent_connect = false
		_fail()
	# presence: the opponent republishes at least every 20 s
	var on := opp_id != "" and _now() - _last_opp < 50.0
	if on != _opp_online:
		_opp_online = on
		opponent_presence.emit(on)

var _sent_connect := false

func _send_connect() -> void:
	_sent_connect = true
	var vh := PackedByteArray([0x00, 0x04]) + "MQTT".to_utf8_buffer() + PackedByteArray([0x04, 0x02, 0x00, KEEPALIVE])
	var pl := _mqtt_str("dg-" + my_id)
	_send(_packet(0x10, vh + pl))

func _on_connack(ok: bool) -> void:
	if not ok:
		_fail()
		return
	connected = true
	_connect_started = 0.0
	_sent_connect = false
	_host_scan = false if opp_id != "" else _host_scan
	# subscribe to everything under this game
	var body := PackedByteArray([0x00, 0x01]) + _mqtt_str(TOPIC_ROOT + code + "/#") + PackedByteArray([0x00])
	_send(_packet(0x82, body))
	# not every public relay keeps retained messages → ask the other side for its state
	_publish(_topic("sync"), JSON.stringify({"id": my_id, "v": 1}), false)
	if role == "host":
		_announce()
		status_changed.emit("Warte auf Gegner … Code: %s" % pretty(code))
	else:
		status_changed.emit("Verbunden – suche Spiel %s …" % pretty(code))
	if not _last_state.is_empty():
		_publish(_topic(my_color), JSON.stringify(_last_state), true)

func _announce() -> void:
	_publish(_topic("host"), JSON.stringify({"id": my_id, "host_color": my_color, "v": 1}), true)

func _on_message(topic: String, payload: PackedByteArray) -> void:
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
			_last_opp = _now()
			send_moves([])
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
		status_changed.emit("Gegner ist da!")
		opponent_joined.emit(my_color)
	elif str(d.id) != opp_id:
		return  # someone else on this code – ignore
	_last_opp = _now()
	var mv = d.get("moves", [])
	if typeof(mv) == TYPE_ARRAY:
		opponent_state.emit(mv, bool(d.get("resign", false)))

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
				_on_connack(body.size() >= 2 and body[1] == 0)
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

func _send(p: PackedByteArray) -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send(p, WebSocketPeer.WRITE_MODE_BINARY)
		_last_tx = _now()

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
