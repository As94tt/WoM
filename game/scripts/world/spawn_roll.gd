class_name SpawnRoll
extends RefCounted
## Würfel-Logik der Spawnbereiche (Ticket #142, aus EnemySpawnManager
## herausgezogen): was auf einem Platz erscheint (Gegnerart nach Gewichtung,
## Stufe, seltener Gegner). Gemeinsam genutzt vom Spiel (EnemySpawnManager,
## nur auf dem Host) und von der Spawner-Vorschau im Bau-Modus
## (BuildSpawnerPreview, offline).
##
## Eingabe sind die Spaltenwerte einer Spawngruppe (values: Spalte → Wert im
## Typ laut Schema, wie TableRow.values), nicht die Tabellenzeile selbst:
## Das Spiel gibt die geladene Zeile, die Vorschau den ungespeicherten Stand
## aus dem Spawner-Panel (values_from_cells).
##
## Die Reihenfolge der Zufallsaufrufe ist Teil des Verhaltens (gleicher
## Startwert = gleiche Gegner): erst der Seltenen-Wurf (randf, nur bei
## selten_chance > 0, ohne lebenden Seltenen und nicht auf dem Zeit-Platz),
## dann die Gegnerart (randf), dann die Stufe (randi_range). Ein seltener
## Gegner ohne eigene Stufe würfelt nur die Stufe.


## Was auf dem Platz erscheinen soll: [Gegner-ID, Stufe, selten].
## rare_blocked: Im Bereich lebt schon ein seltener Gegner (kein
## Chance-Wurf). rare_timer: zusätzlicher Platz des seltenen Gegners nach
## Zeit (selten_zeit_*), dort erscheint immer der seltene.
static func choose(values: Dictionary, rng: RandomNumberGenerator, rare_blocked: bool,
		rare_timer: bool) -> Array:
	if values.is_empty():
		return [&"", 1, false]
	var low := int(values.get("stufe_min", 1))
	var high := maxi(low, int(values.get("stufe_max", low)))
	var rare_id := StringName(str(values.get("selten_gegner", "")))
	var rare_level := int(values.get("selten_stufe", 0))
	var rare := false
	if rare_id != &"":
		if rare_timer:
			rare = true
		elif float(values.get("selten_chance", 0.0)) > 0.0 and not rare_blocked:
			rare = rng.randf() * 100.0 < float(values.get("selten_chance", 0.0))
	if rare:
		return [rare_id, rare_level if rare_level > 0 else rng.randi_range(low, high), true]
	return [pick_weighted(values.get("gegner", {}), rng.randf()), rng.randi_range(low, high), false]


## Gegnertyp nach Gewichtung (Werte-Paare gegner_id:gewichtung), roll in
## [0, 1). Leer, wenn kein Gewicht über 0.
static func pick_weighted(weights: Dictionary, roll: float) -> StringName:
	var total := 0.0
	for id: String in weights:
		total += maxf(0.0, float(weights[id]))
	if total <= 0.0:
		return &""
	var threshold := roll * total
	var last := &""
	for id: String in weights:
		var weight := maxf(0.0, float(weights[id]))
		if weight <= 0.0:
			continue
		last = StringName(id)
		if threshold < weight:
			return last
		threshold -= weight
	return last


## Hat die Gruppe einen seltenen Gegner nach Zeit (eigener Platz)?
static func has_rare_timer(values: Dictionary) -> bool:
	return str(values.get("selten_gegner", "")) != "" and float(values.get("selten_zeit_max_s", 0.0)) > 0.0


## Stelle auf die Geländehöhe setzen (ohne Gelände unverändert). Kein
## NavMesh: Das Spiel (EnemySpawnManager) setzt zuerst aufs NavMesh, bis
## EnemySpawnManager.NAV_SNAP_MAX Meter waagerecht entfernt.
static func on_terrain(tree: SceneTree, t: Transform3D) -> Transform3D:
	var terrain := WorldTerrain.find_in(tree) if tree != null else null
	if terrain == null:
		return t
	var origin := t.origin
	origin.y = terrain.get_surface_height(origin.x, origin.z)
	return Transform3D(t.basis, origin)


## Zellentexte einer Zeile ({Spalte: Text}, z. B. BuildMode.current_row_cells)
## mit dem Schema in Werte umwandeln, wie beim Laden der Tabelle
## (TableTextPatcher.parse_cell). Ergebnis {"values": {Spalte: Wert},
## "errors": {Spalte: Fehlertext}}; values ist leer, wenn es Fehler gibt oder
## cells leer ist.
static func values_from_cells(schema: TableSchema, cells: Dictionary) -> Dictionary:
	var values := {}
	var errors := {}
	if schema == null or cells.is_empty():
		return {"values": {}, "errors": errors}
	for column in schema.columns:
		var parsed := TableTextPatcher.parse_cell(column, str(cells.get(column.name, "")))
		if parsed[1] != "":
			errors[column.name] = parsed[1]
		else:
			values[column.name] = parsed[0]
	return {"values": values if errors.is_empty() else {}, "errors": errors}
