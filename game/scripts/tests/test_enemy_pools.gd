extends TestSuite
## Tests für die Fähigkeits-Pools der Gegner (Ticket #79), ohne Netzwerk (die
## eigene Instanz ist der Host):
## - Rasse und Klasse aller Test-Gegner, Pools aus den Daten, jede
##   Pool-Fähigkeit mit Tabellenzeile und VfxSet, Gegner-Auren
## - Ziehen: Anzahl je Rang, keine Doppelten, Gewichtung ohne Zurücklegen,
##   kleiner Pool, stufe_min, feste Fähigkeiten
## - Gegner: zieht beim Erscheinen und beim Respawn neu, Rang-Auren (auch nach
##   dem Zurücksetzen der KI), Übertragung (ServerSync), Overlay-Text

const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const PALETTE_PATH := "res://data/vfx/farben.tres"
## Test-Gegner → [Rasse, Klasse, erwartete Zahl Fähigkeiten].
const EXPECTED := {
	&"wolf_jung": [&"tier", &"wolf", 2],
	&"bandit": [&"humanoid", &"krieger", 2],
	&"banditenschuetze": [&"humanoid", &"schuetze", 2],
	&"banditenhexer": [&"humanoid", &"hexer", 2],
	&"grizzly_alt": [&"tier", &"baer", 4],
	&"grauschnauze": [&"tier", &"wolf", 4],
	# Feste Fähigkeiten: Hieb, Wutanfall (#82), Helfer rufen, Rundumschlag (#95).
	&"banditenhauptmann": [&"humanoid", &"anfuehrer", 4],
}
## Auren der Gegner-Fähigkeiten (#79).
const AURAS: Array[StringName] = [&"gegner_schrei", &"gegner_ducken", &"gegner_kampfruf", &"gegner_sprint",
		&"gegner_blutung", &"gegner_umgeworfen", &"gegner_betaeubt", &"gegner_verlangsamung",
		&"gegner_schwaechungsfluch", &"gegner_wutanfall", &"gegner_ruestungsschwaeche", &"gegner_zaeh"]

var _root: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyPoolTest"
	tree.root.add_child(_root)


func after_all() -> void:
	if _root != null:
		_root.free()


func _enemy(id: StringName, level := 1) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "PoolGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = level
	_root.add_child(enemy)
	return enemy


func _clear() -> void:
	for child in _root.get_children():
		child.free()


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## IDs eines Pools (Tabellenreihenfolge).
func _pool_ids(art: String, key: StringName) -> PackedStringArray:
	var result := PackedStringArray()
	for r in Data.faehigkeitspool(art, key):
		result.append(str(r.get_value("faehigkeit", "")))
	return result


# --- Daten -------------------------------------------------------------------

func test_rasse_und_klasse_aller_testgegner() -> void:
	for id: StringName in EXPECTED:
		var row := Data.gegner(id)
		check(row != null, "%s in gegner.csv" % id)
		if row == null:
			continue
		check_equal(StringName(str(row.get_value("familie", ""))), EXPECTED[id][0], "%s: Rasse" % id)
		check_equal(StringName(str(row.get_value("klasse", ""))), EXPECTED[id][1], "%s: Klasse" % id)
		check(Data.gegnerklasse(EXPECTED[id][1]) != null, "%s: Klasse steht in gegnerklassen.csv" % id)
	for klasse: StringName in [&"wolf", &"baer", &"krieger", &"schuetze", &"hexer", &"anfuehrer"]:
		check(Data.gegnerklasse(klasse) != null, "Gegnerklasse %s vorhanden" % klasse)


