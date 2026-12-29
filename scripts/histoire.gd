extends Control
# L'histoire, au tout début d'une nouvelle partie : les soldats posent la bombe, le virus
# Time-Off se répand, les villages se vident. Tout est dessiné par code. Espace : passer.

signal finished

const Sfx := preload("res://scripts/sfx.gd")
const Ink := preload("res://assets/journal/Caveat-700.ttf")
const LENGTH := 36.0
const BLAST := 13.0           # moment de l'explosion
const LIME := Color(0.6, 1.0, 0.15)
const RED := Color(1.0, 0.13, 0.08)
const LINES := [
	[1.0, 6.0, "2027. Un village comme les autres, chez nous."],
	[6.5, 12.6, "Une nuit, des soldats ennemis ont posé une bombe sur notre pays."],
	[14.5, 19.0, "Elle n'a pas détruit les maisons. Elle a répandu un virus : Time-Off."],
	[19.3, 23.5, "Les gens sont devenus des infectés. Les villages se sont vidés."],
	[23.8, 28.3, "C'était leur plan : vider le pays pour le prendre."],
	[28.8, 32.2, "Mais toi, tu es encore là. Sauve les survivants. Reprends le pays."],
	[32.4, 35.6, "Pour notre pays, pour nos frères."],
]

var time: float = 0.0
var last: float = 0.0
var over: bool = false
var puff: GradientTexture2D       # tache douce, pour le nuage et les lueurs
var stars: PackedVector2Array = []
var ridge: Array[PackedVector2Array] = []
var boom: AudioStreamPlayer
var beep: AudioStreamPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 54
	for i in range(130):
		stars.append(Vector2(rng.randf_range(0, 1280), rng.randf_range(80, 400)))
	# Trois rangées de montagnes et de sapins, de la plus loin à la plus proche
	for layer in range(3):
		var line: PackedVector2Array = [Vector2(-10, 720)]
		var base: float = [400.0, 448.0, 556.0][layer]
		var x := -10.0
		while x <= 1290.0:
			var y := base - (46.0 * sin(x * 0.004 + layer * 2.1) + 20.0 * sin(x * 0.011 + layer)) * (0.3 if layer == 2 else 1.0)
			line.append(Vector2(x, y))
			if layer > 0 and rng.randf() < 0.75:
				var h := rng.randf_range(12.0, 24.0)
				line.append(Vector2(x + h * 0.25, y - h))
				line.append(Vector2(x + h * 0.5, y))
			x += 14.0 * layer + 8.0
		line.append(Vector2(1290, 720))
		ridge.append(line)
	var soft := Gradient.new()
	soft.set_color(0, Color.WHITE)
	soft.set_color(1, Color(1, 1, 1, 0))
	puff = GradientTexture2D.new()
	puff.gradient = soft
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	puff.width = 256
	puff.height = 256
	boom = AudioStreamPlayer.new()
	boom.stream = Sfx.gunshot(3.0, 28.0, 0.12)
	boom.volume_db = 2.0
	add_child(boom)
	beep = AudioStreamPlayer.new()
	beep.stream = Sfx.click(0.08, 1900.0)
	beep.volume_db = -10.0
	add_child(beep)


func _process(delta: float) -> void:
	if over:
		return
	last = time
	time += delta
	if last < BLAST and time >= BLAST:
		boom.play()
	# La minuterie accélère avant l'explosion
	if time > 8.2 and time < BLAST and int(_ticks(time)) != int(_ticks(last)):
		beep.play()
	if time >= LENGTH:
		skip()
	queue_redraw()


func _ticks(t: float) -> float:
	return pow(maxf(0.0, t - 8.2), 1.7)


func _input(event: InputEvent) -> void:
	if over:
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		skip()
		get_viewport().set_input_as_handled()


func skip() -> void:
	if over:
		return
	over = true
	finished.emit()
	# On ouvre les yeux dans la tente
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 1.2)
	fade.tween_callback(queue_free)


func _ramp(from: float, to: float) -> float:
	return smoothstep(from, to, time)


