class_name BossPhaseData
extends Resource
## Eine Phase eines Bosskampfs (Ticket #82), eingetragen in
## AiProfileData.phasen. Die Phasen eines Profils stehen in der Reihenfolge
## des Kampfs; die erste gilt ab Kampfbeginn (leben_unter 100).
##
## Ablauf (BossEncounter, nur Host): Fällt das Leben unter leben_unter einer
## späteren Phase, wechselt der Boss in sie. Phasen gehen nur vorwärts, auch
## wenn er geheilt wird; erst das Zurücksetzen (Wipe) setzt wieder Phase 1.
## Werden mehrere Phasen auf einmal übersprungen, gilt nur beim_start der
## neuen Phase.
##
## Solange der Boss in einer Phase ist, ersetzt ihre Prioritätenliste
## (einsatz) die allgemeine Liste aus gegner_einsatz.csv.

## Kurzname, z. B. &"phase_1" (Overlay und Log).
@export var id: StringName
## Lebensanteil in Prozent, unter dem die Phase beginnt (erste Phase: 100).
@export_range(0.0, 100.0, 0.1) var leben_unter := 100.0
## Eigene Prioritätenliste der Phase (kleinere Priorität zuerst).
@export var einsatz: Array[BossUseData] = []
## Fähigkeiten, die der Host beim Eintritt sofort wirkt (ohne Priorität und
## Bedingung) ohne Ziel, also auf sich selbst bzw. um sich herum.
@export var beim_start: Array[StringName] = []
## Spruch beim Eintritt: Sprechblase über dem Boss (#80, an alle), dazu im
## F8-Overlay und im Log. Leer = keiner.
@export_multiline var spruch := ""

var _rows: Array[TableRow] = []
var _rows_ready := false


## Prioritätenliste als Tabellenzeilen, nach prioritaet sortiert (bei
## Gleichstand die Reihenfolge in einsatz).
func get_rows() -> Array[TableRow]:
	if _rows_ready:
		return _rows
	var indexed: Array = []
	for i in einsatz.size():
		if einsatz[i] != null:
			indexed.append([einsatz[i].prioritaet, i, einsatz[i].to_row()])
	indexed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	_rows.clear()
	for entry: Array in indexed:
		_rows.append(entry[2])
	_rows_ready = true
	return _rows
