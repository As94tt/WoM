extends TestSuite
## Speichern des Weltenbauers (#132, W1c) von Anfang bis Ende auf Kopien
## der Vorlage vorlagen/wolfswiese.tscn (Wolfswiese vor #140) unter
## user://: verschieben, speichern, neu laden, Position stimmt, Diff ist
## minimal; Sicherung, Temp-Datei, veraltete Datei, Cache neu laden, Hinweis
## „im Editor offen“, dazu Speichern über BuildMode (Button, Strg+S,
## Infofeld). Die echten Dateien
## unter scenes/world/zones werden nur gelesen (Prüfsumme vorher/nachher).

const SOURCE := "res://scripts/tests/vorlagen/wolfswiese.tscn"
const OTHER := "res://scenes/world/zones/dorf.tscn"
const DIR := "user://test_bau_speichern"

var _real_hashes: Dictionary = {}


func before_all() -> void:
	for f in DirAccess.get_files_at("res://scenes/world/zones"):
		if f.ends_with(".tscn"):
			_real_hashes[f] = FileAccess.get_md5("res://scenes/world/zones".path_join(f))
	_remove_dir(DIR)


func after_all() -> void:
	_remove_dir(DIR)


## Ordner mit Inhalt löschen (nur unter user://test_…).
func _remove_dir(path: String) -> void:
	if not path.begins_with("user://test_") or not DirAccess.dir_exists_absolute(path):
		return
	for sub in DirAccess.get_directories_at(path):
		_remove_dir(path.path_join(sub))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


## Frische Kopie von source im Unterordner sub; Pfad der Kopie.
func _copy(sub: String, source := SOURCE) -> String:
	var dir := DIR.path_join(sub)
	_remove_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var copy := dir.path_join(source.get_file())
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(source))
	f.close()
	return copy


## Saver, der statt in die echte Datei in copy schreibt.
func _saver(copy: String) -> BuildSaver:
	var saver := BuildSaver.new()
	var dir := copy.get_base_dir()
	saver.path_resolver = func(_zone_path: String) -> String: return copy
	saver.backup_dir = dir.path_join("sicherung")
	saver.check_dir = dir.path_join("pruefung")
	saver.editor_layout_path = dir.path_join("editor_layout.cfg")
	return saver


func _diff_lines(a: String, b: String) -> PackedInt32Array:
	var la := a.split("\n")
	var lb := b.split("\n")
	var result := PackedInt32Array()
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			result.append(i)
	return result


func _line_of(text: String, needle: String) -> int:
	var lines := text.split("\n")
	for i in lines.size():
		if lines[i].contains(needle):
			return i
	return -1


func _check_real_files_unchanged() -> void:
	for f: String in _real_hashes:
		check_equal(FileAccess.get_md5("res://scenes/world/zones".path_join(f)), _real_hashes[f],
				"echte Datei %s unverändert" % f)


