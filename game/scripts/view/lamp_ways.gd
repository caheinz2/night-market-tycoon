class_name LampWays
extends RefCounted
## Where the light on each spot of the lot comes from: the average of the ways to the lamps
## that reach it, the near and strong ones counting for more. Only for looks. How much
## light there is, MarketSenses says.
##
## One way for all lamps together costs the same however many there are, and it turns
## smoothly when something moves. Between two lanterns it points up and gets short.

## In cells above the ground. Lower than they hang, so that they light sides well.
const LAMP_HEIGHT := 0.9
## A stall's lamps hang over its front edge.
const STALL_AHEAD := 0.6
## Cells that a lamp gives a way beyond its reach. The light ends there anyway, but the
## way to it shouldn't waver on the last bit.
const BEYOND := 1.5


class Lamp:
	var id: int
	var at: Vector2
	var reach: float
	var strength: float


	func weight(distance: float) -> float:
		var near := maxf(0.0, 1.0 - distance / (reach + BEYOND))
		return strength * near * near


var lamps: Array[Lamp] = []


func _init(layout: MarketLayout) -> void:
	for item in layout.items():
		var reach := MarketSenses.light_reach(item.type)
		if reach > 0.0:
			var lamp := Lamp.new()
			lamp.id = item.id
			lamp.at = item.middle()
			if item.type.is_stall():
				lamp.at += Vector2(Facing.ahead(item.facing)) * STALL_AHEAD
			lamp.reach = reach
			lamp.strength = CrowdTuning.STALL_LIGHT if item.type.is_stall() else CrowdTuning.LANTERN_LIGHT
			lamps.append(lamp)


## Along x and y of the lot and up, at most 1 long. `but` is the id of a lamp to leave out.
func at(spot: Vector2, but := 0) -> Vector3:
	var total := Vector3.ZERO
	var weights := 0.0
	for lamp in lamps:
		if lamp.id != but:
			var weight := lamp.weight(lamp.at.distance_to(spot))
			total += _way(lamp, spot) * weight
			weights += weight
	return total / weights if weights > 0.0 else Vector3.ZERO


## The same for every cell of an area, in rows.
func over(area: Rect2i) -> PackedVector3Array:
	var totals := PackedVector3Array()
	var weights := PackedFloat32Array()
	totals.resize(area.get_area())
	weights.resize(area.get_area())
	for lamp in lamps:
		var reach := lamp.reach + BEYOND
		for y in range(maxi(area.position.y, ceili(lamp.at.y - reach)), mini(area.end.y, floori(lamp.at.y + reach) + 1)):
			for x in range(maxi(area.position.x, ceili(lamp.at.x - reach)), mini(area.end.x, floori(lamp.at.x + reach) + 1)):
				var spot := Vector2(x, y)
				var weight := lamp.weight(lamp.at.distance_to(spot))
				var i := (y - area.position.y) * area.size.x + x - area.position.x
				totals[i] += _way(lamp, spot) * weight
				weights[i] += weight
	for i in totals.size():
		if weights[i] > 0.0:
			totals[i] /= weights[i]
	return totals


func _way(lamp: Lamp, spot: Vector2) -> Vector3:
	return Vector3(lamp.at.x - spot.x, lamp.at.y - spot.y, LAMP_HEIGHT).normalized()
