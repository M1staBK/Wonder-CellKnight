extends CharacterBody2D

var game
var boss = false
var flying = false
var hp = 3
var size = 22.0
var dir = -1
var clock = 2.0
var flash = 0.0
var home_y = 0.0
var reload = 2.0
var shots = 0

func _ready():
	add_to_group("foe")
	collision_layer = 4
	collision_mask = 1
	if boss:
		size = 55.0
		hp = 18 + game.level * 6
	var c = CollisionShape2D.new()
	var s = CircleShape2D.new()
	s.radius = size
	c.shape = s
	c.position.y = -size
	add_child(c)
	home_y = position.y

func centre():
	return position + Vector2(0, -size)

func _physics_process(d):
	var p = game.player
	flash -= d
	clock -= d
	var dx = p.position.x - position.x
	if abs(dx) > 900:
		return
	if flying:
		velocity = ((p.position + Vector2(0, -28)) - centre()).normalized() * 90.0 if abs(dx) < 420 else Vector2(0, (home_y - position.y) * 2.0)
	else:
		velocity.y += 1500.0 * d
		if boss and is_on_floor():
			dir = 1 if dx > 0 else -1
			velocity.x = dir * 90.0
			if clock <= 0:
				velocity = Vector2(clamp(dx, -420, 420), -720)
				clock = 1.5 if hp < 12 else 2.6
		elif not boss:
			var ahead = position + Vector2(dir * (size + 8), -4)
			var q = PhysicsRayQueryParameters2D.create(ahead, ahead + Vector2(0, 30), 1)
			if is_on_wall() or (is_on_floor() and get_world_2d().direct_space_state.intersect_ray(q).is_empty()):
				dir = -dir
			velocity.x = dir * 80.0
	# shoot when the hero is in range; the enemy swells just before firing
	var gap = p.position.distance_to(position)
	if gap < 460 and gap > 90:
		reload -= d
		if reload <= 0:
			reload = randf_range(2.4, 3.4)
			var aim = (p.position + Vector2(0, -42) - centre()).normalized()
			shots += 1
			for angle in ([-0.25, 0.0, 0.25] if boss else [0.0]):
				var bolt = preload("res://scripts/bolt.gd").new()
				bolt.game = game
				bolt.set_meta("bolt", true)
				bolt.dir = aim.rotated(angle)
				bolt.heavy = shots % 3 == 0 and angle == 0.0
				bolt.position = centre()
				game.world.add_child(bolt)
			game.sfx("shoot", -6.0)
	move_and_slide()
	if centre().distance_to(p.position + Vector2(0, -28)) < size + 18:
		p.hurt(position.x, boss)
	queue_redraw()

func hit(amount, from_dir):
	hp -= amount
	flash = 0.12
	game.sfx("hit")
	var at = centre()
	var spot = Vector3(at.x / 100.0, -at.y / 100.0, 0.5)
	var finisher = game.player.combo == 3
	var fx = game.view.fx
	fx.number(spot, str(amount), Color("#ffb02a") if finisher else Color.WHITE, finisher)
	fx.ring(spot, Color("#ff7a2a") if finisher else Color("#ffffff"), 1.1 if finisher else 0.45)
	game.chain = game.chain + 1 if game.chain_time > 0 else 1
	game.chain_time = 2.5
	if hp <= 0:
		fx.ring(spot, Color("#5ff5ff"), 1.6)
		fx.drop_gems(spot, 20 if boss else 4)
		game.sfx("kill")
	game.view.burst(Vector3(at.x / 100.0, -at.y / 100.0, 0.5), Color("#ffe08a"), 40 if hp <= 0 else 14)
	game.shake = 0.16 if hp <= 0 else 0.07
	Engine.time_scale = 0.08
	game.get_tree().create_timer(0.09 if hp <= 0 else 0.05, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	if hp <= 0:
		game.killed(self)
		queue_free()

func _draw():
	var col = Color("#a566e8") if boss else (Color("#ffb03a") if flying else Color("#ff6f91"))
	if flash > 0:
		col = Color.WHITE
	var o = Vector2(0, -size)
	if flying:
		var flap = sin(Time.get_ticks_msec() / 70.0) * 12
		for side in [-1, 1]:
			draw_colored_polygon(PackedVector2Array([o, o + Vector2(side * 42, -14 + flap), o + Vector2(side * 26, 10)]), Color("#fff3d6"))
	draw_circle(o, size + 3, Color("#2b2150"))
	draw_circle(o, size, col)
	for side in [-1, 1]:
		var eye = o + Vector2(side * size * 0.35, -size * 0.2)
		draw_circle(eye, size * 0.26, Color.WHITE)
		draw_circle(eye, size * 0.12, Color("#2b2150"))
