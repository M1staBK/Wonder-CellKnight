extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal defeated

@export var max_health := 240
var health := 240
var is_defeated := false
var phase := 1
var attack_clock := 1.3
var move_clock := 0.0
var direction := -1.0
var player: CharacterBody2D
var visual: Polygon2D
var health_flash := 0.0

func _ready() -> void:
    health = max_health
    add_to_group("boss")
    player = get_tree().get_first_node_in_group("player")
    var collision := CollisionShape2D.new()
    var shape := CapsuleShape2D.new()
    shape.radius = 43.0
    shape.height = 112.0
    collision.shape = shape
    collision.position.y = -56
    add_child(collision)

    visual = Polygon2D.new()
    visual.polygon = PackedVector2Array([
        Vector2(-39, -112), Vector2(28, -112), Vector2(52, -82),
        Vector2(47, -20), Vector2(20, -2), Vector2(-35, -12),
        Vector2(-54, -62)
    ])
    visual.color = Color("#7651a8")
    add_child(visual)

    var horn_l := Polygon2D.new()
    horn_l.polygon = PackedVector2Array([Vector2(-34,-95), Vector2(-65,-140), Vector2(-18,-113)])
    horn_l.color = Color("#f1d6a8")
    visual.add_child(horn_l)
    var horn_r := Polygon2D.new()
    horn_r.polygon = PackedVector2Array([Vector2(24,-108), Vector2(56,-151), Vector2(44,-99)])
    horn_r.color = Color("#f1d6a8")
    visual.add_child(horn_r)

    var eye := Polygon2D.new()
    eye.polygon = PackedVector2Array([Vector2(12,-83), Vector2(32,-78), Vector2(12,-71)])
    eye.color = Color("#ffd66b")
    visual.add_child(eye)
    health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
    if is_defeated:
        return
    if not is_on_floor():
        velocity.y += 1450.0 * delta
    else:
        velocity.y = 0.0
    if player == null:
        player = get_tree().get_first_node_in_group("player")
    if player:
        var dx := player.global_position.x - global_position.x
        direction = signf(dx) if absf(dx) > 5.0 else direction
        move_clock -= delta
        attack_clock -= delta
        var speed := 105.0 if phase == 1 else 165.0
        if absf(dx) > 125.0:
            velocity.x = direction * speed
        else:
            velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
        visual.scale.x = -1.0 if direction < 0.0 else 1.0

        if attack_clock <= 0.0 and absf(dx) < 155.0:
            player.take_damage(14 if phase == 1 else 20)
            attack_clock = 1.7 if phase == 1 else 1.1
            _attack_burst()
    move_and_slide()

func _attack_burst() -> void:
    visual.scale = Vector2(1.12, 0.92)
    var t := get_tree().create_timer(0.16)
    t.timeout.connect(func():
        if is_instance_valid(visual):
            visual.scale = Vector2(-1.0 if direction < 0.0 else 1.0, 1.0)
    )

func take_damage(amount: int) -> void:
    if is_defeated:
        return
    health = maxi(0, health - amount)
    if health <= int(max_health * 0.48):
        phase = 2
        visual.color = Color("#bd4f87")
    health_changed.emit(health, max_health)
    if health == 0:
        is_defeated = true
        velocity = Vector2.ZERO
        visual.color = Color("#9ce6c9")
        defeated.emit()
