extends TestSuite
## Tests für Warnflächen (Ticket #81, Kern mit Kreis), ohne Netzwerk (die
## eigene Instanz ist der Host) und ohne NavMesh. Die Zeit wird von Hand
## vorgespult wie in test_enemy_casters.gd (_tick: alle gespeicherten
## Zeitpunkte der Host-Zeit um DT zurück, auch start/end der Warnflächen):
## - Daten: Wirbelhieb und Erschütterung mit Warnung, Zauberzeit, Radius
##   gleich spieler_radius, nicht unterbrechbar, Farbschema warnung
## - Datenprüfung: ohne Flächen-Effekt, ohne Zauberzeit, mit
##   castable_while_moving, ohne werte.radius
## - Fläche: erscheint beim Start (Spawner-Szene, Radius, Füllung über die
##   Zauberzeit), Gegner steht, verschwindet am Ende
## - Treffer: innen, knapp außen, Körperradius; wer herausläuft, bleibt heil
## - Abbruch: Tod, Betäubung, Umwerfen, Zurücklaufen entfernen die Fläche
##   ohne Treffer; Schaden verzögert die Vorwarnzeit nicht
## - Anzeige: Übertragung beim Erzeugen, Füllstand aus Host-Zeit, voll
##   sichtbar mit „Effekte reduzieren“

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const DT := 1.0 / 30.0
const WHIRL := &"gegner_wirbelhieb"
const QUAKE := &"gegner_erschuetterung"

var _root: Node3D = null
var _effects: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyWarningTest"
	tree.root.add_child(_root)
	_effects = Node3D.new()
	_effects.name = "Effects"
	_effects.add_to_group(GroundArea.CONTAINER_GROUP)
	_root.add_child(_effects)


func after_all() -> void:
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 3) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(8100 + _counter)
	player.display_name = "Warn%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(8100 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


## Gegner mit festen Fähigkeiten (statt gezogener).
func _enemy(id: StringName, level: int, at: Vector3, abilities: Array) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "WarnGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = level
	enemy.position = at
	_root.add_child(enemy)
	enemy.ability_ids = PackedStringArray(abilities)
	var ai := enemy.get_ai()
	ai.set_seed(81 + _counter)
	ai.set_home(enemy.global_transform)
	return enemy


func _clear() -> void:
	for child in _root.get_children():
		if child != _effects:
			child.free()
	for child in _effects.get_children():
		child.free()


func _engage(enemy: Enemy, players: Array) -> void:
	enemy.get_ai().refresh_activity()
	var attackers: Array[Unit] = []
	for player: Unit in players:
		enemy.get_combat().add_threat(player, 1.0)
		attackers.append(player)
	enemy.get_ai().join_fight(attackers)
	enemy.get_combat()._process(DT)


## Zeit vorspulen (wie test_enemy_casters.gd) und dabei auch die Zeitpunkte
## der Warnflächen verschieben.
func _tick(seconds: float, with_ai := true) -> void:
	var elapsed := 0.0
	while elapsed < seconds - 0.0001:
		for unit in Unit.all_units(tree):
			_shift(unit, DT)
		for node in _effects.get_children():
			if node is WarningArea:
				(node as WarningArea).start -= DT
				(node as WarningArea).end -= DT
		for unit in Unit.all_units(tree):
			if unit.get_caster_node() != null:
				unit.get_caster_node()._host_process()
			if unit.get_combat() != null:
				unit.get_combat()._process(DT)
		if with_ai:
			for unit in Unit.all_units(tree):
				if unit is Enemy and (unit as Enemy).get_ai() != null:
					(unit as Enemy).get_ai().step(DT)
		elapsed += DT


func _shift(unit: Unit, dt: float) -> void:
	var caster := unit.get_caster_node()
	if caster != null:
		caster._gcd = [float(caster._gcd[0]) - dt, float(caster._gcd[1]) - dt]
		for key: String in caster._cooldowns:
			var window: Array = caster._cooldowns[key]
			caster._cooldowns[key] = [float(window[0]) - dt, float(window[1]) - dt]
		caster._main_at -= dt
		caster._off_at -= dt
		caster._ranged_at -= dt
		if not caster._cast.is_empty():
			for key: String in ["start", "end", "next_tick"]:
				caster._cast[key] = float(caster._cast[key]) - dt
	var combat := unit.get_combat()
	if combat != null:
		if combat._combat_until >= 0.0:
			combat._combat_until -= dt
		for inst in combat._auras:
			if inst.expires_at >= 0.0:
				inst.expires_at -= dt
			if inst.next_tick >= 0.0:
				inst.next_tick -= dt


