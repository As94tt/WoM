class_name PlayerQuests
extends Node
## Quests einer Spielfigur (Ticket #102). Kindknoten „Quests“ der Spielfigur
## (player.tscn), aufgebaut nach dem Muster von PlayerLoot und
## PlayerExperience. Regeln: QuestRules, Inhalte: quests.csv, quest_ziele.csv.
##
## Zustand (QuestRules): {"aktiv": {Quest-ID: [Zähler je Ziel]},
## "abgeschlossen": [Quest-IDs]}. Maßgeblich ist der Stand des Hosts.
##
## Netzwerk (Host entscheidet):
## - Beitreten: Der Charakter bringt seine Quests mit (CharacterData.to_dict →
##   NetPlayerInfo.quests, nur beim Host → set_initial_state). Der Host
##   bereinigt sie (QuestRules.sanitize) und schickt dem Besitzer den
##   bestätigten Stand, sobald dessen Figur bereit ist (_rpc_request_state).
## - Übertragung nur an den Besitzer (_rpc_state mit Ereignissen), kein
##   MultiplayerSynchronizer: Mitspieler sehen fremde Quests nicht.
## - Wünsche des Besitzers an den Host (Peer 1): request_accept,
##   request_abandon, request_turn_in und im Entwickler-Panel request_dev
##   (nur Debug-Build). Der Host prüft, dass der Absender die Figur steuert,
##   dass sie lebt, dass sie gerade mit dem richtigen NPC spricht
##   (Npc.is_talking_with, damit auch die Reichweite), und die Regeln.
## - Kills zählt der Host (QuestService → host_add_kill).
## - Sammeln und Abgabe (Muster der Beute, #38): Das Inventar liegt nur beim
##   Besitzer. Der Host prüft die Abgabe (Kill-Ziele, Auswahl), merkt sie als
##   ausstehend vor und schickt dem Besitzer die Belohnung (_rpc_turn_in). Der
##   Besitzer prüft die Sammelziele, entfernt die Gegenstände, legt die
##   Belohnung hinein und schreibt das Geld gut – passt etwas nicht, bleibt
##   alles, wie es war – und antwortet (_rpc_turn_in_result). Erst bei ok
##   schließt der Host die Quest ab und gewährt die Erfahrung
##   (PlayerExperience.host_grant, SOURCE_QUEST).
## - Questbeute (#103): Der Host würfelt Beute mit quest=<id> nur, solange
##   die Quest aktiv ist und vom Gegenstand noch etwas fehlt
##   (host_loot_context). Den Bestand kennt nur der Besitzer; er meldet ihn
##   dem Host (_rpc_report_stock: Anzahl je Gegenstand seiner aktiven
##   Sammelziele), sobald er sich ändert – nach jeder Inventaränderung und
##   nach jedem Stand vom Host (Annehmen, Abgeben, Abbrechen, Beitritt). Bis
##   zur ersten Meldung gilt „Bestand unbekannt = 0“. Eine falsche Meldung
##   betrifft nur die Beute des Melders.
## - Gespeichert wird beim Besitzer (CharacterData.quests), sobald ein Stand
##   vom Host ankommt; nach einer gelungenen Abgabe schon vorher, damit eine
##   abgegebene Quest nach einem Abbruch der Verbindung nicht erneut belohnt
##   wird.
## - Verlassen: Der Zustand verschwindet mit der Figur; eine ausstehende
##   Abgabe verfällt mit ihr. Offline ist die eigene Instanz der Host.

## Der Stand hat sich geändert (nur beim Besitzer).
signal quests_changed
## Nur beim Besitzer: Quest angenommen.
signal quest_accepted(quest_id: StringName)
## Nur beim Besitzer: Fortschritt eines Ziels (Kill oder Inventar).
signal quest_progress(quest_id: StringName, goal_index: int, progress: int, needed: int)
## Nur beim Besitzer: Quest abgeschlossen (nach der Bestätigung des Hosts).
signal quest_completed(quest_id: StringName)
## Nur beim Besitzer: Quest abgebrochen.
signal quest_abandoned(quest_id: StringName)
## Nur beim Besitzer: Belohnung im Inventar ({"id", "count"}) und Geld, gemeldet
## direkt nach quest_completed.
signal rewards_received(items: Array, money: int)
## Nur beim Besitzer: Wunsch abgelehnt, z. B. „Questlog ist voll.“
signal request_failed(message: String)

