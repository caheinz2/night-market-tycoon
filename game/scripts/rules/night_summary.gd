class_name NightSummary
extends RefCounted
## What there is to say about a night that is over. Keeps only what was true
## then, so it stays right whatever happens to the layout afterwards.

## With more stalls than this, those of one kind share a line.
const MOST_LINES := 8

# When something is worth mentioning, as parts of all visitors.
const MANY_WITHOUT_SEAT := 0.3
const FEW_NOTICED := 0.4
const MANY_GAVE_UP := 0.1
const NEARLY_ALL := 0.8


class StallLine:
	var name: String
	## Different people.
	var noticed: int
	var bought: int
	var takings: int
	var share: int


var visitors: int
## What all stalls took, and the market's share of it.
var takings: int
var share: int
var stalls: Array[StallLine] = []

# How people felt as they left. Everyone is in exactly one of these three.
## At least as cheerful as it takes to show a heart.
var happy := 0
var content := 0
## In a worse mood than they came in.
var disappointed := 0

# What happened to them. Someone can be in several of these, but once in each.
var sat_down := 0
var without_seat := 0
var bought_nothing := 0

## How many people to expect the next evening, and that in words.
var crowd_tomorrow: int
var word: String

## One plain remark that may help with the layout.
var observation: String

var _night: MarketNight
var _layout: MarketLayout


## Needs to know how big a crowd was expected, as luck adds or takes a few.
func _init(night: MarketNight, layout: MarketLayout, expected := WordOfMouth.USUAL) -> void:
	_night = night
	_layout = layout
	visitors = night.arrived
	takings = night.takings()
	share = night.market_share()
	for visitor in night.gone:
		# Moods are sums of small steps, so equal ones can differ by a hair.
		if visitor.mood >= CrowdTuning.HAPPY_FROM - 0.001:
			happy += 1
		elif visitor.mood < CrowdTuning.MOOD_START - 0.001:
			disappointed += 1
		else:
			content += 1
		sat_down += int(visitor.has_sat)
		without_seat += int(visitor.missed_seat)
		bought_nothing += int(not visitor.has_bought)
	crowd_tomorrow = WordOfMouth.crowd_after(expected, night.average_mood())
	word = WordOfMouth.tell(visitors, expected, crowd_tomorrow)
	_list_stalls()
	observation = _observe()
	_night = null
	_layout = null


# --- The stalls ---

func _list_stalls() -> void:
	if _night.tallies.size() <= MOST_LINES:
		for id in _night.tallies:
			_add_line(_name_of(id), [_night.tallies[id]])
	else:
		for type in Catalogue.all():
			var same: Array[StallTally] = []
			var standing := 0
			for id in _night.tallies:
				if _night.tallies[id].type == type:
					same.append(_night.tallies[id])
					standing += int(_layout.find(id) != null)
			if not same.is_empty():
				var removed := same.size() - standing
				var name := type.name + (" ×%d" % standing if standing > 0 else "")
				_add_line(name + (" (%d removed)" % removed if removed > 0 else ""), same)
	stalls.sort_custom(func(a: StallLine, b: StallLine) -> bool: return a.takings > b.takings)


func _add_line(name: String, tallies: Array[StallTally]) -> void:
	var line := StallLine.new()
	line.name = name
	line.noticed = StallTally.noticed_any(tallies)
	for tally in tallies:
		line.bought += tally.bought
		line.takings += tally.takings
		line.share += tally.share
	stalls.append(line)


func _name_of(id: int) -> String:
	var name := _night.tallies[id].type.name
	if _layout.find(id) == null:
		return name + " (removed)"
	var place := _place_among_same(id)
	return name if place == "" else "%s (%s from the gate)" % [name, place]


## For use within a sentence.
func _the(id: int) -> String:
	var called := _night.tallies[id].type.called
	var place := _place_among_same(id)
	return "the " + called if place == "" else "the %s %s from the gate" % [place, called]


## Tells stalls of one kind apart: "1st" for the nearest to the gate, and so
## on. "" if there is only one.
func _place_among_same(id: int) -> String:
	var here := _layout.find(id)
	var place := 1
	var same := 0
	for item in _layout.items():
		if item.type != here.type:
			continue
		same += 1
		var nearer := _from_gate(item) - _from_gate(here)
		if nearer < 0.0 or (nearer == 0.0 and item.id < id):
			place += 1
	if same == 1:
		return ""
	var ending := "th"
	if place % 100 < 11 or place % 100 > 13:
		ending = {1: "st", 2: "nd", 3: "rd"}.get(place % 10, "th")
	return str(place) + ending


