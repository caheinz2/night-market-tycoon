class_name WordOfMouth
extends RefCounted
## How one evening decides how many people come to the next.

const USUAL := CrowdTuning.VISITORS


## The crowd to expect tomorrow, given the one expected tonight and how people
## felt on average as they left. A bigger crowd is harder to please, so a
## market that stays as it is settles where people are just pleased enough.
static func crowd_after(tonight: int, mood: float) -> int:
	var change := (mood - CrowdTuning.MOOD_SPREADS_WORD) * CrowdTuning.WORD_PER_MOOD
	change = clampf(change, -CrowdTuning.MOST_CHANGE, CrowdTuning.MOST_CHANGE)
	return clampi(tonight + roundi(change), USUAL, CrowdTuning.MOST_VISITORS)


## In one line, without promising more than is known: a few people more or
## fewer than expected come each evening.
static func tell(tonight: int, tomorrow: int) -> String:
	var people := "about %d people will come tomorrow" % _roughly(tomorrow)
	if _roughly(tomorrow) > _roughly(tonight):
		return "Word gets around: %s." % people
	if _roughly(tomorrow) < _roughly(tonight):
		return "Word is not so good: %s." % people
	return "A" + people.substr(1) + (", as usual." if _roughly(tomorrow) == _roughly(USUAL) else ", like tonight.")


static func _roughly(people: int) -> int:
	return roundi(people / 5.0) * 5