const EVENT_ACCEPTED := "accepted"
const EVENT_PROGRESS := "progress"
const EVENT_COMPLETED := "completed"
const EVENT_ABANDONED := "abandoned"
const EVENT_RESET := "reset"
## Höchstens so viele Einträge nimmt der Host in einer Bestandsmeldung an.
const MAX_STOCK_ENTRIES := 256

var _player: PlayerCharacter = null
## Host: maßgeblicher Stand; Besitzer: zuletzt bestätigter Stand.
var _state: Dictionary = QuestRules.empty_state()
## Besitzer: Stand vom Host erhalten (erst danach speichern).
var _confirmed := false
## Besitzer: Inventar des Charakters (Sammelziele, Abgabe).
var _inventory: Inventory = null
## Besitzer: zuletzt gemeldeter Stand der Sammelziele, "quest|index" → Anzahl.
var _collect_seen: Dictionary = {}
## Besitzer: Quests, deren Abgabe gerade im Inventar läuft (keine Meldungen),
## mit der erhaltenen Belohnung [items, money] (gemeldet nach dem Abschluss).
var _turning_in: Dictionary = {}

# --- nur Host ---
var _initial: Dictionary = {}
## Der Besitzer (Client) hat seinen Stand angefordert, seine Figur ist bereit.
var _owner_ready := false
## Ausstehende Abgaben: Quest-ID → gewählter Gegenstand.
var _pending: Dictionary = {}
## Vom Besitzer gemeldeter Bestand der Sammelziele: Gegenstands-ID (String) →
## Anzahl (#103).
var _stock: Dictionary = {}

# --- nur Besitzer (Bestandsmeldung) ---
## Zuletzt gemeldeter Bestand (null = noch nie gemeldet).
var _stock_sent: Variant = null


func _enter_tree() -> void:
	_player = get_parent() as PlayerCharacter


func _ready() -> void:
	if _player == null:
		return
	if Network.is_host():
		host_load(_initial)
	elif _player.is_local():
		_rpc_request_state.rpc_id(1)


## Host (vor dem Erzeugen): Quests des mitgebrachten Charakters.
func set_initial_state(data: Dictionary) -> void:
	_initial = data.duplicate(true)


## Besitzer: Inventar für Sammelziele und Abgabe (GameWorld; Tests eigenes).
func attach_inventory(inventory: Inventory) -> void:
	if _inventory != null and _inventory.changed.is_connected(_on_inventory_changed):
		_inventory.changed.disconnect(_on_inventory_changed)
	_inventory = inventory
	if _inventory != null:
		_inventory.changed.connect(_on_inventory_changed)
	_remember_collect()


func get_inventory() -> Inventory:
	return _inventory


## Besitzer: Stand vom Host bestätigt (vorher zeigen Questgeber weder Zeichen
## noch Quests, #120).
func is_confirmed() -> bool:
	return _confirmed


# --- Lesen (Host und Besitzer) -----------------------------------------------

## Kopie des Stands (Host: maßgeblich, Besitzer: bestätigt).
func get_state() -> Dictionary:
	return _state.duplicate(true)


func is_active(quest_id: StringName) -> bool:
	return QuestRules.is_active(_state, quest_id)


func is_done(quest_id: StringName) -> bool:
	return QuestRules.is_done(_state, quest_id)


func get_active_ids() -> Array[StringName]:
	return QuestRules.active_ids(_state)


func get_done_ids() -> Array[StringName]:
	return QuestRules.done_ids(_state)


## Status einer Quest (beim Besitzer mit den Sammelzielen aus dem Inventar).
func get_status(quest_id: StringName) -> QuestRules.Status:
	return QuestRules.status(_state, quest_id, _level(), _count_callable())


