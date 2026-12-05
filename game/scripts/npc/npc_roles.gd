class_name NpcRoles
extends RefCounted
## Registrierung der NPC-Rollen (Ticket #28): die einzige Stelle, die eine
## Rollen-ID aus npc_rollen.csv auf ihr Skript (Unterklasse von NpcRole)
## abbildet. Eine neue Rolle (Händler #116, Lehrer #117, Questgeber #102 …)
## ist ein neues Skript in scripts/npc/roles/ plus eine Zeile in ROLES.
## Die Datenprüfung (NpcDataCheck) meldet Rollen-IDs, die hier fehlen.

const ROLES := {
	&"einfach": preload("res://scripts/npc/roles/simple_role.gd"),
	&"questgeber": preload("res://scripts/npc/roles/quest_giver_role.gd"),
	&"haendler": preload("res://scripts/npc/roles/merchant_role.gd"),
	&"lehrer": preload("res://scripts/npc/roles/trainer_role.gd"),
}

## Zur Laufzeit ergänzte Rollen (nur Tests und Werkzeuge).
static var _extra: Dictionary = {}


static func has_role(role_id: StringName) -> bool:
	return ROLES.has(role_id) or _extra.has(role_id)


## Alle registrierten Rollen-IDs.
static func get_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in ROLES:
		result.append(id)
	for id: StringName in _extra:
		if not result.has(id):
			result.append(id)
	return result


## Neue Rolle aus einer Zeile von npc_rollen.csv; null bei unbekannter Rolle.
static func create(row: TableRow) -> NpcRole:
	var role_id := StringName(str(row.get_value("rolle", ""))) if row != null else &""
	var script: Script = _extra.get(role_id, ROLES.get(role_id))
	if script == null:
		return null
	var role := script.new() as NpcRole
	if role == null:
		return null
	role.role_id = role_id
	role.setup(row)
	return role


## Rolle zur Laufzeit ergänzen (Tests); script muss NpcRole erweitern.
static func register(role_id: StringName, script: Script) -> void:
	_extra[role_id] = script


static func unregister(role_id: StringName) -> void:
	_extra.erase(role_id)
