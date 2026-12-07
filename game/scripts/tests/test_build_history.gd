extends TestSuite
## Weltenbauer W1b (#131): Verlauf (BuildHistory: Rückgängig, Wiederholen,
## Zusammenfassen von Tastenfolgen, 100 Schritte) und ungespeicherte
## Änderungen (BuildChanges: Basis- und Ist-Wert, „ungespeichert“,
## mark_saved als Andockpunkt für #132).

const EPS := 0.0001
const ZONE := "res://scripts/tests/vorlagen/wolfswiese.tscn"
const ZONE_B := "res://scenes/world/zones/dorf.tscn"

var _now := 0
var _log: Array = []


func _history() -> BuildHistory:
	_now = 10000
	var history := BuildHistory.new()
	history.clock = func() -> int: return _now
	return history


func _record(value: int) -> void:
	_log.append(value)


func test_changes_basis_und_ist_wert() -> void:
	var changes := BuildChanges.new()
	check(changes.get_dirty_zones().is_empty(), "anfangs nichts ungespeichert")
	var base := BuildChanges.make_value(-70.0, -55.0, 0.0)
	var moved := BuildChanges.make_value(-68.5, -55.0, 0.0)
	changes.note_base(ZONE, "Placeholders/Spawn2", base)
	check(not changes.is_zone_dirty(ZONE), "nur berührt, noch gleich: sauber")
	changes.set_value(ZONE, "Placeholders/Spawn2", moved)
	check(changes.is_zone_dirty(ZONE), "verschoben: ungespeichert")
	check_equal(changes.get_dirty_zones(), PackedStringArray([ZONE]), "get_dirty_zones nennt die Gebiets-Szene")
	# Ein zweites note_base ändert den Basiswert nicht mehr.
	changes.note_base(ZONE, "Placeholders/Spawn2", moved)
	check(BuildChanges.values_equal(changes.get_base(ZONE, "Placeholders/Spawn2"), base), "Basiswert bleibt der erste")
	var list := changes.get_changes(ZONE)
	check_equal(list.size(), 1, "eine Änderung")
	check_equal(list[0]["node_path"], "Placeholders/Spawn2", "Knotenpfad relativ zur Gebietswurzel")
	check(BuildChanges.values_equal(list[0]["base"], base), "Basiswert in get_changes")
	check(BuildChanges.values_equal(list[0]["value"], moved), "Ist-Wert in get_changes")
	check_equal(changes.dirty_node_count(), 1, "ein geänderter Knoten")
	# Zurück auf den Basiswert: wieder sauber, get_changes leer.
	changes.set_value(ZONE, "Placeholders/Spawn2", base)
	check(not changes.has_dirty(), "zurück auf Basiswert: sauber")
	check(changes.get_changes(ZONE).is_empty(), "keine Änderung mehr gemeldet")
	# Drehung zählt mit, ±π gelten als gleich.
	changes.set_value(ZONE, "Placeholders/Spawn2", BuildChanges.make_value(-70.0, -55.0, deg_to_rad(15.0)))
	check(changes.is_node_dirty(ZONE, "Placeholders/Spawn2"), "gedreht: ungespeichert")
	check(BuildChanges.values_equal(BuildChanges.make_value(0, 0, PI), BuildChanges.make_value(0, 0, -PI)),
			"Drehung π und −π sind gleich")


func test_changes_mehrere_gebiete_und_mark_saved() -> void:
	var changes := BuildChanges.new()
	var signals := [0]
	changes.changed.connect(func() -> void: signals[0] += 1)
	changes.note_base(ZONE, "Buildings/BigTree", BuildChanges.make_value(10, -15, 0))
	changes.set_value(ZONE, "Buildings/BigTree", BuildChanges.make_value(12, -15, 0))
	changes.note_base(ZONE_B, "Points/Teleport", BuildChanges.make_value(0, 0, 0))
	changes.set_value(ZONE_B, "Points/Teleport", BuildChanges.make_value(0, 3, 0))
	check_equal(changes.get_dirty_zones(), PackedStringArray([ZONE_B, ZONE]), "zwei Gebiete, sortiert")
	check(signals[0] >= 2, "changed gemeldet")
	changes.mark_saved(ZONE)
	check_equal(changes.get_dirty_zones(), PackedStringArray([ZONE_B]), "gespeichertes Gebiet ist sauber")
	check(BuildChanges.values_equal(changes.get_base(ZONE, "Buildings/BigTree"), BuildChanges.make_value(12, -15, 0)),
			"nach mark_saved ist der Ist-Wert der neue Basiswert")
	# Nach dem Speichern zurück auf den alten Stand: wieder ungespeichert.
	changes.set_value(ZONE, "Buildings/BigTree", BuildChanges.make_value(10, -15, 0))
	check(changes.is_zone_dirty(ZONE), "Rückgängig nach dem Speichern: wieder ungespeichert")
	changes.clear()
	check(not changes.has_dirty(), "clear vergisst alles")