func test_pools_aus_daten() -> void:
	check_equal(_pool_ids("rasse", &"tier"), PackedStringArray(["gegner_schrei", "gegner_ducken"]), "Pool Tier")
	check_equal(_pool_ids("rasse", &"humanoid"), PackedStringArray(["gegner_kampfruf", "gegner_verband"]),
			"Pool Humanoid")
	check_equal(_pool_ids("klasse", &"wolf"),
			PackedStringArray(["gegner_sprint", "gegner_anspringen", "gegner_aufschlitzen"]), "Pool Wolf")
	check_equal(_pool_ids("klasse", &"baer").size(), 3, "Pool Bär: 3 Fähigkeiten")
	check_equal(_pool_ids("klasse", &"krieger").size(), 3, "Pool Krieger: 3 Fähigkeiten")
	check_equal(_pool_ids("klasse", &"schuetze").size(), 3, "Pool Schütze: 3 Fähigkeiten")
	check_equal(_pool_ids("klasse", &"hexer").size(), 3, "Pool Hexer: 3 Fähigkeiten")
	check(_pool_ids("klasse", &"anfuehrer").is_empty(), "Anführer ohne Pool (bis #82)")
	check_equal(_pool_ids("rang", &"elite"), PackedStringArray(["gegner_wutanfall", "gegner_erschuetterung"]),
			"Pool Elite")
	check_equal(_pool_ids("rang", &"selten"), PackedStringArray(["gegner_wutanfall", "gegner_schwaechender_biss"]),
			"Pool Selten")
	var zug := {"normal": [1, 1, 0], "elite": [1, 2, 1], "selten": [1, 2, 1], "boss": [0, 0, 0]}
	for rang: String in zug:
		var r := Data.gegner_rang(rang)
		check_equal([int(r.get_value("zug_rasse")), int(r.get_value("zug_klasse")), int(r.get_value("zug_rang"))],
				zug[rang], "Zugzahl %s" % rang)
	check_equal(Array(Data.gegner_rang("elite").get_value("auren", [])), ["gegner_zaeh"], "Elite: Aura Zäh")
	check(Array(Data.gegner_rang("normal").get_value("auren", [])).is_empty(), "Normal ohne Rang-Aura")


func test_jede_pool_faehigkeit_mit_werten_und_vfx() -> void:
	var palette := load(PALETTE_PATH) as VfxPalette
	var count := 0
	for r in Data.rows("faehigkeitspools"):
		var id := StringName(str(r.get_value("faehigkeit", "")))
		var ability := GameData.get_ability(id)
		check(ability != null, "%s: .tres vorhanden" % id)
		if ability == null:
			continue
		count += 1
		check(Data.faehigkeitswerte(id) != null, "%s: Zeile in faehigkeitswerte.csv" % id)
		check(ability.class_id == &"" and ability.dev_only, "%s: ohne Klasse, in keinem Zauberbuch" % id)
		check(not ability.effects.is_empty(), "%s: hat Effekte" % id)
		check(ability.vfx != null and ability.vfx.has_visible_phase(), "%s: VfxSet mit Bausteinen" % id)
		if ability.vfx != null and palette != null:
			check(palette.has_scheme(ability.vfx.palette), "%s: Farbschema %s existiert" % [id, ability.vfx.palette])
		if ability.vfx != null and Vfx.ability_has_projectile(ability):
			check(not ability.vfx.projectile.is_empty(), "%s: Flugeffekt" % id)
	check(count >= 22, "alle Pool-Fähigkeiten geladen (%d)" % count)
	check(not GameData.get_general_tab().abilities.has(GameData.get_ability(&"gegner_schrei")),
			"Gegner-Fähigkeiten nicht im Reiter Allgemein")


func test_gegner_auren_mit_vfx() -> void:
	for id in AURAS:
		var aura := GameData.get_aura(id)
		check(aura != null, "Aura %s vorhanden" % id)
		if aura != null:
			check(aura.vfx != null and aura.vfx.has_visible_phase(), "%s: VfxSet" % id)
	var zaeh := GameData.get_aura(&"gegner_zaeh")
	check(zaeh.is_permanent(), "Zäh ist dauerhaft")
	check_equal(zaeh.amount_modifiers.size(), 1, "Zäh: ein Schadensmodifikator")
	check_equal(zaeh.amount_modifiers[0].kind, AmountModifierData.Kind.DAMAGE_TAKEN, "Zäh: erlittener Schaden")
	check_near(zaeh.amount_modifiers[0].percent, -15.0, 0.001, "Zäh: −15 %")
	# Dauer aus der Tabelle (ability_id).
	check_near(GameData.get_aura(&"gegner_schrei").get_duration(), 8.0, 0.001, "Schrei 8 s aus der Tabelle")
	check_near(GameData.get_aura(&"gegner_ruestungsschwaeche").get_duration(), 8.0, 0.001,
			"Schwächender Biss 8 s aus der Tabelle")


# --- Ziehen ------------------------------------------------------------------

