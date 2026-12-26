class_name JobSounds
extends Node
## Sounds made in code: no recordings, so nothing to license. Each is a short
## formula of (seconds, noise), worked out once and shared by later runs.

const RATE := 22050

static var _made := {}               # key -> AudioStreamWAV

var _players := {}


## fn(seconds, noise) returns -1 to 1. Keys are shared between jobs, so prefix
## a key when two jobs want different sounds of the same name.
func add(key: StringName, seconds: float, db: float, fn: Callable, looped := false) -> void:
	if not _made.has(key):
		_made[key] = _synth(seconds, fn, looped)
	var p := AudioStreamPlayer.new()
	p.stream = _made[key]
	p.volume_db = db
	p.max_polyphony = 1 if looped else 3
	add_child(p)
	_players[key] = p


func play(key: StringName, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _players[key]
	p.pitch_scale = pitch
	p.play()


## Keeps a looped sound going while on is true.
func hold(key: StringName, on: bool, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _players[key]
	p.pitch_scale = pitch
	if on != p.playing:
		if on:
			p.play()
		else:
			p.stop()


func volume(key: StringName, db: float) -> void:
	_players[key].volume_db = db


## Quiet while the job is covered by the leave prompt.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_ENABLED:
		for key in _players:
			_players[key].stream_paused = what == NOTIFICATION_DISABLED


static func _synth(seconds: float, fn: Callable, looped: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1934
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var soft := 0.0
	for i in n:
		soft = lerpf(soft, rng.randf_range(-1, 1), 0.45)
		data.encode_s16(i * 2, int(clampf(fn.call(float(i) / RATE, soft * 1.7), -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w
