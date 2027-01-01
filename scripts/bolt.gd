extends Node2D

var game
var dir = Vector2.LEFT
var life = 2.2
var heavy = false

func _physics_process(d):
	position += dir * 330.0 * d
	life -= d
	var p = game.player
	var height = 30.0 if p.crouch else 56.0
	if abs(position.x - p.position.x) < 20 and position.y < p.position.y and position.y > p.position.y - height:
		p.hurt(position.x - dir.x * 10, heavy)
		queue_free()
	elif life <= 0:
		queue_free()
