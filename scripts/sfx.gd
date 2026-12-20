extends Node

const NAMES := [
	"click", "select", "move", "servo", "laser", "beam", "boom", "cannon",
	"slash", "thud", "orb", "check", "win", "lose", "helios", "spawn"
]

var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _room: AudioStreamPlayer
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
	var bus := AudioServer.get_bus_index(&"Gambit FX")
	if bus > 0:
		AudioServer.remove_bus(bus)