## Fortschritt eines Ziels (Kill-Zähler bzw. Anzahl im eigenen Inventar).
func get_progress(quest_id: StringName, goal_index: int) -> int:
	return QuestRules.goal_progress(_state, quest_id, goal_index, _count_callable())


## Alle Ziele erfüllt (beim Besitzer inklusive Sammelziele).
func is_complete(quest_id: StringName) -> bool:
	return QuestRules.is_complete(_state, quest_id, _count_callable())


## Zielzeilen einer aktiven Quest, z. B. ["Junge Wölfe: 3/6"].
func get_goal_lines(quest_id: StringName) -> PackedStringArray:
	var lines: PackedStringArray = []
	var goals := Data.quest_ziele(quest_id)
	for i in goals.size():
		lines.append(QuestRules.goal_text(goals[i], get_progress(quest_id, i)))
	return lines


## Host: Questkontext für die Beute (LootConditions quest=): aktive Quests
## mit der fehlenden Anzahl je Sammelziel, {Quest-ID: {Gegenstands-ID:
## fehlende Anzahl}} (Quests ohne Sammelziel mit leerem Eintrag). Grundlage
## ist der gemeldete Bestand (unbekannt = 0).
func host_loot_context() -> Dictionary:
	var result: Dictionary = {}
	for quest_id in get_active_ids():
		var missing: Dictionary = {}
		for goal: TableRow in Data.quest_ziele(quest_id):
			if not QuestRules.is_collect(goal):
				continue
			var item := StringName(str(goal.get_value("ziel", "")))
			var left := maxi(0, int(goal.get_value("anzahl", 1)) - int(_stock.get(String(item), 0)))
			missing[item] = maxi(left, int(missing.get(item, 0)))
		result[quest_id] = missing
	return result


## Host: zuletzt gemeldeter Bestand (Gegenstands-ID → Anzahl), Kopie.
func get_reported_stock() -> Dictionary:
	return _stock.duplicate()


## Host: läuft für diese Quest gerade eine Abgabe?
func is_turn_in_pending(quest_id: StringName) -> bool:
	return _pending.has(String(quest_id))


# --- Wünsche (Besitzer → Host) -----------------------------------------------

## Quest beim NPC annehmen (Dialog ab #120). "" = Wunsch gesendet.
func request_accept(quest_id: StringName, npc: Npc) -> String:
	if not _can_request():
		return Inventory.MSG_INVALID
	var reason := QuestRules.accept_reason(_state, quest_id, _level())
	if reason != "":
		request_failed.emit(reason)
		return reason
	var path := str(npc.get_path()) if npc != null and npc.is_inside_tree() else ""
	if Network.is_host():
		_answer(host_accept(quest_id, NodePath(path)))
	else:
		_rpc_accept.rpc_id(1, String(quest_id), path)
	return ""


## Quest abbrechen (Questlog ab #121); der Fortschritt geht verloren.
func request_abandon(quest_id: StringName) -> String:
	if not _can_request():
		return Inventory.MSG_INVALID
	if not is_active(quest_id):
		return QuestRules.MSG_NOT_ACTIVE
	if Network.is_host():
		_answer(host_abandon(quest_id))
	else:
		_rpc_abandon.rpc_id(1, String(quest_id))
	return ""


## Quest beim NPC abgeben; choice = gewählter Gegenstand der Auswahlbelohnung
## (leer, wenn es keine gibt). "" = Wunsch gesendet.
func request_turn_in(quest_id: StringName, npc: Npc, choice: StringName = &"") -> String:
	if not _can_request():
		return Inventory.MSG_INVALID
	var reason := ""
	if not is_active(quest_id):
		reason = QuestRules.MSG_NOT_ACTIVE
	elif not is_complete(quest_id):
		reason = QuestRules.MSG_NOT_COMPLETE
	if reason != "":
		request_failed.emit(reason)
		return reason
	var path := str(npc.get_path()) if npc != null and npc.is_inside_tree() else ""
	if Network.is_host():
		_answer(host_turn_in(quest_id, NodePath(path), choice))
	else:
		_rpc_turn_in_request.rpc_id(1, String(quest_id), path, String(choice))
	return ""