## Aktive (nicht zum Löschen vorgemerkte) Warnflächen.
func _areas() -> Array[WarningArea]:
	var result: Array[WarningArea] = []
	for node in _effects.get_children():
		if node is WarningArea and not node.is_queued_for_deletion():
			result.append(node)
	return result


func _result(enemy: Enemy) -> int:
	var end: Array = enemy.get_caster_node().cast_end
	return int(end[2]) if end.size() >= 3 else -1


func _casting_id(enemy: Enemy) -> StringName:
	var info := enemy.get_caster_node().get_cast_info()
	return (info["ability"] as AbilityData).id if not info.is_empty() else &""


## Wurde der Spieler vom Gegner angegriffen? Jeder Trefferwurf (auch
## Ausweichen, Parieren, Verfehlen) setzt den Spieler auf die Liste des
## Gegners (Combat.list_pair); so ist der Test unabhängig vom Würfel. Nur
## ohne _engage nutzen (das setzt die Spieler schon vorher auf die Liste).
func _attacked(player: Unit, enemy: Unit) -> bool:
	return enemy.get_combat().get_threat().has(str(player.get_path()))


## Fähigkeit direkt (ohne KI-Bedingungen) wirken lassen.
func _cast(enemy: Enemy, id: StringName) -> void:
	var result := enemy.get_caster_node().host_use(GameData.get_ability(id), null)
	check_equal(int(result[0]), AbilityError.Code.OK, "%s gestartet" % id)


func _control(enemy: Enemy, aura: StringName, source: Unit) -> void:
	enemy.get_combat().apply_aura(GameData.get_aura(aura), source)
	enemy.get_combat()._process(DT)


# --- Daten -------------------------------------------------------------------

func test_daten_warnflaechen() -> void:
	for entry: Array in [[WHIRL, 1.5, 5.0], [QUAKE, 2.0, 6.0]]:
		var ability := GameData.get_ability(entry[0])
		check(ability.warning != null, "%s hat eine Warnfläche" % ability.id)
		check_equal(ability.warning.anchor, WarningData.Anchor.CASTER, "%s: um den Wirker" % ability.id)
		check_equal(ability.warning.palette, &"warnung", "%s: Farbschema warnung" % ability.id)
		check(not ability.interruptible, "%s nicht unterbrechbar" % ability.id)
		check(not ability.castable_while_moving, "%s nur im Stand" % ability.id)
		check_near(ability.get_cast_time(), float(entry[1]), 0.001, "%s: Vorwarnzeit = zauberzeit" % ability.id)
		var shape := ability.get_warning_shape(null)
		check_equal(int(shape.get("shape", -1)), WarningData.Shape.CIRCLE, "%s: Kreis" % ability.id)
		check_near(float(shape.get("radius", 0.0)), float(entry[2]), 0.001, "%s: Radius werte.radius" % ability.id)
		# Einsatzbedingung (gegner_einsatz.csv) und Trefferfläche gleich groß.
		var use := Data.row("gegner_einsatz", ability.id)
		var conditions: Dictionary = use.get_value("bedingungen", {}) if use != null else {}
		check_near(float(conditions.get("spieler_radius", 0.0)), float(entry[2]), 0.001,
				"%s: spieler_radius = werte.radius" % ability.id)
		check(WarningData.validate(ability, Data.faehigkeitswerte(ability.id)).is_empty(),
				"%s: Datenprüfung ohne Fehler" % ability.id)
	check(GameData.get_ability(&"gegner_wuchtschlag").warning == null, "Wuchtschlag ohne Warnfläche")
	check(GameData.get_ability(&"gegner_pranke").warning == null, "Pranke ohne Warnfläche")
	var palette := Vfx.get_palette()
	check(palette.has_scheme(&"warnung"), "Farbschema warnung in farben.tres")
	check(palette.get_scheme(&"warnung").display_name.contains("OFFEN"), "Farbwert als OFFEN gekennzeichnet")
	check(GameWorld.EFFECT_SCENES.has(WarningArea.SCENE), "Szene im EffectSpawner registriert")
	check(Data.is_valid(), "Datentabellen gültig")


