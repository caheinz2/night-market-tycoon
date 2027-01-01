extends RefCounted
## Real time in, steps of the night out.

const FRAME := 1.0 / 60.0

var _steps := 0


func _open(layout := MarketLayout.new()) -> NightRun:
	var night_run := NightRun.new(layout)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	night_run.open(rng)
	_steps = 0
	night_run.stepped.connect(func(_night: MarketNight) -> void: _steps += 1)
	return night_run


func _pass_time(night_run: NightRun, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		night_run.advance(FRAME)


func test_faster_speeds_take_more_steps() -> String:
	for speed in NightRun.SPEEDS:
		var night_run := _open()
		night_run.set_speed(speed)
		_pass_time(night_run, 10.0)
		var expected := 10.0 * speed
		if absf(night_run.night.time() - expected) > CrowdTuning.STEP + 0.001:
			return "at %d×, ten seconds came to %.1f" % [speed, night_run.night.time()]
		if night_run.between_steps() < 0.0 or night_run.between_steps() > 1.0:
			return "between steps: %f" % night_run.between_steps()
	return ""


func test_a_pause_stops_the_night_and_a_speed_resumes_it() -> String:
	var night_run := _open()
	night_run.toggle_pause()
	_pass_time(night_run, 5.0)
	if _steps != 0:
		return "time passed during a pause"
	night_run.set_speed(2)
	_pass_time(night_run, 5.0)
	return "" if _steps > 0 else "choosing a speed didn't resume"


func test_a_hitch_does_not_make_the_night_jump() -> String:
	var night_run := _open()
	night_run.set_speed(4)
	night_run.advance(10.0)
	return "" if _steps <= 5 else "%d steps in one frame" % _steps


func test_the_night_ends_and_can_be_opened_again() -> String:
	var night_run := _open()
	if night_run.left() != 1.0 or night_run.clock() != "18:00":
		return "it opened at %s" % night_run.clock()
	var first := night_run.night
	night_run.open(RandomNumberGenerator.new())
	if night_run.night != first:
		return "opening twice started over"
	night_run.set_speed(4)
	_pass_time(night_run, 180.0 / 4)
	if night_run.is_running() and (night_run.left() > 0.01 or night_run.clock() != "21:00"):
		return "after closing time the clock says %s" % night_run.clock()
	_pass_time(night_run, 2.0)
	if night_run.is_running() and (night_run.left() != 0.0 or night_run.clock() != "21:08"):
		return "eight seconds after closing the clock says %s" % night_run.clock()
	_pass_time(night_run, 60.0)
	if night_run.is_running() or not first.is_over():
		return "it never ended"
	night_run.toggle_pause()
	if night_run.paused:
		return "paused without a night"
	night_run.open(RandomNumberGenerator.new())
	return "" if night_run.is_running() and night_run.speed == 1 else "it didn't open again at normal speed"
