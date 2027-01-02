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
var source_skeleton
var followers = []
var shadows = {}
var environment
var light
var veils = []
var hero_light
var theme_level = 1
const Swing = preload("res://scripts/swing.gd")
var swing
var held
var held_left
var fx
var shield
const Weapons = preload("res://scripts/weapons.gd")
var feet = []
var time = 0.0

func _ready():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#4b86b8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfe8ff")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.75
	sun.directional_shadow_max_distance = 30.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 35
	add_child(camera)
	camera.make_current()
	get_viewport().msaa_3d = Viewport.MSAA_2X
	env.fog_enabled = true
	env.fog_light_color = Color("#7fa8c8")
	env.fog_density = 0.012
	# drifting pollen in front of the scenery
	var motes = burst(Vector3.ZERO, Color("#fff2a8"), 60, false)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(9, 4, 1.5)
	motes.lifetime = 6.0
	motes.preprocess = 6.0
	motes.gravity = Vector3(-0.08, 0.03, 0)
	motes.initial_velocity_max = 0.15
	remove_child(motes)
	camera.add_child(motes)
	motes.position = Vector3(0, 0, -10)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	environment = env
	light = sun
	for i in 3:
		var veil = StandardMaterial3D.new()
		veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		veils.append(veil)
	# each layer is veiled in sky colour, so the play area stands out in front
	for i in 14:
		var x = i * 14.0 - 14.0 + randf_range(-4.0, 4.0)
		prop(self, "Tower" if i % 3 == 0 else "RockPlatform_Tall", Vector3(x, -13.0, -24.0), Vector3(randf_range(3.0, 7.0), randf_range(7.0, 13.0), 3.0), veils[2])
	for i in 24:
		prop(self, "RockPlatforms_Large", Vector3(i * 8.0 - 10.0 + randf_range(-3.0, 3.0), randf_range(-10.5, -8.5), -13.0), Vector3(randf_range(3.0, 7.0), randf_range(2.0, 5.0), 2.0), veils[1])
	var tx = -8.0
	while tx < 190.0:
		var tall = randf_range(1.2, 3.8)
		prop(self, ["Tree", "Tree_Fruit", "Tree", "Bush", "Rock_1"].pick_random(), Vector3(tx, -6.8, randf_range(-5.0, -2.5)), Vector3(tall * 0.6, tall, tall * 0.6), veils[0])
		tx += randf_range(1.5, 4.5)
	hero_light = lamp(self, Vector3.ZERO, Color("#fff0d0"), 1.2, 2.5)
	apply_theme(1)

func apply_theme(level):
	theme_level = level
	# sky top, horizon, sunlight, ambient
	var t = [["#1c1748", "#ff8a65", "#ffb27a", "#6a6fd0"], ["#070b22", "#2f6f9e", "#9fc4ff", "#3d4a9a"], ["#2a0c22", "#e0503a", "#ff8a50", "#8a4a78"]][(level - 1) % 3]
	var sky = environment.sky.sky_material
	sky.sky_top_color = Color(t[0])
	sky.sky_horizon_color = Color(t[1])
	sky.ground_horizon_color = Color(t[1])
	sky.ground_bottom_color = Color(t[0])
	light.light_color = Color(t[2])
	light.light_energy = 0.9
	environment.ambient_light_color = Color(t[3])
	environment.ambient_light_energy = 0.55
	environment.fog_enabled = false
	for i in 3:
		veils[i].albedo_color = Color(Color(t[0]).lerp(Color(t[1]), 0.35), [0.35, 0.6, 0.78][i])

func lamp(parent, at, colour, energy, reach):
	var o = OmniLight3D.new()
	o.position = at
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	parent.add_child(o)
	return o

# places a platformer kit piece, stretched to dims, base centre at the given point
func prop(parent, id, at, dims, veil = null):
	var model = load("res://assets/models/kit/%s.gltf" % id).instantiate()
	var b = bounds(model)
	var k = dims / b.size.max(Vector3.ONE * 0.01)
	model.scale = k
	model.position = at - Vector3(b.get_center().x, b.position.y, b.get_center().z) * k
	parent.add_child(model)
	if veil:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			m.material_overlay = veil
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func bounds(model):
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
	return total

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
		path = "res://assets/models/%s.gltf" % id
	if not ResourceLoader.exists(path):
		return null
	var model = load(path).instantiate()
	var total = bounds(model)
	var k = height / max(total.size.y, 0.01)
	model.scale = Vector3.ONE * k
	model.position = -Vector3(total.get_center().x, total.position.y, total.get_center().z) * k
	var wrap = Node3D.new()
	wrap.add_child(model)
	return wrap