func test_datenpruefung_warnflaechen() -> void:
	var base := GameData.get_ability(WHIRL)
	var good := Data.faehigkeitswerte(WHIRL)
	check(WarningData.validate(base, good).is_empty(), "gültige Warnfläche ohne Fehler")
	# Ohne Flächen-Effekt (nur Einzelziel).
	var single := base.duplicate() as AbilityData
	var strike := (base.effects[0] as EffectData).duplicate() as EffectData
	strike.target_mode = EffectData.TargetMode.TARGET
	single.effects = [strike]
	check(_has_error(WarningData.validate(single, good), "Flächen-Effekt"), "Fehler: ohne Flächen-Effekt")
	# Ohne Zauberzeit.
	var row := TableRow.new()
	row.table = "faehigkeitswerte"
	row.line = 7
	row.values = {"id": "kaputt", "zauberzeit": 0.0, "werte": {"radius": 5.0}}
	check(_has_error(WarningData.validate(base, row), "zauberzeit"), "Fehler: ohne Zauberzeit")
	# Ohne werte.radius.
	var no_radius := TableRow.new()
	no_radius.table = "faehigkeitswerte"
	no_radius.line = 8
	no_radius.values = {"id": "kaputt", "zauberzeit": 1.5, "werte": {}}
	check(_has_error(WarningData.validate(base, no_radius), "werte.radius"), "Fehler: ohne werte.radius")
	# In Bewegung wirkbar.
	var moving := base.duplicate() as AbilityData
	moving.castable_while_moving = true
	check(_has_error(WarningData.validate(moving, good), "castable_while_moving"), "Fehler: castable_while_moving")
	# Ohne Zeile.
	check(_has_error(WarningData.validate(base, null), "Zeile"), "Fehler: ohne Zeile in faehigkeitswerte.csv")
	# Ohne Warnung: keine Prüfung.
	check(WarningData.validate(GameData.get_ability(&"gegner_pranke"), null).is_empty(), "ohne Warnung nichts zu prüfen")


func _has_error(errors: PackedStringArray, part: String) -> bool:
	for message in errors:
		if message.contains(part):
			return true
	return false


# --- Fläche ------------------------------------------------------------------

func test_flaeche_erscheint_und_fuellt_sich() -> void:
	var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [WHIRL])
	var a := _player(Vector3(0, 0, -2))
	var b := _player(Vector3(2, 0, 0))
	_engage(bandit, [a, b])
	bandit.get_ai().step(DT)
	check_equal(_casting_id(bandit), WHIRL, "KI wirkt Wirbelhieb (%s)" % bandit.get_ai().last_use)
	check(not bandit.get_ai().is_moving(), "Gegner steht während der Vorwarnzeit")
	var areas := _areas()
	check_equal(areas.size(), 1, "eine Warnfläche")
	if areas.size() != 1:
		_clear()
		return
	var area := areas[0]
	check_equal(area.scene_file_path, WarningArea.SCENE, "Spawner-Szene")
	check_near(area.radius, 5.0, 0.001, "Radius = werte.radius")
	check_near(area.end - area.start, 1.5, 0.001, "Füllung läuft zauberzeit Sekunden")
	check(area.global_position.distance_to(bandit.global_position) < 0.01, "um den Wirker")
	check_equal(NodePath(area.caster_path), bandit.get_path(), "Wirker übertragen")
	check(area.get_fill() < 0.1, "Füllung beginnt leer (%.2f)" % area.get_fill())
	_tick(0.75)
	check_near(area.get_fill(), 0.5, 0.06, "nach der Hälfte halb gefüllt")
	area._update_fill()
	check_near(area.get_node(^"Fill").scale.x, 2.5, 0.3, "Füllung wächst von innen (Radius)")
	check_near(area.get_node(^"Base").scale.x, 5.0, 0.001, "Grund in voller Größe")
	check(bandit.get_caster_node().is_casting(), "Zauber läuft noch")
	_tick(0.8)
	check_equal(_result(bandit), UnitCaster.Result.DONE, "Wirbelhieb ausgelöst")
	check(_areas().is_empty(), "Fläche nach dem Auslösen entfernt")
	_clear()


func test_treffer_nur_in_der_flaeche() -> void:
	var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [])
	var body := 0.0
	var inside := _player(Vector3(0, 0, -3))
	body = inside.get_body_radius()
	var edge := _player(Vector3(5.0 + body - 0.15, 0, 0))
	var outside := _player(Vector3(-(5.0 + body + 0.3), 0, 0))
	var leaver := _player(Vector3(0, 0, 3))
	var health := outside.get_stats().health
	var leaver_health := leaver.get_stats().health
	_cast(bandit, WHIRL)
	check_equal(_areas().size(), 1, "Warnfläche erscheint")
	_tick(0.7, false)
	# Herauslaufen während der Vorwarnzeit.
	leaver.global_position = Vector3(0, 0, 8)
	_tick(0.9, false)
	check_equal(_result(bandit), UnitCaster.Result.DONE, "ausgelöst")
	check(_attacked(inside, bandit), "innen: getroffen")
	check(_attacked(edge, bandit), "Rand mit Körperradius (%.2f m): getroffen" % body)
	check(not _attacked(outside, bandit), "knapp außen: nicht getroffen")
	check_near(outside.get_stats().health, health, 0.001, "knapp außen: kein Schaden")
	check(not _attacked(leaver, bandit), "herausgelaufen: nicht getroffen")
	check_near(leaver.get_stats().health, leaver_health, 0.001, "herausgelaufen: kein Schaden")
	_clear()