## Entwickler-Panel (nur Debug-Build): „accept“, „abandon“, „turn_in“ (erste
## Auswahlbelohnung), „fill“ (Kill-Ziele erfüllen), „kill“ (value = Pfad des
## Ziels: Kill nur für diese Figur zählen), „reset“ (alle Quests vergessen).
## Annehmen und Abgeben ohne NPC, sonst mit denselben Regeln.
func request_dev(action: String, value: String) -> void:
	if not OS.is_debug_build() or not _can_request():
		return
	if Network.is_host():
		_answer(host_dev(action, value))
	else:
		_rpc_dev.rpc_id(1, action, value)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_state() -> void:
	if not _is_from_owner():
		return
	_owner_ready = true
	_send([])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_accept(quest_id: String, npc_path: String) -> void:
	if _is_from_owner():
		_host_answer(host_accept(StringName(quest_id), NodePath(npc_path)))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_abandon(quest_id: String) -> void:
	if _is_from_owner():
		_host_answer(host_abandon(StringName(quest_id)))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_turn_in_request(quest_id: String, npc_path: String, choice: String) -> void:
	if _is_from_owner():
		_host_answer(host_turn_in(StringName(quest_id), NodePath(npc_path), StringName(choice)))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_dev(action: String, value: String) -> void:
	if OS.is_debug_build() and _is_from_owner():
		_host_answer(host_dev(action, value))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_report_stock(stock: Dictionary) -> void:
	if _is_from_owner():
		host_set_stock(stock)


# --- Host --------------------------------------------------------------------

## Host: Stand eines Charakters übernehmen (Beitreten), bereinigt.
func host_load(data: Dictionary) -> void:
	if not Network.is_host():
		return
	var result := QuestRules.sanitize(data)
	for reason: String in result["removed"]:
		push_warning("Quests von %s: %s, verworfen." % [_player.display_name if _player != null else "?", reason])
	_state = result["state"]
	_pending.clear()
	_send([])


## Host: Bestand der Sammelziele übernehmen (Meldung des Besitzers). Nur
## Gegenstände, die in einem Sammelziel vorkommen, Anzahl ab 0.
func host_set_stock(stock: Dictionary) -> void:
	if not Network.is_host() or stock.size() > MAX_STOCK_ENTRIES:
		return
	var clean: Dictionary = {}
	for key: Variant in stock:
		var item := str(key)
		if Data.gegenstand(StringName(item)) == null or not _is_collect_item(StringName(item)):
			continue
		clean[item] = maxi(0, int(stock[key]))
	_stock = clean


## Host: Quest annehmen. npc_path leer = ohne NPC (nur Entwickler-Panel).
## "" = angenommen, sonst der Grund.
func host_accept(quest_id: StringName, npc_path: NodePath, dev := false) -> String:
	if not Network.is_host() or _player == null:
		return Inventory.MSG_INVALID
	if _player.is_dead():
		return AbilityError.text(AbilityError.Code.DEAD)
	var row := Data.quest(quest_id)
	if row == null:
		return QuestRules.MSG_UNKNOWN
	if not dev:
		var npc_reason := _check_npc(npc_path, StringName(str(row.get_value("geber", ""))))
		if npc_reason != "":
			return npc_reason
	var reason := QuestRules.accept_reason(_state, quest_id, _level())
	if reason != "":
		return reason
	QuestRules.accept(_state, quest_id)
	_send([[EVENT_ACCEPTED, String(quest_id)]])
	return ""


## Host: Quest abbrechen. "" = abgebrochen.
func host_abandon(quest_id: StringName) -> String:
	if not Network.is_host():
		return Inventory.MSG_INVALID
	if is_turn_in_pending(quest_id):
		return QuestRules.MSG_BUSY
	if not QuestRules.abandon(_state, quest_id):
		return QuestRules.MSG_NOT_ACTIVE
	_send([[EVENT_ABANDONED, String(quest_id)]])
	return ""


