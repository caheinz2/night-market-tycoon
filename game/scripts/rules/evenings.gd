class_name Evenings
extends RefCounted
## One evening after another: arrange, open, read the summary, go on. Collects
## the market's share while a night is running.

## Just before the market opens, while everything is still as it was arranged.
signal opening

var purse: Purse
var night_run: NightRun
## Which evening it is, from 1.
var number := 1
## How many people to expect this evening, give or take a few. While there is
## a summary, that is still the evening it is about.
var crowd := WordOfMouth.USUAL
## How the night went, until the player goes on to the next evening; else null.
var summary: NightSummary
## The same market seed brings the same usual people, evening by evening. How
## many come on top of them depends on the evenings before.
var market_seed: int
## The last evening that is over, for report_on(). Not saved, so there is none
## after loading a market either.
var last_night: MarketNight

# How much of the share in the night so far is already in the purse.
var _collected := 0


func _init(p_purse: Purse, p_night_run: NightRun, p_market_seed: int) -> void:
	purse = p_purse
	night_run = p_night_run
	market_seed = p_market_seed
	night_run.stepped.connect(_collect)
	night_run.ended.connect(_sum_up)


func is_arranging() -> bool:
	return summary == null and not night_run.is_running()


func seed_tonight() -> int:
	return hash([market_seed, number])


## Those who come on top of the usual crowd.
func extra_people() -> int:
	return crowd - WordOfMouth.USUAL


## Opens the market, unless it is open or there is still a summary to read.
func open() -> void:
	if not is_arranging():
		return
	opening.emit()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_tonight()
	night_run.open(rng, extra_people())


## Leaves the summary behind. The layout and the money stay as they are.
func go_on() -> void:
	if summary != null:
		crowd = summary.crowd_tomorrow
		summary = null
		number += 1


## Goes to the start of an evening of some market, which may be another one.
func carry_on(p_number: int, p_crowd: int, p_market_seed: int) -> void:
	if is_arranging():
		last_night = null
		number = p_number
		crowd = p_crowd
		market_seed = p_market_seed


## Whether there is an evening to report on, and the time to read about it.
func has_reports() -> bool:
	return last_night != null and is_arranging()


## How a stall's last evening went, or null if it hasn't stood where it is now
## for a whole one.
func report_on(id: int) -> StallReport:
	return StallReport.about(last_night.tallies.get(id), last_night.arrived, night_run.layout, id) if has_reports() else null


func _collect(night: MarketNight) -> void:
	var share := night.market_share()
	var due := share - _collected
	_collected = share
	purse.add(due)


func _sum_up(night: MarketNight) -> void:
	_collected = 0
	last_night = night
	summary = NightSummary.new(night, night_run.layout, crowd)
