class_name ArtPlaces
extends RefCounted
## Made by tools/art/paint.py: don't change it here.

## Where the top left of each picture goes, in units from the middle of the thing's first cell.
const FULL: Dictionary[String, Vector2] = {
	"bench-0": Vector2(-27, -39),
	"bench-1": Vector2(-27, -39),
	"bench-2": Vector2(-27, -30),
	"bench-3": Vector2(-27, -30),
	"lantern": Vector2(-17, -68),
	"fence-0": Vector2(-5, -18),
	"fence-1": Vector2(-31, -18),
	"yakitori-0": Vector2(-66, -85),
	"yakitori-1": Vector2(-30, -85),
	"yakitori-2": Vector2(-62, -71),
	"yakitori-3": Vector2(-34, -71),
	"ramen-0": Vector2(-67, -94),
	"ramen-1": Vector2(-30, -87),
	"ramen-2": Vector2(-62, -83),
	"ramen-3": Vector2(-35, -83),
	"goldfish-0": Vector2(-66, -76),
	"goldfish-1": Vector2(-33, -76),
	"goldfish-2": Vector2(-65, -61),
	"goldfish-3": Vector2(-34, -61),
	"gate-0": Vector2(-62, -90),
}
const SMALL: Dictionary[String, Vector2] = {
	"bench-0": Vector2(-26, -39),
	"bench-1": Vector2(-27, -39),
	"bench-2": Vector2(-27, -30),
	"bench-3": Vector2(-27, -30),
	"lantern": Vector2(-16, -67),
	"fence-0": Vector2(-5, -17),
	"fence-1": Vector2(-30, -17),
	"yakitori-0": Vector2(-65, -85),
	"yakitori-1": Vector2(-30, -85),
	"yakitori-2": Vector2(-62, -71),
	"yakitori-3": Vector2(-34, -71),
	"ramen-0": Vector2(-66, -94),
	"ramen-1": Vector2(-30, -87),
	"ramen-2": Vector2(-62, -83),
	"ramen-3": Vector2(-35, -83),
	"goldfish-0": Vector2(-65, -76),
	"goldfish-1": Vector2(-33, -76),
	"goldfish-2": Vector2(-65, -61),
	"goldfish-3": Vector2(-34, -61),
	"gate-0": Vector2(-61, -90),
}
## Where smoke leaves it, counted in the same way.
const VENTS: Dictionary[String, Vector2] = {
	"yakitori-0": Vector2(-19, -36),
	"yakitori-1": Vector2(-5, -48),
	"yakitori-2": Vector2(-13, -56),
	"yakitori-3": Vector2(37, -44),
	"ramen-0": Vector2(-8, -92),
	"ramen-1": Vector2(46, -73),
	"ramen-2": Vector2(-24, -62),
	"ramen-3": Vector2(-14, -81),
}