func variant(src):
	var id = src.get_instance_id()
	if src.boss:
		return ["boss", "boss1", "boss2"][(game.level - 1) % 3]
	if src.flying:
		return ["flyer", "flyer1", "flyer2"][id % 3]
	return ["walker", "walker1", "walker2", "walker3"][id % 4]

func make(src):
	var root = Node3D.new()
	add_child(root)
	if src.has_meta("bolt"):
		var glow = StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var tint = Color("#ff2020") if src.heavy else Color("#6fe8ff")
		glow.albedo_color = tint
		ball(root, Vector3.ZERO, 0.19 if src.heavy else 0.09, glow)
		lamp(root, Vector3(0, 0, 0.3), tint, 1.5 if src.heavy else 0.8, 1.4)
		root.position = to3(src.position)
		return root
	if src.has_meta("arrow"):
		var shaft = MeshInstance3D.new()
		shaft.mesh = load("res://assets/models/Arrow.obj")
		shaft.scale = Vector3.ONE * (0.55 / shaft.mesh.get_aabb().size.z)
		shaft.quaternion = Quaternion(Vector3.BACK, Vector3(src.dir.x, -src.dir.y, 0).normalized())
		root.position = Vector3(src.position.x / 100.0, -src.position.y / 100.0, 0.3)
		root.add_child(shaft)
		return root
	if src.has_meta("weapon"):
		var item = MeshInstance3D.new()
		Swing.fit(item, src.get_meta("weapon"))
		item.position.y = -0.3
		item.rotation.z = -0.5
		root.add_child(item)
		return root
	if src is StaticBody2D:
		var s = src.get_meta("size") / 100.0
		var count = int(max(1.0, round(s.x)))
		var w = s.x / count
		var top = min(s.y, 1.0)
		box(root, Vector3(s.x / 2, -(s.y + 0.12) / 2, -0.05), Vector3(s.x, s.y - 0.12, 1.4), mat("#a8603c", 0.95, 3.0))
		box(root, Vector3(s.x / 2, -0.16, -0.03), Vector3(s.x, 0.22, 1.5), mat("#8fc63f", 0.9, 3.0))
		for i in count:
			var x = (i + 0.5) * w
			prop(root, "Cube_Grass_Single", Vector3(x, -top, 0), Vector3(w * 1.09, top, 1.6))
			if s.y > top:
				prop(root, "Cube_Dirt_Single", Vector3(x, -s.y, 0), Vector3(w * 1.09, s.y - top, 1.6))
			if s.x > 1.0 and randf() < 0.45:
				var deco = ["Bush", "Rock_1", "Grass_1", "Plant_Large", "Fence_1", "Chest"].pick_random()
				prop(root, deco, Vector3(x, 0, -0.55), Vector3(0.45, 0.4, 0.4))
		for i in int(s.x * 2.0):
			var tuft = box(root, Vector3(randf_range(0.1, max(0.2, s.x - 0.1)), 0.06, 0.6), Vector3(0.03, randf_range(0.12, 0.26), 0.03), mat("#5fae3a", 0.9, 1.0))
			if fx:
				fx.grass.append(tuft)
		if s.y > 1.0:
			var shine = StandardMaterial3D.new()
			shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			shine.albedo_color = Color(["#5ff5ff", "#ff7ad9", "#b48cff"].pick_random())
			for i in int(s.x / 1.6):
				var gem = box(root, Vector3(randf_range(0.3, s.x - 0.3), -randf_range(0.5, 1.5), 0.82), Vector3(0.1, 0.24, 0.1), shine)
				gem.rotation.z = randf_range(-0.6, 0.6)
		if s.x > 5.0:
			var at = Vector3(s.x * 0.5, 0.0, -0.75)
			box(root, at + Vector3(0, 0.55, 0), Vector3(0.07, 1.1, 0.07), mat("#3a2a3f"))
			var glow = StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.albedo_color = Color("#ffd27a")
			ball(root, at + Vector3(0, 1.2, 0), 0.13, glow)
			lamp(root, at + Vector3(0, 1.2, 0.5), Color("#ffae4a"), 2.0, 3.2)
		if s.x > 10.0:
			prop(root, "Goal_Flag", Vector3(s.x - 0.8, 0, -0.5), Vector3(0.7, 2.0, 0.3))
	else:
		var r = src.size / 100.0
		var made = load_model(variant(src), r * 3.1)
		if made:
			root.add_child(made)
			var players = made.find_children("*", "AnimationPlayer", true, false)
			if players:
				root.set_meta("anim", players[0])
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
	var made = load_model("hero", 1.0)
	if made:
		made.rotation.y = PI / 2
		hero.add_child(made)
		var players = made.find_children("*", "AnimationPlayer", true, false)
		if players:
			anim = players[0]
			dress(made.get_child(0))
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

