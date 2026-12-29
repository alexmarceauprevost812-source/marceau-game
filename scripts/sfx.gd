extends RefCounted
# Fabrique les sons du jeu par calcul (aucun fichier audio n'est nécessaire).

const RATE := 22050

# Une sirène demande 0,1 s de calcul : chaque son long est donc fabriqué une seule fois,
# au chargement (prepare), puis réutilisé.
static var made: Dictionary = {}


static func prepare() -> void:
	siren(9.0, 4.0)            # matin
	siren(1.5, 5.0)            # alarme d'un village
	gunshot(0.35, 60.0, 0.5)   # tourelle du blindé
	gunshot(1.6, 34.0, 0.25)   # explosion du blindé
	gunshot(0.9, 48.0, 0.12)   # un arbre qui tombe


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


static func gunshot(duration: float, thump_hz: float, brightness: float) -> AudioStreamWAV:
	var key := "tir %s %s %s" % [duration, thump_hz, brightness]
	if not made.has(key):
		made[key] = _make_gunshot(duration, thump_hz, brightness)
	return made[key]


static func _make_gunshot(duration: float, thump_hz: float, brightness: float) -> AudioStreamWAV:
	# Coup de feu : un claquement de bruit très court, une queue qui s'éteint, un coup sourd grave
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	var tail := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, brightness)
		tail = lerpf(tail, noise, brightness * 0.25)
		var crack := lp * exp(-t * 45.0)
		var echo := tail * 0.5 * exp(-t * 5.0 / duration)
		var thump := sin(TAU * thump_hz * t * (1.0 - t * 0.6)) * exp(-t * 16.0) * 0.9
		s[i] = (crack + echo + thump) * 0.75
	return _to_wav(s)


static func pulse(duration: float) -> AudioStreamWAV:
	# Tir d'énergie : une note qui descend très vite, avec un peu de grésillement
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var phase := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var k := t / duration
		var freq := lerpf(1900.0, 160.0, sqrt(k))
		phase += TAU * freq / RATE
		var tone := sin(phase) + 0.4 * sin(phase * 2.0)
		s[i] = (tone * 0.5 + rng.randf_range(-0.15, 0.15)) * exp(-t * 9.0) * 0.8
	return _to_wav(s)


static func click(duration: float, hz: float) -> AudioStreamWAV:
	# Petit bruit mécanique : chargeur, culasse, percuteur à vide
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in range(n):
		var t := float(i) / RATE
		s[i] = (rng.randf_range(-1.0, 1.0) * exp(-t * 140.0) + sin(TAU * hz * t) * exp(-t * 70.0) * 0.6) * 0.6
	return _to_wav(s)


static func siren(rise: float, hold: float) -> AudioStreamWAV:
	var key := "sirene %s %s" % [rise, hold]
	if not made.has(key):
		made[key] = _make_siren(rise, hold)
	return made[key]


static func _make_siren(rise: float, hold: float) -> AudioStreamWAV:
	# Sirène d'alerte : la note monte lentement et devient de plus en plus forte,
	# puis elle reste en haut en ondulant (cette partie tourne en boucle).
	var n := int((rise + hold) * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var k := clampf(t / rise, 0.0, 1.0)
		var wobble := 0.0
		if t > rise:
			wobble = sin((t - rise) * TAU / hold) * 0.07
		var freq := lerpf(130.0, 520.0, k * k * (3.0 - 2.0 * k)) * (1.0 + wobble)
		phase += TAU * freq / RATE
		var tone := sin(phase) * 0.6 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.12
		s[i] = tone * lerpf(0.05, 0.9, k * k)
	var wav := _to_wav(s)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = int(rise * RATE)
	wav.loop_end = n
	return wav
