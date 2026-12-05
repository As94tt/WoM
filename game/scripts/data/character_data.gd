class_name CharacterData
extends Resource
## Ein gespeicherter Spielercharakter (Ticket #6). Liegt lokal unter
## user://characters/, eine Datei pro Charakter (siehe CharacterStore).
## Volk und Klasse sind nur als ID gespeichert; die Daten dazu liefert GameData.
## Seit #20 auch Spezialisierung, Talentränge, freigeschaltete Spezialisierungen
## und Bonuspunkte; sie gehen beim Beitreten mit to_dict() an den Host und
## werden gespeichert, sobald der Host eine Änderung bestätigt (PlayerTalents).
## Ebenso seit #29 die Ausrüstung (PlayerEquipment) und seit #102 die Quests
## (PlayerQuests).

enum Gender { MALE, FEMALE }

@export var character_name: String
@export var race_id: StringName
@export var gender: Gender = Gender.MALE
@export var class_id: StringName
@export var level: int = 1
## Gesammelte Erfahrung innerhalb der Stufe (#27). Geht beim Beitreten an den
## Host; gespeichert wird, sobald der Host Erfahrung oder Stufe bestätigt
## (PlayerExperience).
@export var experience: int = 0
## Unix-Zeit, zu der zuletzt mit dem Charakter gespielt wurde (0 = nie).
@export var last_played: int = 0
## Belegung der Aktionsleisten (#21, ActionBarLayout.to_save): je Leiste
## 12 Einträge wie „ability:feuerball“ oder „“ (leer). Leer (keine Leisten)
## = noch nie belegt; dann bekommt der Charakter beim Betreten der Welt die
## Standardbelegung (neue und bestehende Charaktere). Bleibt lokal und wird
## nicht an den Host übertragen.
@export var action_bars: Array[PackedStringArray] = []

@export_group("Spezialisierung und Talente (#20)")
## Gewählte Spezialisierung (SpecializationData.id, leer = keine).
@export var specialization_id: StringName = &""
## Ränge der Talente im Baum der Spezialisierung: Talent-ID → Rang.
@export var talent_ranks: Dictionary = {}
## Freigeschaltete gesperrte Spezialisierungen (vorerst nur über das
## Entwickler-Panel).
@export var unlocked_specializations: PackedStringArray = []
## Zusätzliche Talentpunkte aus dem Entwickler-Panel.
@export var bonus_talent_points: int = 0
@export_group("")

@export_group("Inventar (#18)")
## Inventar im Format von Inventory.to_save(): Taschen-IDs und je Behälter die
## Plätze als [ID, Anzahl]. Leer = neuer Charakter (leerer Rucksack). Bleibt
## lokal und wird nicht an den Host übertragen (noch keine Synchronisierung).
@export var inventory: Dictionary = {}
## Geld in Kupfer (100 Kupfer = 1 Silber, 100 Silber = 1 Gold).
@export var money_copper: int = 0
@export_group("")

@export_group("Ausrüstung (#29)")
## Angelegte Gegenstände: Platz-ID → Gegenstands-ID (Strings, nur belegte
## Plätze), Format von PlayerEquipment.equipment_state. Geht beim Beitreten
## an den Host, der sie prüft; gespeichert wird der bestätigte Stand.
@export var equipment: Dictionary = {}
@export_group("")

@export_group("Quests (#102)")
## Angenommene und abgeschlossene Quests im Format von QuestRules:
## {"aktiv": {Quest-ID: [Zähler je Ziel]}, "abgeschlossen": [Quest-IDs]}.
## Geht beim Beitreten an den Host, der sie bereinigt (QuestRules.sanitize);
## gespeichert wird der bestätigte Stand (PlayerQuests).
@export var quests: Dictionary = {}
@export_group("")

## Datei, aus der der Charakter geladen bzw. in die er gespeichert wurde.
## Wird von CharacterStore gesetzt und nicht mitgespeichert.
var storage_path: String = ""
## Nur für diese Sitzung (Testcharakter der Startparameter, #30); wird nie
## gespeichert.
var is_temporary := false


## Volk-Daten oder null, wenn die ID unbekannt ist.
func get_race() -> RaceData:
	return GameData.get_race(race_id)


## Klassen-Daten oder null, wenn die ID unbekannt ist.
func get_class_data() -> ClassData:
	return GameData.get_class_data(class_id)


## Testcharakter für die Startparameter --host/--join ohne --character (#30):
## Mensch, männlich, Magier, Stufe 1, Name „Test“ plus Zufallszahl. Wird nicht
## gespeichert.
static func make_test_character() -> CharacterData:
	var c := CharacterData.new()
	c.character_name = "Test%d" % randi_range(100, 999)
	c.race_id = &"human"
	c.gender = Gender.MALE
	c.class_id = &"mage"
	c.level = 1
	c.is_temporary = true
	return c