func test_erschuetterung_flaeche() -> void:
	var grizzly := _enemy(&"grizzly_alt", 7, Vector3.ZERO, [])
	var inside := _player(Vector3(0, 0, -5), 7)
	var outside := _player(Vector3(0, 0, 7.5), 7)
	_cast(grizzly, QUAKE)
	var areas := _areas()
	check_equal(areas.size(), 1, "Warnfläche erscheint")
	if not areas.is_empty():
		check_near(areas[0].radius, 6.0, 0.001, "Radius 6 m")
		check_near(areas[0].end - areas[0].start, 2.0, 0.001, "Vorwarnzeit 2 s")
	_tick(2.1, false)
	check_equal(_result(grizzly), UnitCaster.Result.DONE, "ausgelöst")
	check(_attacked(inside, grizzly), "innen getroffen")
	check(not _attacked(outside, grizzly), "außen nicht getroffen")
	check(_areas().is_empty(), "Fläche entfernt")
	_clear()


# --- Abbruch -----------------------------------------------------------------

func test_tod_beendet_zauberzeit() -> void:
	var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [])
	var player := _player(Vector3(0, 0, -2))
	_cast(bandit, WHIRL)
	check_equal(_areas().size(), 1, "Warnfläche läuft")
	_tick(0.5, false)
	bandit.get_stats().health = 0.0
	bandit.get_combat().check_death()
	check(bandit.is_dead(), "Gegner tot")
	check(not bandit.get_caster_node().is_casting(), "Tod beendet die Zauberzeit")
	check_equal(_result(bandit), UnitCaster.Result.INTERRUPTED, "Ergebnis unterbrochen")
	check(_areas().is_empty(), "Fläche verschwindet")
	_tick(1.5, false)
	check(not _attacked(player, bandit), "kein Treffer nach dem Tod")
	_clear()


func test_kontrolle_beendet_zauberzeit() -> void:
	for aura: StringName in [&"test_betaeubung", &"test_umwerfen"]:
		var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [])
		var player := _player(Vector3(0, 0, -2))
		_cast(bandit, WHIRL)
		_tick(0.5, false)
		# Quelle der Gegner selbst, damit der Spieler nicht auf seine Liste kommt.
		_control(bandit, aura, bandit)
		check_equal(_result(bandit), UnitCaster.Result.INTERRUPTED, "%s beendet die Zauberzeit" % aura)
		check(_areas().is_empty(), "%s: Fläche verschwindet" % aura)
		_tick(1.5, false)
		check(not _attacked(player, bandit), "%s: kein Treffer" % aura)
		_clear()


func test_zuruecklaufen_beendet_zauberzeit() -> void:
	var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [WHIRL])
	var a := _player(Vector3(0, 0, -2))
	var b := _player(Vector3(2, 0, 0))
	_engage(bandit, [a, b])
	bandit.get_ai().step(DT)
	check_equal(_casting_id(bandit), WHIRL, "Wirbelhieb läuft")
	bandit.get_ai()._start_return()
	check(not bandit.get_caster_node().is_casting(), "Zurücklaufen beendet die Zauberzeit")
	check(_areas().is_empty(), "Fläche verschwindet")
	_clear()


func test_schaden_verzoegert_nicht() -> void:
	var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [])
	var player := _player(Vector3(0, 0, -2))
	_cast(bandit, WHIRL)
	var caster := bandit.get_caster_node()
	var end := float(caster._cast["end"])
	var area_end := _areas()[0].end if not _areas().is_empty() else 0.0
	caster.on_damage_taken()
	Combat.deal_damage(player, bandit, 1.0, &"physisch")
	check_near(float(caster._cast["end"]), end, 0.0001, "Schaden verlängert die Vorwarnzeit nicht")
	check_near(float(caster.get_cast_info().get("end", 0.0)), end, 0.0001, "auch nicht im cast_state")
	check_near(_areas()[0].end if not _areas().is_empty() else 0.0, area_end, 0.0001, "Fläche unverändert")
	caster.host_cancel()
	# Gegenprobe: Ein Zauber ohne Warnung wird weiter verzögert.
	var hexer := _enemy(&"banditenhexer", 3, Vector3(30, 0, 0), [])
	var target := _player(Vector3(30, 0, -15))
	var result := hexer.get_caster_node().host_use(GameData.get_ability(&"gegner_schattenblitz"), target)
	check_equal(int(result[0]), AbilityError.Code.OK, "Schattenblitz gestartet")
	var bolt_end := float(hexer.get_caster_node()._cast["end"])
	hexer.get_caster_node().on_damage_taken()
	check(float(hexer.get_caster_node()._cast["end"]) > bolt_end, "Schattenblitz (ohne Warnung) wird verzögert")
	_clear()