func test_ende_zu_ende_auf_kopie() -> void:
	var copy := _copy("e2e")
	var old_text := FileAccess.get_file_as_string(copy)
	var scene := ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone := scene.instantiate()
	var spawn := zone.get_node(^"Placeholders/Spawn2") as Node3D
	var tree_node := zone.get_node(^"Buildings/BigTree") as Node3D
	# Verschieben bzw. drehen wie im Bau-Modus (Werte in Gebietskoordinaten).
	var changes := BuildChanges.new()
	var spawn_base := BuildSelection.get_value(spawn)
	var spawn_value := BuildChanges.make_value(float(spawn_base["x"]) + 3.5, float(spawn_base["z"]) - 2.25, spawn_base["yaw"])
	var tree_base := BuildSelection.get_value(tree_node)
	var tree_value := BuildChanges.make_value(tree_base["x"], tree_base["z"], float(tree_base["yaw"]) - deg_to_rad(15))
	changes.note_base(SOURCE, "Placeholders/Spawn2", spawn_base)
	changes.set_value(SOURCE, "Placeholders/Spawn2", spawn_value)
	changes.note_base(SOURCE, "Buildings/BigTree", tree_base)
	changes.set_value(SOURCE, "Buildings/BigTree", tree_value)
	zone.free()
	var saver := _saver(copy)
	var result := saver.save_zone(SOURCE, changes.get_changes(SOURCE))
	check(result["ok"], "gespeichert: %s" % result["error"])
	check_equal(result["file"], copy, "in die Kopie geschrieben")
	check_equal(result["count"], 2, "zwei Objekte")
	# Diff: genau die zwei Zeilen.
	var new_text := FileAccess.get_file_as_string(copy)
	var spawn_line := _line_of(old_text, "Vector3(-70, 0, -55)")
	var tree_line := _line_of(old_text, "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 10, 0, -15)")
	check_equal(_diff_lines(old_text, new_text), PackedInt32Array([tree_line, spawn_line]) if tree_line < spawn_line \
			else PackedInt32Array([spawn_line, tree_line]), "nur die zwei Zeilen geändert")
	check_equal(new_text.split("\n").size(), old_text.split("\n").size(), "gleiche Zeilenzahl")
	check_equal(new_text.split("\n")[spawn_line], "position = Vector3(-66.5, 0, -57.25)", "Spawn2 verschoben")
	check_equal(new_text.split("\n")[tree_line],
			"transform = Transform3D(0.9659, 0, -0.2588, 0, 1, 0, 0.2588, 0, 0.9659, 10, 0, -15)", "Baum gedreht")
	# Neu laden: Positionen stimmen.
	var reloaded := ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var zone2 := reloaded.instantiate()
	var spawn2 := zone2.get_node(^"Placeholders/Spawn2") as Node3D
	check_near(spawn2.position.x, -66.5, 0.001, "neu geladen: X")
	check_near(spawn2.position.z, -57.25, 0.001, "neu geladen: Z")
	check_near(spawn2.position.y, 0.0, 0.001, "Höhe aus der Datei")
	var tree2 := zone2.get_node(^"Buildings/BigTree") as Node3D
	check_near(angle_difference(BuildSelection.yaw_of(tree2.transform.basis), float(tree_value["yaw"])), 0.0, 0.001,
			"neu geladen: Drehung")
	check_equal(reloaded.get_state().get_node_count(), scene.get_state().get_node_count(), "gleiche Knotenzahl")
	zone2.free()
	# Sicherung, keine Reste.
	check(String(result["backup"]).begins_with(copy.get_base_dir().path_join("sicherung")), "Sicherung angelegt")
	check_equal(FileAccess.get_file_as_string(result["backup"]), old_text, "Sicherung = alte Fassung")
	check(not FileAccess.file_exists(copy + ".tmp"), "keine Temp-Datei übrig")
	check_equal(DirAccess.get_files_at(saver.check_dir).size(), 0, "keine Prüf-Kopien übrig")
	# Zweites Speichern nach mark_saved (Basiswert ungerundet): kein Konflikt.
	changes.mark_saved(SOURCE)
	changes.set_value(SOURCE, "Placeholders/Spawn2",
			BuildChanges.make_value(float(spawn_value["x"]) + 0.004, float(spawn_value["z"]) + 1.0, spawn_value["yaw"]))
	var again := saver.save_zone(SOURCE, changes.get_changes(SOURCE))
	check(again["ok"], "zweites Speichern ok: %s" % again["error"])
	check_equal(FileAccess.get_file_as_string(copy).split("\n")[spawn_line], "position = Vector3(-66.5, 0, -56.25)",
			"zweites Speichern: nur Z anders, X bleibt als Text")
	_check_real_files_unchanged()


