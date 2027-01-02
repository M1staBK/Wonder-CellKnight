extends Node3D
# the weapon that sweeps in front of the hero during an attack, with a trail

const Weapons = preload("res://scripts/weapons.gd")
var trail = MeshInstance3D.new()
var lines = ImmediateMesh.new()

func _ready():
	add_child(trail)
	trail.mesh = lines
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	trail.material_override = m

static func fit(mesh_node, id):
	var w = Weapons.LIST[id]
	mesh_node.mesh = load("res://assets/models/%s.obj" % w.file)
	var dims = mesh_node.mesh.get_aabb().size
	mesh_node.scale = Vector3.ONE * (w.size / max(dims.x, max(dims.y, dims.z)))

func update(p, at):
	visible = p.slash > 0
	lines.clear_surfaces()
	if not visible:
		return
	var w = Weapons.LIST[p.game.weapon]
	position = at + Vector3(0, 0.3, 0.35)
	var t = smoothstep(0.1, 0.8, 1.0 - p.slash / w.time)
	var base = Vector2(p.slash_dir.x, -p.slash_dir.y).angle()
	# the second blow sweeps back up, the third is a huge one
	var side = -p.facing if p.combo == 2 else p.facing
	var start = base + side * 2.2
	var angle = lerp(start, base - side * 1.6, t)
	var colour = Color("#ff7a2a") if p.combo == 3 else Color("#7fe8ff") if p.combo == 2 else Color("#fff0a0")
	if w.file == "Spear" or w.get("kind", "") == "bow" or t <= 0.02:
		return
	var outer = w.reach / 100.0 + (0.6 if p.combo == 3 else 0.25)
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 13:
		var a = lerp(start, angle, i / 12.0)
		var d = Vector3(cos(a), sin(a), 0)
		for radius in [outer * 0.4, outer]:
			lines.surface_set_color(Color(colour, i / 12.0))
			lines.surface_add_vertex(d * radius)
	lines.surface_end()