func _draw() -> void:
	# On dessine toujours dans un cadre de 1280 sur 720, agrandi pour couvrir l'écran
	var k := maxf(size.x / 1280.0, size.y / 720.0)
	var shake := Vector2.ZERO
	if time > BLAST and time < BLAST + 1.6:
		shake = Vector2(sin(time * 71.0), cos(time * 57.0)) * 9.0 * (1.0 - _ramp(BLAST, BLAST + 1.6))
	draw_set_transform((size - Vector2(1280, 720) * k) * 0.5 + shake, 0.0, Vector2(k, k))
	var sick := _ramp(BLAST + 0.5, BLAST + 5.0) * (1.0 - _ramp(28.0, 31.0) * 0.7)
	var dawn := _ramp(28.0, 34.0)
	# Le ciel, du haut vers l'horizon
	var before := Color.BLACK
	for i in range(13):
		var t := i / 12.0
		var sky := Color(0.02, 0.03, 0.08).lerp(Color(0.1, 0.14, 0.26), t)
		sky = sky.lerp(Color(0.02, 0.05, 0.02).lerp(Color(0.2, 0.32, 0.08), t), sick)
		sky = sky.lerp(Color(0.08, 0.1, 0.2).lerp(Color(0.85, 0.42, 0.18), t), dawn)
		if i > 0:
			var y := i * 44.0
			draw_polygon(PackedVector2Array([Vector2(-20, y - 44), Vector2(1300, y - 44), Vector2(1300, y), Vector2(-20, y)]), PackedColorArray([before, before, sky, sky]))
		before = sky
	for s in stars:
		draw_circle(s, 1.1, Color(1, 1, 1, (0.45 + 0.4 * sin(time * 1.4 + s.x)) * (1.0 - sick) * (1.0 - dawn)))
	draw_circle(Vector2(1020, 150), 34, Color(0.93, 0.93, 0.85).lerp(LIME, sick * 0.5) * Color(1, 1, 1, 1.0 - dawn))
	_glow(Vector2(1020, 150), 130, Color(0.9, 0.93, 0.85, 0.25 * (1.0 - dawn)))
	var ground := Color(0.075, 0.09, 0.125).lerp(Color(0.075, 0.12, 0.05), sick).lerp(Color(0.13, 0.09, 0.07), dawn)
	var tones := [Color(0.07, 0.1, 0.17), Color(0.045, 0.065, 0.1), ground]
	draw_colored_polygon(ridge[0], (tones[0] as Color).lerp(Color(0.1, 0.17, 0.06), sick))
	draw_colored_polygon(ridge[1], (tones[1] as Color).lerp(Color(0.06, 0.1, 0.04), sick))
	_draw_cloud()
	_draw_village()
	draw_colored_polygon(ridge[2], tones[2])
	_draw_bomb()
	_draw_infected()
	_draw_army()
	_draw_camp(dawn)
	# L'éclair de l'explosion
	if time > BLAST:
		draw_rect(Rect2(-60, -60, 1400, 840), Color(0.94, 1.0, 0.8, 1.0 - _ramp(BLAST + 0.12, BLAST + 1.5)))
	# Bandes noires, texte, fondu du début et de la fin
	draw_rect(Rect2(-60, -60, 1400, 130), Color.BLACK)
	draw_rect(Rect2(-60, 602, 1400, 200), Color.BLACK)
	for l in LINES:
		var a := smoothstep(float(l[0]), float(l[0]) + 0.6, time) * (1.0 - smoothstep(float(l[1]) - 0.5, float(l[1]), time))
		if a > 0.0:
			draw_string(Ink, Vector2(40, 662), String(l[2]), HORIZONTAL_ALIGNMENT_CENTER, 1200, 38, Color(0.96, 0.93, 0.86, a))
	draw_string(Ink, Vector2(1000, 42), "Espace : passer", HORIZONTAL_ALIGNMENT_RIGHT, 250, 22, Color(0.7, 0.7, 0.7, 0.8))
	draw_rect(Rect2(-60, -60, 1400, 840), Color(0, 0, 0, 1.0 - _ramp(0.0, 1.5) + _ramp(LENGTH - 0.8, LENGTH)))


func _glow(at: Vector2, r: float, color: Color) -> void:
	draw_texture_rect(puff, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, color)


