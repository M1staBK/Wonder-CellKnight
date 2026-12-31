extends Control

@onready var player: CharacterBody2D = get_tree().get_first_node_in_group("player")

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _make_button("◀", Vector2(34, -126), Vector2(82, 82), "left")
    _make_button("▶", Vector2(126, -126), Vector2(82, 82), "right")
    _make_button("JUMP", Vector2(-244, -126), Vector2(92, 82), "jump")
    _make_button("HIT", Vector2(-142, -126), Vector2(92, 82), "attack")
    _make_button("DODGE", Vector2(-40, -126), Vector2(92, 82), "dodge")

func _make_button(label_text: String, offset: Vector2, size: Vector2, action: String) -> void:
    var button := Button.new()
    button.text = label_text
    button.position = Vector2(offset.x if offset.x >= 0 else get_viewport_rect().size.x + offset.x,
        get_viewport_rect().size.y + offset.y)
    button.size = size
    button.modulate = Color(1, 1, 1, 0.78)
    button.add_theme_font_size_override("font_size", 20)
    button.button_down.connect(func(): _press(action, true))
    button.button_up.connect(func(): _press(action, false))
    add_child(button)

func _press(action: String, pressed: bool) -> void:
    if player == null:
        player = get_tree().get_first_node_in_group("player")
    if player == null:
        return
    match action:
        "left": player.touch_left = pressed
        "right": player.touch_right = pressed
        "jump":
            if pressed and player.is_on_floor():
                player.velocity.y = player.jump_velocity
        "attack":
            if pressed: player.do_attack()
        "dodge":
            if pressed:
                player.dodge_time = 0.22
                player.invulnerability = 0.28
