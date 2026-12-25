extends RefCounted
class_name BlueprintHistory

var max_history: int = 50
var _undo_stack: Array[String] = []
var _redo_stack: Array[String] = []


func record(snapshot: String) -> void:
	if snapshot.is_empty():
		return
	if _undo_stack.is_empty() or _undo_stack.back() != snapshot:
		_undo_stack.append(snapshot)
	while _undo_stack.size() > maxi(1, max_history):
		_undo_stack.pop_front()
	_redo_stack.clear()


func undo(current_snapshot: String) -> String:
	if _undo_stack.is_empty():
		return ""
	if not current_snapshot.is_empty():
		_redo_stack.append(current_snapshot)
	return _undo_stack.pop_back()


func redo(current_snapshot: String) -> String:
	if _redo_stack.is_empty():
		return ""
	if not current_snapshot.is_empty():
		_undo_stack.append(current_snapshot)
		while _undo_stack.size() > maxi(1, max_history):
			_undo_stack.pop_front()
	return _redo_stack.pop_back()


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func can_redo() -> bool:
	return not _redo_stack.is_empty()


func clear() -> void:
	_undo_stack.clear()
	_redo_stack.clear()
