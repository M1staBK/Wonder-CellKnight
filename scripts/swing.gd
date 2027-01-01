extends Node3D
# the weapon that sweeps in front of the hero during an attack, with a trail

const Weapons = preload("res://scripts/weapons.gd")
var blade = MeshInstance3D.new()
var trail = MeshInstance3D.new()
var lines = ImmediateMesh.new()

func _ready():
	add_child(blade)
	add_child(trail)
	trail.mesh = lines
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	trail.material_override = m

static func fit(mesh_node, id):
	var w = Weapons.LIST[id]
	mesh_node.mesh = load("res://assets/models/%s.obj" % w.file)
	mesh_node.scale = Vector3.ONE * (w.size / mesh_node.mesh.get_aabb().size.y)

func update(p, at):
	visible = p.slash > 0
	lines.clear_surfaces()
	if not visible:
		return
	var w = Weapons.LIST[p.game.weapon]
	fit(blade, p.game.weapon)
	position = at + Vector3(0, 0.3, 0.35)
	var t = smoothstep(0.1, 0.8, 1.0 - p.slash / w.time)
	var base = Vector2(p.slash_dir.x, -p.slash_dir.y).angle()
	var start = base + p.facing * 1.9
	var angle = lerp(start, base - p.facing * 1.3, t)
	var thrust = w.file == "Spear"
	if thrust:
		angle = base
	var kind = w.get("kind", "")
	if kind == "bow" or kind == "shield":
		blade.position = Vector3(cos(base), sin(base), 0) * 0.35
		blade.rotation.z = base if kind == "bow" else 0.0
		return
	var dir = Vector3(cos(angle), sin(angle), 0)
	blade.position = dir * (sin(t * PI) * 0.6 if thrust else 0.15)
	blade.rotation.z = angle - PI / 2
	if thrust or t <= 0.02:
		return
	var outer = w.reach / 100.0 + 0.1
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 13:
		var a = lerp(start, angle, i / 12.0)
		var d = Vector3(cos(a), sin(a), 0)
		for radius in [outer * 0.55, outer]:
			lines.surface_set_color(Color(1.0, 0.92, 0.6, 0.8 * i / 12.0))
			lines.surface_add_vertex(d * radius)
	lines.surface_end()
