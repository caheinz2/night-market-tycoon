class_name SymbolBoard
extends RefCounted
## Decides which reactions to show, so that a full crowd stays readable: only
## a few at once, what matters most first, and none appearing on top of another.
## They may still cross later, as the people under them walk.

const Kind := CrowdEvent.Kind

## From the least to the most worth knowing. Other events have no symbol.
const IMPORTANCE: Array[Kind] = [Kind.NOTICED, Kind.BOUGHT, Kind.HAPPY, Kind.NO_SEAT, Kind.GAVE_UP]
## In real seconds: at 4× they would otherwise be gone before they are seen.
const SHOWN_FOR := 1.3
const MOST := 6
## Noticing happens so often that it would crowd out the rest.
const MOST_NOTICED := 2
## In units of the lot.
const APART := Vector2(22, 20)


class Shown:
	var kind: Kind
	var visitor_id: int
	## Where it points at, just above the head.
	var at: Vector2
	var age := 0.0


var shown: Array[Shown] = []


## Shows a symbol unless there is something better to show instead.
func add(kind: Kind, visitor_id: int, at: Vector2) -> void:
	var rank := IMPORTANCE.find(kind)
	if rank < 0:
		return
	var in_the_way: Array[Shown] = []
	var noticed := 0
	var least: Shown = null
	for other in shown:
		var apart := (other.at - at).abs()
		if other.visitor_id == visitor_id or (apart.x < APART.x and apart.y < APART.y):
			if IMPORTANCE.find(other.kind) >= rank:
				return
			in_the_way.append(other)
		if other.kind == Kind.NOTICED:
			noticed += 1
		if least == null or IMPORTANCE.find(other.kind) < IMPORTANCE.find(least.kind):
			least = other
	if kind == Kind.NOTICED and noticed >= MOST_NOTICED:
		return
	if shown.size() - in_the_way.size() >= MOST:
		if IMPORTANCE.find(least.kind) >= rank:
			return
		in_the_way.append(least)
	for other in in_the_way:
		shown.erase(other)
	var symbol := Shown.new()
	symbol.kind = kind
	symbol.visitor_id = visitor_id
	symbol.at = at
	shown.append(symbol)


func pass_time(seconds: float) -> void:
	for symbol: Shown in shown.duplicate():
		symbol.age += seconds
		if symbol.age >= SHOWN_FOR:
			shown.erase(symbol)
