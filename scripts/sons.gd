extends RefCounted
# Les sons du travail, du camp et de la ferme (fichiers de l'autre Claude, assets/sons/).

const DOSSIER := "res://assets/sons/"


static func stream(title: String) -> AudioStream:
	var s := load(DOSSIER + title + ".wav") as AudioStreamWAV
	if title.ends_with("_boucle") and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s


static func pick(title: String, count: int) -> AudioStream:
	# Une des versions du même bruit, au hasard
	return stream("%s_%d" % [title, randi_range(1, count)])


static func speaker(parent: Node3D, db: float = 0.0, reach: float = 60.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.volume_db = db
	p.unit_size = 8.0
	p.max_distance = reach
	parent.add_child(p)
	return p