static func _from_gate(item: PlacedItem) -> float:
	var gate := (Vector2(MarketLayout.GATE[0]) + Vector2(MarketLayout.GATE[-1])) / 2.0
	return gate.distance_to(_middle(item))


static func _middle(item: PlacedItem) -> Vector2:
	var cells := item.cells()
	return (Vector2(cells[0]) + Vector2(cells[-1])) / 2.0


# --- The observation ---

## The first of these that applies, from what spoils a night most to what is
## merely good to know.
func _observe() -> String:
	if _night.tallies.is_empty():
		return "There was nothing to buy. Place a stall, and people have a reason to stay."
	# A stall that came, went or moved during the night had less of a chance,
	# so its numbers say little about where it stands.
	var fair: Array[int] = []
	for id in _night.tallies:
		if _night.tallies[id].stood_all_night:
			fair.append(id)
	for remark: String in [_on_blocked(fair), _on_seats(), _on_unnoticed(fair), _on_queues(fair), _on_attention(fair)]:
		if remark != "":
			return remark
	return "%d of %d visitors bought something." % [visitors - bought_nothing, visitors]


func _on_blocked(fair: Array[int]) -> String:
	# What blocks it now may not have been there all night.
	if _night.rearranged:
		return ""
	var map := WalkMap.new(_layout)
	for id in fair:
		var open := func(cell: Vector2i) -> bool: return _layout.is_walkable(cell) and map.leads_out(cell)
		if not _layout.front_cells(id).any(open):
			return "Nobody could reach the front of %s. Turn it, or clear the way." % _the(id)
	return ""


func _on_seats() -> String:
	if without_seat < visitors * MANY_WITHOUT_SEAT:
		return ""
	return "%d people wanted to sit down and eat, but found no seat near the food." % without_seat


func _on_unnoticed(fair: Array[int]) -> String:
	var least := _least_noticed(fair)
	if least == 0:
		return ""
	var noticed := _night.tallies[least].noticed
	if noticed >= visitors * FEW_NOTICED:
		return ""
	var remark := ("Nobody noticed %s." % _the(least) if noticed == 0
			else "Few people noticed %s: %d of %d." % [_the(least), noticed, visitors])
	if not _night.rearranged and not _has_lantern_near(least):
		remark += " No lantern lights it."
	return remark


func _on_queues(fair: Array[int]) -> String:
	var worst := 0
	for id in fair:
		if worst == 0 or _night.tallies[id].gave_up > _night.tallies[worst].gave_up:
			worst = id
	if worst == 0 or _night.tallies[worst].gave_up < visitors * MANY_GAVE_UP:
		return ""
	return "The queue at %s was too long for some: they gave up %d times." % [_the(worst), _night.tallies[worst].gave_up]


func _on_attention(fair: Array[int]) -> String:
	if fair.is_empty():
		return ""
	var least := _least_noticed(fair)
	var most := least
	for id in fair:
		if _night.tallies[id].noticed > _night.tallies[most].noticed:
			most = id
	if most == least:
		return "%d of %d visitors noticed %s." % [_night.tallies[most].noticed, visitors, _the(most)]
	# "Fewest" would be wrong if a stall that isn't judged had fewer.
	if fair.size() != _night.tallies.size():
		return ""
	if _night.tallies[least].noticed >= visitors * NEARLY_ALL:
		return "Nearly everyone noticed your stalls. Fewest noticed %s: %d of %d." % [_the(least), _night.tallies[least].noticed, visitors]
	return "People noticed %s most (%d of %d), and %s least (%d)." % [
		_the(most), _night.tallies[most].noticed, visitors, _the(least), _night.tallies[least].noticed]


## The id of the stall that fewest people noticed, or 0 if there is none.
func _least_noticed(ids: Array[int]) -> int:
	var least := 0
	for id in ids:
		if least == 0 or _night.tallies[id].noticed < _night.tallies[least].noticed:
			least = id
	return least


func _has_lantern_near(id: int) -> bool:
	# The same cells that make a stall bright in MarketSenses.
	var cells := _layout.find(id).cells() + _layout.front_cells(id)
	for item in _layout.items():
		if item.type.kind == ItemType.Kind.LIGHT:
			for cell in cells:
				if _middle(item).distance_to(Vector2(cell)) < CrowdTuning.LANTERN_REACH:
					return true
	return false