func test_zugzahl_je_rang_und_keine_doppelten() -> void:
	for id: StringName in EXPECTED:
		var expected: int = EXPECTED[id][2]
		for seed_value in 40:
			var drawn := EnemyAbilityPool.draw_for(id, 5, _rng(seed_value))
			if drawn.size() != expected:
				check(false, "%s: %d Fähigkeiten statt %d (Seed %d)" % [id, drawn.size(), expected, seed_value])
				break
			var unique := {}
			for a in drawn:
				unique[a] = true
			if unique.size() != drawn.size():
				check(false, "%s: doppelte Fähigkeit %s" % [id, drawn])
				break
		check(true, "%s: Zugzahl %d" % [id, expected])
	# Zusammensetzung: Grizzly (Elite) = 1 Tier + 2 Bär + 1 Elite.
	for seed_value in 20:
		var drawn := EnemyAbilityPool.draw_for(&"grizzly_alt", 5, _rng(seed_value))
		var parts := [0, 0, 0]
		for a in drawn:
			if _pool_ids("rasse", &"tier").has(a):
				parts[0] += 1
			elif _pool_ids("klasse", &"baer").has(a):
				parts[1] += 1
			elif _pool_ids("rang", &"elite").has(a):
				parts[2] += 1
		check_equal(parts, [1, 2, 1], "Grizzly: 1 Rasse, 2 Klasse, 1 Rang (Seed %d)" % seed_value)
	var wolf := EnemyAbilityPool.draw_for(&"wolf_jung", 1, _rng(1))
	check(_pool_ids("rasse", &"tier").has(wolf[0]) and _pool_ids("klasse", &"wolf").has(wolf[1]),
			"Wolf: zuerst Rasse, dann Klasse (%s)" % wolf)


func test_zwei_woelfe_unterscheiden_sich() -> void:
	var seen := {}
	for seed_value in 30:
		var drawn := EnemyAbilityPool.draw_for(&"wolf_jung", 1, _rng(seed_value))
		seen[",".join(drawn)] = true
	check(seen.size() >= 4, "verschiedene Ziehungen bei Wölfen (%d)" % seen.size())
	check_equal(EnemyAbilityPool.draw_for(&"wolf_jung", 1, _rng(7)),
			EnemyAbilityPool.draw_for(&"wolf_jung", 1, _rng(7)), "gleicher Seed, gleiche Ziehung")


func test_gewichtung_ohne_zuruecklegen_und_kleiner_pool() -> void:
	var entries := [["a", 100.0], ["b", 1.0], ["c", 1.0]]
	var hits := 0
	for seed_value in 100:
		var one := EnemyAbilityPool.draw(entries, 1, _rng(seed_value))
		if one[0] == "a":
			hits += 1
		var two := EnemyAbilityPool.draw(entries, 2, _rng(seed_value))
		check(two.size() == 2 and two[0] != two[1], "zwei verschiedene")
	check(hits >= 90, "schweres Gewicht wird fast immer gezogen (%d/100)" % hits)
	check_equal(EnemyAbilityPool.draw(entries, 5, _rng(1)), PackedStringArray(["a", "b", "c"]),
			"kleiner Pool: alle")
	check(EnemyAbilityPool.draw(entries, 0, _rng(1)).is_empty(), "Zugzahl 0: keine")
	check(EnemyAbilityPool.draw([], 2, _rng(1)).is_empty(), "leerer Pool: keine")


func test_stufe_min_und_gewicht_null() -> void:
	var table: Array = Data._data.tables["faehigkeitspools"]
	var late := TableRow.new()
	late.table = "faehigkeitspools"
	late.values = {"id": "test_spaet", "art": "klasse", "schluessel": "wolf", "faehigkeit": "gegner_pranke",
			"gewicht": 1.0, "stufe_min": 5}
	var never := TableRow.new()
	never.table = "faehigkeitspools"
	never.values = {"id": "test_nie", "art": "klasse", "schluessel": "wolf", "faehigkeit": "gegner_wuchtschlag",
			"gewicht": 0.0, "stufe_min": 1}
	table.append(late)
	table.append(never)
	var ids := func(level: int) -> Array:
		return EnemyAbilityPool.pool_entries("klasse", &"wolf", level).map(func(e: Array) -> String: return e[0])
	check(not ids.call(4).has("gegner_pranke"), "stufe_min 5: auf Stufe 4 nicht im Pool")
	check(ids.call(5).has("gegner_pranke"), "stufe_min 5: ab Stufe 5 im Pool")
	check(not ids.call(10).has("gegner_wuchtschlag"), "Gewicht 0: nie im Pool")
	table.erase(late)
	table.erase(never)
	check_equal(EnemyAbilityPool.pool_entries("klasse", &"wolf", 10).size(), 3, "Testzeilen wieder entfernt")


