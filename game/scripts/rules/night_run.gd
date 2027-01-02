class_name NightRun
extends RefCounted
## Runs a MarketNight in real time: steps it at the chosen speed, or not at
## all while paused. Without a night, the player is arranging.

## After every step of the night, including the last.
signal stepped(night: MarketNight)
## Once the last visitor has left, when there is no night any more.
signal ended(night: MarketNight)

const SPEEDS: Array[int] = [1, 2, 4]
## After a hitch the night falls behind rather than rushing to catch up.
const LONGEST_FRAME := 0.25
const OPENS_AT := 18 * 60
const CLOSES_AT := 21 * 60

var layout: MarketLayout
## The night going on, or null.
var night: MarketNight
var paused := false
var speed := 1

# Night time that has passed but isn't a whole step yet.
var _owed := 0.0


func _init(p_layout: MarketLayout) -> void:
	layout = p_layout


func is_running() -> bool:
	return night != null


## The extra people come on top of the usual crowd.
func open(rng: RandomNumberGenerator, extra := 0) -> void:
	if is_running():
		return
	night = MarketNight.new(layout, rng, extra)
	paused = false
	speed = 1
	_owed = 0.0


func toggle_pause() -> void:
	paused = is_running() and not paused


## Choosing a speed also ends a pause: it says the night should go on.
func set_speed(times: int) -> void:
	if is_running():
		speed = times
		paused = false


## Lets real time pass. Returns how much night time that was.
func advance(delta: float) -> float:
	if paused:
		return 0.0
	var passed := minf(delta, LONGEST_FRAME) * speed
	if not is_running():
		return passed
	_owed += passed
	while is_running() and _owed >= CrowdTuning.STEP:
		_owed -= CrowdTuning.STEP
		night.step()
		night.prepare_reports()
		stepped.emit(night)
		if night.is_over():
			var over := night
			night = null
			speed = 1
			_owed = 0.0
			ended.emit(over)
	return passed


## How far it is from the last step to the next, from 0 to 1.
func between_steps() -> float:
	return _owed / CrowdTuning.STEP


## The part of the evening that is left, from 1 to 0.
func left() -> float:
	return clampf(1.0 - night.time() / CrowdTuning.OPEN_FOR, 0.0, 1.0) if is_running() else 1.0


## The time on the market's clock, such as "19:24". It runs on after closing,
## until the last people are gone.
func clock() -> String:
	var passed := night.time() / CrowdTuning.OPEN_FOR if is_running() else 0.0
	var minutes := int(lerpf(OPENS_AT, CLOSES_AT, passed) + 0.001)
	@warning_ignore("integer_division")
	return "%d:%02d" % [minutes / 60, minutes % 60]
