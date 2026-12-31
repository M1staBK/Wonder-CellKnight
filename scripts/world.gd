extends Node2D

@onready var player: CharacterBody2D = $Player
@onready var boss: CharacterBody2D = $Boss
@onready var camera: Camera2D = $Camera2D
@onready var boss_bar: ProgressBar = $HUD/BossBar
@onready var player_bar: ProgressBar = $HUD/PlayerBar
@onready var message: Label = $HUD/Message

func _ready() -> void:
    player.health_changed.connect(_on_player_health)
    player.died.connect(_on_player_died)
    boss.health_changed.connect(_on_boss_health)
    boss.defeated.connect(_on_boss_defeated)
    camera.position = player.position + Vector2(0, -180)

func _process(delta: float) -> void:
    camera.position.x = lerpf(camera.position.x, player.position.x, minf(1.0, delta * 5.5))
    camera.position.x = clampf(camera.position.x, 640.0, 1920.0)
    if Input.is_action_just_pressed("restart"):
        get_tree().reload_current_scene()
    if boss.is_defeated:
        message.text = "THE GATE OPENS  •  BOSS DEFEATED"
    elif player.health <= 0:
        message.text = "TRY AGAIN  •  PRESS R"

func _on_player_health(current: int, maximum: int) -> void:
    player_bar.max_value = maximum
    player_bar.value = current

func _on_boss_health(current: int, maximum: int) -> void:
    boss_bar.max_value = maximum
    boss_bar.value = current

func _on_boss_defeated() -> void:
    message.text = "THE GATE OPENS  •  BOSS DEFEATED"

func _on_player_died() -> void:
    message.text = "TRY AGAIN  •  PRESS R"
