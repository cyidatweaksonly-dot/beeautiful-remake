extends Node
## Short original pitch sweeps, generated once and reused throughout a run.

const RATE := 22050

var _voices: Dictionary[StringName, AudioStreamPlayer] = {}


func _ready() -> void:
	_tone(&"sting", 790, 350, 0.065, -24)
	_tone(&"shield", 210, 820, 0.26, -16)
	_tone(&"pop", 380, 70, 0.12, -13)
	_tone(&"defeat", 460, 42, 0.72, -11)
	_tone(&"hurt", 156, 33, 0.42, -9)
	_tone(&"pulse", 240, 80, 0.22, -17)
	_tone(&"luna", 980, 392, 0.26, -14, 4)
	_tone(&"wing", 420, 690, 0.18, -20, 2)
	_tone(&"warning", 300, 600, 0.34, -13, 3)
	_tone(&"launch", 330, 660, 0.12, -16, 2)
	_tone(&"clear", 440, 880, 0.16, -16, 4)
	_tone(&"upgrade", 550, 1100, 0.095, -15, 3)
	_tone(&"loss", 240, 80, 0.38, -11, 2)
	_tone(&"victory", 392, 784, 0.18, -13, 5)


func _tone(key: StringName, low: float, high: float, duration: float, db: float, notes := 1) -> void:
	var frames := int(duration * RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * notes * 2)
	for note in notes:
		var phase := 0.0
		for i in frames:
			var t := float(i) / frames
			var frequency := lerpf(low, high, t if notes == 1 else float(note) / (notes - 1))
			phase += TAU * frequency / RATE
			var envelope := minf(t * 22.0, 1.0) * (1.0 - t) ** 1.7
			var sample := (sin(phase) + 0.22 * sin(phase * 2)) * envelope
			bytes.encode_s16((note * frames + i) * 2, int(sample * 25000))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = bytes
	var voice := AudioStreamPlayer.new()
	voice.stream = wave
	voice.volume_db = db
	voice.max_polyphony = 3
	add_child(voice)
	_voices[key] = voice


func play(key: StringName) -> void:
	if AudioServer.get_driver_name() != "Dummy":
		_voices[key].play()
