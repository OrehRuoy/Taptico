extends RefCounted
## Pure rules for Rotary Dial and Bubble Wrap, kept free of autoloads so the
## headless test (scripts/tests/new_fidgets_test.gd) can check them.

## Rotary Dial geometry, in degrees on the 1024 px art. Screen angles: 0 = right, clockwise.
const DIAL_HOLE1_DEG := -20.0
const DIAL_STEP_DEG := 30.0
const DIAL_STOP_DEG := 42.0
## The finger meets the stop this many degrees before the hole centre reaches it.
const DIAL_STOP_GAP_DEG := 12.0


## Rest angle of hole k (0 = digit 1 ... 9 = digit 0).
static func dial_hole_deg(k: int) -> float:
	return DIAL_HOLE1_DEG - float(k) * DIAL_STEP_DEG


## Clockwise degrees hole k can turn before the finger hits the stop.
static func dial_max_rot(k: int) -> float:
	return fposmod(DIAL_STOP_DEG - dial_hole_deg(k), 360.0) - DIAL_STOP_GAP_DEG


## One click per digit: digit d clicks d times on the way to the stop (0 clicks 10).
static func dial_click_index(rot: float) -> int:
	return maxi(0, int(floor((rot - dial_max_rot(0)) / DIAL_STEP_DEG)) + 1)


static func dial_digit(k: int) -> String:
	return "0" if k == 9 else str(k + 1)


## Pops bubble i. True only the first time; a popped bubble never un-pops.
static func bubble_pop(popped: Array[bool], i: int) -> bool:
	if i < 0 or i >= popped.size() or popped[i]:
		return false
	popped[i] = true
	return true


## Clears every pop. True if anything was popped.
static func bubble_reset(popped: Array[bool]) -> bool:
	var any := popped.has(true)
	popped.fill(false)
	return any


## Bubble Wrap grid: real honeycomb rows that fill the whole sheet to its edges.
## Cell (x = column, y = row) is relative to the sheet centre; odd rows shift half a pitch.
const BUBBLE_ROW_STEP := 0.866
## Drawn bubble diameter as a share of the pitch (the rest is flat film between bubbles).
const BUBBLE_FILL := 1.01


static func bubble_center(cell: Vector2i, w: float, h: float, pitch: float) -> Vector2:
	var shift := 0.5 if posmod(cell.y, 2) == 1 else 0.0
	return Vector2(w * 0.5 + (float(cell.x) + shift) * pitch, h * 0.5 + float(cell.y) * pitch * BUBBLE_ROW_STEP)


## Every cell whose bubble touches the w x h sheet. Bubbles on the border are partly
## outside the sheet and get clipped by it, like real bubble wrap cut square.
static func bubble_cells(w: float, h: float, pitch: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rad := pitch * BUBBLE_FILL * 0.5
	var rows := int(ceil(h * 0.5 / (pitch * BUBBLE_ROW_STEP))) + 1
	var cols := int(ceil(w * 0.5 / pitch)) + 1
	for r in range(-rows, rows + 1):
		for c in range(-cols - 1, cols + 1):
			var p := bubble_center(Vector2i(c, r), w, h, pitch)
			if p.x > -rad and p.x < w + rad and p.y > -rad and p.y < h + rad:
				out.append(Vector2i(c, r))
	return out


static func _cell_hash(cell: Vector2i, salt: int) -> int:
	return absi((cell.x * 73856093) ^ (cell.y * 19349663) ^ salt)


## Unpopped look for a cell: x = which of 3 textures, y = scale 0.97..1.03, z = tilt -6..6 degrees.
## The same cell always looks the same, so the sheet doesn't change when it is re-laid-out.
static func bubble_look(cell: Vector2i) -> Vector3:
	var h := _cell_hash(cell, 83492791)
	return Vector3(float(h % 3), 0.97 + float((h / 3) % 7) * 0.01, float((h / 21) % 13 - 6))


## Popped look for a cell: x = which of 3 textures, y = turn 0..359 degrees, z = 1 if mirrored.
static func bubble_popped_look(cell: Vector2i) -> Vector3:
	var h := _cell_hash(cell, 2654435)
	return Vector3(float(h % 3), float((h / 3) % 360), float((h / 1080) % 2))


## Pops one cell. True only the first time; a popped bubble never un-pops.
static func bubble_pop_cell(popped: Dictionary, cell: Vector2i) -> bool:
	if popped.has(cell):
		return false
	popped[cell] = true
	return true


## Clears every pop. True if anything was popped.
static func bubble_reset_cells(popped: Dictionary) -> bool:
	var any := not popped.is_empty()
	popped.clear()
	return any
