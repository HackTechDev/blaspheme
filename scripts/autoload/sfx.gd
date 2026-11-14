extends Node
## Effets sonores provisoires, synthétisés au démarrage (bruit filtré,
## sinus), en attendant de vrais sons CC0 (M7). Repris de *Commando*.
##
## `play_at` joue un son positionnel 3D (bus « SFX ») ; `play_ui` un son
## d'interface non spatialisé (bus « UI »). Les sons sont générés une fois et
## mis en cache.

## Émis à chaque son joué (tests, futurs sous-titres d'accessibilité).
signal played(sound: StringName, position: Vector3)

const MIX_RATE := 22050
## Portée et atténuation des sons 3D (l'écouteur est porté par `SideCamera`).
const UNIT_SIZE := 10.0
const MAX_DISTANCE := 60.0
## Nombre maximal de sons 3D simultanés (les plus anciens sont coupés).
const MAX_VOICES := 32

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 12345
	_build_library()


## À la fermeture du jeu, coupe les sons en cours : sinon le serveur audio
## garde leurs flux et Godot signale des fuites.
func _exit_tree() -> void:
	for player in _voices:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_voices.clear()


## Joue `sound` à `position` (monde). `pitch_jitter` varie la hauteur pour
## éviter l'effet mitraillette des sons répétés.
func play_at(sound: StringName, position: Vector3, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var stream: AudioStream = _streams.get(sound)
	var scene := get_tree().current_scene
	if stream == null or scene == null or not scene.is_inside_tree():
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.unit_size = UNIT_SIZE
	player.max_distance = MAX_DISTANCE
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	scene.add_child(player)
	player.global_position = position
	player.finished.connect(_on_voice_finished.bind(player))
	player.play()
	played.emit(sound, position)
	_voices.append(player)
	if _voices.size() > MAX_VOICES:
		var oldest: AudioStreamPlayer3D = _voices.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()


## Joue un son d'interface, non spatialisé.
func play_ui(sound: StringName, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"UI"
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	played.emit(sound, Vector3.INF)


## Vrai si le son `sound` existe.
func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


func _on_voice_finished(player: AudioStreamPlayer3D) -> void:
	_voices.erase(player)
	player.queue_free()


# --- Synthèse ---------------------------------------------------------------

func _build_library() -> void:
	# Pas sur la pierre : frottement grave et bref, avec un léger tintement
	# des chaînes du héros.
	_streams[&"step"] = _wav(_mix([
		_noise(0.06, 0.002, 0.03, 0.12, 0.7),
		_tone([2100.0, 2050.0], 0.05, 0.04, 0.001, 0.02),
	]))
	# Impulsion du saut : souffle bref.
	_streams[&"jump"] = _wav(_sweep_noise(0.14, 0.15, 0.4, 0.35))
	# Réception légère, puis lourde (choc sourd et chaînes qui claquent).
	_streams[&"land"] = _wav(_mix([
		_noise(0.1, 0.002, 0.05, 0.1, 0.8),
		_tone([90.0, 50.0], 0.1, 0.5, 0.002, 0.05),
	]))
	_streams[&"land_heavy"] = _wav(_mix([
		_noise(0.3, 0.002, 0.12, 0.1, 1.0),
		_tone([70.0, 35.0], 0.3, 0.9, 0.002, 0.14),
		_tone([1800.0, 1700.0], 0.2, 0.12, 0.001, 0.06),
		_tone([2700.0, 2600.0], 0.15, 0.08, 0.02, 0.05),
	]))
	# Roulade : souffle et frottement du manteau.
	_streams[&"roll"] = _wav(_mix([
		_sweep_noise(0.3, 0.1, 0.45, 0.45),
		_noise(0.3, 0.05, 0.12, 0.08, 0.5),
	]))
	# Prise d'un rebord : mains qui claquent sur la pierre, chaînes.
	_streams[&"grab"] = _wav(_mix([
		_noise(0.06, 0.001, 0.025, 0.5, 0.8),
		_tone([1900.0, 1850.0], 0.18, 0.12, 0.001, 0.05),
		_tone([2900.0, 2800.0], 0.12, 0.08, 0.01, 0.04),
	]))
	# Se hisser : effort et frottement.
	_streams[&"climb"] = _wav(_noise(0.35, 0.05, 0.2, 0.12, 0.6))
	# Interface.
	_streams[&"select"] = _wav(_tone([1000.0, 1000.0], 0.05, 0.3, 0.003, 0.02))
	_streams[&"denied"] = _wav(_tone([300.0, 220.0], 0.15, 0.35, 0.005, 0.05))


## Bruit blanc filtré passe-bas (`brightness` de 0, sourd, à 1, clair),
## avec attaque et décroissance exponentielle (`decay` en secondes).
func _noise(duration: float, attack: float, decay: float, brightness: float, gain: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var alpha := clampf(brightness, 0.01, 1.0)
	var low := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		low += alpha * (_rng.randf_range(-1.0, 1.0) - low)
		samples[i] = low * _envelope(t, attack, decay) * gain / sqrt(alpha)
	return samples


## Bruit dont le filtre s'ouvre de `from` à `to` (souffle, lame).
func _sweep_noise(duration: float, from: float, to: float, gain: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var low := 0.0
	for i in count:
		var u := float(i) / count
		var alpha := lerpf(from, to, u)
		low += alpha * (_rng.randf_range(-1.0, 1.0) - low)
		samples[i] = low * sin(PI * u) * gain
	return samples


## Sinus glissant de `freqs[0]` à `freqs[1]` Hz.
func _tone(freqs: Array, duration: float, gain: float, attack: float, decay: float) -> PackedFloat32Array:
	var count := int(duration * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / MIX_RATE
		var freq := lerpf(freqs[0], freqs[1], float(i) / count)
		phase += TAU * freq / MIX_RATE
		samples[i] = sin(phase) * _envelope(t, attack, decay) * gain
	return samples


func _silence(duration: float) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(int(duration * MIX_RATE))
	return samples


func _envelope(t: float, attack: float, decay: float) -> float:
	if t < attack:
		return t / attack
	return exp(-(t - attack) / maxf(decay, 0.001))


func _mix(parts: Array) -> PackedFloat32Array:
	var length := 0
	for part: PackedFloat32Array in parts:
		length = maxi(length, part.size())
	var out := PackedFloat32Array()
	out.resize(length)
	for part: PackedFloat32Array in parts:
		for i in part.size():
			out[i] += part[i]
	return out


func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for part: PackedFloat32Array in parts:
		out.append_array(part)
	return out


## Convertit en flux 16 bits mono, avec un court fondu de fin ; un son trop
## fort est ramené à une crête de 0,9 au lieu d'être écrêté.
func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.0
	for value in samples:
		peak = maxf(peak, absf(value))
	if peak > 0.9:
		for i in samples.size():
			samples[i] *= 0.9 / peak
	var fade := mini(64, samples.size())
	for i in fade:
		samples[samples.size() - 1 - i] *= float(i) / fade
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