func test_verwaiste_flaeche_loescht_sich() -> void:
	var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [])
	_cast(bandit, WHIRL)
	var area := _areas()[0] if not _areas().is_empty() else null
	check(area != null, "Fläche läuft")
	if area == null:
		_clear()
		return
	area._check_orphan()
	check(not area.is_queued_for_deletion(), "bleibt, solange der Wirker zaubert")
	# Zauber endet, ohne dass der Caster die Fläche entfernt (Absicherung).
	bandit.get_caster_node()._cast.erase("warning")
	bandit.get_caster_node().host_cancel()
	check(not area.is_queued_for_deletion(), "Caster hat sie nicht entfernt")
	area._check_orphan()
	check(area.is_queued_for_deletion(), "löscht sich, wenn der Wirker nicht mehr zaubert")
	_clear()


# --- Anzeige und Übertragung -------------------------------------------------

func test_uebertragung_und_fuellstand() -> void:
	var scene := load(WarningArea.SCENE) as PackedScene
	var probe: WarningArea = scene.instantiate()
	var config := (probe.get_node(^"Sync") as MultiplayerSynchronizer).replication_config
	for property: String in ["position", "shape", "radius", "cone_angle", "line_width", "yaw", "start", "end",
			"palette", "caster_path"]:
		var path := NodePath(".:%s" % property)
		check(config.has_property(path), "Sync überträgt %s" % property)
		check(config.property_get_spawn(path), "%s beim Erzeugen" % property)
		check_equal(config.property_get_replication_mode(path), SceneReplicationConfig.REPLICATION_MODE_NEVER,
				"%s danach nicht mehr" % property)
	probe.free()
	# Zwei Instanzen mit denselben Werten zeigen denselben Füllstand.
	var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [])
	_cast(bandit, WHIRL)
	var host_area := _areas()[0]
	var copy: WarningArea = scene.instantiate()
	for property: String in ["shape", "radius", "yaw", "start", "end", "palette", "caster_path"]:
		copy.set(property, host_area.get(property))
	copy.position = Vector3(50, 0, 0)
	_root.add_child(copy)
	var now := Network.host_time() + 0.4
	check_near(copy.get_fill(now), host_area.get_fill(now), 0.0001, "gleicher Füllstand aus Host-Zeit")
	check_near(copy.get_fill(host_area.start + 0.75), 0.5, 0.001, "Füllstand = Anteil der Vorwarnzeit")
	check_near(copy.get_fill(host_area.end + 1.0), 1.0, 0.0001, "nach dem Ende voll")
	check_near(copy.get_node(^"Base").scale.x, 5.0, 0.001, "Kopie hat den Radius")
	var expected := Vfx.get_palette().get_color(&"warnung", VfxLayer.ColorRole.GLOW)
	var material := (copy.get_node(^"Ring") as MeshInstance3D).material_override as StandardMaterial3D
	check(Color(material.albedo_color, 1.0).is_equal_approx(expected), "Farbe aus dem Schema warnung (Leuchten)")
	copy.free()
	_clear()


func test_effekte_reduzieren_zeigt_alles() -> void:
	var before := GameSettings.is_effects_reduced()
	GameSettings.set_effects_reduced(true)
	var bandit := _enemy(&"bandit", 3, Vector3.ZERO, [])
	_cast(bandit, WHIRL)
	var area := _areas()[0] if not _areas().is_empty() else null
	check(area != null, "Fläche erscheint mit „Effekte reduzieren“")
	if area != null:
		check(area.visible, "Fläche sichtbar")
		for part: String in ["Ring", "Base", "Fill"]:
			check((area.get_node(part) as MeshInstance3D).visible, "%s sichtbar" % part)
		check(not area.find_children("*", "GPUParticles3D", true, false).size() > 0, "keine Partikel (nicht gekürzt)")
	GameSettings.set_effects_reduced(before)
	_clear()
