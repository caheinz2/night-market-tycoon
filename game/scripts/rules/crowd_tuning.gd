class_name CrowdTuning
extends RefCounted
## Every number that shapes how a crowd behaves. Times are in seconds,
## distances in cells, and light, smell, needs and mood run from 0 to 1.

# The night
const STEP := 0.2
const OPEN_FOR := 180.0
const VISITORS := 60
const VISITORS_SPREAD := 5
## Nobody arrives after this: there would be no time to look around.
const LAST_ARRIVAL := 160.0
## When people start for home as the evening ends, each at a moment of their
## own: [earliest, latest].
const HEAD_HOME: Array[float] = [165.0, 195.0]
## After closing, people far from the gate start early enough to be gone by
## about then, unless the way out is a very long one.
const GONE_BY := 205.0
## Nobody starts for home because it is late this soon after coming.
const LOOK_AROUND_FIRST := 20.0
## How many come at any time rather than around the busy middle.
const ARRIVE_ANY_TIME := 0.2

# Light and smell
const LANTERN_LIGHT := 0.7
const LANTERN_REACH := 4.0
const STALL_LIGHT := 0.45
const STALL_REACH := 2.0
const SMELL := 0.2
const SMELL_REACH := 6.0

# Noticing a stall. The better lit it is, the farther off it can be seen.
const LOOK_EVERY := 1.0
## The chance that one look catches a stall right in front, in full light.
const LOOK_CATCHES := 0.2
const SIGHT_DARK := 4.0
const SIGHT_LIT := 8.0
## How well a stall shows from beside or behind, compared with straight ahead.
const SIGHT_FROM_BEHIND := 0.1

# Who the visitors are: [least, most]
const HUNGER: Array[float] = [0.4, 1.0]
const FUN: Array[float] = [0.3, 1.0]
## For something to take home.
const FANCY: Array[float] = [0.3, 1.0]
## How warm people get, and so how much they want to cool off.
const HEAT: Array[float] = [0.4, 1.0]
const TASTE: Array[float] = [0.6, 1.4]
const PATIENCE: Array[float] = [0.5, 1.5]
const SPEED: Array[float] = [1.1, 1.6]
const STAY: Array[float] = [50.0, 90.0]

# Strolling
const STROLL_REACH := 6
const STROLL_CHOICES := 24
## For a full glow; a cell beside a lantern has 0.75. Only the stronger of this
## and PULL_PATH counts. That is always the path up to about 2.6, and above it
## lanterns also pull people along the paths.
const PULL_LIGHT := 2.5
const PULL_SMELL := 0.8
const PULL_PATH := 2.0
const PULL_CHANCE := 0.5
## Where someone has just been loses its pull.
const BEEN_THERE := 1.3
const BEEN_THERE_REACH := 2.5
const PLACES_REMEMBERED := 4
const PAUSE: Array[float] = [0.3, 1.5]
## How much longer they stand still in a full glow. Beside a lantern, where the
## glow is 0.75, that makes four times as long.
const LINGER_IN_LIGHT := 4.0
## Someone of average patience goes home after this long without anything new.
const BORED_AFTER := 35.0
## How much farther a cell without a path feels.
const OFF_PATH := 1.4
## The same on a stroll, when people have no reason to cut across.
const STROLL_OFF_PATH := 5.0

# Choosing a stall, and queueing
const WORTH_IT := 0.3
const QUEUE_DISLIKE := 0.08
const WALK_DISLIKE := 0.015
## How long they ignore a stall that wasn't worth it.
const PUT_OFF_FOR := 15.0
## The same for one that they passed before they were warm enough to want anything there.
const THINKS_AGAIN_AFTER := 90.0
const QUEUE_PATIENCE := 22.0
const QUEUE_SPACING := 0.5
const QUEUE_CELLS := 6
## A stall whose queue needs room in front loses customers if fewer can stand in
## it than this. More than this hardly helps.
const ROOM_TO_QUEUE := 2
## Who is this near to the front of a stall is around it, for people who want calm.
const AROUND_STALL := 3.0
const SERVE_FOOD := 3.0
## Games and goods. A stall can have a time of its own, in the Catalogue.
const SERVE_GAME := 4.0

# After buying
const NEED_MET := 0.55
const EAT_FOR := 12.0
const WANTS_SEAT := 0.75
## Half of those who want a seat find a walk this long worth it. It falls off
## slowly at first, and never quite to nothing.
const SEAT_HALF_WALK := 6.0
const SEATS_PER_BENCH := 2
const STAY_LONGER := 10.0
## Someone of average patience wants a rest after this long on their feet.
const TIRED_AFTER := 30.0
const REST_FOR := 8.0
## Only a bench this near tempts them: a rest isn't worth a detour.
const REST_WALK := 4.0

# Decorations. What each kind does is in the Catalogue.
## From what part of the distance that chimes can be heard someone follows them.
const KEEN_EARS: Array[float] = [0.4, 1.0]
## Chimes this near to some that they have followed are nothing new to them.
const CHIMES_BLEND := 6.0
## How long people stop to look at what cheers them up.
const STOP_TO_LOOK := 1.5
## Nobody has eyes for flowers this soon after coming, or a pot at the gate would do for all.
const EYES_FOR_FLOWERS_AFTER := 20.0
## How long they stay to listen where the chimes hang.
const LISTEN_FOR := 8.0
const COOL_OFF_FOR := 3.0

# Mood
const MOOD_START := 0.6
const MOOD_BOUGHT := 0.15
const MOOD_SAT := 0.1
## Less than a seat for a meal, or benches alone would make a good market.
const MOOD_RESTED := 0.03
const MOOD_NO_SEAT := -0.1
const MOOD_GAVE_UP := -0.15
const MOOD_TURNED_AWAY := -0.05
const MOOD_NOTHING_BOUGHT := -0.15
## Per second in a queue, once it takes longer than WAIT_FREELY.
const MOOD_WAITING := -0.01
const WAIT_FREELY := 6.0
const HAPPY_FROM := 0.8

# Word of mouth, from one evening to the next
## The most people to expect on the smallest lot. A few more can come, as on any evening.
const MOST_VISITORS := 120
## How many more for each cell of land bought: see Land.most_visitors.
const VISITORS_PER_NEW_CELL := 0.5
## The average mood that keeps the crowd as it is.
const MOOD_SPREADS_WORD := 0.72
## How many more people come for each whole point of mood above that, and how
## many fewer below it.
const WORD_PER_MOOD := 200.0
const MOST_CHANGE := 15.0
