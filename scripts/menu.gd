extends CanvasLayer

static var started = false
static var muted = false
var shade = ColorRect.new()
var play = Button.new()

func _ready():
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	shade.color = Color(0.05, 0.04, 0.12, 0.75)
	shade.size = Vector2(1280, 720)
	add_child(shade)
	var title = Label.new()
	title.text = "WONDER CELLKNIGHT"
	title.size = Vector2(1280, 100)
	title.position.y = 200
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	shade.add_child(title)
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
	parent.add_child(b)
	return b

func pause(on):
	if not on:
		started = true
	elif started:
		play.text = "RESUME"
	shade.visible = on
	get_tree().paused = on
