extends Node2D

const CENTRE = Vector2(180, 545)
const RADIUS = 105.0
var finger = -1
var knob = Vector2.ZERO

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed and finger < 0 and event.position.distance_to(CENTRE) < 210:
			finger = event.index
			move(event.position)
		elif not event.pressed and event.index == finger:
			finger = -1
			move(CENTRE)
	elif event is InputEventScreenDrag and event.index == finger:
		move(event.position)

func move(at):
	knob = ((at - CENTRE) / RADIUS).limit_length(1.0)
	push("move_left", -knob.x, 0.2)
	push("move_right", knob.x, 0.2)
	push("up", -knob.y, 0.65)
	push("down", knob.y, 0.65)
	queue_redraw()

func push(action, amount, dead):
	if amount > dead:
		Input.action_press(action, 1.0 if amount > 0.6 else amount)
	elif Input.is_action_pressed(action):
		Input.action_release(action)

func _exit_tree():
	move(CENTRE)

func _draw():
	draw_circle(CENTRE, RADIUS, Color(0, 0, 0, 0.3))
	draw_arc(CENTRE, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.5), 4, true)
	draw_circle(CENTRE + knob * RADIUS * 0.7, 46, Color(1, 1, 1, 0.75))