func test_feste_faehigkeiten_kommen_dazu() -> void:
	var row := Data.gegner(&"wolf_jung")
	var saved: Variant = row.values.get("faehigkeiten", [])
	row.values["faehigkeiten"] = ["gegner_wutanfall"]
	for seed_value in 10:
		var drawn := EnemyAbilityPool.draw_for(&"wolf_jung", 1, _rng(seed_value))
		check_equal(drawn.size(), 3, "feste + 2 gezogene")
		check_equal(drawn[0], "gegner_wutanfall", "feste Fähigkeit zuerst")
	row.values["faehigkeiten"] = saved


# --- Gegner ------------------------------------------------------------------

func test_gegner_zieht_beim_erscheinen() -> void:
	for id: StringName in EXPECTED:
		var enemy := _enemy(id, 3)
		check_equal(enemy.get_ability_ids().size(), EXPECTED[id][2], "%s: gezogen beim Erscheinen" % id)
		check_equal(enemy.get_abilities().size(), enemy.get_ability_ids().size(), "%s: alle als .tres" % id)
		check_equal(enemy.get_family(), EXPECTED[id][0], "%s: Rasse" % id)
		check_equal(enemy.get_enemy_class(), EXPECTED[id][1], "%s: Klasse" % id)
	var wolf := _enemy(&"wolf_jung")
	wolf.set_ability_seed(3)
	var first := wolf.get_ability_ids()
	wolf.set_ability_seed(3)
	check_equal(wolf.get_ability_ids(), first, "gleicher Seed: gleiche Fähigkeiten")
	var differs := false
	for seed_value in range(4, 30):
		wolf.set_ability_seed(seed_value)
		if wolf.get_ability_ids() != first:
			differs = true
			break
	check(differs, "neue Ziehung kann andere Fähigkeiten ergeben")
	_clear()


func test_respawn_zieht_neu() -> void:
	var holder := Node3D.new()
	holder.name = "Holder"
	_root.add_child(holder, true)
	var area := EnemySpawnArea.new()
	area.name = "Area"
	area.spawn_group = &"training_woelfe"
	area.radius = 4.0
	area.position = Vector3(200, 0, 200)
	holder.add_child(area)
	var units := Node3D.new()
	units.name = "Units"
	holder.add_child(units)
	var manager := EnemySpawnManager.new()
	holder.add_child(manager)
	manager.setup(units)
	manager.set_seed(79)
	manager.start()
	var slot: EnemySpawnManager.Slot = manager.get_slots()[0]
	var first := slot.get_enemy()
	check(first != null and first.get_ability_ids().size() >= 2, "erster Wolf hat Fähigkeiten")
	Combat.deal_damage(null, first, first.get_stats().health + 1.0, &"physisch")
	var respawn := Data.spawngruppe(&"training_woelfe")
	manager.advance(float(respawn.get_value("respawn_s", 60.0)) + 1.0)
	var second := slot.get_enemy()
	check(second != null and second != first, "neuer Gegner nach dem Respawn")
	if second != null:
		check(second.get_ability_ids().size() >= 2, "neu gezogen beim Respawn (%s)" % second.get_ability_ids())
	holder.free()


func test_rang_auren_bleiben_nach_zuruecksetzen() -> void:
	var grizzly := _enemy(&"grizzly_alt", 5)
	var wolf := _enemy(&"wolf_jung", 2)
	check_equal(grizzly.get_rank_aura_ids(), PackedStringArray(["gegner_zaeh"]), "Elite: Rang-Aura")
	check_equal(grizzly.get_combat().get_stacks(&"gegner_zaeh"), 1, "Grizzly trägt Zäh ab dem Erscheinen")
	check_equal(wolf.get_combat().get_stacks(&"gegner_zaeh"), 0, "Wolf (normal) nicht")
	# Zäh: −15 % erlittener Schaden (Modifikator, den Combat.roll_damage nutzt).
	check_near(grizzly.get_combat().get_amount_percent(AmountModifierData.Kind.DAMAGE_TAKEN, &"physisch"),
			-15.0, 0.001, "Grizzly erleidet 15 % weniger Schaden")
	check_near(wolf.get_combat().get_amount_percent(AmountModifierData.Kind.DAMAGE_TAKEN, &"physisch"),
			0.0, 0.001, "Wolf unverändert")
	grizzly.get_combat().remove_aura(&"gegner_zaeh")
	# Zurücksetzen der KI entfernt alle Auren, die Rang-Aura kommt wieder.
	grizzly.get_ai()._reset()
	check_equal(grizzly.get_combat().get_stacks(&"gegner_zaeh"), 1, "Zäh nach dem Zurücksetzen wieder da")
	_clear()


