class_name WordOfMouth
extends RefCounted
## How one evening decides how many people come to the next.

const USUAL := CrowdTuning.VISITORS


## The crowd to expect tomorrow, given the one expected tonight and how people
## felt on average as they left. A bigger crowd is harder to please, so a
## market that stays as it is settles where people are just pleased enough.
## `most` depends on the lot: see Land.most_visitors.
static func crowd_after(tonight: int, mood: float, most := CrowdTuning.MOST_VISITORS) -> int:
	var change := (mood - CrowdTuning.MOOD_SPREADS_WORD) * CrowdTuning.WORD_PER_MOOD
	change = clampf(change, -CrowdTuning.MOST_CHANGE, CrowdTuning.MOST_CHANGE)
	return clampi(tonight + roundi(change), USUAL, most)


## In one line, without promising more than is known: a few people more or
## fewer than expected come each evening. The player only sees how many came
## tonight, so the line mustn't contradict that either.
static func tell(came: int, tonight: int, tomorrow: int) -> String:
	var told := _roughly(tomorrow)
	if told > _roughly(tonight) and told > came:
		return "Word gets around: about %d people will come tomorrow." % told
	if told < _roughly(tonight) and told < came:
		return "Word is not so good: about %d people will come tomorrow." % told
	return "About %d people will come tomorrow%s." % [told, ", as usual" if told == _roughly(USUAL) else ""]


static func _roughly(people: int) -> int:
	return roundi(people / 5.0) * 5
