class_name PartyFrames
extends VBoxContainer
## Gruppenrahmen im HUD (Ticket #104, „PartyFrames“ in hud.tscn), links unter
## dem Spielerrahmen. Die Sitzung ist die Gruppe (Party): je anderem Spieler
## ein UnitFrame im Modus PARTY, höchstens Party.MAX_SHOWN, in
## Beitrittsreihenfolge – dieselbe Reihenfolge wie F2–F5
## (Targeting.select_party_member). Solo bzw. offline ist nichts zu sehen.
##
## Rein lokal: Name und Stufe kommen von der Figur (Spielerliste), Leben,
## Ressourcen und Auren über StatsSync/UnitCombat vom Host, die Entfernung aus
## den übertragenen Positionen. Nichts wird synchronisiert, es gibt keine
## eigene RPC. Die Liste wird bei Network.players_changed und zusätzlich alle
## POLL_INTERVAL Sekunden geprüft, weil die Figur eines Neuen ein paar Bilder
## nach der Spielerliste ankommen kann. Rahmen eines toten oder entfernten
## Mitglieds bleiben stehen (grau bzw. abgedunkelt, siehe UnitFrame); wer die
## Sitzung verlässt, verschwindet.
##
## Linksklick auf einen Rahmen meldet member_clicked; das HUD wählt damit das
## Ziel (Targeting.select).

## Linksklick auf den Rahmen eines Mitglieds.
signal member_clicked(unit: Unit)

const FRAME_SCENE := preload("res://scenes/ui/hud/unit_frame.tscn")
const POLL_INTERVAL := 0.2

var _viewer: Unit = null
## Angezeigte Mitglieder in Reihenfolge. Ungetypt, weil ein Eintrag zwischen
## zwei Abfragen freigegeben sein kann.
var _members: Array = []
var _poll_left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	Network.players_changed.connect(refresh)


func _process(delta: float) -> void:
	_poll_left -= delta
	if _poll_left > 0.0:
		return
	_poll_left = POLL_INTERVAL
	refresh()


## Eigene Figur (Entfernung, eigene Debuffs zuerst).
func setup(viewer: Unit) -> void:
	_viewer = viewer
	_members.clear()
	refresh()


## Mitgliederliste neu abfragen und die Rahmen nur bei Änderung neu bauen.
func refresh() -> void:
	if not is_inside_tree():
		return
	var members: Array = []
	if _viewer != null and is_instance_valid(_viewer):
		members.assign(Party.get_members(get_tree()))
	if _same_members(members):
		return
	_rebuild(members)


func get_frames() -> Array[UnitFrame]:
	var result: Array[UnitFrame] = []
	for child in get_children():
		var frame := child as UnitFrame
		if frame != null and not frame.is_queued_for_deletion():
			result.append(frame)
	return result


## Angezeigte Mitglieder (Reihenfolge wie die Rahmen).
func get_members() -> Array[PlayerCharacter]:
	var result: Array[PlayerCharacter] = []
	for member: Variant in _members:
		if is_instance_valid(member):
			result.append(member)
	return result


func _same_members(members: Array) -> bool:
	if members.size() != _members.size():
		return false
	for i in members.size():
		if not is_instance_valid(_members[i]) or members[i] != _members[i]:
			return false
	return true


func _rebuild(members: Array) -> void:
	for child in get_children():
		remove_child(child)
		# Verbindungen zur Figur sofort lösen (queue_free wirkt erst später).
		if child is UnitFrame:
			(child as UnitFrame).set_unit(null)
		child.queue_free()
	_members = members
	for member: PlayerCharacter in members:
		var frame: UnitFrame = FRAME_SCENE.instantiate()
		frame.mode = UnitFrame.Mode.PARTY
		add_child(frame)
		frame.set_viewer(_viewer)
		frame.set_unit(member)
		frame.clicked.connect(member_clicked.emit)
	visible = not members.is_empty()