## Host: Abgabe prüfen und den Besitzer bitten, sie im Inventar auszuführen.
## npc_path leer = ohne NPC (nur Entwickler-Panel). "" = an den Besitzer
## geschickt (abgeschlossen wird erst nach seiner Antwort).
func host_turn_in(quest_id: StringName, npc_path: NodePath, choice: StringName, dev := false) -> String:
	if not Network.is_host() or _player == null:
		return Inventory.MSG_INVALID
	if _player.is_dead():
		return AbilityError.text(AbilityError.Code.DEAD)
	var row := Data.quest(quest_id)
	if row == null:
		return QuestRules.MSG_UNKNOWN
	if not dev:
		var target := str(row.get_value("abgabe", ""))
		if target == "":
			target = str(row.get_value("geber", ""))
		var npc_reason := _check_npc(npc_path, StringName(target))
		if npc_reason != "":
			return npc_reason
	if is_turn_in_pending(quest_id):
		return QuestRules.MSG_BUSY
	var reason := QuestRules.turn_in_reason(_state, quest_id, choice)
	if reason != "":
		return reason
	_pending[String(quest_id)] = String(choice)
	var items := QuestRules.reward_items(quest_id, choice)
	var wire: Array = []
	for item in items:
		wire.append([String(item["id"]), int(item["count"])])
	var money := QuestRules.reward_money(quest_id)
	if _player.peer_id == multiplayer.get_unique_id():
		_apply_turn_in(quest_id, wire, money)
	elif Network.is_peer_in_world(_player.peer_id):
		_rpc_turn_in.rpc_id(_player.peer_id, String(quest_id), wire, money)
	return ""


## Host: Antwort des Besitzers auf eine Abgabe. reason "" = ausgeführt.
func host_turn_in_result(quest_id: StringName, reason: String) -> void:
	if not Network.is_host() or not _pending.has(String(quest_id)):
		return
	_pending.erase(String(quest_id))
	if reason != "" or not QuestRules.is_active(_state, quest_id):
		return
	QuestRules.complete(_state, quest_id)
	_send([[EVENT_COMPLETED, String(quest_id)]])
	var experience := _player.get_experience() if _player != null else null
	var amount := QuestRules.reward_experience(quest_id)
	if experience != null and amount > 0:
		experience.host_grant(amount, PlayerExperience.SOURCE_QUEST, QuestRules.quest_name(quest_id))


## Host: Kill eines Gegners zählen (QuestService). true, wenn sich etwas
## geändert hat.
func host_add_kill(enemy_id: StringName, family: StringName) -> bool:
	if not Network.is_host():
		return false
	var events: Array = []
	for change: Array in QuestRules.add_kill(_state, enemy_id, family):
		events.append([EVENT_PROGRESS, change[0], change[1], change[2]])
	if events.is_empty():
		return false
	_send(events)
	return true


## Host: Aktion des Entwickler-Panels. "" = ausgeführt, sonst der Grund.
func host_dev(action: String, value: String) -> String:
	if not Network.is_host():
		return Inventory.MSG_INVALID
	var quest_id := StringName(value)
	match action:
		"accept":
			return host_accept(quest_id, NodePath(), true)
		"abandon":
			return host_abandon(quest_id)
		"turn_in":
			var choices := QuestRules.reward_choices(quest_id)
			return host_turn_in(quest_id, NodePath(), choices[0] if not choices.is_empty() else &"", true)
		"fill":
			if not is_active(quest_id):
				return QuestRules.MSG_NOT_ACTIVE
			var events: Array = []
			for change: Array in QuestRules.fill_kill_goals(_state, quest_id):
				events.append([EVENT_PROGRESS, change[0], change[1], change[2]])
			if not events.is_empty():
				_send(events)
			return ""
		"kill":
			var enemy := Unit.from_path(get_tree(), NodePath(value)) as Enemy
			if enemy == null:
				return "Kein Gegner als Ziel gewählt."
			host_add_kill(enemy.enemy_id, enemy.get_family())
			return ""
		"reset":
			_state = QuestRules.empty_state()
			_pending.clear()
			_send([[EVENT_RESET]])
			return ""
	push_warning("PlayerQuests: unbekannte Entwickler-Aktion %s." % action)
	return Inventory.MSG_INVALID