func _draw_village() -> void:
	# Les fenêtres s'éteignent une à une après l'explosion
	for i in range(9):
		var x := 330.0 + i * 70.0
		var w := 44.0 + (i * 13) % 14
		var y := 520.0 - (i * 7) % 11
		var wall := Color(0.03, 0.035, 0.05)
		draw_rect(Rect2(x, y - 34, w, 60), wall)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, y - 34), Vector2(x + w * 0.5, y - 60), Vector2(x + w + 5, y - 34)]), wall)
		for n in range(2):
			var off := BLAST + 2.0 + float((i * 5 + n * 3) % 13) * 0.35
			var lit := 1.0 - _ramp(off, off + 0.15)
			if time > off - 0.7 and time < off:
				lit = 0.4 + 0.6 * absf(sin(time * 31.0))
			draw_rect(Rect2(x + 8 + n * (w - 26), y - 22, 10, 12), Color(1.0, 0.76, 0.35, lit))
	# Le clocher
	draw_rect(Rect2(620, 415, 30, 130), Color(0.03, 0.035, 0.05))
	draw_colored_polygon(PackedVector2Array([Vector2(616, 415), Vector2(635, 350), Vector2(654, 415)]), Color(0.03, 0.035, 0.05))


func _draw_cloud() -> void:
	# Le nuage vert du virus, qui roule au-dessus du pays
	if time < BLAST:
		return
	var grow := 1.0 - exp(-(time - BLAST) * 0.45)
	var fade := (1.0 - _ramp(26.0, 31.0)) * 0.16
	for i in range(26):
		var ang := i * 2.4
		var far := grow * (90.0 + (i * 47) % 520)
		var at := Vector2(640 + cos(ang) * far * 1.25, 470 - absf(sin(ang)) * far * 0.42 + sin(time * 0.6 + i) * 8.0)
		var r := grow * (60.0 + (i * 31) % 90)
		_glow(at, r * 2.0, Color(0.45, 0.85, 0.12, fade * 2.6))
		_glow(at + Vector2(-r * 0.2, -r * 0.3), r, Color(0.75, 1.0, 0.35, fade * 1.6))


func _soldier(at: Vector2, h: float, step: float, a: float, flag: bool = false) -> void:
	# Silhouette de soldat : armure noire, visière rouge
	var c := Color(0.005, 0.006, 0.01, a)
	var s := sin(step) * h * 0.13
	draw_line(at + Vector2(0, -h * 0.45), at + Vector2(s, 0), c, h * 0.11)
	draw_line(at + Vector2(0, -h * 0.45), at + Vector2(-s, 0), c, h * 0.11)
	draw_rect(Rect2(at + Vector2(-h * 0.13, -h * 0.84), Vector2(h * 0.26, h * 0.42)), c)
	draw_rect(Rect2(at + Vector2(-h * 0.2, -h * 0.8), Vector2(h * 0.1, h * 0.3)), c)
	draw_circle(at + Vector2(0, -h * 0.91), h * 0.095, c)
	draw_line(at + Vector2(0, -h * 0.92), at + Vector2(h * 0.09, -h * 0.92), Color(RED, a), h * 0.035)
	if flag:
		draw_line(at + Vector2(h * 0.14, -h * 0.4), at + Vector2(h * 0.14, -h * 1.7), c, 3.0)
		var wave := sin(time * 3.0) * 4.0
		draw_colored_polygon(PackedVector2Array([at + Vector2(h * 0.14, -h * 1.7), at + Vector2(h * 0.14 - h * 0.62, -h * 1.62 + wave), at + Vector2(h * 0.14 - h * 0.62, -h * 1.27 + wave), at + Vector2(h * 0.14, -h * 1.32)]), Color(0.75, 0.05, 0.04, a))
	else:
		draw_line(at + Vector2(-h * 0.05, -h * 0.62), at + Vector2(h * 0.3, -h * 0.66), c, h * 0.05)


