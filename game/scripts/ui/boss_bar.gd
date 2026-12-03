class_name BossBar
extends PanelContainer
## Ein Boss-Lebensbalken (Ticket #75), Eintrag im Stapel oben mittig
## (BossBarStack). Zeigt einen Gegner mit Rang „Boss“:
## - Leiste BossHealthBar mit Name links und Lebensprozent rechts (beides
##   BossBarText, Prozent aufgerundet wie im Zielrahmen: „73 %“),
## - darunter die Zauberleiste des Bosses (CastBar, 14 px, nur beim Zaubern),
## - darunter seine Auren (AuraBar TARGET, höchstens 6, 24 px), z. B. den
##   Wutanfall. Versteckte Auren erscheinen nie.
## Linksklick wählt den Boss als Ziel (clicked → Targeting.select), Rechtsklick
## tut nichts. Tooltip: Name, Stufe, Rang. Leben, Auren und Zauber kommen vom
## Host (StatsSync, CastSync); rein lokal, nichts wird synchronisiert.

## Linksklick auf den Balken.
signal clicked(unit: Unit)

var _unit: Unit = null
var _stats: CharacterStats = null


func _ready() -> void:
	gui_input.connect(_on_gui_input)
	refresh()


func get_unit() -> Unit:
	return _unit


## Einheit setzen (einmal beim Anlegen durch den Stapel). viewer = eigene
## Figur (eigene Debuffs in der AuraBar zuerst).
func setup(unit: Unit, viewer: Unit) -> void:
	_unit = unit
	_stats = unit.get_stats()
	unit.unit_changed.connect(refresh)
	if _stats != null:
		_stats.resources_changed.connect(_refresh_health)
		_stats.stats_changed.connect(refresh)
	%CastBar.set_unit(unit)
	%AuraBar.set_unit(unit, viewer)
	refresh()


## Name, Tooltip und Leben neu anzeigen.
func refresh() -> void:
	if _unit == null or not is_instance_valid(_unit) or not is_node_ready():
		return
	var unit_name := _unit.get_unit_name()
	%NameLabel.text = unit_name
	tooltip_text = "%s · Stufe %d · %s" % [unit_name, _unit.get_level(),
			UnitFrame.RANK_TEXTS.get(_unit.get_rank(), "")]
	_refresh_health()


## Text der Lebensprozent wie im Zielrahmen: aufgerundet, „100 %“ nur bei vollem Leben.
static func percent_text(health: float, max_health: float) -> String:
	var percent := 100.0 * health / max_health if max_health > 0.0 else 0.0
	return "%d %%" % ceili(percent) if percent < 100.0 else "100 %"


func get_percent_text() -> String:
	return %PercentLabel.text


func get_name_text() -> String:
	return %NameLabel.text


func _refresh_health() -> void:
	if _stats == null or not is_instance_valid(_stats) or not is_node_ready():
		return
	var bar: ProgressBar = %HealthBar
	bar.max_value = maxf(1.0, _stats.max_health)
	bar.value = _stats.health
	%PercentLabel.text = percent_text(_stats.health, _stats.max_health)


func _on_gui_input(event: InputEvent) -> void:
	if _unit != null and is_instance_valid(_unit) and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(_unit)
		accept_event()


func _exit_tree() -> void:
	if _unit != null and is_instance_valid(_unit) and _unit.unit_changed.is_connected(refresh):
		_unit.unit_changed.disconnect(refresh)
	if _stats != null and is_instance_valid(_stats):
		if _stats.resources_changed.is_connected(_refresh_health):
			_stats.resources_changed.disconnect(_refresh_health)
		if _stats.stats_changed.is_connected(refresh):
			_stats.stats_changed.disconnect(refresh)
