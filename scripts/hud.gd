extends Node2D

var game
var ink = Color("#1b1536")
var lag = 0.0

# raised panel: drop shadow, dark edge, body and a lit top half
func panel(rect, colour, radius = 14):
	var box = StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(radius)
	box.set_border_width_all(3)
	box.border_color = colour.lightened(0.35)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 5)
	draw_style_box(box, rect)
	draw_rect(Rect2(rect.position + Vector2(radius * 0.6, 4), Vector2(max(0.0, rect.size.x - radius * 1.2), rect.size.y * 0.3)), Color(1, 1, 1, 0.14))

func gem(at, r, colour):
	var pts = PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	draw_colored_polygon(pts, colour.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([pts[0], pts[1], at]), colour.lightened(0.35))
	draw_colored_polygon(PackedVector2Array([pts[3], pts[0], at]), colour)

func text(at, value, size = 24, colour = Color.WHITE, width = -1.0):
	var f = ThemeDB.fallback_font
	var align = HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(f, at, value, align, width, size, 8, ink)
	draw_string(f, at, value, align, width, size, colour)

func bar(x, y, w, h, amount, colour):
	draw_rect(Rect2(x - 3, y - 3, w + 6, h + 6), ink)
	draw_rect(Rect2(x, y, w * clamp(amount, 0.0, 1.0), h), colour)
	draw_rect(Rect2(x, y, w * clamp(amount, 0.0, 1.0), h * 0.35), Color(1, 1, 1, 0.3))

func _draw():
	var p = game.player
	if p.hurt_time > 0.7:
		draw_rect(Rect2(0, 0, 1280, 720), Color(1, 0, 0, 0.18))
	var time = Time.get_ticks_msec() / 1000.0
	panel(Rect2(12, 10, max(300, 40 + game.max_hp() * 42), 146), Color("#2c2358"))
	for i in game.max_hp():
		# the last heart beats when health is low
		var beat = 1.0 + (0.2 * abs(sin(time * 7.0)) if p.hp <= 2 and i < p.hp else 0.0)
		gem(Vector2(44 + i * 42, 40), 19 * beat, Color("#ff4d6d") if i < p.hp else Color("#4a4470"))
	lag = move_toward(lag, p.soul / 9.0, get_process_delta_time() * 0.6)
	bar(30, 68, 250, 14, max(lag, p.soul / 9.0), Color("#ffffff"))
	bar(30, 68, 250, 14, p.soul / 9.0, Color("#6ee7ff"))
	text(Vector2(30, 114), "CELLS %d     STAGE %d" % [game.cells, game.level], 24, Color("#ffd66b"))
	text(Vector2(30, 144), game.Weapons.LIST[game.weapon].name)
	for f in get_tree().get_nodes_in_group("foe"):
		if f.boss and f.position.x - p.position.x < 800:
			text(Vector2(340, 40), "GUARDIAN", 22, Color.WHITE, 600.0)
			bar(390, 52, 500, 16, float(f.hp) / (18 + game.level * 6), Color("#b56cff"))
	if game.chain > 1 and game.chain_time > 0:
		text(Vector2(1000, 150), "CHAIN x%d" % game.chain, 30 + min(game.chain, 10) * 2, Color("#ffb02a"), 260.0)
	if game.over:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.6))
		text(Vector2(0, 320), "YOU FELL", 72, Color("#ff4d6d"), 1280.0)
		text(Vector2(0, 390), "Tap JUMP to run again", 30, Color.WHITE, 1280.0)
