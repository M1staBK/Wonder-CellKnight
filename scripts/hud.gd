extends Node2D

var game
var ink = Color("#1b1536")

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
	for i in game.max_hp():
		bar(24 + i * 42, 22, 34, 24, 1.0 if i < p.hp else 0.0, Color("#ff4d6d"))
	bar(24, 60, 220, 12, p.soul / 9.0, Color("#6ee7ff"))
	text(Vector2(24, 108), "CELLS %d     STAGE %d" % [game.cells, game.level], 24, Color("#ffd66b"))
	text(Vector2(24, 140), game.Weapons.LIST[game.weapon].name)
	for f in get_tree().get_nodes_in_group("foe"):
		if f.boss and f.position.x - p.position.x < 800:
			text(Vector2(340, 40), "GUARDIAN", 22, Color.WHITE, 600.0)
			bar(390, 52, 500, 16, float(f.hp) / (18 + game.level * 6), Color("#b56cff"))
	if game.over:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.6))
		text(Vector2(0, 320), "YOU FELL", 72, Color("#ff4d6d"), 1280.0)
		text(Vector2(0, 390), "Tap JUMP to run again", 30, Color.WHITE, 1280.0)
