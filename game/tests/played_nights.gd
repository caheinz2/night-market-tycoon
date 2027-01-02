extends RefCounted
## Whole nights without changes, each played only once in a process, however many
## tests look at it afterwards. Nobody may change one.
##
## Tests that share nights should name the same group in SHARES in their files, so
## that one process runs them all: see run.gd.

## Off for tools/replay-nights.sh, which plays hundreds and none of them twice.
static var keeps := false
static var _played: Dictionary[String, MarketNight] = {}


static func play(layout: MarketLayout, random_seed: int, extra := 0) -> MarketNight:
	# The ids and the order count too: tallies are kept by id.
	var key := "%s %d %d" % [layout.to_dict(), random_seed, extra]
	if _played.has(key):
		return _played[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var night := MarketNight.new(layout.copy(), rng, extra)
	night.play_out()
	if keeps:
		_played[key] = night
	return night
