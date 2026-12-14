extends SceneTree
## Headless checks for the Bubble Wrap grid (fills the sheet to its edges).
##   Godot --headless --path . --script res://scripts/tests/bubble_grid_test.gd

const Rules := preload("res://scripts/core/fidget_rules.gd")

var _failed := 0


func _init() -> void:
	for sz in [Vector2(331.0, 432.0), Vector2(360.0, 600.0), Vector2(582.0, 700.0)]:
		var pitch := clampf(sz.x / 5.2, 52.0, 76.0)
		var cells := Rules.bubble_cells(sz.x, sz.y, pitch)
		var tag := "%dx%d" % [int(sz.x), int(sz.y)]
		var worst := 0.0
		var x := 0.0
		while x <= sz.x:
			var y := 0.0
			while y <= sz.y:
				var nearest := 1e9
				for cell in cells:
					nearest = minf(nearest, Vector2(x, y).distance_to(Rules.bubble_center(cell, sz.x, sz.y, pitch)))
				worst = maxf(worst, nearest)
				y += 6.0
			x += 6.0
		_check("%s: every point of the sheet is within 0.6 pitch of a bubble centre (worst %.2f)" % [tag, worst / pitch], worst <= pitch * 0.6)
		var rad := pitch * Rules.BUBBLE_FILL * 0.5
		var clipped := 0
		var inside := 0
		for cell in cells:
			var p := Rules.bubble_center(cell, sz.x, sz.y, pitch)
			if p.x - rad < 0.0 or p.y - rad < 0.0 or p.x + rad > sz.x or p.y + rad > sz.y:
				clipped += 1
			else:
				inside += 1
		_check("%s: border bubbles are clipped by the sheet edge" % tag, clipped >= 6 and inside >= 6)
		_check("%s: odd rows are shifted half a pitch" % tag, is_equal_approx(absf(Rules.bubble_center(Vector2i(0, 1), sz.x, sz.y, pitch).x - Rules.bubble_center(Vector2i(0, 0), sz.x, sz.y, pitch).x), pitch * 0.5))
	var used := {}
	var cells2 := Rules.bubble_cells(360.0, 600.0, 70.0)
	for cell in cells2:
		var look := Rules.bubble_look(cell)
		used[int(look.x)] = true
		_check("look is stable and in range", look == Rules.bubble_look(cell) and look.y >= 0.97 and look.y <= 1.03 and absf(look.z) <= 6.0)
	_check("all 3 unpopped textures are used", used.size() == 3)
	var popped := {}
	var cell0 := Vector2i(1, -2)
	_check("first pop counts", Rules.bubble_pop_cell(popped, cell0))
	_check("popped bubble stays popped", not Rules.bubble_pop_cell(popped, cell0) and popped.has(cell0))
	_check("reset clears everything", Rules.bubble_reset_cells(popped) and popped.is_empty())
	_check("reset on a fresh sheet is quiet", not Rules.bubble_reset_cells(popped))
	if _failed == 0:
		print("bubble grid tests: all passed")
	else:
		push_error("bubble grid tests: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _check(name: String, ok: bool) -> void:
	if ok:
		print("ok   ", name)
	else:
		_failed += 1
		push_error("FAIL " + name)
