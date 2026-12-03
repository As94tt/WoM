class_name BossUseData
extends Resource
## Eine Zeile der Prioritätenliste einer Boss-Phase (Ticket #82). Gleicher
## Aufbau wie eine Zeile in gegner_einsatz.csv (#85), nur als Teil der Phase
## (BossPhaseData.einsatz). Die Zahlen der Fähigkeit (Abklingzeit, Schaden,
## Radius) stehen weiter in faehigkeitswerte.csv.

## ID der Fähigkeit (res://data/abilities/<id>.tres). Sie muss in der Spalte
## faehigkeiten des Gegners (gegner.csv) stehen.
@export var faehigkeit: StringName
## Kleiner zuerst (wie gegner_einsatz.csv).
@export var prioritaet := 10
## Bedingungen „typ:wert|typ:wert“, alle müssen stimmen, leer = immer.
## Typen siehe EnemyAbilityUse (seit #82 auch phasenzeit_min, kampfzeit_min).
@export var bedingungen := ""


## Als Tabellenzeile, damit EnemyAbilityUse.choose sie wie eine Zeile aus
## gegner_einsatz.csv auswerten kann.
func to_row() -> TableRow:
	var row := TableRow.new()
	row.table = "boss_phase"
	row.values = {"faehigkeit": String(faehigkeit), "prioritaet": prioritaet, "bedingungen": bedingungen}
	return row
