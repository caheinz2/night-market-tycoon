class_name Smoke
extends Node2D
## Puffs that rise from a stall at work. Belongs in its ItemView.

const EVERY := 0.5
const LASTS := 2.8
const RISES := 46.0
const DRIFTS := 9.0
## Puffs grow through these sizes as they rise.
const RADII: Array[int] = [3, 4, 5, 6]

## Where they come from, relative to the ItemView.
var from: Vector2
var color: Color
## Whether new puffs come. Those in the air drift off by themselves.
var is_on := false

static var _puffs: Array[Texture2D] = []
var _ages: Array[float] = []
# Each puff drifts a little its own way.
var _ways: Array[float] = []
var _until_next := 0.0
var _made := 0


func pass_time(seconds: float) -> void:
	if seconds == 0.0 or (not is_on and _ages.is_empty()):
		return
	for i in _ages.size():
		_ages[i] += seconds
	while not _ages.is_empty() and _ages[0] >= LASTS:
		_ages.pop_front()
		_ways.pop_front()
	_until_next -= seconds
	if is_on and _until_next <= 0.0:
		_until_next = EVERY
		_ages.append(0.0)
		_ways.append(sin(_made * 2.4))
		_made += 1
	queue_redraw()


## Takes away what is in the air, which would otherwise move along with the stall.
func clear() -> void:
	_ages.clear()
	_ways.clear()
	queue_redraw()


func count() -> int:
	return _ages.size()


func _draw() -> void:
	for i in _ages.size():
		var part := _ages[i] / LASTS
		var puff := _puff(mini(int(part * RADII.size()), RADII.size() - 1))
		var aside := (_ways[i] + sin(_ages[i] * 1.7 + _ways[i] * 3.0) * 0.4) * part * DRIFTS
		var at := (from + Vector2(aside, -part * RISES)).round() - puff.get_size() / 2.0
		var fade := minf(part * 6.0, 1.0) * (1.0 - part)
		draw_texture(puff, at.floor(), Color(color, color.a * fade))


static func _puff(index: int) -> Texture2D:
	if _puffs.is_empty():
		for radius in RADII:
			var image := Image.create_empty(radius * 2, radius * 2, false, Image.FORMAT_RGBA8)
			for y in radius * 2:
				for x in radius * 2:
					if Vector2(x + 0.5 - radius, y + 0.5 - radius).length() <= radius:
						image.set_pixel(x, y, Color.WHITE)
			_puffs.append(ImageTexture.create_from_image(image))
	return _puffs[index]
