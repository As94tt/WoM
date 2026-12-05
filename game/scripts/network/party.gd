class_name Party
extends RefCounted
## Gruppe (Ticket #104): Die Sitzung ist die Gruppe. Eine Sitzung hat
## höchstens 5 Spieler, also gibt es genau eine Gruppe; Einladen, Gruppenleiter
## und Entfernen entfallen (Verlassen = Sitzung verlassen). Es gibt deshalb
## keinen eigenen Gruppenzustand und nichts Neues zu übertragen: Die Liste
## kommt aus Network.get_players() (vom Host verteilt).
##
## Hier steht nur, was Gruppenrahmen (PartyFrames) und Zielauswahl (F2–F5,
## Targeting.select_party_member) gemeinsam brauchen, damit beide immer
## dieselbe Reihenfolge haben:
## - Mitglieder = alle anderen Spieler, die die Welt betreten haben, in
##   Beitrittsreihenfolge (NetPlayerInfo.join_order, vom Host vergeben),
##   höchstens MAX_SHOWN; nur solche, deren Figur bei diesem Rechner schon
##   existiert (der Spawner kann ein paar Bilder nach der Spielerliste kommen).
## - Reichweite = gruppe_erfahrung_radius (LevelRules.group_radius), derselbe
##   Wert, mit dem der Host Erfahrung, Beute und Questkills verteilt
##   (ExperienceService). Die Anzeige misst von der eigenen Figur aus, der
##   Host vom getöteten Gegner; sie ist also ein Hinweis, keine Garantie.
##
## Wer Erfahrung, Beute und Questkills bekommt, entscheidet weiter allein der
## Host über ExperienceService.get_group_members / get_eligible.

## Höchstzahl der Gruppenrahmen bzw. F2–F5 (eigene Figur nicht mitgezählt).
const MAX_SHOWN := 4


## Spielerliste ohne local_peer_id und ohne Spieler außerhalb der Welt, in
## Beitrittsreihenfolge (bei gleicher Nummer nach Peer-ID), höchstens MAX_SHOWN.
static func order_infos(players: Array[NetPlayerInfo], local_peer_id: int) -> Array[NetPlayerInfo]:
	var result: Array[NetPlayerInfo] = []
	for info in players:
		if info != null and info.peer_id != local_peer_id and info.in_world:
			result.append(info)
	result.sort_custom(func(a: NetPlayerInfo, b: NetPlayerInfo) -> bool:
		if a.join_order != b.join_order:
			return a.join_order < b.join_order
		return a.peer_id < b.peer_id)
	if result.size() > MAX_SHOWN:
		result.resize(MAX_SHOWN)
	return result


## Figuren zu infos (Reihenfolge bleibt), nur solche aus figures; fehlende
## Figuren werden übersprungen.
static func match_figures(infos: Array[NetPlayerInfo], figures: Array) -> Array[PlayerCharacter]:
	var by_peer := {}
	for node: Variant in figures:
		var figure := node as PlayerCharacter
		if figure != null and is_instance_valid(figure) and figure.is_inside_tree() \
				and not figure.is_queued_for_deletion():
			by_peer[figure.peer_id] = figure
	var result: Array[PlayerCharacter] = []
	for info in infos:
		if by_peer.has(info.peer_id):
			result.append(by_peer[info.peer_id])
	return result


## Gruppenmitglieder dieses Rechners (ohne die eigene Figur), wie sie
## Gruppenrahmen und F2–F5 zeigen. Offline bzw. allein: leer.
static func get_members(tree: SceneTree) -> Array[PlayerCharacter]:
	var infos := order_infos(Network.get_players(), Network.get_local_peer_id())
	if infos.is_empty() or tree == null:
		var none: Array[PlayerCharacter] = []
		return none
	return match_figures(infos, Unit.all_units(tree))


## Mitglied Nummer index (1 = erstes, wie F2) oder null.
static func get_member(tree: SceneTree, index: int) -> PlayerCharacter:
	var members := get_members(tree)
	return members[index - 1] if index >= 1 and index <= members.size() else null


## true, wenn member nah genug an viewer steht, um Erfahrung und Beute zu
## teilen (gruppe_erfahrung_radius, Mittelpunkt zu Mittelpunkt wie beim Host).
static func is_in_range(viewer: Node3D, member: Node3D) -> bool:
	if viewer == null or member == null or not is_instance_valid(viewer) or not is_instance_valid(member) \
			or not viewer.is_inside_tree() or not member.is_inside_tree():
		return false
	return viewer.global_position.distance_to(member.global_position) <= LevelRules.group_radius()
