extends CharacterBody2D

const Weapons = preload("res://scripts/weapons.gd")
var struck = []
var crouch = false
var blocking = false
var combo = 0
var step = 0.0
var airborne = false
var combo_time = 0.0

var game
var hp = 5
var soul = 0
var power = 1
var facing = 1
var coyote = 0.0
var buffer = 0.0
var dash = 0.0
var dash_ready = true
var cooldown = 0.0
var slash = 0.0
var slash_dir = Vector2.RIGHT
var hurt_time = 0.0
var lock = 0.0
var heal_hold = 0.0

func _ready():
	collision_layer = 2
	collision_mask = 1
	var c = CollisionShape2D.new()
	var s = RectangleShape2D.new()
	s.size = Vector2(34, 56)
	c.shape = s
	c.position.y = -28
	add_child(c)

func _physics_process(d):
	cooldown -= d
	slash -= d
	hurt_time -= d
	lock -= d
	coyote -= d
	buffer -= d
	var axis = Input.get_axis("move_left", "move_right")
	if axis != 0 and lock <= 0:
		facing = int(sign(axis))
	if is_on_floor():
		coyote = 0.1
		dash_ready = true
	if Input.is_action_just_pressed("jump"):
		buffer = 0.12
	crouch = is_on_floor() and Input.is_action_pressed("down")
	blocking = Input.is_action_pressed("block") and slash <= 0 and dash <= 0
	var wall = is_on_wall() and not is_on_floor() and axis != 0
	if lock <= 0:
		velocity.x = move_toward(velocity.x, axis * (130.0 if crouch or blocking else 330.0), (3200.0 if is_on_floor() else 2400.0) * d)
	velocity.y = min(velocity.y + 1600.0 * d, 140.0 if wall else 900.0)
	if buffer > 0 and coyote > 0:
		velocity.y = -640.0
		game.sfx("jump", -6.0)
		buffer = 0.0
		coyote = 0.0
	elif buffer > 0 and wall:
		velocity = Vector2(get_wall_normal().x * 360.0, -600.0)
		lock = 0.16
		game.sfx("jump", -6.0)
		buffer = 0.0
		dash_ready = true
	if Input.is_action_just_released("jump") and velocity.y < -200:
		velocity.y *= 0.45
	if Input.is_action_just_pressed("dodge") and dash_ready and dash <= 0:
		dash = 0.18
		game.sfx("dash")
		dash_ready = false
		hurt_time = max(hurt_time, 0.22)
	if dash > 0:
		dash -= d
		velocity = Vector2(facing * 820.0, 0)
	if Input.is_action_just_pressed("attack") and cooldown <= 0 and not blocking:
		attack()
	if Input.is_action_pressed("heal") and soul >= 3 and hp < game.max_hp() and is_on_floor():
		velocity.x = 0
		heal_hold += d
		if heal_hold > 0.7:
			hp += 1
			game.sfx("heal")
			soul -= 3
			heal_hold = 0.0
	else:
		heal_hold = 0.0
	move_and_slide()
	strike()
	var feet = Vector3(position.x / 100.0, -position.y / 100.0 + 0.05, 0.2)
	step -= d
	if is_on_floor():
		if airborne:
			game.sfx("land", -6.0)
			game.view.burst(feet, Color("#f3e2b0"), 16)
		elif abs(velocity.x) > 200 and step <= 0:
			game.sfx("step", -12.0)
			game.view.burst(feet, Color("#d9c590"), 3)
			step = 0.27
	airborne = not is_on_floor()
	queue_redraw()

func attack():
	var w = Weapons.LIST[game.weapon]
	cooldown = w.time + 0.05
	slash = w.time
	game.sfx("swing", -4.0)
	struck = []
	slash_dir = Vector2(facing, 0)
	if Input.is_action_pressed("up"):
		slash_dir = Vector2.UP
	elif Input.is_action_pressed("down") and not is_on_floor():
		slash_dir = Vector2.DOWN
	# third quick hit in a row is a critical
	combo = combo % 3 + 1 if combo_time > Time.get_ticks_msec() / 1000.0 else 1
	combo_time = Time.get_ticks_msec() / 1000.0 + w.time + 0.5
	if combo == 3 and w.get("kind", "") != "bow":
		game.sfx("boom", -4.0)
		game.shake = 0.18
	if w.get("kind", "") == "bow":
		var arrow = preload("res://scripts/arrow.gd").new()
		arrow.set_meta("arrow", true)
		arrow.dir = slash_dir
		arrow.damage = w.damage + power - 1
		arrow.position = position + Vector2(0, -32) + slash_dir * 30
		game.world.add_child(arrow)

# damage lands during the middle of the swing, once per enemy
func strike():
	var w = Weapons.LIST[game.weapon]
	var progress = 1.0 - slash / w.time
	if w.get("kind", "") == "bow" or slash <= 0 or progress < 0.25 or progress > 0.75:
		return
	var from = position + Vector2(0, -28)
	for f in get_tree().get_nodes_in_group("foe"):
		if f.hp > 0 and not f in struck and f.centre().distance_to(from + slash_dir * w.reach * 0.6) < w.reach * 0.55 + f.size:
			struck.append(f)
			f.hit((w.damage + power - 1) * (1 if combo != 3 else 3 if w.get("kind", "") == "combo" else 2), facing)
			soul = min(soul + 1, 9)

func hurt(from_x, heavy = false):
	if hurt_time > 0 or hp <= 0:
		return
	# the shield stops normal hits from the front; heavy ones must be dodged
	if blocking and not heavy and sign(from_x - position.x) == facing:
		hurt_time = 0.35
		velocity.x = -facing * 140.0
		game.sfx("block")
		return
	hp -= 1
	game.sfx("hurt")
	game.shake = 0.2
	hurt_time = 1.0
	lock = 0.2
	velocity = Vector2(sign(position.x - from_x) * 300.0, -320.0)
	if hp <= 0:
		game.lose()

func _draw():
	if hurt_time > 0 and int(hurt_time * 16) % 2 == 0:
		return
	var sq = clamp(velocity.y / 2500.0, -0.2, 0.2)
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing * (1.0 - abs(sq)), 1.0 + abs(sq)))
	var ink = Color("#2b2150")
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -34), Vector2(-34, -6), Vector2(-6, -12)]), Color("#ff5d73"))
	draw_circle(Vector2(0, -18), 19, ink)
	draw_circle(Vector2(0, -18), 16, Color("#35d0c8"))
	draw_circle(Vector2(2, -40), 20, ink)
	draw_circle(Vector2(2, -40), 17, Color("#fff3d6"))
	draw_circle(Vector2(9, -42), 4, ink)
	draw_set_transform(Vector2.ZERO)
	if slash > 0:
		var a = slash_dir.angle()
		draw_arc(Vector2(0, -28), 58, a - 1.0, a + 1.0, 16, Color("#ffffff"), 10)
