class_name Visitor
extends RefCounted
## One person at the market. Only MarketNight may change it.

enum Doing { STROLLING, GOING_TO_STALL, QUEUEING, BUYING, GOING_TO_SEAT, SITTING, LEAVING }

const NOWHERE := Vector2i(-1, -1)

var id: int
## In cells; whole numbers are cell centres. Someone sitting is just in front
## of their bench, so draw them on it instead.
var pos: Vector2
var doing := Doing.STROLLING
## The stall or bench they are busy with, or 0.
var item_id := 0
## What they are carrying to eat, or "".
var food: StringName = &""
var mood := CrowdTuning.MOOD_START
## True while someone who was walled in slips out between the things around
## them. Only then can they be where something stands.
var squeezing := false

# Who they are.
var rng := RandomNumberGenerator.new()
var hunger: float
var fun: float
## For something to take home. Only counts once they have bought food or a game.
var fancy: float
## How warm they get in the end. See warmth().
var heat: float
var patience: float
## From what part of the distance that chimes can be heard they follow them.
var keen_ears: float
var speed: float
var taste: Dictionary[StringName, float] = {}
# Keeps people from all treading the same line; stays well inside the cell.
var lane: Vector2

# What they know and plan. Times are times of night.
var known: Dictionary[int, bool] = {}
var put_off: Dictionary[int, float] = {}
var been: Array[Vector2i] = []
var stroll_to := NOWHERE
var next_cell := NOWHERE
var goal_cell := NOWHERE
var busy_until := 0.0
var came_at: float
var food_until := 0.0
## When they came, or last cooled off with something they bought.
var warm_from: float
var leave_at: float
var bored_at: float
## When it gets too late for them, whatever they still fancy.
var home_by: float
## The same for when they are in a queue: always some time after closing.
var queue_until: float
var waited := 0.0
## When their legs next want a rest.
var tired_at: float
## On the way to a bench, or on it, without having bought food for it.
var resting := false
## The decoration they are strolling over to, or 0.
var drawn_to := 0
## Where the chimes stood that they have followed.
var heard: Array[Vector2] = []
var was_cheered := false
var was_refreshed := false
var has_bought := false
var has_sat := false
## Looked for a seat and found none, at least once.
var missed_seat := false


func _init(p_id: int, random_seed: int, now: float) -> void:
	id = p_id
	rng.seed = random_seed
	hunger = between(CrowdTuning.HUNGER)
	fun = between(CrowdTuning.FUN)
	patience = between(CrowdTuning.PATIENCE)
	speed = between(CrowdTuning.SPEED)
	leave_at = now + between(CrowdTuning.STAY)
	# Steps of the golden ratio keep people with numbers close together well apart.
	# Drawn by chance, some would turn for home together after all.
	var turn := fmod(id * 0.618034, 1.0)
	home_by = lerpf(CrowdTuning.HEAD_HOME[0], CrowdTuning.HEAD_HOME[1], turn)
	home_by = maxf(home_by, now + CrowdTuning.LOOK_AROUND_FIRST)
	queue_until = lerpf(CrowdTuning.OPEN_FOR, CrowdTuning.HEAD_HOME[1], turn)
	lane = Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25))
	for type in Catalogue.all():
		if type.is_stall():
			# From numbers of its own, so that a new stall doesn't change who they are otherwise.
			taste[type.id] = _own(random_seed, type.id, CrowdTuning.TASTE)
	fancy = _own(random_seed, &"fancy", CrowdTuning.FANCY)
	heat = _own(random_seed, &"heat", CrowdTuning.HEAT)
	came_at = now
	warm_from = now
	keen_ears = _own(random_seed, &"ears", CrowdTuning.KEEN_EARS)
	tired_at = now + CrowdTuning.TIRED_AFTER * patience
	stay_interested(now)


static func _own(random_seed: int, what: StringName, limits: Array[float]) -> float:
	var own := RandomNumberGenerator.new()
	own.seed = hash("%d %s" % [random_seed, what])
	return own.randf_range(limits[0], limits[1])


## How warm they are. It takes them this many seconds to get as warm as they can, and most of
## it comes late: after half of that time it is a quarter.
func warmth(now: float, seconds: float) -> float:
	var part := minf(1.0, (now - warm_from) / seconds)
	return heat * part * part


func cell() -> Vector2i:
	return Vector2i(pos.round())


func between(limits: Array[float]) -> float:
	return rng.randf_range(limits[0], limits[1])


func stay_interested(now: float) -> void:
	bored_at = maxf(bored_at, now + CrowdTuning.BORED_AFTER * patience)
