class_name MarketFile
extends RefCounted
## The file a market is kept in. Whatever goes wrong, a file that was there is
## never lost: a new one is finished before it takes the old one's place, and
## one that is no market is set aside under another name. One that can't even be
## opened may be fine, and stays where it is.
##
## Beside it is a copy from an evening earlier, as a power cut can ruin what was
## written just before it. The copy is never written: it is the old file under
## another name, so it has been on the disk for as long as that evening took.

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


## Where the newest market is, or "" if there is none.
func find() -> String:
	# The unfinished one only counts on its own. On Windows the old file goes just
	# before the new one gets its name, and a crash can come between the two.
	for candidate: String in [path, _unfinished()]:
		if FileAccess.file_exists(candidate):
			return candidate
	return ""


## The older copy, whether there is one or not.
func copy_path() -> String:
	return path.get_basename() + ".older." + path.get_extension()


func has_copy() -> bool:
	return FileAccess.file_exists(copy_path())


## The text in one of the files, or "" if that is no market for sure. Null if it
## can't be opened: it may be perfectly good, so see leave_alone().
func read(from: String, wait := wait_to_open) -> Variant:
	var file := FileAccess.open(from, FileAccess.READ)
	var give_up_at := Time.get_ticks_msec() + wait
	while file == null and Time.get_ticks_msec() < give_up_at:
		OS.delay_msec(50)
		file = FileAccess.open(from, FileAccess.READ)
	if file == null:
		return null
	if file.get_length() > LARGEST:
		return ""
	var bytes := file.get_buffer(file.get_length())
	# The game writes plain ASCII. Anything else would fill the log with errors.
	for i in bytes.size():
		if bytes[i] == 0 or bytes[i] > 127:
			bytes[i] = 63
	return bytes.get_string_from_ascii()


## Changes nothing on the disk from now on.
func leave_alone() -> void:
	_hands_off = true
	is_up_to_date = false


## Returns false if it couldn't be written; the old file is then still there. If
## the old one `becomes_copy`, it replaces the copy there was. Should that fail,
## the market is still saved.
func write(text: String, becomes_copy := false) -> bool:
	is_up_to_date = false
	if _hands_off:
		return false
	# If the swap failed halfway the last time, that is the only new one there is.
	if find() == _unfinished() and not _rename(_unfinished(), path):
		return false
	if not _put(text, _unfinished()):
		# Left behind, half a file could be taken for the newest.
		_remove(_unfinished())
		return false
	# Only now, so that there is a whole new file whatever happens in between.
	if becomes_copy and FileAccess.file_exists(path):
		_rename(path, copy_path())
	is_up_to_date = _rename(_unfinished(), path)
	return is_up_to_date


## Returns false if there still is one that should go.
func remove_copy() -> bool:
	return _hands_off or not has_copy() or _remove(copy_path())


## Gives the newest file or the copy another name, and returns that; or "" if it
## won't be renamed. Nothing is lost then, but it is still in the way.
func set_aside(from: String) -> String:
	var usual := copy_path() if from == copy_path() else path
	var number := 1
	var aside := ""
	while aside == "" or FileAccess.file_exists(aside):
		aside = "%s.unreadable-%d.%s" % [usual.get_basename(), number, usual.get_extension()]
		number += 1
	return aside if _rename(from, aside) else ""


func _unfinished() -> String:
	return path + ".new"


# All that changes the disk goes through these three, so that tests can stop
# between any two of them.

func _put(text: String, to: String) -> bool:
	var file := FileAccess.open(to, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	# A full disk isn't always reported, so see what arrived.
	return error == OK and FileAccess.get_file_as_string(to) == text


## Takes the place of a file that is there. On Windows that one goes first.
func _rename(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(from, to) == OK


func _remove(what: String) -> bool:
	return DirAccess.remove_absolute(what) == OK
