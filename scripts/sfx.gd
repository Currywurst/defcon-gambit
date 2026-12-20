extends Node

const NAMES := [
	"click", "select", "move", "servo", "laser", "beam", "boom", "cannon",
	"slash", "thud", "orb", "check", "win", "lose", "helios", "spawn"
]

var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _room: AudioStreamPlayer
var _speech: AudioStreamPlayer      ## HELIOS's voice
var voice_on := true
var _ambient_requested := false
var muted: bool = false:
	set(value):
		muted = value
		if muted:
			for voice in _voices:
				voice.stop()
		ambient(_ambient_requested)

func _ready() -> void:
	for key in NAMES:
		_sounds[key] = load("res://assets/sfx/%s.wav" % key)
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, "Gambit FX")
	AudioServer.add_bus_effect(bus, AudioEffectHardLimiter.new())
	for i in 20:
		_voices.append(_player())
	_room = _player()
	# HELIOS: rendered speech through a "computer radio" chain
	var vb := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(vb, "HELIOS Voice")
	AudioServer.set_bus_send(vb, "Gambit FX")
	var hp := AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 260.0
	AudioServer.add_bus_effect(vb, hp)
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 4200.0
	AudioServer.add_bus_effect(vb, lp)
	var dist := AudioEffectDistortion.new()
	dist.mode = AudioEffectDistortion.MODE_LOFI
	dist.drive = 0.18
	dist.post_gain = -2.0
	AudioServer.add_bus_effect(vb, dist)
	var ch := AudioEffectChorus.new()   # metallic doubling
	ch.voice_count = 2
	ch.dry = 0.85
	ch.wet = 0.35
	AudioServer.add_bus_effect(vb, ch)
	var dl := AudioEffectDelay.new()    # short slap back of a large room
	dl.dry = 1.0
	dl.tap1_active = true
	dl.tap1_delay_ms = 95.0
	dl.tap1_level_db = -14.0
	dl.tap2_active = false
	dl.feedback_active = false
	AudioServer.add_bus_effect(vb, dl)
	_speech = AudioStreamPlayer.new()
	_speech.bus = &"HELIOS Voice"
	_speech.volume_db = 2.0
	add_child(_speech)
	var loop: AudioStreamWAV = load("res://assets/sfx/ambient.wav").duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	_room.stream = loop
	ambient(_ambient_requested)

func _player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = &"Gambit FX"
	add_child(player)
	return player

func play(name: String, pitch := 1.0) -> void:
	if muted or not _sounds.has(name):
		return
	for voice in _voices:
		if not voice.playing:
			voice.stream = _sounds[name]
			voice.pitch_scale = maxf(0.01, pitch * randf_range(0.975, 1.025))
			voice.volume_db = randf_range(-1.6, -0.3)
			voice.play()
			return

## Speaks a fixed HELIOS sentence if a recording exists (assets/voice/<md5>.wav).
func speak(text: String) -> void:
	if muted or not voice_on:
		return
	var path := "res://assets/voice/%s.wav" % text.strip_edges().md5_text()
	if not ResourceLoader.exists(path):
		return
	_speech.stream = load(path)
	_speech.play()

func stop_speech() -> void:
	if _speech:
		_speech.stop()

func ambient(on: bool) -> void:
	_ambient_requested = on
	if not _room:
		return
	if muted or not on:
		_room.stop()
	elif not _room.playing:
		_room.play()

func _exit_tree() -> void:
	muted = true
	var vbus := AudioServer.get_bus_index(&"HELIOS Voice")
	if vbus > 0:
		AudioServer.remove_bus(vbus)
	var bus := AudioServer.get_bus_index(&"Gambit FX")
	if bus > 0:
		AudioServer.remove_bus(bus)
