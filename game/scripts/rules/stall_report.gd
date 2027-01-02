class_name StallReport
extends RefCounted
## How a stall's last evening went: the steps from coming to the market to buying
## there, where most people were lost, why, and what would help.

enum Step { CAME, NEAR, NOTICED, QUEUED, BOUGHT }
## Why most people were lost at the worst step.
enum Cause { OUT_OF_THE_WAY, TOO_DARK, FACES_AWAY, PASSED_BY, QUEUE, NO_ROOM, TOO_EARLY, TOO_CROWDED, NO_OTHERS, NO_APPETITE, CLOSING, CUT_OFF, BLOCKED }
## What a player could do. Each has been followed in replayed nights, in
## test_stall_report.gd, so add a test with every new one.
enum Advice { NONE, LANTERN, TURN, ANOTHER, LEAD_THERE, CLEAR, FARTHER, CALMER }

const STEP_NAMES: Array[String] = ["Came", "Near", "Noticed", "Queued", "Bought"]
## Advice must win at least this part of all visitors.
const CLEAR_GAIN := 0.1
## A lantern only draws enough people if this part of all visitors came within its reach.
const MANY_IN_REACH := 0.5
## A stall is only told to go farther from the gate if it is nearer than this, in cells. From
## there on, few other spots on the smallest lot sell more to those who come warm.
const NEAR_THE_GATE := 4.0
## A stall does well if this part of all visitors bought there.
const DOES_WELL := 0.4

## How many different people got as far as each Step.
var people: Array[int] = []
## The Step that most people didn't get to.
var worst: Step
var cause: Cause
var advice := Advice.NONE
## Whether the player has already changed what the advice is about.
var followed := false
## About how many more people could get past the step that the advice is about.
var gain := 0.0
## For Advice.TURN, how many presses of the button that takes. It skips ways that
## don't fit, and another way than the best one may make things worse.
var turns := 0

var _tally: StallTally
var _layout: MarketLayout
var _item: PlacedItem


## Null if the stall didn't stand where it is now for the whole evening, as its
## numbers would then be about another spot.
static func about(tally: StallTally, visitors: int, layout: MarketLayout, id: int) -> StallReport:
	if tally == null or not tally.stood_all_night or not tally.spot.is_same_place(StallSpot.of(layout, id)):
		return null
	return StallReport.new(tally, visitors, layout, id)


func _init(tally: StallTally, visitors: int, layout: MarketLayout, id: int) -> void:
	_tally = tally
	_layout = layout
	_item = layout.find(id)
	people = [visitors, tally.people_near(), tally.noticed, tally.people_queued(), tally.people_bought()]
	worst = Step.NEAR
	for step: Step in [Step.NOTICED, Step.QUEUED, Step.BOUGHT]:
		if lost_at(step) > lost_at(worst):
			worst = step
	_find_cause()
	followed = _is_followed()


## How many people got to the step before but not to this one.
func lost_at(step: Step) -> int:
	return people[step - 1] - people[step]


func did_well() -> bool:
	return cause == Cause.NO_APPETITE and advice == Advice.NONE and people[Step.BOUGHT] >= people[Step.CAME] * DOES_WELL


## One line, two in the panel at most, on what happened and what would help.
func line() -> String:
	if did_well():
		return "It did well. " + _for_want_of("Some")
	var said := _say_cause()
	if advice == Advice.NONE:
		return said
	return said + " " + ("You have changed that since." if followed else _say_advice())


