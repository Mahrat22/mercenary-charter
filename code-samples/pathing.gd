class_name Pathing
extends RefCounted
## Where a man can get to, and what it costs him.
##
## Kept apart from the battle controller so it can be reasoned about and tested
## on its own — movement is the system every other one leans on, and a bug here
## reads as "the AI is stupid" rather than as "the pathing is wrong".
##
## ## Two costs, not one
##
## Terrain costs both action points and fatigue. Both are tracked all the way through, because they are spent
## from different budgets — action points run out this turn, fatigue runs out
## this *battle* and decides who moves first next round. A route that is cheap in
## one and ruinous in the other is a real choice, and collapsing them into a
## single number would delete it.
##
## ## Zone of control is part of the map, not a rule bolted on afterwards
##
## Stepping out of an enemy's reach draws a free attack. `reach()` therefore
## returns, for every hex, whether arriving there involved breaking away from
## somebody — the AI and the player's overlay both need that before committing,
## not after.

## One reachable hex.
class Step:
	extends RefCounted
	var hex: Vector2i
	var ap: int
	var fatigue: int
	var from: Vector2i
	## True when the first step of this route left an enemy's zone of control.
	var disengaged: bool = false
	## **The hexes he only passes through** (Through the Ranks), shared by every step of one
	## map: struck out of where he may stand, kept for `route`. Without them a route through
	## his own man broke at that man, and the walk skipped a hex in one two-hex hop
	## (caught by an automated test).
	var passed: Dictionary = {}

	func _init(p_hex: Vector2i, p_ap: int, p_fatigue: int, p_from: Vector2i,
			p_disengaged: bool) -> void:
		hex = p_hex
		ap = p_ap
		fatigue = p_fatigue
		from = p_from
		disengaged = p_disengaged


## Every hex `unit` can stand on this turn, keyed by hex.
##
## `blocked` is the set of occupied hexes — a body is not walkable, and this is
## the only place that has to know it. `threat` is the set of hexes inside some
## enemy's reach.
## `crossable` is the one exception to that: hexes a man may walk *through*
## but not stop on — his own line, when he has learned to go through it (see
## `Knacks`). They are expanded like open ground and then struck out of the
## result, so a route may cross the rank and can never end inside it.
static func reach(field, start: Vector2i, action_points: int, blocked: Dictionary,
		threat: Dictionary, crossable: Dictionary = {}) -> Dictionary:
	var found: Dictionary = {}
	found[start] = Step.new(start, 0, 0, start, false)
	# A plain Dijkstra over a board of thirty-five hexes. A priority queue would
	# be the textbook answer and would be slower here than the array scan it
	# replaces; the board is small on purpose.
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var best_index: int = 0
		for i in range(1, open.size()):
			if found[open[i]].ap < found[open[best_index]].ap:
				best_index = i
		var here: Vector2i = open[best_index]
		open.remove_at(best_index)
		var step: Step = found[here]
		for next in Hex.neighbours(here):
			if not field.is_open(next) or (blocked.has(next)
					and not crossable.has(next)):
				continue
			var cost: Dictionary = field.step_cost(here, next)
			var ap: int = step.ap + int(cost["ap"])
			if ap > action_points:
				continue
			var fatigue: int = step.fatigue + int(cost["fatigue"])
			# Only the FIRST step can be a disengage: once you are away from him
			# you are away, and the rest of the route is ordinary walking.
			var breaking: bool = step.disengaged \
				or (here == start and threat.has(here) and not threat.has(next))
			var known: Step = found.get(next, null)
			if known != null and known.ap <= ap:
				continue
			found[next] = Step.new(next, ap, fatigue, here, breaking)
			if not open.has(next):
				open.append(next)
	found.erase(start)
	# A hex he only passes through is not a hex he can stand in, but a route may still go
	# through it (`Step.passed`).
	var passed: Dictionary = {}
	for hex in crossable:
		if found.has(hex):
			passed[hex] = found[hex]
		found.erase(hex)
	if not passed.is_empty():
		for hex in found:
			found[hex].passed = passed
	return found


## The hexes to walk, in order, to get from the reach map to `target`.
static func route(found: Dictionary, start: Vector2i, target: Vector2i) -> Array[Vector2i]:
	var walk: Array[Vector2i] = []
	var here: Vector2i = target
	var passed: Dictionary = found[target].passed if found.has(target) else {}
	while here != start and (found.has(here) or passed.has(here)):
		walk.push_front(here)
		here = (found[here] if found.has(here) else passed[here]).from
	return walk


## Whether `from` can see `to` — rock and wreckage stop both feet and sight.
## Line of sight is a real constraint on ranged fire, so it is asked the same
## question the movement is.
static func has_sight(field, from: Vector2i, to: Vector2i) -> bool:
	return field.has_sight(from, to)
