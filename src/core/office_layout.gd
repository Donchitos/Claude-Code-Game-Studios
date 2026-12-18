class_name OfficeLayout
extends RefCounted
## Furniture of a new office floor (concept: the top floor can be purely
## cosmetic, "Büro, Kontrollraum, Pausenraum mit Blick auf die Halle"):
## office cabins along the back wall, a break room with lockers and a
## waiting area at the front, plants in the corners, air conditioners on the
## side. The middle stays open. Everything is ordinary decor the player can
## move or remove. Pieces that do not fit are skipped.

const CABIN := "deko_buero_kabine"     ## 2×2
const BREAK := "deko_pausenraum"       ## 2×2
const LOCKER := "deko_spinde"          ## 1×1
const WAITING := "deko_wartebereich"   ## 1×2
const PLANT := "deko_pflanze"          ## 1×1
const AIRCON := "deko_klimageraet"     ## 1×1


## Places the furniture on [param sim]. Returns how many pieces it placed.
static func furnish(sim: FactorySim) -> int:
	var w := sim.size.x
	var h := sim.size.y
	var steps: Array = []
	var x := 1
	while x + 2 <= w - 1:
		steps.append([CABIN, Vector2i(x, 1)])
		x += 3
	if h >= 20:
		x = 1
		while x + 2 <= w - 1:
			steps.append([CABIN, Vector2i(x, 4)])
			x += 3
	steps.append([BREAK, Vector2i(1, h - 3)])
	steps.append([WAITING, Vector2i(4, h - 3)])
	for lx in range(6, mini(w - 1, 12)):
		steps.append([LOCKER, Vector2i(lx, h - 2)])
	for c: Vector2i in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		steps.append([PLANT, c])
	var y := 3
	while y < h - 3:
		steps.append([AIRCON, Vector2i(w - 1, y)])
		y += 4
	var placed := 0
	for s: Array in steps:
		if sim.reg.get_def(String(s[0])).is_empty():
			continue
		if sim.place(String(s[0]), s[1], 0) >= 0:
			placed += 1
	return placed