func test_veraltete_datei_wird_nicht_geschrieben() -> void:
	var copy := _copy("veraltet")
	var original := FileAccess.get_file_as_string(copy)
	# Basiswert vom Spielstart, danach ändert sich die Datei (Git-Wechsel).
	var base := BuildChanges.make_value(-70, -55, 0)
	var changed := original.replace("position = Vector3(-70, 0, -55)", "position = Vector3(-60, 0, -55)")
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_string(changed)
	f.close()
	var saver := _saver(copy)
	var result := saver.save_zone(SOURCE, [{"node_path": "Placeholders/Spawn2", "base": base,
			"value": BuildChanges.make_value(-65, -55, 0)}])
	check(not result["ok"], "veraltet: nicht gespeichert")
	check(result["stale"], "als veraltet erkannt")
	check(String(result["error"]).contains("seit dem Start geändert"), "Grund")
	check_equal(FileAccess.get_file_as_string(copy), changed, "Datei unverändert")
	check(not DirAccess.dir_exists_absolute(saver.backup_dir) or DirAccess.get_files_at(saver.backup_dir).is_empty(),
			"keine Sicherung")
	var missing := _saver(copy.get_base_dir().path_join("gibtsnicht.tscn"))
	check(String(missing.save_zone(SOURCE, [{"node_path": "Placeholders/Spawn2", "base": base, "value": base}])["error"]) \
			.contains("nicht gefunden"), "fehlende Datei: Grund")
	_check_real_files_unchanged()


func test_sicherungen_hoechstens_fuenf() -> void:
	var copy := _copy("sicherungen")
	var saver := _saver(copy)
	var x := -70.0
	for i in 7:
		var result := saver.save_zone(SOURCE, [{"node_path": "Placeholders/Spawn2",
				"base": BuildChanges.make_value(x, -55, 0), "value": BuildChanges.make_value(x + 1.0, -55, 0)}])
		check(result["ok"], "Speichern %d ok" % i)
		x += 1.0
	var backups := saver.list_backups("wolfswiese")
	check_equal(backups.size(), 5, "nur die letzten 5 Sicherungen")
	check(FileAccess.get_file_as_string(saver.backup_dir.path_join(backups[4])).contains("Vector3(-64, 0, -55)"),
			"jüngste Sicherung = Fassung vor dem letzten Speichern")
	check(FileAccess.get_file_as_string(copy).contains("Vector3(-63, 0, -55)"), "Datei hat den letzten Stand")


func test_cache_wird_neu_geladen() -> void:
	var copy := _copy("cache")
	var held := ResourceLoader.load(copy) as PackedScene
	check(ResourceLoader.has_cached(copy), "Szene liegt im Cache")
	var saver := _saver(copy)
	var result := saver.save_zone(SOURCE, [{"node_path": "Placeholders/Spawn2",
			"base": BuildChanges.make_value(-70, -55, 0), "value": BuildChanges.make_value(-72, -50, 0)}])
	check(result["ok"], "gespeichert")
	var value := BuildSaver.scene_state_value(held.get_state(), "Placeholders/Spawn2")
	check_near(float(value.get("x", 0.0)), -72.0, 0.001, "gehaltene PackedScene zeigt den neuen Stand")
	var again := ResourceLoader.load(copy) as PackedScene
	check(again == held, "erneutes Laden liefert dieselbe, aufgefrischte Szene")
	var node := again.instantiate()
	check_near((node.get_node(^"Placeholders/Spawn2") as Node3D).position.z, -50.0, 0.001,
			"neu instanziert an der neuen Stelle")
	node.free()


func test_hinweis_im_editor_offen() -> void:
	var copy := _copy("editor")
	var saver := _saver(copy)
	check(not saver.is_open_in_editor(SOURCE), "ohne Editor-Layout kein Hinweis")
	var config := ConfigFile.new()
	config.set_value("EditorNode", "open_scenes", PackedStringArray([SOURCE, "res://scenes/ui/main_menu.tscn"]))
	config.save(saver.editor_layout_path)
	check(saver.is_open_in_editor(SOURCE), "laut Editor-Layout offen")
	check(not saver.is_open_in_editor(OTHER), "andere Szene nicht offen")
	var result := saver.save_zone(SOURCE, [{"node_path": "Placeholders/Spawn2",
			"base": BuildChanges.make_value(-70, -55, 0), "value": BuildChanges.make_value(-71, -55, 0)}])
	check(result["ok"] and result["editor_open"], "gespeichert, mit Hinweis")