# the hidden mannequin plays the clips; the outfit and face copy its bones
func dress(body):
	source_skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	for m in body.find_children("*", "MeshInstance3D", true, false):
		m.visible = false
	for file in ["outfit.gltf", "face.glb"]:
		var extra = load("res://assets/models/" + file).instantiate()
		extra.transform = body.transform
		body.get_parent().add_child(extra)
		if file == "face.glb":
			for m in extra.find_children("*", "MeshInstance3D", true, false):
				m.visible = "Eye" in String(m.name)
		followers.append(extra.find_children("*", "Skeleton3D", true, false)[0])
	var hand = BoneAttachment3D.new()
	followers[0].add_child(hand)
	hand.bone_name = "hand_r"
	held = MeshInstance3D.new()
	held.rotation.x = PI / 2
	hand.add_child(held)
	var other = BoneAttachment3D.new()
	followers[0].add_child(other)
	other.bone_name = "hand_l"
	held_left = MeshInstance3D.new()
	other.add_child(held_left)
	shield = MeshInstance3D.new()
	shield.mesh = load("res://assets/models/Shield_Round.obj")
	shield.scale = Vector3.ONE * 0.2
	add_child(shield)

func follow_bones():
	for skeleton in followers:
		for i in skeleton.get_bone_count():
			var bone = skeleton.get_bone_name(i)
			var j = source_skeleton.find_bone(bone)
			if j < 0:
				continue
			skeleton.set_bone_pose_rotation(i, source_skeleton.get_bone_pose_rotation(j))
			if bone == "root" or bone == "pelvis":
				skeleton.set_bone_pose_position(i, source_skeleton.get_bone_pose_position(j))

# weapons stay in the hands, including while attacking
func hold_weapons(p):
	var w = Weapons.LIST[game.weapon]
	var kind = w.get("kind", "")
	held.visible = kind != "bow"
	held_left.visible = (kind == "bow" or kind == "combo") and not p.blocking
	for item in [held, held_left]:
		if not item.visible:
			continue
		Swing.fit(item, game.weapon)
		item.scale *= 1.3
		item.scale /= item.get_parent().global_transform.basis.get_scale().y
		item.position = Vector3(0, 0.08, 0)
		# across the fist, except a spear thrust, which points along the arm
		item.rotation = Vector3(0.0 if w.file == "Spear" and p.slash > 0 else PI / 2, 0, 0)
	shield.visible = p.blocking
	if p.blocking:
		var hand = held_left.get_parent().global_position
		shield.position = hand + Vector3(p.facing * 0.14, 0.02, 0.1)
		shield.rotation.y = p.facing * 1.1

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
		var w = Weapons.LIST[game.weapon]
		var clip = w.get("anim", "Sword_Attack")
		if p.combo == 2 and not w.has("kind") and not w.has("anim"):
			clip = "Punch_Cross"
		if w.get("kind", "") == "combo":
			clip = "Punch_Cross" if p.combo % 2 == 0 else "Punch_Jab"
		if attacked or anim.assigned_animation != clip:
			play(clip, false, p.cooldown, attacked)
	elif p.blocking:
		play("Push")
	elif p.hurt_time > 0.75:
		play("Hit_Chest", false)
	elif not p.is_on_floor():
		play("Jump")
	elif p.heal_hold > 0:
		play("Spell_Simple_Idle")
	elif p.crouch:
		play("Crouch_Fwd" if abs(p.velocity.x) > 30 else "Crouch_Idle")
	elif abs(p.velocity.x) > 30:
		play("Sprint")
	else:
		play("Idle")

func animate_foe(player, foe):
	var wanted = ["Walk", "Flying_Idle", "Jump_Idle"]
	if foe.flash > 0:
		wanted = ["HitReact", "HitRecieve"]
	elif foe.flying or (foe.boss and not foe.is_on_floor()):
		wanted = ["Flying_Idle", "Jump_Idle", "Jump"]
	for clip in wanted:
		for n in player.get_animation_list():
			if String(n).get_slice("|", String(n).get_slice_count("|") - 1) == clip:
				if player.assigned_animation != n:
					player.get_animation(n).loop_mode = Animation.LOOP_NONE if foe.flash > 0 else Animation.LOOP_LINEAR
					player.play(n, 0.1)
				return

