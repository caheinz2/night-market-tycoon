class_name MarketFile
extends RefCounted
## The file a market is kept in. Whatever goes wrong, a file that was there is
## never lost: a new one is finished before it takes the old one's place, and
## one that is no market is set aside under another name. One that can't even be
## opened may be fine, and stays where it is.

const PLAYERS_OWN := "user://market.json"
## Far more than the largest market takes.
const LARGEST := 1 << 20

var path: String
## In milliseconds. Another program, such as a virus scanner, may be looking at it.
var wait_to_open := 1000
## Whether the last text that should have been written is safely in the file.
var is_up_to_date := true
# Set when a file is in the way that can't be used and must not be ruined.
var _hands_off := false


func _init(p_path: String) -> void:
	path = p_path


## Where there is something to read, or "" if nothing was ever written.
func find() -> String:
	# The unfinished one only counts on its own. On Windows the old file goes just
	# before the new one gets its name, and a crash can come between the two.
	for candidate: String in [path, _unfinished()]:
		if FileAccess.file_exists(candidate):
			return candidate
	return ""


## The text in the file, or "" if that is no market for sure. Null if the file
## can't be opened: it may be perfectly good, so it is left alone from now on.
func read() -> Variant:
	var file := FileAccess.open(find(), FileAccess.READ)
	var give_up_at := Time.get_ticks_msec() + wait_to_open
	while file == null and Time.get_ticks_msec() < give_up_at:
		OS.delay_msec(50)
		file = FileAccess.open(find(), FileAccess.READ)
	if file == null:
		_hands_off = true
		is_up_to_date = false
		return null
	if file.get_length() > LARGEST:
		return ""
	var bytes := file.get_buffer(file.get_length())
	# The game writes plain ASCII. Anything else would fill the log with errors.
	for i in bytes.size():
		if bytes[i] == 0 or bytes[i] > 127:
			bytes[i] = 63
	return bytes.get_string_from_ascii()


## Returns false if it couldn't be written; the old file is then still there.
func write(text: String) -> bool:
	is_up_to_date = false
	if _hands_off:
		return false
	# If the swap failed halfway the last time, that is the only copy there is.
	if find() == _unfinished() and DirAccess.rename_absolute(_unfinished(), path) != OK:
		return false
	var file := FileAccess.open(_unfinished(), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	# A full disk isn't always reported, so see what arrived.
	if error != OK or FileAccess.get_file_as_string(_unfinished()) != text:
		# Left behind, half a file could be taken for the only copy.
		DirAccess.remove_absolute(_unfinished())
		return false
	is_up_to_date = DirAccess.rename_absolute(_unfinished(), path) == OK
	return is_up_to_date


## Gives the file that was found another name, and returns that; or "" if it
## won't be renamed. Then nothing is written from now on, as that would ruin it.
func set_aside() -> String:
	var number := 1
	var aside := ""
	while aside == "" or FileAccess.file_exists(aside):
		aside = "%s.unreadable-%d.%s" % [path.get_basename(), number, path.get_extension()]
		number += 1
	if DirAccess.rename_absolute(find(), aside) != OK:
		_hands_off = true
		is_up_to_date = false
		return ""
	return aside


func _unfinished() -> String:
	return path + ".new"
