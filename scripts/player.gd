extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal died

@export var run_speed := 330.0
@export var jump_velocity := -570.0
@export var gravity := 1450.0
@export var max_health := 100
@export var attack_damage := 18

var health := 100
var facing := 1
var attack_time := 0.0
var attack_cooldown := 0.0
var dodge_time := 0.0
var invulnerability := 0.0
var attack_area: Area2D
var body_visual: Polygon2D
var weapon_visual: Polygon2D
var touch_left := false
var touch_right := false

func _ready() -> void:
    health = max_health
    _build_visual()
    health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    attack_time = maxf(0.0, attack_time - delta)
    dodge_time = maxf(0.0, dodge_time - delta)
    invulnerability = maxf(0.0, invulnerability - delta)

    if health <= 0:
        velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
        if not is_on_floor():
            velocity.y += gravity * delta
        move_and_slide()
        return

    var axis := Input.get_axis("move_left", "move_right")
    if touch_left:
        axis = -1.0
    elif touch_right:
        axis = 1.0

    if axis != 0.0:
        facing = int(signf(axis))
        body_visual.scale.x = float(facing)

    if dodge_time > 0.0:
        velocity.x = facing * 720.0
    else:
        velocity.x = axis * run_speed

    if not is_on_floor():
        velocity.y += gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = jump_velocity

    if Input.is_action_just_pressed("attack"):
        do_attack()
    if Input.is_action_just_pressed("dodge") and dodge_time <= 0.0:
        dodge_time = 0.22
        invulnerability = maxf(invulnerability, 0.28)

    move_and_slide()
    if attack_time > 0.0:
        weapon_visual.visible = true
    else:
        weapon_visual.visible = false

func _build_visual() -> void:
    var collision := CollisionShape2D.new()
    var capsule := CapsuleShape2D.new()
    capsule.radius = 18.0
    capsule.height = 62.0
    collision.shape = capsule
    collision.position = Vector2(0, -31)
    add_child(collision)

    body_visual = Polygon2D.new()
    body_visual.polygon = PackedVector2Array([
        Vector2(-17, -59), Vector2(13, -59), Vector2(21, -39),
        Vector2(17, -8), Vector2(-17, -8), Vector2(-22, -37)
    ])
    body_visual.color = Color("#38c5c4")
    add_child(body_visual)

    var face := Polygon2D.new()
    face.polygon = PackedVector2Array([
        Vector2(4, -52), Vector2(14, -48), Vector2(5, -43)
    ])
    face.color = Color("#fff0c8")
    body_visual.add_child(face)

    var cape := Polygon2D.new()
    cape.polygon = PackedVector2Array([
        Vector2(-12, -49), Vector2(-32, -36), Vector2(-23, -5), Vector2(-9, -17)
    ])
    cape.color = Color("#f16a70")
    body_visual.add_child(cape)

    weapon_visual = Polygon2D.new()
    weapon_visual.polygon = PackedVector2Array([
        Vector2(14, -38), Vector2(54, -28), Vector2(48, -20), Vector2(12, -29)
    ])
    weapon_visual.color = Color("#fff2a6")
    weapon_visual.visible = false
    add_child(weapon_visual)

func do_attack() -> void:
    if attack_cooldown > 0.0:
        return
    attack_cooldown = 0.34
    attack_time = 0.14
    weapon_visual.position = Vector2.ZERO
    weapon_visual.scale.x = float(facing)
    var boss := get_tree().get_first_node_in_group("boss")
    if boss and not boss.is_defeated:
        var delta_x: float = boss.global_position.x - global_position.x
        if absf(delta_x) < 105.0 and signf(delta_x) == facing:
            boss.take_damage(attack_damage)

func take_damage(amount: int) -> void:
    if invulnerability > 0.0 or health <= 0:
        return
    health = maxi(0, health - amount)
    invulnerability = 0.75
    modulate = Color("#ff9999")
    var timer := get_tree().create_timer(0.12)
    timer.timeout.connect(func(): modulate = Color.WHITE)
    health_changed.emit(health, max_health)
    if health == 0:
        died.emit()
