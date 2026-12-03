class_name Hex
extends RefCounted
## Hex grid maths for the battlefield.
##
## Pointy-top axial coordinates. `q` runs east, `r` runs south-east, the third
## cube coordinate is implied.

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

## A hex is 132px across, so a ~150px figure still sits in one and a face stays
## readable when the camera pulls back to a tactical view.
const SIZE: float = 76.0

static func neighbours(at: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for step in DIRECTIONS:
		found.append(at + step)
	return found

static func neighbour(at: Vector2i, direction: int) -> Vector2i:
	return at + DIRECTIONS[posmod(direction, DIRECTIONS.size())]

static func distance(a: Vector2i, b: Vector2i) -> int:
	var dq: int = a.x - b.x
	var dr: int = a.y - b.y
	return int((absi(dq) + absi(dq + dr) + absi(dr)) / 2.0)

static func is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return distance(a, b) == 1

static func within(centre: Vector2i, radius: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for q in range(-radius, radius + 1):
		var low: int = maxi(-radius, -q - radius)
		var high: int = mini(radius, -q + radius)
		for r in range(low, high + 1):
			found.append(centre + Vector2i(q, r))
	return found

static func line(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var steps: int = distance(a, b)
	var found: Array[Vector2i] = [a]
	if steps == 0:
		return found
	for i in range(1, steps + 1):
		var t: float = float(i) / float(steps)
		found.append(_round(lerpf(float(a.x), float(b.x), t),
			lerpf(float(a.y), float(b.y), t)))
	return found

static func to_pixel(at: Vector2i) -> Vector2:
	return Vector2(
		SIZE * sqrt(3.0) * (float(at.x) + float(at.y) / 2.0),
		SIZE * 1.5 * float(at.y))

static func from_pixel(point: Vector2) -> Vector2i:
	return _round(
		(sqrt(3.0) / 3.0 * point.x - point.y / 3.0) / SIZE,
		(2.0 / 3.0 * point.y) / SIZE)

static func corners(at: Vector2i, scale: float = 1.0) -> PackedVector2Array:
	var centre: Vector2 = to_pixel(at)
	var points := PackedVector2Array()
	for i in range(6):
		var angle: float = PI / 180.0 * (60.0 * float(i) - 90.0)
		points.append(centre + Vector2(cos(angle), sin(angle)) * SIZE * scale)
	return points

## Rounds fractional axial coordinates in cube space; rounding q and r
## independently lands on the wrong hex near the edges.
static func _round(q: float, r: float) -> Vector2i:
	var s: float = -q - r
	var rq: int = int(round(q))
	var rr: int = int(round(r))
	var rs: int = int(round(s))
	var dq: float = absf(float(rq) - q)
	var dr: float = absf(float(rr) - r)
	var ds: float = absf(float(rs) - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(rq, rr)