# --- Speichern über BuildMode ---------------------------------------------------

func _make_mode(copy: String) -> BuildMode:
	var mode := BuildMode.new()
	mode.editor_check = func() -> bool: return true
	mode.online_check = func() -> bool: return false
	mode.saver = _saver(copy)
	tree.root.add_child(mode)
	return mode


func test_speichern_ueber_bau_modus() -> void:
	check(InputMap.has_action(BuildMode.SAVE_ACTION), "Aktion build_save existiert")
	var ctrl_s := false
	for event in InputMap.action_get_events(BuildMode.SAVE_ACTION):
		if event is InputEventKey and (event as InputEventKey).key_label == KEY_S and (event as InputEventKey).ctrl_pressed:
			ctrl_s = true
	check(ctrl_s, "build_save liegt auf Strg+S (Tastenbeschriftung)")
	var copy := _copy("modus")
	var mode := _make_mode(copy)
	var button := mode.get_save_button()
	check(button != null and button.text.begins_with("Speichern"), "Button „Speichern“ in der Kopfzeile")
	check(button.text.contains("Strg+S"), "Button nennt Strg+S (%s)" % button.text)
	check(button.disabled, "ohne Änderungen ausgegraut")
	var nothing := mode.save()
	check(nothing["ok"] and Array(nothing["lines"]).has(BuildMode.NOTHING_TO_SAVE), "Nichts zu speichern")
	mode.changes.note_base(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-70, -55, 0))
	mode.changes.set_value(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-68, -55, 0))
	check(not button.disabled, "mit Änderung aktiv")
	var report := mode.save()
	check(report["ok"] and report["saved"] == 1, "gespeichert")
	check_equal(String(report["lines"][0]), "Gespeichert: %s (1 Objekt)" % BuildSaver.display_path(copy), "Ergebniszeile")
	check_equal(String(report["lines"][-1]), BuildMode.EDITOR_RELOAD_HINT, "Hinweis zum Neu laden als letzte Zeile")
	check(not mode.changes.has_dirty(), "danach sauber (mark_saved)")
	check(button.disabled, "danach ausgegraut")
	check(mode.info_text().contains("Gespeichert: "), "Ergebnis im Infofeld")
	check(FileAccess.get_file_as_string(copy).contains("position = Vector3(-68, 0, -55)"), "in die Kopie geschrieben")
	# Rückgängig nach dem Speichern: wieder ungespeichert.
	mode.changes.set_value(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-70, -55, 0))
	check(mode.changes.has_dirty(), "Zurücknehmen nach dem Speichern ist wieder ungespeichert")
	# Fehler: veraltete Datei, Gebiet bleibt ungespeichert, Meldung oben.
	var messages: Array[String] = []
	mode.message_shown.connect(func(m: String) -> void: messages.append(m))
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string(SOURCE).replace("Vector3(-70, 0, -55)", "Vector3(-30, 0, -55)"))
	f.close()
	var failed := mode.save()
	check(not failed["ok"], "veraltete Datei: nicht gespeichert")
	check(String(failed["lines"][0]).begins_with("Nicht gespeichert: "), "Zeile „Nicht gespeichert“")
	check(mode.changes.has_dirty(), "bleibt ungespeichert")
	check(messages.size() == 1 and messages[0].contains("seit dem Start geändert"), "Fehler oben in der Mitte")
	# Ohne Editor-Start kein Speichern.
	mode.editor_check = func() -> bool: return false
	var blocked := mode.save()
	check(not blocked["ok"] and Array(blocked["lines"]).has(BuildMode.SAVE_EDITOR_ONLY), "nur im Editor-Start")
	mode.free()
	_check_real_files_unchanged()


