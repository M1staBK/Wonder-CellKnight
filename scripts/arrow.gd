extends Node2D

var dir = Vector2.RIGHT
var damage = 2
var life = 0.9

func _physics_process(d):
	var next = position + dir * 900.0 * d
	var q = PhysicsRayQueryParameters2D.create(position, next, 1)
	var wall = get_world_2d().direct_space_state.intersect_ray(q)
	position = next
	life -= d
	for f in get_tree().get_nodes_in_group("foe"):
		if f.hp > 0 and f.centre().distance_to(position) < f.size + 12:
			f.hit(damage, 1)
			queue_free()
			return
	if life <= 0 or not wall.is_empty():
		queue_free()