func _say_cause() -> String:
	match cause:
		Cause.OUT_OF_THE_WAY:
			return "Many never came this way."
		Cause.TOO_DARK:
			return "It was too dark for many to notice."
		Cause.FACES_AWAY:
			return "It faced away from many people."
		Cause.PASSED_BY:
			return "Many passed without noticing it."
		Cause.QUEUE:
			return "The queue put many off."
		Cause.NO_ROOM:
			return "Many found no room to queue."
		Cause.TOO_EARLY:
			return "Many came too early to want it."
		Cause.TOO_CROWDED:
			return "It was too crowded for many to stop."
		Cause.NO_OTHERS:
			return "People only buy here once they have eaten or played."
		Cause.CLOSING:
			return "Many were still in the queue at closing."
		Cause.CUT_OFF:
			return "Its front was cut off for part of the evening."
		Cause.BLOCKED:
			return "Nobody could reach its front."
	return _for_want_of("Many")


func _for_want_of(who: String) -> String:
	match _tally.type.kind:
		ItemType.Kind.FOOD_STALL:
			return who + " had no appetite for it."
		ItemType.Kind.GAME_STALL:
			return who + " didn't fancy a game."
	return who + " didn't want anything."


func _say_advice() -> String:
	# Where most were lost for lack of appetite, this is about the others.
	var also := cause == Cause.NO_APPETITE
	match advice:
		Advice.LANTERN:
			if cause == Cause.OUT_OF_THE_WAY:
				return "A lantern beside it would draw them."
			return "With a lantern, more would notice it." if also else "A lantern beside it would help."
		Advice.TURN:
			var times: String = ["once", "twice", "three times"][turns - 1]
			return ("Turned %s, more would notice it." if also else "Turning it %s would help.") % times
		Advice.ANOTHER:
			return "Another %s would share it." % _tally.type.called
		Advice.LEAD_THERE:
			return "A path with lanterns would lead them to it."
		Advice.CLEAR:
			return "Keep %d cells clear in front." % CrowdTuning.ROOM_TO_QUEUE
		Advice.FARTHER:
			return "It belongs farther from the gate."
		Advice.CALMER:
			return "It belongs in a quieter spot."
	return ""


func _find_cause() -> void:
	if not _tally.could_be_reached:
		# What to do about it is in Builder.warning(), for as long as it is so.
		cause = Cause.BLOCKED
		return
	if _tally.was_cut_off:
		# Those it lost then would look as if they had no appetite.
		cause = Cause.CUT_OFF
		return
	if _tally.lacked_others():
		# Then no change to its spot would help.
		cause = Cause.NO_OTHERS
		return
	match worst:
		Step.NEAR:
			cause = Cause.OUT_OF_THE_WAY
			if _tally.people_in_reach() < people[Step.CAME] * MANY_IN_REACH:
				# Nobody would see a lantern out there.
				advice = Advice.LEAD_THERE
				gain = lost_at(Step.NEAR)
			elif _tally.spot.lanterns == 0 and _has_room_for_lantern():
				advice = Advice.LANTERN
				gain = lost_at(Step.NEAR)
		Step.NOTICED:
			_advise_on_noticing()
			cause = {Advice.LANTERN: Cause.TOO_DARK, Advice.TURN: Cause.FACES_AWAY}.get(advice, Cause.PASSED_BY)
			if advice == Advice.NONE and _tally.spot.lanterns == 0 and _has_room_for_lantern():
				# Being seen better isn't all it does: people also come to the light.
				advice = Advice.LANTERN
				gain = _tally.would_have_noticed(StallSpot.Change.LANTERN)
		Step.QUEUED:
			var put_off := _tally.people_put_off_by_queue()
			var early := _tally.people_too_early()
			var crowded := _tally.people_put_off_by_crowd()
			if crowded * 2 > lost_at(Step.QUEUED) and crowded >= maxf(put_off, _clear_gain()):
				cause = Cause.TOO_CROWDED
				advice = Advice.CALMER
				gain = crowded
			elif early * 2 > lost_at(Step.QUEUED) and early >= maxf(put_off, _clear_gain()):
				cause = Cause.TOO_EARLY
				if _is_near_the_gate():
					advice = Advice.FARTHER
					gain = early
			elif put_off * 2 > lost_at(Step.QUEUED) and put_off >= _clear_gain():
				_blame_queue(put_off)
			else:
				cause = Cause.NO_APPETITE
				_advise_on_noticing()
		Step.BOUGHT:
			if _tally.gave_up > 0 and _tally.gave_up >= _tally.went_home:
				_blame_queue(lost_at(Step.BOUGHT))
			else:
				cause = Cause.CLOSING


