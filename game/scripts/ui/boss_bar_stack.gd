class_name BossBarStack
extends VBoxContainer
## Stapel der Boss-Lebensbalken oben mittig im HUD (Ticket #75, „BossBars“ in
## hud.tscn). Rein lokal: Jeder Spieler fragt selbst ab, was der Host ohnehin
## überträgt (Leben, Rang, Bedrohungsliste threat_state); kein eigener Sync.
##
## - Ein Balken (BossBar) erscheint für jeden Gegner mit Rang „Boss“, der lebt
##   und mindestens einen Spieler auf seiner Bedrohungsliste hat
##   (UnitCombat.has_threat_entries) – egal welchen, nicht nur den eigenen.
## - Höchstens MAX_BARS untereinander, in der Reihenfolge, in der die Bosse in
##   den Kampf kamen. Ein weiterer wartet, bis ein Platz frei wird.
## - Tod, Wipe (Zurücklaufen leert die Liste) oder Verlassen des Kampfs: der
##   Balken verschwindet ohne Nachlauf. Abfrage alle POLL_INTERVAL Sekunden.
## - Breite BAR_WIDTH; ist zwischen Spieler-/Zielrahmen (links) und den
##   eigenen Auren (rechts) weniger Platz, schmaler, aber nie unter MIN_WIDTH
##   (width_for).
## Linksklick auf einen Balken wählt den Boss als Ziel (Targeting.select).

## Höhe, Breite oder Inhalt des Stapels haben sich geändert (Hud rückt die
## Fehlermeldungen darunter).
signal stack_changed

const BAR_SCENE := preload("res://scenes/ui/hud/boss_bar.tscn")
const MAX_BARS := 3
const POLL_INTERVAL := 0.2
const BAR_WIDTH := 440.0
const MIN_WIDTH := 280.0
## Mindestabstand zu den Rahmen links und den Auren rechts.
const SIDE_GAP := 16.0

## Linke bzw. rechte Nachbarn, zwischen denen der Stapel Platz finden muss
## (Hud setzt sie; null = keine Grenze).
var left_neighbor: Control = null
var right_neighbor: Control = null

var _viewer: Unit = null
var _targeting: Targeting = null
## Bosse im Kampf in der Reihenfolge des Kampfbeginns (auch über MAX_BARS).
## Ungetypt, weil ein Eintrag zwischen zwei Abfragen freigegeben sein kann.
var _order: Array = []
## Instanz-ID des Bosses → sein Balken.
var _bars: Dictionary = {}
var _poll_left := 0.0
var _width := BAR_WIDTH


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	get_viewport().size_changed.connect(_update_width, CONNECT_DEFERRED)
	resized.connect(stack_changed.emit)
	_update_width.call_deferred()


## Eigene Figur (Betrachter der Auren) und ihre Zielauswahl.
func setup(viewer: Unit, targeting: Targeting) -> void:
	_viewer = viewer
	_targeting = targeting
	refresh()


func _process(delta: float) -> void:
	_poll_left -= delta
	if _poll_left <= 0.0:
		_poll_left = POLL_INTERVAL
		refresh()


## Liste neu abfragen und Balken anlegen bzw. entfernen.
func refresh() -> void:
	if not is_inside_tree():
		return
	var fighting: Array[Unit] = []
	for unit in Unit.all_units(get_tree()):
		if is_boss_in_fight(unit):
			fighting.append(unit)
	# Wer nicht mehr kämpft, fällt sofort heraus; Neue kommen hinten dazu.
	var order: Array = []
	for entry: Variant in _order:
		if is_instance_valid(entry) and fighting.has(entry):
			order.append(entry)
	for unit in fighting:
		if not order.has(unit):
			order.append(unit)
	_order = order
	var shown: Array[Unit] = []
	var shown_ids: Array[int] = []
	for entry: Variant in _order:
		if shown.size() < MAX_BARS:
			shown.append(entry as Unit)
			shown_ids.append((entry as Unit).get_instance_id())
	var changed := false
	for id: int in _bars.keys():
		if not shown_ids.has(id):
			var old: BossBar = _bars[id]
			_bars.erase(id)
			remove_child(old)
			old.queue_free()
			changed = true
	for i in shown.size():
		var unit := shown[i]
		var bar: BossBar = _bars.get(shown_ids[i])
		if bar == null:
			bar = BAR_SCENE.instantiate()
			add_child(bar)
			bar.setup(unit, _viewer)
			bar.clicked.connect(_on_bar_clicked)
			_bars[shown_ids[i]] = bar
			changed = true
		if bar.get_index() != i:
			move_child(bar, i)
			changed = true
	var should_show := not _bars.is_empty()
	if visible != should_show:
		visible = should_show
		changed = true
	if changed:
		stack_changed.emit()


## Bekommt unit einen Balken? Lebender Gegner mit Rang „Boss“ und mindestens
## einem Spieler auf der Bedrohungsliste.
static func is_boss_in_fight(unit: Unit) -> bool:
	if unit == null or not is_instance_valid(unit) or unit.is_player_unit() or unit.is_dead():
		return false
	if unit.get_rank() != Unit.Rank.BOSS:
		return false
	var combat := unit.get_combat()
	return combat != null and combat.has_threat_entries()


## Gezeigte Balken von oben nach unten.
func get_bars() -> Array[BossBar]:
	var result: Array[BossBar] = []
	for child in get_children():
		if child is BossBar and not child.is_queued_for_deletion():
			result.append(child)
	return result


## Bosse im Kampf in der Reihenfolge des Kampfbeginns (auch die wartenden).
func get_order() -> Array[Unit]:
	var result: Array[Unit] = []
	for entry: Variant in _order:
		if is_instance_valid(entry):
			result.append(entry as Unit)
	return result


func get_bar_width() -> float:
	return _width


## Breite für einen Stapel, dessen Mitte bei center liegt, zwischen left_edge
## (rechter Rand der Rahmen) und right_edge (linker Rand der Auren): höchstens
## BAR_WIDTH, sonst so breit, dass auf beiden Seiten SIDE_GAP frei bleibt,
## nie unter MIN_WIDTH.
static func width_for(center: float, left_edge: float, right_edge: float) -> float:
	var half := minf(center - left_edge, right_edge - center) - SIDE_GAP
	return clampf(2.0 * half, MIN_WIDTH, BAR_WIDTH)


func _update_width() -> void:
	if not is_inside_tree():
		return
	var parent_rect := (get_parent() as Control).get_global_rect() if get_parent() is Control \
			else get_viewport_rect()
	var center := parent_rect.get_center().x
	var left_edge := -INF
	var right_edge := INF
	if left_neighbor != null and is_instance_valid(left_neighbor):
		left_edge = left_neighbor.get_global_rect().end.x
	if right_neighbor != null and is_instance_valid(right_neighbor):
		right_edge = right_neighbor.get_global_rect().position.x
	var width := width_for(center, left_edge, right_edge)
	if is_equal_approx(width, _width) and is_equal_approx(offset_right - offset_left, width):
		return
	_width = width
	offset_left = -width / 2.0
	offset_right = width / 2.0
	stack_changed.emit()


func _on_bar_clicked(unit: Unit) -> void:
	if _targeting != null and is_instance_valid(_targeting):
		_targeting.select(unit)
