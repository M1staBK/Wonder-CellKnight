extends Node2D

const Player = preload("res://scripts/player.gd")
const Foe = preload("res://scripts/foe.gd")
const Weapons = preload("res://scripts/weapons.gd")
var weapon = 0

# kept between runs
static var cells = 0
static var bonus_hp = 0

var level = 1
var power = 1
var player
var world
var camera
var hud
var end_x = 0.0
var checkpoints = []
var over = false
var view
var shake = 0.0
var chain = 0
var chain_time = 0.0

func sfx(id, volume = 0.0, keep = false):
	var a = AudioStreamPlayer.new()
	a.stream = load("res://assets/audio/%s.wav" % id)
	a.volume_db = volume
	if keep:
		a.process_mode = Node.PROCESS_MODE_ALWAYS
	else:
		a.finished.connect(a.queue_free)
	add_child(a)
	a.play()

func max_hp():
	return 5 + bonus_hp

func _ready():
	RenderingServer.set_default_clear_color(Color("#6fd3ff"))
	for pair in [["up", KEY_W], ["down", KEY_S], ["heal", KEY_L], ["block", KEY_I]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var k = InputEventKey.new()
			k.physical_keycode = pair[1]
			InputMap.action_add_event(pair[0], k)
	camera = Camera2D.new()
	add_child(camera)
	camera.make_current()
	var layer = CanvasLayer.new()
	add_child(layer)
	hud = preload("res://scripts/hud.gd").new()
	hud.game = self
	layer.add_child(hud)
	layer.add_child(preload("res://scripts/joystick.gd").new())
	button(layer, "JUMP", Vector2(1165, 595), "jump", 72)
	button(layer, "HIT", Vector2(1010, 645), "attack", 62)
	button(layer, "DASH", Vector2(1185, 440), "dodge", 54)
	button(layer, "BLOCK", Vector2(1040, 505), "block", 50)
	button(layer, "HEAL", Vector2(875, 665), "heal", 46)
	build()
	add_child(preload("res://scripts/menu.gd").new())
	var music = load("res://assets/audio/music.wav")
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.loop_end = int(music.get_length() * music.mix_rate)
	sfx("music", -8.0, true)
	var wind = load("res://assets/audio/ambient.wav")
	wind.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wind.loop_end = int(wind.get_length() * wind.mix_rate)
	sfx("ambient", -10.0, true)
	view = preload("res://scripts/view3d.gd").new()
	view.game = self
	add_child(view)

func button(layer, text, at, action, radius):
	var b = TouchScreenButton.new()
	var s = CircleShape2D.new()
	s.radius = radius
	b.shape = s
	b.position = at
	b.action = action
	layer.add_child(b)
	var face = Node2D.new()
	face.draw.connect(func():
		var sink = Vector2(0, 7 if b.is_pressed() else 0)
		face.draw_circle(Vector2(0, 10), radius, Color(0, 0, 0, 0.35))
		face.draw_circle(Vector2(0, 7), radius, Color("#1b1536", 0.85))
		face.draw_circle(sink, radius, Color("#6a5acd", 0.95 if b.is_pressed() else 0.75))
		face.draw_circle(sink + Vector2(0, -radius * 0.25), radius * 0.68, Color(1, 1, 1, 0.14))
		face.draw_arc(sink, radius - 3, 0, TAU, 48, Color(1, 1, 1, 0.65), 4, true))
	b.add_child(face)
	b.pressed.connect(face.queue_redraw)
	b.released.connect(face.queue_redraw)
	var l = Label.new()
	l.text = text
	l.size = Vector2(120, 40)
	l.position = Vector2(-60, -20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_child(l)

func block(x, y, w, h):
	var body = StaticBody2D.new()
	body.position = Vector2(x, y)
	var c = CollisionShape2D.new()
	var s = RectangleShape2D.new()
	s.size = Vector2(w, h)
	c.shape = s
	c.position = Vector2(w, h) / 2
	body.add_child(c)
	body.set_meta("size", Vector2(w, h))
	world.add_child(body)

func pickup(x, id):
	var n = Node2D.new()
	n.set_meta("weapon", id)
	n.position = Vector2(x, 560)
	world.add_child(n)

func foe(x, y, flying = false, boss = false):
	var f = Foe.new()
	f.game = self
	f.flying = flying
	f.boss = boss
	f.position = Vector2(x, y)
	world.add_child(f)

func build():
	if world:
		for f in get_tree().get_nodes_in_group("foe"):
			f.remove_from_group("foe")
		world.queue_free()
	world = Node2D.new()
	world.visible = false
	add_child(world)
	checkpoints = [100.0]
	block(-60, 0, 60, 720)
	block(0, 600, 600, 200)
	pickup(420, 5 + randi() % 2)
	var x = 600.0
	for i in 4 + level:
		x += randf_range(110, 170)
		checkpoints.append(x + 60)
		block(x, 600, 640, 200)
		if i % 2 == 1:
			pickup(x + 100, randi() % Weapons.LIST.size())
		match randi() % 3:
			0:
				block(x + 180, 480, 220, 30)
				foe(x + 290, 480)
				foe(x + 500, 600)
			1:
				block(x + 280, 500, 60, 100)
				foe(x + 180, 420, true)
				foe(x + 500, 600)
			2:
				block(x + 120, 490, 150, 30)
				block(x + 370, 380, 150, 30)
				foe(x + 440, 270, true)
				foe(x + 320, 600)
		foe(x + 160, 600)
		if i > 1:
			foe(x + 400, 250, true)
		x += 640
	x += 140
	checkpoints.append(x + 60)
	block(x, 600, 1100, 200)
	foe(x + 800, 600, false, true)
	end_x = x + 1100
	block(end_x, 0, 60, 720)
	var hp = player.hp if player else max_hp()
	if player:
		player.queue_free()
	player = Player.new()
	player.game = self
	player.visible = false
	player.hp = hp
	player.power = power
	player.position = Vector2(100, 598)
	add_child(player)

func killed(f):
	cells += 10 if f.boss else 1
	# fallen enemies sometimes give a heart back
	if randf() < 0.2 and player.hp < max_hp():
		player.hp += 1
		sfx("heal")
	if not f.boss:
		return
	level += 1
	power += 1
	player.hp = max_hp()
	call_deferred("build")

func lose():
	over = true
	sfx("die")
	if cells >= 15:
		cells -= 15
		bonus_hp += 1
	player.set_physics_process(false)

func _process(_d):
	chain_time -= _d
	if over:
		hud.queue_redraw()
		if Input.is_action_just_pressed("jump"):
			get_tree().reload_current_scene()
		return
	if player.position.y > 850:
		var safe = checkpoints[0]
		for c in checkpoints:
			if c < player.position.x:
				safe = c
		player.position = Vector2(safe, 560)
		player.velocity = Vector2.ZERO
		player.hurt_time = 0.0
		player.hurt(safe)
	for n in world.get_children():
		if n.has_meta("weapon") and not n.is_queued_for_deletion() and n.position.distance_to(player.position + Vector2(0, -38)) < 45:
			weapon = n.get_meta("weapon")
			n.queue_free()
			sfx("pickup")
	camera.position = Vector2(clamp(player.position.x + player.facing * 90, 640, end_x - 640), 360)
	hud.queue_redraw()
