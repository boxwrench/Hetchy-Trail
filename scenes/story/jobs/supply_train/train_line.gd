class_name TrainLine
extends RefCounted
## The hill for the supply train: how it climbs, where the rail is icy, and what
## stands beside it. Distances are in track px. All of it is invented except
## that a railroad climbed Priest Hill.

## [length, grade, icy]
const STRETCHES: Array[Array] = [
	[1100, 0.0, false], [700, 0.07, false], [450, 0.0, false], [800, 0.14, false],
	[500, -0.09, false], [800, 0.0, false], [900, 0.12, true], [700, 0.0, false],
	[900, 0.165, false], [350, 0.0, false], [600, -0.11, false], [1000, 0.07, false],
	[400, 0.0, false], [700, 0.13, true], [800, 0.185, false], [1500, 0.0, false]]
const START := 620.0
const TRESTLE := Vector2(3560, 4300)  # from, to: a slow order
const TANK := 5650.0
const COW := 7120.0
const ROCK := 8700.0
const SHED := 11450.0
const STOPBLOCK := 11780.0

const STEP := 10.0

var _height := PackedFloat32Array()   # every STEP px; up is negative


func _init() -> void:
	var y := 0.0
	for i in 1400:
		# averaged over 180 px, so grades run into each other
		var sum := 0.0
		for k in 7:
			sum += _stretch(i * STEP - 90.0 + k * 30.0)[1]
		y -= sum / 7.0 * STEP
		_height.append(y)


func height(at: float) -> float:
	var f := clampf(at / STEP, 0.0, _height.size() - 2.0)
	var i := int(f)
	return lerpf(_height[i], _height[i + 1], f - i)


## Rise over run under a vehicle at this point. Positive climbs.
func grade(at: float) -> float:
	return (height(at - 25.0) - height(at + 25.0)) / 50.0


func icy(at: float) -> bool:
	return _stretch(at)[2]


func on_trestle(at: float) -> bool:
	return at > TRESTLE.x and at < TRESTLE.y


func _stretch(at: float) -> Array:
	var end := 0.0
	for s in STRETCHES:
		end += s[0]
		if at < end:
			return s
	return STRETCHES[-1]
