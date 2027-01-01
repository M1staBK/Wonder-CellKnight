extends CanvasLayer

static var started = false
static var muted = false
var shade = ColorRect.new()
var play = Button.new()

func _ready():
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	shade.color = Color(0.05, 0.04, 0.12, 0.55)
	shade.size = Vector2(1280, 720)
	add_child(shade)
	var title = Label.new()
	title.text = "WONDER CELLKNIGHT"
	title.size = Vector2(1280, 100)
	title.position.y = 200
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color("#ffd66b"))
	title.add_theme_color_override("font_shadow_color", Color("#7a2d6b"))
	title.add_theme_constant_override("shadow_offset_y", 8)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color("#1b1536"))
	shade.add_child(title)
	var bob = create_tween().set_loops()
	bob.tween_property(title, "position:y", 185.0, 1.2).set_trans(Tween.TRANS_SINE)
	bob.tween_property(title, "position:y", 205.0, 1.2).set_trans(Tween.TRANS_SINE)
	make(shade, play, "PLAY", Vector2(490, 360), Vector2(300, 90))
	play.pressed.connect(func(): pause(false))
	make(self, Button.new(), "II", Vector2(1190, 20), Vector2(66, 56)).pressed.connect(func(): pause(true))
	var sound = make(self, Button.new(), "", Vector2(1060, 20), Vector2(115, 56))
	sound.text = "MUTED" if muted else "SOUND"
	sound.pressed.connect(func():
		muted = not muted
		AudioServer.set_bus_mute(0, muted)
		sound.text = "MUTED" if muted else "SOUND")
	pause(not started)

func make(parent, b, label, at, dims):
	b.text = label
	b.position = at
	b.size = dims
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	# chunky 3D button that sinks when pressed
	for state in ["normal", "hover", "pressed"]:
		var box = StyleBoxFlat.new()
		var down = state == "pressed"
		box.bg_color = Color("#ff8a3d")
		box.set_corner_radius_all(18)
		box.border_color = Color("#a3401f")
		box.border_width_bottom = 2 if down else 9
		box.content_margin_top = 8 if down else 0
		box.shadow_color = Color(0, 0, 0, 0.4)
		box.shadow_size = 6
		b.add_theme_stylebox_override(state, box)
	parent.add_child(b)
	return b

func pause(on):
	if not on:
		started = true
	elif started:
		play.text = "RESUME"
	shade.visible = on
	get_tree().paused = on