func test_strg_s_speichert_und_sperrt_zurueck() -> void:
	var copy := _copy("taste")
	var mode := _make_mode(copy)
	check(mode.start(), "Bau-Modus an")
	mode.changes.note_base(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-70, -55, 0))
	mode.changes.set_value(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-69.5, -55, 0))
	var event := InputEventKey.new()
	event.keycode = KEY_S
	event.physical_keycode = KEY_S
	event.key_label = KEY_S
	event.ctrl_pressed = true
	event.pressed = true
	mode._unhandled_input(event)
	check(not mode.changes.has_dirty(), "Strg+S hat gespeichert")
	check(FileAccess.get_file_as_string(copy).contains("Vector3(-69.5, 0, -55)"), "Datei geschrieben")
	check(mode.get_camera().is_action_blocked(BuildCamera.ACTION_BACK), "S fliegt nicht zurück")
	mode.stop()
	mode.free()
	tree.paused = false
	_check_real_files_unchanged()


# --- Rückfrage vor dem Verlassen ------------------------------------------------

func _press(button: Button) -> void:
	button.pressed.emit()


func test_dialog_mit_drei_buttons() -> void:
	var dialog: MessageDialog = BuildMode.MESSAGE_DIALOG_SCENE.instantiate()
	tree.root.add_child(dialog)
	var got: Array[String] = []
	dialog.confirmed.connect(func() -> void: got.append("bestätigt"))
	dialog.alternative.connect(func() -> void: got.append("alternative"))
	dialog.cancelled.connect(func() -> void: got.append("abgebrochen"))
	dialog.open("Titel", "Text", "Speichern", "Abbrechen", "Verwerfen")
	var confirm := dialog.get_node(^"%ConfirmButton") as Button
	var alternative := dialog.get_node(^"%AlternativeButton") as Button
	var cancel := dialog.get_node(^"%CancelButton") as Button
	check(alternative.visible and cancel.visible and confirm.visible, "drei Buttons sichtbar")
	check_equal([confirm.get_index(), alternative.get_index(), cancel.get_index()], [0, 1, 2],
			"Reihenfolge Speichern / Verwerfen / Abbrechen")
	_press(alternative)
	check(not dialog.visible and got == ["alternative"], "dritter Button: Signal alternative")
	dialog.open("Titel", "Text", "OK", "Abbrechen")
	check(not alternative.visible, "ohne alternative_text nur zwei Buttons")
	check(cancel.get_index() < confirm.get_index(), "zwei Buttons wie bisher: Abbrechen links")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	dialog._unhandled_input(esc)
	check(got == ["alternative", "abgebrochen"], "Esc = Abbrechen")
	dialog.free()