## Für die Übertragung beim Beitreten (#30): nur einfache Typen,
## damit es per RPC verschickt werden kann.
func to_dict() -> Dictionary:
	return {
		"character_name": character_name,
		"race_id": String(race_id),
		"gender": int(gender),
		"class_id": String(class_id),
		"level": level,
		"experience": experience,
		"last_played": last_played,
		"talents": get_talent_dict(),
		"equipment": get_equipment_dict(),
		"quests": get_quest_dict(),
	}


## Ausrüstung (#29) als einfache Strings (Platz → Gegenstand).
func get_equipment_dict() -> Dictionary:
	return clean_equipment(equipment)


## Nur Einträge mit Text als Schlüssel und Wert (leere fallen weg).
static func clean_equipment(data: Variant) -> Dictionary:
	var result := {}
	if data is Dictionary:
		for key: Variant in (data as Dictionary).keys():
			var item := str(data[key])
			if str(key) != "" and item != "":
				result[str(key)] = item
	return result


## Quests (#102) nur mit einfachen Typen (siehe clean_quests).
func get_quest_dict() -> Dictionary:
	return clean_quests(quests)


## Quests (#102) in der Form {"aktiv": {String: Array[int]}, "abgeschlossen":
## Array[String]}; alles andere fällt weg. Ob es die Quests gibt, prüft der
## Host (QuestRules.sanitize).
static func clean_quests(data: Variant) -> Dictionary:
	var active := {}
	var done: Array = []
	if data is Dictionary:
		var active_data: Variant = (data as Dictionary).get("aktiv", {})
		if active_data is Dictionary:
			for key: Variant in (active_data as Dictionary).keys():
				var counts: Array = []
				var list: Variant = active_data[key]
				if list is Array or list is PackedInt32Array or list is PackedInt64Array:
					for value: Variant in list:
						counts.append(int(value) if value is int or value is float else 0)
				if str(key) != "":
					active[str(key)] = counts
		var done_data: Variant = (data as Dictionary).get("abgeschlossen", [])
		if done_data is Array or done_data is PackedStringArray:
			for entry: Variant in done_data:
				if str(entry) != "" and not done.has(str(entry)):
					done.append(str(entry))
	return {"aktiv": active, "abgeschlossen": done}


## Spezialisierung und Talente (#20) im Format von PlayerTalents.talent_state:
## {"spec", "ranks", "unlocked", "bonus"} – nur einfache Typen. Wird beim
## Beitreten an den Host übertragen, der damit rechnet.
func get_talent_dict() -> Dictionary:
	return {
		"spec": String(specialization_id),
		"ranks": TalentRules.clean_ranks(talent_ranks),
		"unlocked": Array(unlocked_specializations),
		"bonus": maxi(0, bonus_talent_points),
	}


## Gegenstück zu get_talent_dict() (bestätigter Stand vom Host).
func set_talent_dict(data: Dictionary) -> void:
	specialization_id = StringName(str(data.get("spec", "")))
	talent_ranks = TalentRules.clean_ranks(data.get("ranks", {}))
	var unlocked := PackedStringArray()
	var list: Variant = data.get("unlocked", [])
	if list is Array or list is PackedStringArray:
		for entry: Variant in list:
			unlocked.append(str(entry))
	unlocked_specializations = unlocked
	bonus_talent_points = maxi(0, int(data.get("bonus", 0)))


## Gegenstück zu to_dict(). Fehlende Felder bekommen Standardwerte; Volk und
## Klasse prüft der Aufrufer (in M1 der Host) gegen GameData.
static func from_dict(data: Dictionary) -> CharacterData:
	var c := CharacterData.new()
	c.character_name = str(data.get("character_name", ""))
	c.race_id = StringName(str(data.get("race_id", "")))
	c.gender = clampi(int(data.get("gender", Gender.MALE)), Gender.MALE, Gender.FEMALE) as Gender
	c.class_id = StringName(str(data.get("class_id", "")))
	c.level = maxi(1, int(data.get("level", 1)))
	c.experience = maxi(0, int(data.get("experience", 0)))
	c.last_played = maxi(0, int(data.get("last_played", 0)))
	var talents: Variant = data.get("talents", {})
	if talents is Dictionary:
		c.set_talent_dict(talents)
	c.equipment = clean_equipment(data.get("equipment", {}))
	c.quests = clean_quests(data.get("quests", {}))
	return c