## Vorbereitung für #85: Jede Gegner-Fähigkeit ohne Projektil lässt sich vom
## Host über UnitCaster einsetzen und legt ihre Auren an.
func test_faehigkeiten_lassen_sich_einsetzen() -> void:
	var expected_auras := {
		&"gegner_schrei": [&"gegner_schrei", true], &"gegner_ducken": [&"gegner_ducken", false],
		&"gegner_kampfruf": [&"gegner_kampfruf", false], &"gegner_sprint": [&"gegner_sprint", false],
		&"gegner_zerfleischen": [&"gegner_blutung", true], &"gegner_wutanfall": [&"gegner_wutanfall", false],
		&"gegner_schwaechungsfluch": [&"gegner_schwaechungsfluch", true],
		&"gegner_erschuetterung": [&"gegner_verlangsamung", true],
		&"gegner_umwerfen": [&"gegner_umgeworfen", true], &"gegner_betaeubender_hieb": [&"gegner_betaeubt", true],
	}
	for r in Data.rows("faehigkeitspools"):
		var ability := GameData.get_ability(StringName(str(r.get_value("faehigkeit", ""))))
		if ability == null or Vfx.ability_has_projectile(ability):
			continue
		var enemy_id := &"banditenhexer" if ability.is_spell else &"bandit"
		var enemy := _enemy(enemy_id, 3)
		var distance := 12.0 if float(ability.get_value("werte.mindestreichweite", 0.0)) > 0.0 else 1.5
		var player := _test_player(enemy.global_position + enemy.get_facing() * distance)
		var result := enemy.get_caster_node().host_use(ability, player)
		check_equal(result[0], AbilityError.Code.OK, "%s: einsetzbar (%s)" % [ability.id, result])
		# Zauberzeit (z. B. Warnflächen, #81) sofort beenden, dann wirken die Effekte.
		var caster := enemy.get_caster_node()
		if caster.is_casting() and not bool(caster._cast["channel"]):
			caster._cast["end"] = Network.host_time() - 0.01
			caster._host_process()
		if expected_auras.has(ability.id):
			var entry: Array = expected_auras[ability.id]
			var bearer: Unit = player if entry[1] else enemy
			check(bearer.get_combat().get_stacks(entry[0]) > 0, "%s: Aura %s angelegt" % [ability.id, entry[0]])
		_clear()


func _test_player(at: Vector3) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = preload("res://scenes/player/player.tscn").instantiate()
	player.name = str(7900 + _counter)
	var c := CharacterData.new()
	c.character_name = "Pool%d" % _counter
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = 3
	player.setup_from_info(NetPlayerInfo.from_character(7900 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


func test_uebertragung_in_server_sync() -> void:
	var wolf := _enemy(&"wolf_jung")
	var config := (wolf.get_node(^"ServerSync") as MultiplayerSynchronizer).replication_config
	check(config.has_property(NodePath(".:ability_ids")), "ServerSync überträgt ability_ids")
	check(config.property_get_spawn(NodePath(".:ability_ids")), "auch beim Spawn (Spätbeitretende)")
	check_equal(config.property_get_replication_mode(NodePath(".:ability_ids")),
			SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE, "bei Änderung")
	check(wolf.get_ability_ids() is PackedStringArray, "nur IDs als PackedStringArray")
	_clear()


func test_overlay_zeigt_rasse_klasse_und_faehigkeiten() -> void:
	var wolf := _enemy(&"wolf_jung")
	wolf.set_ability_seed(11)
	var text := EnemyAiOverlay.describe(wolf, null)
	check(text.contains("Rasse: Tier · Klasse: Wolf"), "Rasse und Klasse im Overlay: %s" % text)
	for ability in wolf.get_abilities():
		check(text.contains(ability.display_name), "Fähigkeit %s im Overlay" % ability.display_name)
	check(not text.contains("Besonderheiten"), "normaler Wolf ohne Besonderheiten")
	var grizzly := _enemy(&"grizzly_alt", 5)
	var lines := EnemyAiOverlay.describe_abilities(grizzly)
	check(lines[0] == "Rasse: Tier · Klasse: Bär", "Grizzly: Tier/Bär (%s)" % lines[0])
	check(lines[1].begins_with("Fähigkeiten: ") and lines[1].count(", ") == 3, "Grizzly: 4 Fähigkeiten (%s)" % lines[1])
	check(lines.size() >= 3 and lines[2].contains("Zäh"), "Grizzly: Besonderheit Zäh")
	var rare := EnemyAiOverlay.describe_abilities(_enemy(&"grauschnauze", 6))
	check(rare[2].contains("immun: betaeubung"), "Grauschnauze: immun gegen Betäubung (%s)" % rare[2])
	_clear()