func _is_near_the_gate() -> bool:
	var gate := (Vector2(MarketLayout.GATE[0]) + Vector2(MarketLayout.GATE[-1])) / 2.0
	return gate.distance_to(_item.middle()) < NEAR_THE_GATE


func _blame_queue(put_off: int) -> void:
	gain = put_off
	if _tally.people_without_room() * 2 > _tally.people_put_off_by_queue():
		cause = Cause.NO_ROOM
		advice = Advice.CLEAR
		return
	cause = Cause.QUEUE
	if _has_room_for_another():
		advice = Advice.ANOTHER


func _clear_gain() -> float:
	return people[Step.CAME] * CLEAR_GAIN


func _advise_on_noticing() -> void:
	# More people to notice it would be of no use where most of them walk on.
	if _tally.people_put_off_by_crowd() * 2 > _tally.noticed:
		advice = Advice.CALMER
		gain = _tally.people_put_off_by_crowd()
		return
	if _tally.type.wanted_after > 0.0:
		if _is_near_the_gate() and _tally.people_too_early() >= _clear_gain():
			advice = Advice.FARTHER
			gain = _tally.people_too_early()
			return
		# Being noticed by more would mean by more who don't want it yet.
		if _tally.people_too_early() * 3 > _tally.noticed:
			return
	var lit := _tally.would_have_noticed(StallSpot.Change.LANTERN)
	if lit >= _clear_gain() and _has_room_for_lantern():
		advice = Advice.LANTERN
		gain = lit
	if _tally.type.calm_up_to > 0.0:
		# It would face those who passed behind it, and they may be too many for it.
		return
	var presses := 0
	for turn: int in [1, 2, 3]:
		presses += int(_layout.why_not(_item.type.id, _item.cell, _item.facing + turn, _item.id) == "")
		var turned := _tally.would_have_noticed(turn as StallSpot.Change)
		if turned >= _clear_gain() and turned > gain and _can_face(_item.facing + turn):
			advice = Advice.TURN
			gain = turned
			turns = presses


## Whether a lantern could stand beside or behind it.
func _has_room_for_lantern() -> bool:
	var front := _layout.front_cells(_item.id)
	for cell in _item.cells():
		for side in WalkMap.AROUND:
			if _layout.is_walkable(cell + side) and not cell + side in front and not cell + side in MarketLayout.GATE:
				return true
	# One put in the last free place since is advice that was followed.
	return StallSpot.of(_layout, _item.id).lanterns > _tally.spot.lanterns


func _has_room_for_another() -> bool:
	for y in _layout.size.y:
		for x in _layout.size.x:
			for facing: int in [Facing.DOWN_LEFT, Facing.DOWN_RIGHT]:
				if _layout.why_not(_item.type.id, Vector2i(x, y), facing) == "":
					return true
	return false


## Whether it fits that way round, and people could then get to its front.
func _can_face(facing: int) -> bool:
	var turned := ThingEffect.if_put(_layout, _item.type, _item.cell, facing, _item.id)
	return turned != null and turned.blocked == ThingEffect.Blocked.NO


func _is_followed() -> bool:
	var now := StallSpot.of(_layout, _item.id)
	var then := _tally.spot
	match advice:
		Advice.LANTERN:
			return now.brightness - then.brightness >= ThingEffect.CLEARLY_LIGHTER
		Advice.ANOTHER:
			return now.alike > then.alike
		Advice.LEAD_THERE:
			return now.lanterns > then.lanterns if then.paved else now.paved
		Advice.CLEAR:
			return not StallSpot.is_cramped(StallSpot.places_if_straight(_layout, _item))
	return false