func test_verlauf_rueckgaengig_wiederholen() -> void:
	var history := _history()
	_log.clear()
	check(not history.can_undo() and not history.can_redo(), "leer: nichts zu tun")
	check(not history.undo(), "undo ohne Schritt: false")
	history.add_step("A", _record.bind(1), _record.bind(0))
	_now += 5000
	history.add_step("B", _record.bind(2), _record.bind(1))
	check_equal(_log, [1, 2], "Schritte werden sofort ausgeführt")
	check_equal(history.undo_count(), 2, "zwei Schritte")
	check(history.undo(), "undo")
	check_equal(_log.back(), 1, "undo setzt den vorigen Wert")
	check(history.can_redo(), "danach wiederholbar")
	check(history.redo(), "redo")
	check_equal(_log.back(), 2, "redo setzt den Wert wieder")
	history.undo()
	history.undo()
	check_equal(_log.back(), 0, "ganz zurück")
	check(not history.can_undo(), "nichts mehr rückgängig")
	# Neuer Schritt nach Rückgängig verwirft die Wiederholungen.
	history.add_step("C", _record.bind(5), _record.bind(0))
	check(not history.can_redo(), "neuer Schritt verwirft Wiederholen")


func test_verlauf_fasst_tastenfolgen_zusammen() -> void:
	var history := _history()
	_log.clear()
	history.add_step("Spawn2", _record.bind(1), _record.bind(0), "spawn2")
	_now += 300
	history.add_step("Spawn2", _record.bind(2), _record.bind(1), "spawn2")
	_now += 900
	history.add_step("Spawn2", _record.bind(3), _record.bind(2), "spawn2")
	check_equal(history.undo_count(), 1, "drei Tasten mit < 1 s Pause sind ein Schritt")
	check_equal(_log.back(), 3, "Endwert gesetzt")
	history.undo()
	check_equal(_log.back(), 0, "Rückgängig springt vor die ganze Folge")
	history.redo()
	check_equal(_log.back(), 3, "Wiederholen setzt den Endwert")
	# Pause ≥ 1 s: neuer Schritt.
	_now += 1000
	history.add_step("Spawn2", _record.bind(4), _record.bind(3), "spawn2")
	check_equal(history.undo_count(), 2, "nach 1 s Pause ein neuer Schritt")
	# Anderes Objekt: neuer Schritt, auch ohne Pause.
	_now += 100
	history.add_step("Baum", _record.bind(9), _record.bind(8), "baum")
	check_equal(history.undo_count(), 3, "anderes Objekt: neuer Schritt")
	# Ohne Schlüssel (Ziehen) nie zusammengefasst, und danach beginnt eine neue Folge.
	_now += 100
	history.add_step("Baum", _record.bind(10), _record.bind(9))
	_now += 100
	history.add_step("Baum", _record.bind(11), _record.bind(10), "baum")
	check_equal(history.undo_count(), 5, "Ziehen ist ein eigener Schritt und unterbricht die Folge")
	# Nach Rückgängig wird nicht in den zurückgenommenen Schritt gemischt.
	history.undo()
	_now += 100
	history.add_step("Baum", _record.bind(12), _record.bind(10), "baum")
	check_equal(history.undo_count(), 5, "nach Rückgängig neuer Schritt statt Zusammenfassen")
	history.undo()
	check_equal(_log.back(), 10, "Rückgängig nimmt nur den neuen Schritt zurück")


func test_verlauf_hoechstens_100_schritte() -> void:
	var history := _history()
	for i in 120:
		_now += 2000
		history.add_step("S%d" % i, func() -> void: pass, func() -> void: pass)
	check_equal(history.undo_count(), BuildHistory.MAX_STEPS, "höchstens 100 Schritte")
	var changes := [0]
	history.changed.connect(func() -> void: changes[0] += 1)
	history.undo()
	check_equal(changes[0], 1, "changed bei Rückgängig")
	history.clear()
	check(not history.can_undo() and not history.can_redo(), "clear leert den Verlauf")
