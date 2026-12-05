class_name BuildHistory
extends RefCounted
## Verlauf des Weltenbauers (Ticket #131, W1b): Rückgängig und Wiederholen
## über Godots UndoRedo (keine neue Abhängigkeit), höchstens MAX_STEPS
## Schritte. Ein Verlauf für alle Werkzeuge; W2–W6 hängen ihre Schritte mit
## add_step in denselben Verlauf.
##
## Schritte tragen keine Knotenreferenzen, sondern rufen Callables mit
## Gebiets-Szene und Knotenpfad auf (BuildMode.apply_transform_value), damit
## sie auch nach dem Neuaufbau eines Knotens noch passen.
##
## Zusammenfassen: Schritte mit demselben merge_key, die weniger als
## MERGE_WINDOW_MS nacheinander kommen (z. B. Pfeil- und Drehtasten auf
## dasselbe Objekt), werden ein Schritt: Rückgängig springt dann zum Stand vor
## der ganzen Tastenfolge. Godots eigenes UndoRedo.MERGE_ENDS fasst nur unter
## 800 ms zusammen; deshalb fasst dieser Verlauf selbst zusammen (letzten
## Schritt zurücknehmen und mit dem ersten „vorher“ neu anlegen).

## Verlauf hat sich geändert (Schritt, Rückgängig, Wiederholen).
signal changed

const MAX_STEPS := 100
const MERGE_WINDOW_MS := 1000

## Uhr in Millisekunden; Tests ersetzen sie.
var clock: Callable = func() -> int: return Time.get_ticks_msec()

var _undo_redo := UndoRedo.new()
var _merge_key := ""
var _merge_undo := Callable()
var _merge_msec := 0
var _merge_version := -1


func _init() -> void:
	_undo_redo.max_steps = MAX_STEPS


## Neuer Schritt: do_call wird sofort ausgeführt, undo_call bei Rückgängig.
## merge_key ≠ "": mit dem vorigen Schritt gleichen Schlüssels zusammenfassen,
## wenn er weniger als MERGE_WINDOW_MS her ist und seitdem nichts anderes
## geschah.
func add_step(step_name: String, do_call: Callable, undo_call: Callable, merge_key := "") -> void:
	var now: int = clock.call()
	var merge := merge_key != "" and merge_key == _merge_key and now - _merge_msec < MERGE_WINDOW_MS \
			and _undo_redo.get_version() == _merge_version and _undo_redo.has_undo()
	if merge:
		# Letzten Schritt zurücknehmen; der neue Schritt beginnt beim „vorher“
		# der ganzen Folge.
		_undo_redo.undo()
		undo_call = _merge_undo
	_undo_redo.create_action(step_name)
	_undo_redo.add_do_method(do_call)
	_undo_redo.add_undo_method(undo_call)
	_undo_redo.commit_action()
	if merge_key != "":
		_merge_key = merge_key
		_merge_undo = undo_call
		_merge_msec = now
		_merge_version = _undo_redo.get_version()
	else:
		_break_merge()
	changed.emit()


func can_undo() -> bool:
	return _undo_redo.has_undo()


func can_redo() -> bool:
	return _undo_redo.has_redo()


## Letzten Schritt zurücknehmen; false, wenn es nichts gibt.
func undo() -> bool:
	if not _undo_redo.has_undo():
		return false
	_break_merge()
	_undo_redo.undo()
	changed.emit()
	return true


## Zurückgenommenen Schritt wiederholen; false, wenn es nichts gibt.
func redo() -> bool:
	if not _undo_redo.has_redo():
		return false
	_break_merge()
	_undo_redo.redo()
	changed.emit()
	return true


## Anzahl der Schritte, die rückgängig gemacht werden können.
func undo_count() -> int:
	return _undo_redo.get_current_action() + 1


## Anzahl aller Schritte (rückgängig und wiederholbar).
func step_count() -> int:
	return _undo_redo.get_history_count()


## Name des nächsten Rückgängig-Schritts ("" = keiner).
func get_undo_name() -> String:
	return _undo_redo.get_current_action_name() if _undo_redo.has_undo() else ""


## Alle Schritte vergessen.
func clear() -> void:
	_undo_redo.clear_history()
	_break_merge()
	changed.emit()


## Nächster Schritt beginnt eine neue Folge (z. B. nach einem Ziehen).
func break_merge() -> void:
	_break_merge()


func _break_merge() -> void:
	_merge_key = ""
	_merge_undo = Callable()
	_merge_version = -1


## UndoRedo ist kein RefCounted und muss selbst freigegeben werden.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _undo_redo != null:
		_undo_redo.free()
		_undo_redo = null
