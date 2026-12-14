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
