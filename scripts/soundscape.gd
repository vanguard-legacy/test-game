extends Node

# Short plucked chords synthesized once at startup. Cues use wall time so
# speeding up combat doesn't create a wall of high-pitched sounds.
enum Cue { BUILD, REWARD, WAVE, NOVA, IMPACT, BREACH, VICTORY, DEFEAT }
const RATE := 22050
var players: Array[AudioStreamPlayer] = []
var muted := false
var last_impact := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_add_cue([293.66, 440.0], .28, -14)
	_add_cue([440., 554.37, 659.25, 880.], .65, -13)
	_add_cue([146.83, 220., 293.66], .48, -12)
	_add_cue([1174.66, 880., 659.25, 440.], .64, -15)
	_add_cue([220.], .095, -23)
	_add_cue([146.83, 98.], .46, -12)
	_add_cue([293.66, 369.99, 440., 587.33, 880., 1174.66], .95, -12)
	_add_cue([293.66, 246.94, 220., 146.83], .95, -11)


func play(cue: Cue) -> void:
	if muted or players.is_empty():
		return
	if cue == Cue.IMPACT:
		var now := Time.get_ticks_msec()
		if now - last_impact < 110:
			return
		last_impact = now
		players[cue].pitch_scale = randf_range(.82, 1.25)
	players[cue].play()


func silence() -> void:
	for player in players:
		player.stop()


func _add_cue(notes: Array[float], duration: float, volume: float) -> void:
	var samples := PackedFloat32Array()
	var spacing := int(RATE * duration * .22)
	var frames := int(RATE * duration)
	samples.resize(frames + spacing * (notes.size() - 1))
	for i in notes.size():
		for frame in frames:
			var t := float(frame) / RATE
			var phase := TAU * notes[i] * t
			var envelope := minf(1.0, t * 240.) * exp(-6.0 * t / duration)
			var tone := sin(phase) + .38 * sin(2.01 * phase) + .14 * sin(3.99 * phase)
			samples[i * spacing + frame] += tone * envelope
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(2*i, clampi(int(samples[i]*15000.), -32768, 32767))
	var sound := AudioStreamWAV.new()
	sound.mix_rate = RATE
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.data = bytes
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = volume
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	players.append(player)