## NPC prüfen: existiert, ist der richtige und spricht gerade mit der Figur.
func _check_npc(npc_path: NodePath, expected: StringName) -> String:
	var npc := Unit.from_path(get_tree(), npc_path) as Npc if not npc_path.is_empty() else null
	if npc == null or npc.is_queued_for_deletion() or npc.npc_id != expected:
		return "Diese Quest gibt es hier nicht."
	if not npc.is_talking_with(_player.get_controlling_peer()):
		return AbilityError.text(AbilityError.Code.OUT_OF_RANGE)
	return ""


## Host: Stand und Ereignisse an den Besitzer schicken (nur an ihn).
func _send(events: Array) -> void:
	if not Network.is_host() or _player == null:
		return
	if _player.peer_id == multiplayer.get_unique_id():
		_receive(_state, events)
	elif _owner_ready and Network.is_peer_in_world(_player.peer_id):
		_rpc_state.rpc_id(_player.peer_id, _state, events)


## Host: Ablehnung eines Wunsches dem Besitzer melden.
func _host_answer(reason: String) -> void:
	if reason != "" and _player != null and Network.is_peer_in_world(_player.peer_id):
		_rpc_failed.rpc_id(_player.peer_id, reason)


# --- Host → Besitzer ---------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _rpc_state(state: Dictionary, events: Array) -> void:
	if multiplayer.get_remote_sender_id() == 1 and _player != null and _player.is_local():
		_receive(QuestRules.sanitize(state)["state"], events)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_failed(reason: String) -> void:
	if multiplayer.get_remote_sender_id() == 1 and _player != null and _player.is_local():
		request_failed.emit(reason)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_turn_in(quest_id: String, items: Array, money: int) -> void:
	if multiplayer.get_remote_sender_id() == 1 and _player != null and _player.is_local():
		_apply_turn_in(StringName(quest_id), items, money)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_turn_in_result(quest_id: String, reason: String) -> void:
	if _is_from_owner():
		host_turn_in_result(StringName(quest_id), reason)


# --- Besitzer ----------------------------------------------------------------

## Besitzer: bestätigten Stand übernehmen, speichern und Ereignisse melden.
func _receive(state: Dictionary, events: Array) -> void:
	if state != _state:
		_state = state
	_confirmed = true
	_save_to_character(_state)
	for event: Array in events:
		if event.is_empty():
			continue
		var quest_id := StringName(str(event[1])) if event.size() > 1 else &""
		match str(event[0]):
			EVENT_ACCEPTED:
				quest_accepted.emit(quest_id)
			EVENT_PROGRESS:
				var goals := Data.quest_ziele(quest_id)
				var index := int(event[2])
				if index >= 0 and index < goals.size():
					quest_progress.emit(quest_id, index, int(event[3]), int(goals[index].get_value("anzahl", 1)))
			EVENT_COMPLETED:
				var received: Variant = _turning_in.get(String(quest_id))
				_turning_in.erase(String(quest_id))
				quest_completed.emit(quest_id)
				if received is Array and not (received as Array).is_empty():
					rewards_received.emit(received[0], received[1])
			EVENT_ABANDONED:
				quest_abandoned.emit(quest_id)
	_remember_collect()
	_report_stock()
	quests_changed.emit()


