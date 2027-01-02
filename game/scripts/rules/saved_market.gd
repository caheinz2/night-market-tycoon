class_name SavedMarket
extends RefCounted
## All that is kept of a market from one sitting to the next, as it stands
## between two evenings. The same market opens to the same people.

## Goes up whenever an older game would misread or lose something a newer one
## writes, so also with every new key and every new thing in the Catalogue. A file
## with a lower version is still read: give what it lacks a default.
const VERSION := 2
## JSON only has floating point numbers, which are exact up to here.
const LARGEST := 1 << 53

enum Problem { NONE, DAMAGED, NEWER }

var layout: MarketLayout
var money := Purse.TO_BEGIN_WITH
## Which evening comes next, from 1.
var number := 1
## How many people to expect then.
var crowd := WordOfMouth.USUAL
var market_seed: int
## Why there is nothing in here, if it was read from a text.
var problem := Problem.NONE


## A market nobody has touched yet.
func _init(size: Vector2i, p_market_seed := 0) -> void:
	layout = MarketLayout.new(size)
	market_seed = p_market_seed


func to_text() -> String:
	return JSON.stringify({
		"version": VERSION,
		"evening": number,
		"money": money,
		"crowd": crowd,
		"seed": market_seed,
		"layout": layout.to_dict(),
	}, "\t")


## What to_text() wrote, for a lot of this size. The text may be anything at
## all: if it isn't a market, the result has a problem and is otherwise new.
static func from_text(text: String, size: Vector2i) -> SavedMarket:
	var saved := SavedMarket.new(size)
	saved.problem = Problem.DAMAGED
	# Unlike JSON.parse_string, this doesn't report an error to the log.
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return saved
	var data: Dictionary = json.data
	if not is_whole(data.get("version"), 1):
		return saved
	if data.version > VERSION:
		saved.problem = Problem.NEWER
		return saved
	if not (is_whole(data.get("evening"), 1) and is_whole(data.get("money"), 0)
			and is_whole(data.get("crowd"), 0) and is_whole(data.get("seed"), -LARGEST)
			and data.get("layout") is Dictionary):
		return saved
	var layout := MarketLayout.from_dict(data.layout)
	if layout == null or layout.size != size:
		return saved
	saved.layout = layout
	saved.number = int(data.evening)
	saved.money = int(data.money)
	# The limits may have been tuned since.
	saved.crowd = clampi(int(data.crowd), WordOfMouth.USUAL, CrowdTuning.MOST_VISITORS)
	saved.market_seed = int(data.seed)
	saved.problem = Problem.NONE
	return saved


## Whether something read from JSON is a whole number, and at least this much.
static func is_whole(value: Variant, least: int) -> bool:
	return (value is float or value is int) and value >= least and value <= LARGEST and value == floorf(value)
