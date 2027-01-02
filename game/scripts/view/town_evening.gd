class_name TownEvening
extends RefCounted
## What goes on around the lot during an evening, and when. Only for looks: nobody here is
## a visitor, and the trains bring none.
##
## Everything follows from the night time alone. So it stops with the night, keeps up with
## its speed, and looks the same whenever the same moment is shown.

## The front of a train, and someone passing by, are beyond the dark at this y and beyond
## the lot's far end by as much.
const OUT_OF_SIGHT := 26.0

## When a train comes to a halt, in seconds after the market opens.
const TRAINS: Array[float] = [22.0, 82.0, 142.0]
const WAITS := 9.0
## In cells a second. Any faster, and its windows would flicker at 4×: a test says so.
const TRAIN_SPEED := 6.0
const BRAKES_FOR := 8.0
## Where the front stops: the middle of the train is then at the middle of the platform.
const STOPS_AT := 13.5
const CARS := 3
const CAR_LENGTH := 5.0

const WALKERS := 1
const CYCLISTS := 3
const WALKING := 0.85
const CYCLING := 3.2


## Someone who comes down the street and is gone again.
class Passer:
	var starts: float
	## Cells a second, and below 0 for those on their way up the street.
	var speed: float
	var random_seed: int

	## Where they are along the street, for a lot with this many cells along it.
	func at(time: float, length: int) -> float:
		var gone := (time - starts) * absf(speed)
		return gone - OUT_OF_SIGHT if speed > 0.0 else length + OUT_OF_SIGHT - gone

	func is_there(time: float, length: int) -> bool:
		return time >= starts and (time - starts) * absf(speed) < length + 2.0 * OUT_OF_SIGHT


## Where the front of the train is, in cells along the track, or INF while there is none.
static func train_at(time: float, length: int) -> float:
	for stop in TRAINS:
		var from_stop := time - stop
		var at := STOPS_AT
		if from_stop < 0.0:
			at -= _way(-from_stop)
		elif from_stop > WAITS:
			at += _way(from_stop - WAITS)
		if at > -OUT_OF_SIGHT and at - CARS * CAR_LENGTH < length + OUT_OF_SIGHT:
			return at
	return INF


## How far it gets in this time from a halt, or needs for one.
static func _way(seconds: float) -> float:
	var gaining := minf(seconds, BRAKES_FOR)
	return TRAIN_SPEED * (gaining * gaining / BRAKES_FOR / 2.0 + seconds - gaining)


## Who walks along the street this evening, or cycles. Each in a part of the evening of their own,
## so that they never come in a crowd. The last of them is gone when the market closes, beside any
## lot: the street starts over with the next evening, and nobody should vanish from it.
static func passers(evening: int, cycling: bool) -> Array[Passer]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([evening, cycling])
	var count := CYCLISTS if cycling else WALKERS
	var usual := CYCLING if cycling else WALKING
	var last_start := CrowdTuning.OPEN_FOR - (Land.LARGEST.y + 2.0 * OUT_OF_SIGHT) / (usual * 0.9)
	var all: Array[Passer] = []
	for i in count:
		var passer := Passer.new()
		passer.starts = (i + rng.randf_range(0.1, 1.0)) * last_start / count
		passer.speed = usual * rng.randf_range(0.9, 1.1) * (1 if rng.randf() < 0.5 else -1)
		passer.random_seed = rng.randi()
		all.append(passer)
	return all
