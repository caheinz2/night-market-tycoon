extends RefCounted
## How one evening decides how many people come to the next.

const USUAL := WordOfMouth.USUAL
const MOST := CrowdTuning.MOST_VISITORS


func test_bad_evenings_never_fall_below_the_usual_crowd() -> String:
	var crowd := USUAL
	for mood: float in [0.5, 0.0, 0.3, 0.6, 0.0]:
		crowd = WordOfMouth.crowd_after(crowd, mood)
		if crowd != USUAL:
			return "%d after a mood of %.1f" % [crowd, mood]
	crowd = MOST
	for i in 20:
		var next := WordOfMouth.crowd_after(crowd, 0.0)
		if next < USUAL or next > crowd or (next == crowd and crowd != USUAL):
			return "%d came after %d" % [next, crowd]
		crowd = next
	return "" if crowd == USUAL else "it ends at %d" % crowd


func test_happy_evenings_build_up_to_the_limit() -> String:
	var crowd := USUAL
	var evenings := 0
	while crowd < MOST and evenings < 50:
		var next := WordOfMouth.crowd_after(crowd, 1.0)
		if next <= crowd or next > crowd + CrowdTuning.MOST_CHANGE:
			return "%d came after %d" % [next, crowd]
		crowd = next
		evenings += 1
	if evenings < 4:
		return "it took only %d evenings" % evenings
	return "" if WordOfMouth.crowd_after(crowd, 1.0) == MOST else "it went past the limit"


func test_a_crowd_that_is_harder_to_please_settles() -> String:
	# About what replayed nights show for a good street.
	var crowd := USUAL
	var before := 0
	for i in 12:
		before = crowd
		crowd = WordOfMouth.crowd_after(crowd, 0.83 - (crowd - USUAL) * 0.0033)
		if crowd < before:
			return "it swung back from %d to %d" % [before, crowd]
	return "" if crowd == before and crowd > USUAL + 20 and crowd < MOST else "%d, then %d" % [before, crowd]


func test_the_line_fits_what_the_player_saw() -> String:
	# How many came, how many were expected, and how many are tomorrow.
	var lines := {
		[62, 60, 71]: "Word gets around: about 70 people will come tomorrow.",
		[88, 90, 81]: "Word is not so good: about 80 people will come tomorrow.",
		[57, 60, 61]: "About 60 people will come tomorrow, as usual.",
		[90, 90, 91]: "About 90 people will come tomorrow.",
		# Luck went the other way, so more or fewer would sound wrong.
		[91, 86, 90]: "About 90 people will come tomorrow.",
		[89, 93, 92]: "About 90 people will come tomorrow.",
		[97, 92, 90]: "About 90 people will come tomorrow.",
	}
	for crowds: Array in lines:
		var line := WordOfMouth.tell(crowds[0], crowds[1], crowds[2])
		if line != lines[crowds]:
			return "%s: '%s'" % [crowds, line]
	return ""
