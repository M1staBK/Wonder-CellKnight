extends Node3D
# hit reactions and moving scenery

var view
var grass = []
var birds = []
var gems = []
var time = 0.0

func _ready():
	var leaves = view.burst(Vector3.ZERO, Color("#ff9a5a"), 30, false)
	var flies = view.burst(Vector3.ZERO, Color("#c8ff6a"), 40, false)
	for fx in [leaves, flies]:
		view.remove_child(fx)
		view.camera.add_child(fx)
		fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fx.lifetime = 7.0
		fx.preprocess = 7.0
		fx.initial_velocity_max = 0.3
	leaves.emission_box_extents = Vector3(7, 0.5, 1)
	leaves.position = Vector3(0, 3.4, -8.5)
	leaves.gravity = Vector3(-0.25, -0.18, 0)
	leaves.scale_amount_min = 1.4
	leaves.scale_amount_max = 2.2
	flies.emission_box_extents = Vector3(6, 1.5, 1.5)
	flies.position = Vector3(0, -1.2, -7.5)
	flies.gravity = Vector3(0, 0.04, 0)
	# big low moon
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#ffe6c0")
	var moon = view.ball(view.camera, Vector3(6, 4.5, -45), 2.6, m)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dark = view.mat("#241a33", 0.9, 1.0)
	for i in 7:
		var bird = Node3D.new()
		add_child(bird)
		for side in [-1, 1]:
			view.box(bird, Vector3(side * 0.13, 0, 0), Vector3(0.26, 0.03, 0.09), dark)
		bird.position = Vector3(randf_range(0, 60), randf_range(-3.0, -1.0), -9.0)
		birds.append(bird)

func number(at, text, colour, big):
	var l = Label3D.new()
	l.text = text
	l.modulate = colour
	l.font_size = 96 if big else 60
	l.outline_size = 20
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at + Vector3(randf_range(-0.2, 0.2), 0.3, 0.6)
	add_child(l)
	var t = l.create_tween()
	t.tween_property(l, "position:y", l.position.y + 0.7, 0.6).set_ease(Tween.EASE_OUT)
	t.tween_callback(l.queue_free)

# expanding shockwave
func ring(at, colour, size):
	var torus = TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 1.0
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = colour
	var r = view.part(self, torus, at, m)
	r.rotation.x = PI / 2
	r.scale = Vector3.ONE * 0.1
	var t = r.create_tween().set_parallel()
	t.tween_property(r, "scale", Vector3.ONE * size, 0.3)
	t.tween_property(m, "albedo_color:a", 0.0, 0.3)
	t.chain().tween_callback(r.queue_free)

func drop_gems(at, count):
	var shape = PrismMesh.new()
	shape.size = Vector3(0.14, 0.18, 0.1)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#5ff5ff")
	for i in count:
		var g = view.part(self, shape, at, m)
		gems.append({"node": g, "speed": Vector3(randf_range(-2, 2), randf_range(2, 4), 0), "age": 0.0})

func _process(d):
	time += d
	for g in grass:
		if is_instance_valid(g):
			g.rotation.z = sin(time * 2.2 + g.global_position.x * 1.7) * 0.18
	grass = grass.filter(func(g): return is_instance_valid(g))
	for i in birds.size():
		var b = birds[i]
		b.position.x -= d * (0.8 + i * 0.1)
		b.scale.y = 1.0
		for side in 2:
			b.get_child(side).rotation.z = sin(time * 9.0 + i) * (0.6 if side == 0 else -0.6)
		if b.position.x < view.camera.position.x - 10:
			b.position.x = view.camera.position.x + randf_range(10, 20)
	var target = view.hero.position + Vector3(0, 0.4, 0)
	for g in gems.duplicate():
		g.age += d
		g.node.rotation.y += d * 9.0
		if g.age < 0.45:
			g.speed.y -= 10.0 * d
			g.node.position += g.speed * d
		else:
			g.node.position = g.node.position.move_toward(target, d * (6.0 + g.age * 12.0))
			if g.node.position.distance_to(target) < 0.15:
				g.node.queue_free()
				gems.erase(g)
				view.game.sfx("coin", -10.0)
