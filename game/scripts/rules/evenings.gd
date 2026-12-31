class_name Evenings
extends RefCounted
## One evening after another: arrange, open, read the summary, go on. Collects
## the market's share while a night is running.

var purse: Purse
var night_run: NightRun
## Which evening it is, from 1.
var number := 1
## How the night went, until the player goes on to the next evening; else null.
var summary: NightSummary

var _market_seed: int
# How much of the share in the night so far is already in the purse.
var _collected := 0


## The same market seed brings the same crowds, evening by evening.
func _init(p_purse: Purse, p_night_run: NightRun, market_seed: int) -> void:
	purse = p_purse
	night_run = p_night_run
	_market_seed = market_seed
	night_run.stepped.connect(_collect)
	night_run.ended.connect(_sum_up)


func is_arranging() -> bool:
	return summary == null and not night_run.is_running()


func seed_tonight() -> int:
	return hash([_market_seed, number])


## Opens the market, unless it is open or there is still a summary to read.
func open() -> void:
	if not is_arranging():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_tonight()
	night_run.open(rng)


## Leaves the summary behind. The layout and the money stay as they are.
func go_on() -> void:
	if summary != null:
		summary = null
		number += 1


func _collect(night: MarketNight) -> void:
	var share := night.market_share()
	var due := share - _collected
	_collected = share
	purse.add(due)


func _sum_up(night: MarketNight) -> void:
	_collected = 0
	summary = NightSummary.new(night, night_run.layout)
