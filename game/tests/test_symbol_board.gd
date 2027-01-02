extends RefCounted

const Kind := CrowdEvent.Kind


func test_one_symbol_each_and_the_more_important_wins() -> String:
	var board := SymbolBoard.new()
	board.add(Kind.BOUGHT, 1, Vector2.ZERO)
	board.add(Kind.NOTICED, 1, Vector2.ZERO)
	if _kinds(board) != [Kind.BOUGHT]:
		return "after noticing: %s" % [_kinds(board)]
	board.add(Kind.GAVE_UP, 1, Vector2(100, 0))
	return "" if _kinds(board) == [Kind.GAVE_UP] else "after giving up: %s" % [_kinds(board)]


func test_symbols_do_not_overlap() -> String:
	var board := SymbolBoard.new()
	board.add(Kind.BOUGHT, 1, Vector2.ZERO)
	board.add(Kind.BOUGHT, 2, Vector2(12, 6))
	board.add(Kind.BOUGHT, 3, Vector2(40, 0))
	return "" if board.shown.size() == 2 else "%d shown" % board.shown.size()


func test_a_crowd_never_shows_too_many() -> String:
	var board := SymbolBoard.new()
	for i in 20:
		board.add(Kind.NOTICED, i, Vector2(i * 50, 0))
	if board.shown.size() != SymbolBoard.MOST_OF_THOSE:
		return "%d people noticed something" % board.shown.size()
	for i in range(20, 40):
		board.add(Kind.BOUGHT, i, Vector2(i * 50, 0))
	if board.shown.size() != SymbolBoard.MOST or Kind.NOTICED in _kinds(board):
		return "a full board holds %s" % [_kinds(board)]
	board.add(Kind.GAVE_UP, 99, Vector2(0, 90))
	if board.shown.size() != SymbolBoard.MOST or not Kind.GAVE_UP in _kinds(board):
		return "bad news didn't get a place"
	return ""


func test_symbols_are_brief_and_leaving_has_none() -> String:
	var board := SymbolBoard.new()
	board.add(Kind.LEFT, 1, Vector2.ZERO)
	if not board.shown.is_empty():
		return "leaving has a symbol"
	board.add(Kind.HAPPY, 1, Vector2.ZERO)
	board.pass_time(SymbolBoard.SHOWN_FOR - 0.1)
	if board.shown.size() != 1:
		return "gone too soon"
	board.pass_time(0.2)
	return "" if board.shown.is_empty() else "it stays"


func _kinds(board: SymbolBoard) -> Array:
	return board.shown.map(func(symbol: SymbolBoard.Shown) -> Kind: return symbol.kind)
