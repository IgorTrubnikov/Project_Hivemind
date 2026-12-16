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