## Besitzer: Abgabe im eigenen Inventar ausführen und dem Host antworten.
## items: [[ID, Anzahl], …].
func _apply_turn_in(quest_id: StringName, items: Array, money: int) -> void:
	var rewards: Array = []
	for entry: Variant in items:
		if entry is Array and (entry as Array).size() >= 2:
			rewards.append({"id": StringName(str(entry[0])), "count": int(entry[1])})
	_turning_in[String(quest_id)] = []
	var reason := QuestRules.apply_turn_in(_inventory, quest_id, rewards, money)
	if reason == "":
		# Schon jetzt als abgeschlossen speichern (siehe oben). Die Belohnung
		# wird mit dem Abschluss gemeldet (Reihenfolge im Log).
		var saved := _state.duplicate(true)
		QuestRules.complete(saved, quest_id)
		_save_to_character(saved)
		_turning_in[String(quest_id)] = [rewards, money]
	else:
		_turning_in.erase(String(quest_id))
		request_failed.emit(reason)
	if Network.is_host():
		host_turn_in_result(quest_id, reason)
	else:
		_rpc_turn_in_result.rpc_id(1, String(quest_id), reason)


## Besitzer: Inventar geändert – Fortschritt der Sammelziele melden.
func _on_inventory_changed() -> void:
	if not _confirmed:
		return
	_report_stock()
	for quest_id in get_active_ids():
		if _turning_in.has(String(quest_id)):
			continue
		var goals := Data.quest_ziele(quest_id)
		for i in goals.size():
			if not QuestRules.is_collect(goals[i]):
				continue
			var key := "%s|%d" % [quest_id, i]
			var progress := get_progress(quest_id, i)
			if int(_collect_seen.get(key, -1)) != progress:
				_collect_seen[key] = progress
				quest_progress.emit(quest_id, i, progress, int(goals[i].get_value("anzahl", 1)))
				quests_changed.emit()


## Besitzer: Bestand der Gegenstände aller aktiven Sammelziele, ID (String)
## → Anzahl im Inventar.
func get_collect_stock() -> Dictionary:
	var stock: Dictionary = {}
	for quest_id in get_active_ids():
		for goal: TableRow in Data.quest_ziele(quest_id):
			if QuestRules.is_collect(goal):
				var item := StringName(str(goal.get_value("ziel", "")))
				stock[String(item)] = _inventory.count_item(item) if _inventory != null else 0
	return stock


## Besitzer: Bestand dem Host melden, wenn er sich seit der letzten Meldung
## geändert hat (Questbeute, #103).
func _report_stock() -> void:
	if _player == null or not _player.is_local() or not _confirmed or not is_inside_tree():
		return
	var stock := get_collect_stock()
	if _stock_sent is Dictionary and _stock_sent == stock:
		return
	_stock_sent = stock
	if Network.is_host():
		host_set_stock(stock)
	else:
		_rpc_report_stock.rpc_id(1, stock)


## Besitzer: aktuellen Stand der Sammelziele merken (ohne Meldung).
func _remember_collect() -> void:
	_collect_seen.clear()
	for quest_id in get_active_ids():
		var goals := Data.quest_ziele(quest_id)
		for i in goals.size():
			if QuestRules.is_collect(goals[i]):
				_collect_seen["%s|%d" % [quest_id, i]] = get_progress(quest_id, i)


## Besitzer: Quests in den eigenen Charakter schreiben und speichern
## (Testcharaktere nie, siehe Network.save_local_character).
func _save_to_character(state: Dictionary) -> void:
	if _player == null or not _player.is_local() or not _confirmed:
		return
	var c := Network.get_local_character()
	if c == null or c.quests == state:
		return
	c.quests = state.duplicate(true)
	Network.save_local_character()


# --- Intern ------------------------------------------------------------------

func _can_request() -> bool:
	return _player != null and _player.is_local() and is_inside_tree()


## Ablehnung bei eigener Instanz als Host direkt melden.
func _answer(reason: String) -> void:
	if reason != "":
		request_failed.emit(reason)


func _is_from_owner() -> bool:
	return Network.is_host() and _player != null \
			and multiplayer.get_remote_sender_id() == _player.get_controlling_peer()


func _level() -> int:
	return _player.level if _player != null else 1


## Kommt der Gegenstand in irgendeinem Sammelziel vor?
func _is_collect_item(item: StringName) -> bool:
	for goal: TableRow in Data.rows_where("quest_ziele", "ziel", item):
		if QuestRules.is_collect(goal):
			return true
	return false


func _count_callable() -> Callable:
	return _inventory.count_item if _inventory != null else Callable()