func test_rueckfrage_beim_verlassen() -> void:
	var copy := _copy("verlassen")
	var mode := _make_mode(copy)
	var calls: Array[int] = [0]
	var on_done := func() -> void: calls[0] += 1
	check(mode.confirm_leave(on_done), "ohne Änderungen: gleich weiter")
	check_equal(calls[0], 1, "Rückruf sofort")
	check(tree.auto_accept_quit, "Fenster schließen ohne Rückfrage")
	mode.changes.note_base(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-70, -55, 0))
	mode.changes.set_value(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-67, -55, 0))
	check(not tree.auto_accept_quit, "ungespeichert: Fenster schließen nur mit Rückfrage")
	var dialog := mode.get_leave_dialog()
	# Abbrechen: bleibt, nichts passiert.
	check(not mode.confirm_leave(on_done), "mit Änderungen: Rückfrage")
	check(dialog.visible, "Dialog offen")
	check_equal(String((dialog.get_node(^"%MessageLabel") as Label).text),
			"Ungespeicherte Änderungen in 1 Gebiet (1 Objekt): wolfswiese.", "Text der Rückfrage")
	_press(dialog.get_node(^"%CancelButton"))
	check_equal(calls[0], 1, "Abbrechen: kein Rückruf")
	check(mode.changes.has_dirty(), "Abbrechen: weiter ungespeichert")
	# Speichern schlägt fehl (veraltete Datei): Spiel bleibt offen.
	var original := FileAccess.get_file_as_string(copy)
	var f := FileAccess.open(copy, FileAccess.WRITE)
	f.store_string(original.replace("Vector3(-70, 0, -55)", "Vector3(-20, 0, -55)"))
	f.close()
	mode.confirm_leave(on_done)
	_press(dialog.get_node(^"%ConfirmButton"))
	check_equal(calls[0], 1, "Speichern fehlgeschlagen: kein Rückruf")
	check(mode.changes.has_dirty(), "Speichern fehlgeschlagen: weiter ungespeichert")
	# Speichern klappt: Datei geschrieben, dann weiter.
	f = FileAccess.open(copy, FileAccess.WRITE)
	f.store_string(original)
	f.close()
	mode.confirm_leave(on_done)
	_press(dialog.get_node(^"%ConfirmButton"))
	check_equal(calls[0], 2, "Speichern: Rückruf")
	check(FileAccess.get_file_as_string(copy).contains("Vector3(-67, 0, -55)"), "Speichern: Datei geschrieben")
	check(tree.auto_accept_quit, "gespeichert: Fenster schließen wieder ohne Rückfrage")
	# Verwerfen: weiter ohne Schreiben.
	mode.changes.set_value(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-60, -55, 0))
	mode.confirm_leave(on_done)
	_press(dialog.get_node(^"%AlternativeButton"))
	check_equal(calls[0], 3, "Verwerfen: Rückruf")
	check(not mode.changes.has_dirty(), "Verwerfen: nichts mehr ungespeichert")
	check(FileAccess.get_file_as_string(copy).contains("Vector3(-67, 0, -55)"), "Verwerfen: Datei unverändert")
	mode.free()
	check(tree.auto_accept_quit, "nach dem Entfernen wieder Standard")
	_check_real_files_unchanged()


func test_fenster_schliessen_und_esc() -> void:
	var copy := _copy("fenster")
	var mode := _make_mode(copy)
	check(mode.start(), "Bau-Modus an")
	mode.changes.note_base(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-70, -55, 0))
	mode.changes.set_value(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-66, -55, 0))
	mode.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var dialog := mode.get_leave_dialog()
	check(dialog.visible, "Fenster schließen: Rückfrage")
	# Esc gehört dem Dialog, der Bau-Modus bleibt an.
	var esc := InputEventAction.new()
	esc.action = BuildMode.CANCEL_ACTION
	esc.pressed = true
	mode._unhandled_input(esc)
	check(mode.is_active(), "Esc bei offener Rückfrage beendet den Bau-Modus nicht")
	dialog._unhandled_input(esc)
	check(not dialog.visible, "Esc schließt die Rückfrage (Abbrechen)")
	check(mode.changes.has_dirty(), "weiter ungespeichert")
	mode.stop()
	mode.free()
	tree.paused = false


func test_spielmenue_fragt_zuerst() -> void:
	var copy := _copy("menue")
	var mode := _make_mode(copy)
	var menu: GameMenu = load("res://scenes/ui/hud/game_menu.tscn").instantiate()
	tree.root.add_child(menu)
	menu.open()
	mode.changes.note_base(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-70, -55, 0))
	mode.changes.set_value(SOURCE, "Placeholders/Spawn2", BuildChanges.make_value(-65, -55, 0))
	var scene_before := tree.current_scene
	menu._on_character_select_pressed()
	check(mode.get_leave_dialog().visible, "Zur Charakterauswahl: Rückfrage des Bau-Modus")
	_press(mode.get_leave_dialog().get_node(^"%CancelButton"))
	check(menu.visible and tree.current_scene == scene_before, "Abbrechen: Menü bleibt, kein Szenenwechsel")
	menu._on_quit_pressed()
	check(mode.get_leave_dialog().visible, "Spiel beenden: Rückfrage des Bau-Modus")
	_press(mode.get_leave_dialog().get_node(^"%CancelButton"))
	check(mode.changes.has_dirty(), "weiter ungespeichert")
	menu.free()
	mode.free()
