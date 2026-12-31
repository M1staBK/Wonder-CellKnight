extends CharacterBody2D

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
	var wall = is_on_wall() and not is_on_floor() and axis != 0
	if lock <= 0:
		velocity.x = move_toward(velocity.x, axis * 330.0, (3200.0 if is_on_floor() else 2400.0) * d)
	velocity.y = min(velocity.y + 1600.0 * d, 140.0 if wall else 900.0)
	if buffer > 0 and coyote > 0:
		velocity.y = -640.0
		buffer = 0.0
		coyote = 0.0
	elif buffer > 0 and wall:
		velocity = Vector2(get_wall_normal().x * 360.0, -600.0)
		lock = 0.16
		buffer = 0.0
		dash_ready = true
	if Input.is_action_just_released("jump") and velocity.y < -200:
		velocity.y *= 0.45
	if Input.is_action_just_pressed("dodge") and dash_ready and dash <= 0:
		dash = 0.18
		dash_ready = false
		hurt_time = max(hurt_time, 0.22)
	if dash > 0:
		dash -= d
		velocity = Vector2(facing * 820.0, 0)
	if Input.is_action_just_pressed("attack") and cooldown <= 0:
		attack()
	if Input.is_action_pressed("heal") and soul >= 3 and hp < game.max_hp() and is_on_floor():
		velocity.x = 0
		heal_hold += d
		if heal_hold > 0.7:
			hp += 1
			soul -= 3
			heal_hold = 0.0
	else:
		heal_hold = 0.0
	move_and_slide()
	queue_redraw()

func attack():
	cooldown = 0.3
	slash = 0.12
	slash_dir = Vector2(facing, 0)
	if Input.is_action_pressed("up"):
		slash_dir = Vector2.UP
	elif Input.is_action_pressed("down") and not is_on_floor():
		slash_dir = Vector2.DOWN
	var centre = position + Vector2(0, -28) + slash_dir * 48
	for f in get_tree().get_nodes_in_group("foe"):
		if f.hp > 0 and f.centre().distance_to(centre) < 42 + f.size:
			f.hit(power, facing)
			soul = min(soul + 1, 9)
			if slash_dir == Vector2.DOWN:
				velocity.y = -560.0
				dash_ready = true

func hurt(from_x):
	if hurt_time > 0 or hp <= 0:
		return
	hp -= 1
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
