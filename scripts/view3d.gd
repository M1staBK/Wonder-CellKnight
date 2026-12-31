extends Node3D
# 2.5D view: the game logic stays 2D, this draws it with lit 3D meshes (100 px = 1 unit)

var game
var camera
var models = {}
var mats = {}
var hero
var blade
var anim
var last_cooldown = 0.0
var feet = []
var time = 0.0

func _ready():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#6fd3ff")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfe8ff")
	env.ambient_light_energy = 0.6
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 35
	add_child(camera)
	camera.make_current()
	get_viewport().msaa_3d = Viewport.MSAA_2X
	env.fog_enabled = true
	env.fog_light_color = Color("#bfe9ff")
	env.fog_density = 0.012
	for i in 30:
		var at = Vector3(i * 4.5 + randf(), randf_range(-1.6, 0.0), -9.0 - randf() * 5.0)
		for j in 3:
			ball(self, at + Vector3(j * 0.6, 0.2 if j == 1 else 0.0, 0), 0.55, mat("#ffffff", 1.0, 0.5))
	for i in 40:
		var r = randf_range(1.5, 3.5)
		ball(self, Vector3(i * 3.5, -7.0, -6.0 - (i % 3) * 2.0), r, mat("#3fae6a", 0.9, 4.0))

func mat(hex, rough = 0.7, bump = 2.0, metal = 0.0):
	var key = hex + str(rough) + str(bump) + str(metal)
	if mats.has(key):
		return mats[key]
	var m = StandardMaterial3D.new()
	var base = Color(hex)
	var ramp = Gradient.new()
	ramp.colors = PackedColorArray([base.darkened(0.25), base.lightened(0.1)])
	for normal in [false, true]:
		var n = FastNoiseLite.new()
		n.frequency = 0.04
		var t = NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.noise = n
		if normal:
			t.as_normal_map = true
			t.bump_strength = bump
			m.normal_enabled = true
			m.normal_texture = t
		else:
			t.color_ramp = ramp
			m.albedo_texture = t
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	mats[key] = m
	return m

func part(parent, mesh, at, m):
	var i = MeshInstance3D.new()
	i.mesh = mesh
	i.position = at
	i.material_override = m
	parent.add_child(i)
	return i

func ball(parent, at, r, m):
	var s = SphereMesh.new()
	s.radius = r
	s.height = r * 2
	return part(parent, s, at, m)

func box(parent, at, dims, m):
	var b = BoxMesh.new()
	b.size = dims
	return part(parent, b, at, m)

# loads a generated model, fitted to a given height with its base at the origin
func load_model(id, height):
	var path = "res://assets/models/%s.glb" % id
	if not ResourceLoader.exists(path):
		return null
	var model = load(path).instantiate()
	var total = AABB()
	var first = true
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var xf = m.transform
		var n = m.get_parent()
		while n != model:
			xf = n.transform * xf
			n = n.get_parent()
		var b = xf * m.get_aabb()
		total = b if first else total.merge(b)
		first = false
	var k = height / max(total.size.y, 0.01)
	model.scale = Vector3.ONE * k
	model.position = -Vector3(total.get_center().x, total.position.y, total.get_center().z) * k
	var wrap = Node3D.new()
	wrap.add_child(model)
	return wrap

func make(src):
	var root = Node3D.new()
	add_child(root)
	if src is StaticBody2D:
		var s = src.get_meta("size") / 100.0
		box(root, Vector3(s.x / 2, -s.y / 2, 0), Vector3(s.x, s.y, 1.6), mat("#b9703f", 0.95, 6.0))
		for i in int(s.x * 1.5):
			var x = randf_range(0.1, max(0.2, s.x - 0.1))
			ball(root, Vector3(x, 0.02, -0.6), randf_range(0.08, 0.16), mat("#3fae6a", 0.9, 4.0))
			if i % 3 == 0:
				ball(root, Vector3(x, 0.2, -0.55), 0.06, mat("#ffe14d", 0.4, 0.5))
		box(root, Vector3(s.x / 2, -0.08, 0), Vector3(s.x + 0.08, 0.18, 1.72), mat("#62d64b", 0.8, 8.0))
	else:
		var r = src.size / 100.0
		var made = load_model("boss" if src.boss else ("flyer" if src.flying else "walker"), r * 2.3)
		if made:
			root.add_child(made)
			return root
		var col = "#a566e8" if src.boss else ("#ffb03a" if src.flying else "#ff6f91")
		ball(root, Vector3(0, r, 0), r, mat(col, 0.35, 3.0))
		for side in [-1, 1]:
			ball(root, Vector3(side * r * 0.35, r * 1.2, r * 0.85), r * 0.24, mat("#ffffff", 0.2, 0.0))
			ball(root, Vector3(side * r * 0.35, r * 1.2, r * 1.06), r * 0.11, mat("#2b2150", 0.1, 0.0))
			if src.flying:
				box(root, Vector3(side * r * 1.5, r, 0), Vector3(r * 1.4, r * 0.15, r * 0.8), mat("#fff3d6"))
			if src.boss:
				ball(root, Vector3(side * r * 0.7, r * 1.95, 0), r * 0.22, mat("#ffd66b", 0.25, 1.0, 0.9))
	return root

