extends Node

var muted := false
var sampler := RandomNumberGenerator.new()
const SHOTS := [preload("res://assets/audio/shot1.wav"), preload("res://assets/audio/shot2.wav"), preload("res://assets/audio/shot3.wav")]
const BANK := {
	"scatter":preload("res://assets/audio/scatter.wav"),
	"recall":preload("res://assets/audio/recall.wav"),
	"dash":preload("res://assets/audio/dash.wav"),
	"impact":preload("res://assets/audio/crush.wav"),
	"hurt":preload("res://assets/audio/flesh.wav"),
	"heart":preload("res://assets/audio/bolt.wav"),
	"grow":preload("res://assets/audio/bell.wav"),
	"roar":preload("res://assets/audio/abyssal.wav"),
	"warn":preload("res://assets/audio/alarm.wav"),
	"break":preload("res://assets/audio/fracture.wav"),
	"pulse":preload("res://assets/audio/burst.wav"),
	"laser":preload("res://assets/audio/laser.wav"),
	"burst":preload("res://assets/audio/burst.wav"),
	"harvest":preload("res://assets/audio/harvest.wav"),
}

func _ready():
	sampler.randomize()
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master)==0:
		AudioServer.add_bus_effect(master,AudioEffectLimiter.new())

func play(key: String, volume := -9.0):
	if muted or get_child_count() - score.size() >= 22:
		return
	var voice := AudioStreamPlayer.new()
	add_child(voice)
	voice.stream = SHOTS[sampler.randi_range(0,2)] if key=="shoot" else BANK[key]
	voice.volume_db = volume
	voice.pitch_scale = sampler.randf_range(.89,1.09)
	voice.finished.connect(voice.queue_free)
	voice.play()

const STEMS := [
	preload("res://assets/music/abyss.ogg"),preload("res://assets/music/iron.ogg"),
	preload("res://assets/music/alto.ogg"),preload("res://assets/music/soprano.ogg"),
	preload("res://assets/music/bass.ogg"),
	preload("res://assets/music/refuge.ogg"),preload("res://assets/music/ritual.ogg")
]
var score: Array[AudioStreamPlayer] = []
var music := true

func mix(g,dt: float):
	if DisplayServer.get_name() == "headless":
		return
	if score.is_empty():
		for stem in STEMS:
			var player := AudioStreamPlayer.new()
			player.stream = stem
			player.volume_db = -60
			add_child(player)
			player.play()
			score.append(player)
	var battle: bool = g.mode == g.Mode.LIVE
	var targets := [-60,-60,-60,-60,-60,-13,-60]
	if battle:
		targets[5] = -60
		targets[0] = -17
		targets[6] = -21+g.rig.bond*.09 if g.frenzy<=0 else -10
		targets[1] = -11 if g.nurse or g.choir_started or g.frenzy>0 else -17
		if g.second:
			for i in 3:
				targets[2+i] = -17 if g.voice_alive(i) else (-27 if not g.choir_started else -60)
		elif g.nurse:
			targets[4] = -19
	for i in score.size():
		score[i].volume_db = move_toward(score[i].volume_db,targets[i] if music and not muted else -70,dt*(83 if muted or not music else 34))