# glowing specks: a one-off spray for hits, or a steady drift
func burst(at, colour, count = 18, once = true):
	var fx = CPUParticles3D.new()
	var dot = SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = colour
	dot.material = m
	fx.mesh = dot
	fx.amount = count
	fx.position = at
	fx.spread = 180.0
	fx.lifetime = 0.45
	fx.one_shot = once
	fx.explosiveness = 1.0 if once else 0.0
	fx.initial_velocity_min = 1.5 if once else 0.0
	fx.initial_velocity_max = 4.0
	fx.gravity = Vector3(0, -9, 0)
	add_child(fx)
	fx.emitting = true
	if once:
		get_tree().create_timer(0.8).timeout.connect(fx.queue_free)
	return fx

# soft round shadow on whatever ground is below
func drop_shadow(id, node, radius):
	if not shadows.has(id):
		var disc = CylinderMesh.new()
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.01
		var m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0, 0, 0, 0.45)
		shadows[id] = part(self, disc, Vector3.ZERO, m)
	var q = PhysicsRayQueryParameters2D.create(node.position + Vector2(0, -6), node.position + Vector2(0, 500), 1)
	var hit = game.get_world_2d().direct_space_state.intersect_ray(q)
	shadows[id].visible = not hit.is_empty()
	if hit:
		shadows[id].position = Vector3(node.position.x / 100.0, -hit.position.y / 100.0 + 0.02, 0.1)

func to3(p):
	return Vector3(p.x / 100.0, -p.y / 100.0, 0)

func _process(d):
	time += d
	var follow = 1.0 - exp(-d * 30.0)
	if not hero:
		make_hero()
		swing = Swing.new()
		add_child(swing)
		fx = preload("res://scripts/fx.gd").new()
		fx.view = self
		add_child(fx)
	for node in game.world.get_children():
		var id = node.get_instance_id()
		if not models.has(id):
			models[id] = make(node)
			models[id].position = to3(node.position)
		var model = models[id]
		model.position = model.position.lerp(to3(node.position), follow)
		if node.has_meta("weapon"):
			model.rotation.y += d * 2.0
		if node is CharacterBody2D:
			var heading = node.velocity.x
			if abs(heading) < 5:
				heading = game.player.position.x - node.position.x
			model.rotation.y = lerp_angle(model.rotation.y, 1.35 if heading > 0 else -1.35, 0.2)
			if model.has_meta("anim"):
				animate_foe(model.get_meta("anim"), node)
			model.scale = Vector3.ONE * (1.25 if node.reload < 0.4 else 1.0)
			drop_shadow(id, node, node.size / 90.0)
	for id in models.keys():
		if not is_instance_id_valid(id) or instance_from_id(id).get_parent() != game.world:
			models[id].queue_free()
			models.erase(id)
			if shadows.has(id):
				shadows[id].queue_free()
				shadows.erase(id)
	var p = game.player
	hero.position = hero.position.lerp(to3(p.position), follow)
	drop_shadow(0, p, 0.25)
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
		follow_bones()
	blade.visible = false
	swing.update(p, hero.position)
	if held:
		hold_weapons(p)
	blade.position = hero.position + Vector3(0, 0.28, 0.2) + Vector3(p.slash_dir.x, -p.slash_dir.y, 0) * 0.55
	blade.rotation.z = -p.slash_dir.angle()
	var aim_x = clamp(p.position.x / 100.0 + p.facing * 0.9, 4.2, game.end_x / 100.0 - 4.2)
	var aim_y = clamp(-p.position.y / 100.0 + 1.0, -5.3, -2.0)
	camera.position = camera.position.lerp(Vector3(aim_x, aim_y, 7.8), 1.0 - exp(-d * 6.0))
	hero_light.position = hero.position + Vector3(0.0, 0.8, 0.9)
	if game.level != theme_level:
		apply_theme(game.level)
	camera.rotation.x = -0.035
	game.shake = move_toward(game.shake, 0.0, d * 0.6)
	camera.h_offset = randf_range(-1.0, 1.0) * game.shake
	camera.v_offset = randf_range(-1.0, 1.0) * game.shake
