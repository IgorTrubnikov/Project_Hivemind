extends Node

var bank := {}
var muted := false

func _ready():
	for key in ["shoot", "recall", "dash", "impact", "hurt", "heart", "grow", "roar", "warn", "break", "pulse"]:
		var params: Array = {
			"shoot":[900, 160, 0.09, .25],
			"recall":[150, 890, .32, .08],
			"dash":[500, 60, .2, .6],
			"impact":[125, 40, .12, .7],
			"hurt":[255, 42, .37, .45],
			"heart":[86, 40, .28, .04],
			"grow":[390, 1170, .52, .01],
			"warn":[230, 760, .72, .02],
			"break":[1340, 60, .26, .58],
			"pulse":[290, 38, .55, .13],
			"roar":[99, 28, 1.6, .35]
		}[key]
		bank[key] = synth(params)

func synth(params: Array) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var count := int(stream.mix_rate * params[2])
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * lerpf(params[0], params[1], t) / stream.mix_rate
		var wave := sin(phase) + .28 * sin(phase*1.51) + randf_range(-1,1) * float(params[3])
		data.encode_s16(i*2, int(15000 * wave * minf(1,t*40) * pow(1-t,1.8)))
	stream.data = data
	return stream

func play(key: String, volume := -9.0):
	if muted or get_child_count() >= 18:
		return
	var voice := AudioStreamPlayer.new()
	add_child(voice)
	voice.stream = bank[key]
	voice.volume_db = volume
	voice.pitch_scale = randf_range(.94,1.06)
	voice.finished.connect(voice.queue_free)
	voice.play()

const STEMS := [
	preload("res://assets/music/abyss.ogg"),preload("res://assets/music/iron.ogg"),
	preload("res://assets/music/alto.ogg"),preload("res://assets/music/soprano.ogg"),
	preload("res://assets/music/bass.ogg")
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
	var targets := [-15,-50,-60,-60,-60]
	if battle:
		targets[1] = -11 if g.nurse or g.choir_started or g.frenzy>0 else -17
		if g.second:
			for i in 3:
				targets[2+i] = -17 if g.voice_alive(i) else (-27 if not g.choir_started else -60)
		elif g.nurse:
			targets[4] = -19
	for i in score.size():
		score[i].volume_db = move_toward(score[i].volume_db,targets[i] if music and not muted else -70,dt*48)