func _draw_bomb() -> void:
	var a := _ramp(6.0, 6.6)
	if a <= 0.0 or time > BLAST + 0.4:
		return
	# Deux soldats portent la bombe, la déposent, puis partent
	var x := lerpf(-90.0, 560.0, _ramp(6.2, 9.0))
	var down := _ramp(9.0, 9.6)
	var gone := maxf(0.0, time - 10.2) * 95.0
	for side in [-1.0, 1.0]:
		_soldier(Vector2(x + side * 88.0 - gone, 592), 128.0, time * 9.0 if time < 9.0 or gone > 0.0 else 0.0, a)
	var y := lerpf(520.0, 566.0, down)
	var metal := Color(0.13, 0.14, 0.15, a)
	draw_rect(Rect2(x - 48, y - 20, 96, 40), metal)
	draw_circle(Vector2(x + 48, y), 20, metal)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 48, y - 13), Vector2(x - 78, y - 27), Vector2(x - 78, y + 27), Vector2(x - 48, y + 13)]), metal)
	draw_line(Vector2(x - 46, y - 11), Vector2(x + 52, y - 11), Color(0.3, 0.32, 0.34, a), 3.0)
	for i in range(2):
		draw_rect(Rect2(x - 24 + i * 34, y - 20, 9, 40), Color(0.5, 0.8, 0.12, a))
	var on := time > 8.2 and fmod(_ticks(time), 1.0) < 0.45
	draw_circle(Vector2(x + 3, y - 2), 6.5, Color(RED, a) if on else Color(0.25, 0.03, 0.02, a))
	if on:
		_glow(Vector2(x + 3, y - 2), 70, Color(RED, 0.75))


func _draw_infected() -> void:
	# Des silhouettes titubent, les lunettes vert lime allumées
	var a := _ramp(18.6, 20.4) * (1.0 - _ramp(23.4, 24.4))
	if a <= 0.0:
		return
	for i in range(8):
		var h := 92.0 + (i * 23) % 44
		var x := 120.0 + i * 142.0 + (time - 18.6) * (9.0 + (i * 5) % 7)
		var lean := sin(time * 1.6 + i * 1.9) * 0.12
		var foot := Vector2(x, 590.0 + (i * 11) % 9)
		var up := Vector2(sin(lean), -cos(lean)) * h
		var c := Color(0.006, 0.012, 0.004, a)
		for s in [-1.0, 1.0]:
			draw_line(foot + up * 0.45, foot + Vector2(s * h * 0.09 + sin(time * 2.2 + i + s) * 5.0, 0), c, h * 0.09)
			draw_line(foot + up * 0.78, foot + up * 0.66 + Vector2(h * 0.3, s * 6.0 + sin(time * 2.0 + i) * 4.0), c, h * 0.06)
		draw_line(foot + up * 0.42, foot + up * 0.82, c, h * 0.21)
		draw_circle(foot + up * 0.92, h * 0.09, c)
		draw_line(foot + up * 0.93 + Vector2(-2, 0), foot + up * 0.93 + Vector2(h * 0.085, 0), Color(LIME, a), h * 0.036)


func _draw_army() -> void:
	var a := _ramp(23.6, 24.6) * (1.0 - _ramp(27.8, 28.8))
	if a <= 0.0:
		return
	for i in range(11):
		_soldier(Vector2(-60.0 + i * 118.0 + (time - 23.6) * 34.0, 592), 118.0, time * 6.0 + i * 0.4, a, i % 4 == 1)


func _draw_camp(a: float) -> void:
	# Le Camp 54 à l'aube : les tentes et le feu
	if a <= 0.0:
		return
	var cloth := Color(0.1, 0.12, 0.07, a)
	for i in range(4):
		var x := 180.0 + i * 260.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 78, 598), Vector2(x, 498), Vector2(x + 78, 598)]), cloth.lightened(0.04 * i))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 18, 598), Vector2(x, 512), Vector2(x + 18, 598)]), Color(1.0, 0.62, 0.25, a * 0.55))
	var fire := Vector2(570, 596)
	_glow(fire + Vector2(0, -12), 170 + sin(time * 13.0) * 10.0, Color(1.0, 0.5, 0.15, a * 0.5))
	for i in range(3):
		var h := (40.0 - i * 11.0) * (0.85 + 0.25 * sin(time * (11.0 + i * 3.0)))
		draw_colored_polygon(PackedVector2Array([fire + Vector2(-15 + i * 4, 0), fire + Vector2(sin(time * 9.0) * 3.0, -h), fire + Vector2(15 - i * 4, 0)]), Color(1.0, 0.45 + i * 0.22, 0.1 + i * 0.15, a))