func make_hero():
	hero = Node3D.new()
	add_child(hero)
	blade = box(self, Vector3.ZERO, Vector3(0.75, 0.09, 0.09), mat("#dfe8ff", 0.15, 1.0, 1.0))
	var made = load_model("hero", 0.75)
	if made:
		made.rotation.y = PI / 2
		hero.add_child(made)
		var players = made.find_children("*", "AnimationPlayer", true, false)
		if players:
			anim = players[0]
		return
	var body = CapsuleMesh.new()
	body.radius = 0.17
	body.height = 0.42
	part(hero, body, Vector3(0, 0.22, 0), mat("#35d0c8", 0.5))
	ball(hero, Vector3(0, 0.55, 0), 0.2, mat("#fff3d6", 0.6, 1.0))
	ball(hero, Vector3(0.14, 0.58, 0.13), 0.045, mat("#2b2150", 0.1, 0.0))
	var cape = box(hero, Vector3(-0.2, 0.22, 0), Vector3(0.1, 0.4, 0.3), mat("#ff5d73", 0.85, 5.0))
	cape.rotation.z = -0.5
	for side in [-1, 1]:
		feet.append(ball(hero, Vector3(0, 0.04, side * 0.11), 0.09, mat("#2b2150", 0.5)))

# finds a clip whether or not the importer kept the "_Loop" suffix
func play(clip, loop = true, length = 0.0, restart = false):
	for n in [clip + "_Loop", clip]:
		if anim.has_animation(n):
			if anim.assigned_animation == n and not restart:
				return
			var a = anim.get_animation(n)
			a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			if restart:
				anim.stop()
			anim.play(n, 0.12, a.length / length if length > 0 else 1.0)
			return

func animate(p):
	var attacked = p.cooldown > last_cooldown
	last_cooldown = p.cooldown
	if p.hp <= 0:
		play("Death01", false)
	elif p.dash > 0:
		play("Roll", false, 0.2)
	elif p.cooldown > 0:
		play("Sword_Attack", false, 0.34, attacked)
	elif p.hurt_time > 0.75:
		play("Hit_Chest", false)
	elif not p.is_on_floor():
		play("Jump")
	elif p.heal_hold > 0:
		play("Crouch_Idle")
	elif abs(p.velocity.x) > 30:
		play("Sprint")
	else:
		play("Idle")

func to3(p):
	return Vector3(p.x / 100.0, -p.y / 100.0, 0)

func _process(d):
	time += d
	var follow = 1.0 - exp(-d * 30.0)
	if not hero:
		make_hero()
	for node in game.world.get_children():
		var id = node.get_instance_id()
		if not models.has(id):
			models[id] = make(node)
			models[id].position = to3(node.position)
		var model = models[id]
		model.position = model.position.lerp(to3(node.position), follow)
		if node is CharacterBody2D:
			var wob = sin(time * 7.0 + id % 10) * 0.06
			model.scale = Vector3(1.0 - wob, 1.0 + wob, 1.0 - wob)
			model.rotation.y = lerp_angle(model.rotation.y, clamp((game.player.position.x - node.position.x) / 300.0, -0.6, 0.6), 0.1)
	for id in models.keys():
		if not is_instance_id_valid(id) or instance_from_id(id).get_parent() != game.world:
			models[id].queue_free()
			models.erase(id)
	var p = game.player
	hero.position = hero.position.lerp(to3(p.position), follow)
	var run = clamp(abs(p.velocity.x) / 330.0, 0.0, 1.0) if p.is_on_floor() else 0.0
	for i in feet.size():
		var step = sin(time * 18.0 + i * PI) * run
		feet[i].position.x = step * 0.18
		feet[i].position.y = 0.04 + max(0.0, step) * 0.12
	var stretch = clamp(abs(p.velocity.y) / 3500.0, 0.0, 0.2) + sin(time * 3.0) * 0.02
	hero.scale = Vector3(1.0 - stretch * 0.6, 1.0 + stretch, 1.0 - stretch * 0.6)
	hero.rotation.z = lerp_angle(hero.rotation.z, -p.velocity.x / 2200.0, 0.2)
	hero.rotation.y = lerp_angle(hero.rotation.y, 0.0 if p.facing > 0 else PI, 0.3)
	hero.visible = p.hurt_time <= 0 or int(p.hurt_time * 16) % 2 == 1
	if anim:
		hero.scale = Vector3.ONE
		hero.rotation.z = 0.0
		animate(p)
	blade.visible = p.slash > 0
	blade.position = hero.position + Vector3(0, 0.28, 0.2) + Vector3(p.slash_dir.x, -p.slash_dir.y, 0) * 0.55
	blade.rotation.z = -p.slash_dir.angle()
	camera.position = camera.position.lerp(Vector3(game.camera.position.x / 100.0, -2.9, 11.4), 1.0 - exp(-d * 6.0))
	camera.rotation.x = -0.035
