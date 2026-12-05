class_name NpcMarker
extends Label3D
## Zeichen über dem Kopf eines NPCs (Ticket #120, Graubox): Label3D „Marker“
## unter dem MarkerAnchor des NPCs (npc.tscn). Zeigt das wichtigste Zeichen
## der Rollen (Npc.get_marker) für die eigene Figur:
##   „!“ verfügbar (UnitColors/quest_available),
##   „?“ abgebbar (UnitColors/quest_complete),
##   „?“ in Arbeit (UnitColors/quest_progress, gedämpft und kleiner).
## Zweites Signal neben der Farbe sind Zeichenform und Größe. Farben nur aus
## dem Theme (Platzhalter, endgültig OFFEN); Größe und Schrift in npc.tscn:
## feste Bildschirmgröße (fixed_size), der Anker liegt auf Höhe der
## Namensplakette, der Versatz (offset) hebt das Zeichen über die Plakette.
##
## Rein lokal: Jede Instanz rechnet aus dem eigenen, vom Host bestätigten
## Stand (PlayerQuests); Mitspieler sehen fremde Zeichen nicht. Aktualisiert
## bei PlayerQuests.quests_changed (Annahme, Kill- und Inventarfortschritt,
## Abgabe, Beitritt) und bei Stufenänderungen der eigenen Figur. Gibt es die
## eigene Figur noch nicht (Beitritt), sucht der Marker sie regelmäßig.

const TEXTS := {
	NpcRole.MARKER_AVAILABLE: "!",
	NpcRole.MARKER_COMPLETE: "?",
	NpcRole.MARKER_PROGRESS: "?",
}
## Größe des Zeichens „in Arbeit“ (Anteil), damit es nicht nur an der Farbe
## erkennbar ist.
const PROGRESS_SCALE := 0.75
## Sekunden zwischen zwei Suchen nach der eigenen Figur.
const SEARCH_INTERVAL := 0.5

var _player: PlayerCharacter = null
var _marker: StringName = NpcRole.MARKER_NONE
var _search_left := 0.0


func _ready() -> void:
	text = ""
	visible = false
	refresh()


func _process(delta: float) -> void:
	if _player != null and is_instance_valid(_player):
		set_process(false)
		return
	_search_left -= delta
	if _search_left > 0.0:
		return
	_search_left = SEARCH_INTERVAL
	var local := Unit.local_player(get_tree()) as PlayerCharacter if is_inside_tree() else null
	if local != null:
		set_player(local)


## Eigene Figur, für die das Zeichen gilt (sonst sucht der Marker sie selbst).
func set_player(player: PlayerCharacter) -> void:
	if _player == player:
		refresh()
		return
	_disconnect_player()
	_player = player
	if _player != null:
		var quests := _player.get_quests()
		if quests != null:
			quests.quests_changed.connect(refresh)
		var stats := _player.get_stats()
		if stats != null:
			stats.level_changed.connect(_on_level_changed)
		_player.tree_exiting.connect(_on_player_exiting)
	set_process(_player == null)
	refresh()


## Zeichen neu berechnen.
func refresh() -> void:
	var npc := _get_npc()
	var player := _player if _player != null and is_instance_valid(_player) else null
	_marker = npc.get_marker(player) if npc != null and player != null else NpcRole.MARKER_NONE
	text = str(TEXTS.get(_marker, ""))
	visible = text != ""
	if visible:
		modulate = UnitColors.quest_marker_color(_marker)
		scale = Vector3.ONE * (PROGRESS_SCALE if _marker == NpcRole.MARKER_PROGRESS else 1.0)


## Aktuelles Zeichen (NpcRole.MARKER_*), für Tests und Bildschirmfotos.
func get_marker() -> StringName:
	return _marker


func _get_npc() -> Npc:
	var node := get_parent()
	while node != null and not node is Npc:
		node = node.get_parent()
	return node as Npc


func _on_level_changed(_level: int, _previous: int) -> void:
	refresh()


func _on_player_exiting() -> void:
	_disconnect_player()
	_player = null
	if is_inside_tree():
		set_process(true)
	refresh()


func _disconnect_player() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var quests := _player.get_quests()
	if quests != null and quests.quests_changed.is_connected(refresh):
		quests.quests_changed.disconnect(refresh)
	var stats := _player.get_stats()
	if stats != null and stats.level_changed.is_connected(_on_level_changed):
		stats.level_changed.disconnect(_on_level_changed)
	if _player.tree_exiting.is_connected(_on_player_exiting):
		_player.tree_exiting.disconnect(_on_player_exiting)
