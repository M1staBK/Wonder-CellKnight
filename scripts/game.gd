extends Node2D

const Player = preload("res://scripts/player.gd")
const Foe = preload("res://scripts/foe.gd")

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

func max_hp():
	return 5 + bonus_hp

func _ready():
	RenderingServer.set_default_clear_color(Color("#6fd3ff"))
	for pair in [["up", KEY_W], ["down", KEY_S], ["heal", KEY_L]]:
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
	hud = Label.new()
	hud.position = Vector2(24, 16)
	hud.add_theme_font_size_override("font_size", 28)
	hud.add_theme_color_override("font_outline_color", Color("#2b2150"))
	hud.add_theme_constant_override("outline_size", 10)
	layer.add_child(hud)
	button(layer, "<", Vector2(90, 620), "move_left")
	button(layer, ">", Vector2(270, 620), "move_right")
	button(layer, "UP", Vector2(180, 530), "up")
	button(layer, "DOWN", Vector2(180, 660), "down")
	button(layer, "JUMP", Vector2(1180, 620), "jump")
	button(layer, "HIT", Vector2(1055, 650), "attack")
	button(layer, "DASH", Vector2(1180, 495), "dodge")
	button(layer, "HEAL", Vector2(940, 660), "heal")
	build()

func button(layer, text, at, action):
	var b = TouchScreenButton.new()
	var s = CircleShape2D.new()
	s.radius = 56
	b.shape = s
	b.position = at
	b.action = action
	layer.add_child(b)
	var l = Label.new()
	l.text = text
	l.size = Vector2(100, 40)
	l.position = Vector2(-50, -20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 26)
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
	for part in [[-4, -4, w + 8, h + 8, "#2b2150"], [0, 0, w, h, "#b9703f"], [0, 0, w, 16, "#62d64b"]]:
		var r = ColorRect.new()
		r.position = Vector2(part[0], part[1])
		r.size = Vector2(part[2], part[3])
		r.color = Color(part[4])
		body.add_child(r)
	world.add_child(body)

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
	add_child(world)
	checkpoints = [100.0]
	block(-60, 0, 60, 720)
	block(0, 600, 600, 200)
	var x = 600.0
	for i in 4 + level:
		x += randf_range(110, 170)
		checkpoints.append(x + 60)
		block(x, 600, 640, 200)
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
	player.hp = hp
	player.power = power
	player.position = Vector2(100, 598)
	add_child(player)

func killed(f):
	cells += 10 if f.boss else 1
	if not f.boss:
		return
	level += 1
	power += 1
	player.hp = max_hp()
	call_deferred("build")

func lose():
	over = true
	if cells >= 15:
		cells -= 15
		bonus_hp += 1
	player.set_physics_process(false)

func _process(_d):
	if over:
		hud.text = "YOU FELL  -  tap JUMP to run again"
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
	camera.position = Vector2(clamp(player.position.x + player.facing * 90, 640, end_x - 640), 360)
	hud.text = "HP %d/%d   SOUL %d/9   CELLS %d   STAGE %d" % [player.hp, max_hp(), player.soul, cells, level]
