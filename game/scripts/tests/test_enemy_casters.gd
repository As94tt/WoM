extends TestSuite
## Tests für Gegner-Zauberwirker und Kontrolleffekte (Ticket #86), ohne
## Netzwerk (die eigene Instanz ist der Host) und ohne NavMesh. Die Zeit wird
## von Hand vorgespult (_tick: alle gespeicherten Zeitpunkte der Host-Zeit um
## DT zurück, dann Caster, Combat und KI je Bild):
## - Daten: Profil zauberwirker, Schulen und is_spell der Hexer-Zauber
## - Banditenhexer: zaubert Schattenblitz im Stehen, hält im selben Takt an,
##   weicht im Nahkampfbereich zurück ohne zu zaubern, kein automatischer
##   Schuss, Lebensentzug als Kanal, Verband bei wenig Leben
## - Unterbrechen (test_tritt, 4 s): stoppt Zauber und Kanal, sperrt die
##   Schule (auch den Schwächungsfluch), Verband bleibt wirkbar, Hexer wartet
## - Kontrolle: Betäubung und Umwerfen beenden den Zauber, Festhalten nicht
##   (Nahkämpfer bleiben stehen), Stille beendet Zauber, Elite ohne Immunität
## - Übertragung: cast_state im CastSync, Zauberleiste liest den Gegner

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/units/enemy.tscn")
const CAST_BAR_SCENE := preload("res://scenes/ui/hud/cast_bar.tscn")
const DT := 1.0 / 30.0

var _root: Node3D = null
var _effects: Node3D = null
var _counter := 0


func before_all() -> void:
	_root = Node3D.new()
	_root.name = "EnemyCasterTest"
	tree.root.add_child(_root)
	_effects = Node3D.new()
	_effects.name = "Effects"
	_effects.add_to_group(GroundArea.CONTAINER_GROUP)
	_root.add_child(_effects)
	# Fester Zufall für Treffer und Schaden (wie test_warrior.gd): Ohne ihn
	# verfehlte der Schattenblitz gelegentlich, und „trifft“ schlug fehl.
	Combat._random = RandomNumberGenerator.new()
	Combat._random.seed = 86


func after_all() -> void:
	Combat._random = null
	if _root != null:
		_root.free()


# --- Hilfen ------------------------------------------------------------------

func _player(at: Vector3, level := 2) -> PlayerCharacter:
	_counter += 1
	var player: PlayerCharacter = PLAYER_SCENE.instantiate()
	player.name = str(8600 + _counter)
	player.display_name = "Zauber%d" % _counter
	player.race_id = &"human"
	player.class_id = &"warrior"
	var c := CharacterData.new()
	c.character_name = player.display_name
	c.race_id = &"human"
	c.class_id = &"warrior"
	c.level = level
	player.setup_from_info(NetPlayerInfo.from_character(8600 + _counter, c))
	player.position = at
	_root.add_child(player)
	return player


## Gegner mit festen Fähigkeiten (statt gezogener).
func _enemy(id: StringName, level: int, at: Vector3, abilities: Array) -> Enemy:
	_counter += 1
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.name = "ZauberGegner%d" % _counter
	enemy.enemy_id = id
	enemy.level = level
	enemy.position = at
	_root.add_child(enemy)
	enemy.ability_ids = PackedStringArray(abilities)
	var ai := enemy.get_ai()
	ai.set_seed(86 + _counter)
	ai.set_home(enemy.global_transform)
	return enemy


func _clear() -> void:
	for child in _root.get_children():
		if child != _effects:
			child.free()
	for child in _effects.get_children():
		child.free()


## Gegner in den Kampf gegen den Spieler bringen (ohne Fähigkeiten zu nutzen).
func _engage(enemy: Enemy, player: Unit) -> void:
	enemy.get_ai().refresh_activity()
	enemy.get_combat().add_threat(player, 1.0)
	var attackers: Array[Unit] = [player]
	enemy.get_ai().join_fight(attackers)
	enemy.get_combat()._process(DT)


## Zeit vorspulen: alle Zeitpunkte (Host-Zeit) je Bild um DT zurück, dann
## Caster, Combat und KI einmal laufen lassen.
func _tick(seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds - 0.0001:
		for unit in Unit.all_units(tree):
			_shift(unit, DT)
		for unit in Unit.all_units(tree):
			if unit.get_caster_node() != null:
				unit.get_caster_node()._host_process()
			if unit.get_combat() != null:
				unit.get_combat()._process(DT)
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
		for key: String in caster._locks:
			caster._locks[key] = float(caster._locks[key]) - dt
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


## Projektile sofort einschlagen lassen.
func _flush() -> void:
	for pass_index in 3:
		for node in _effects.get_children():
			if node is Projectile and not node.is_queued_for_deletion():
				(node as Projectile)._process(100.0)


## Unterbrechen wie ein Spieler mit test_tritt (Effekt „Unterbrechen“,
## Sperre aus faehigkeitswerte.csv).
func _kick(player: PlayerCharacter, enemy: Enemy) -> void:
	player.get_caster_node()._apply(GameData.get_ability(&"test_tritt"), enemy, Vector3.ZERO, false)


func _result(enemy: Enemy) -> int:
	var end: Array = enemy.get_caster_node().cast_end
	return int(end[2]) if end.size() >= 3 else -1


func _casting_id(enemy: Enemy) -> StringName:
	var info := enemy.get_caster_node().get_cast_info()
	return (info["ability"] as AbilityData).id if not info.is_empty() else &""


func _control(enemy: Enemy, aura: StringName, source: Unit) -> void:
	enemy.get_combat().apply_aura(GameData.get_aura(aura), source)
	enemy.get_combat()._process(DT)


# --- Daten -------------------------------------------------------------------

func test_daten_zauberwirker() -> void:
	var profile := AiProfileData.get_profile(&"zauberwirker")
	check(profile != null and profile.id == &"zauberwirker", "Profil zauberwirker geladen")
	var ranged := AiProfileData.get_profile(&"humanoid_fernkampf")
	check(not profile.nahkampf_wechsel, "Zauberwirker wechseln nicht in den Nahkampf")
	check(ranged.nahkampf_wechsel, "Schützen behalten den Nahkampfwechsel")
	check_equal(profile.fernkampf_abstand, ranged.fernkampf_abstand, "sonst wie humanoid_fernkampf (Abstand)")
	check_equal(profile.leine, ranged.leine, "sonst wie humanoid_fernkampf (Leine)")
	check_equal(Data.gegner(&"banditenhexer").get_value("ki_profil"), "zauberwirker", "Hexer nutzt das Profil")
	for id: StringName in [&"gegner_schattenblitz", &"gegner_lebensentzug", &"gegner_schwaechungsfluch"]:
		var ability := GameData.get_ability(id)
		check(ability.is_spell, "%s ist ein Zauber (is_spell, Schulsperre greift)" % id)
		check_equal(ability.get_school(), &"schatten", "%s: Schule schatten" % id)
		check(ability.interruptible, "%s unterbrechbar" % id)
	var bandage := GameData.get_ability(&"gegner_verband")
	check(not bandage.is_spell, "Verband ist kein Zauber (keine Schulsperre)")
	check(bandage.interruptible, "Verband unterbrechbar")
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, [])
	var caster := hexer.get_caster_node()
	check_equal(caster.get_cast_type(GameData.get_ability(&"gegner_schattenblitz")), AbilityData.CastType.CAST,
			"Schattenblitz: Zauberzeit")
	check_equal(caster.get_cast_type(GameData.get_ability(&"gegner_lebensentzug")), AbilityData.CastType.CHANNELED,
			"Lebensentzug: Kanal")
	_clear()


# --- Banditenhexer -----------------------------------------------------------

func test_hexer_zaubert_im_stehen() -> void:
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, ["gegner_schattenblitz"])
	var player := _player(Vector3(0, 0, -15))
	_engage(hexer, player)
	check(not hexer.auto_attacking, "kein automatischer Schuss beim Kampfbeginn")
	hexer.get_ai().step(DT)
	var caster := hexer.get_caster_node()
	check(hexer.get_ai().last_use.begins_with("Schattenblitz: ohne Bedingung"), "Schattenblitz: %s" % hexer.get_ai().last_use)
	check_equal(_casting_id(hexer), &"gegner_schattenblitz", "zaubert Schattenblitz")
	check(not caster.cast_state.is_empty(), "cast_state für CastSync gesetzt")
	check(not hexer.get_ai().is_moving(), "steht beim Zaubern")
	check(not hexer.auto_attacking, "kein automatischer Schuss")
	var start := hexer.global_position
	var health := player.get_stats().health
	_tick(1.0)
	check(caster.is_casting(), "Zauber läuft noch (2 s)")
	check(hexer.global_position.distance_to(start) < 0.01, "bewegt sich während des Zaubers nicht")
	_tick(1.2)
	check_equal(_result(hexer), UnitCaster.Result.DONE, "Zauber fertig")
	_flush()
	check(player.get_stats().health < health, "Schattenblitz trifft (%.0f → %.0f)" % [health, player.get_stats().health])
	_clear()


func test_hexer_haelt_im_selben_takt_an() -> void:
	# 28 m: außerhalb des Abstands (25 m), er läuft los, aber der Zauber
	# (30 m) geht schon: anhalten und zaubern.
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, ["gegner_schattenblitz"])
	var player := _player(Vector3(0, 0, -28))
	_engage(hexer, player)
	hexer.get_ai().step(DT)
	check_equal(_casting_id(hexer), &"gegner_schattenblitz", "zaubert aus 28 m")
	check(not hexer.get_ai().is_moving(), "hält dafür an")
	_clear()


func test_hexer_weicht_zurueck_ohne_zu_zaubern() -> void:
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, ["gegner_schattenblitz"])
	var player := _player(Vector3(0, 0, -2))
	_engage(hexer, player)
	hexer.get_ai().step(DT)
	check(not hexer.get_caster_node().is_casting(), "im Nahkampfbereich kein Zauber")
	check(hexer.get_ai().is_moving(), "weicht zurück")
	check(not hexer.auto_attacking, "kein automatischer Angriff")
	check_equal(hexer.get_ai().last_use, "", "nichts eingesetzt")
	_tick(0.3)
	check(hexer.global_position.z > 1.0, "läuft vom Ziel weg (z = %.1f)" % hexer.global_position.z)
	check(not hexer.get_caster_node().is_casting(), "zaubert beim Zurückweichen nicht")
	# Außerhalb der Nahkampfreichweite bleibt er stehen und zaubert.
	_tick(1.0)
	check(hexer.get_caster_node().is_casting(), "außerhalb des Nahkampfbereichs zaubert er")
	check(hexer.distance_to_unit(player) > Data.konstante(&"nahkampf_reichweite", 5.0),
			"Abstand %.1f m" % hexer.distance_to_unit(player))
	_clear()


func test_hexer_lebensentzug_und_verband() -> void:
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO,
			["gegner_lebensentzug", "gegner_schattenblitz", "gegner_verband"])
	var player := _player(Vector3(0, 0, -15))
	_engage(hexer, player)
	var stats := hexer.get_stats()
	stats.health = stats.max_health * 0.7
	hexer.get_ai().step(DT)
	check_equal(_casting_id(hexer), &"gegner_lebensentzug", "unter 80 %%: Lebensentzug (%s)" % hexer.get_ai().last_use)
	check(bool(hexer.get_caster_node().get_cast_info()["channel"]), "als Kanal")
	var health := player.get_stats().health
	_tick(1.1)
	check(player.get_stats().health < health, "Kanal entzieht Leben")
	_tick(2.2)
	check_equal(_result(hexer), UnitCaster.Result.DONE, "Kanal fertig")
	# Danach kommt der Schattenblitz; ihn abbrechen, dann wenig Leben.
	hexer.get_caster_node().host_cancel()
	stats.health = stats.max_health * 0.3
	hexer.get_caster_node()._gcd = [0.0, 0.0]
	_tick(0.3)
	check_equal(_casting_id(hexer), &"gegner_verband", "unter 40 %%: Verband (%s)" % hexer.get_ai().last_use)
	_clear()


# --- Unterbrechen ------------------------------------------------------------

func test_unterbrechen_sperrt_die_schule() -> void:
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO,
			["gegner_schattenblitz", "gegner_schwaechungsfluch", "gegner_verband"])
	var player := _player(Vector3(0, 0, -15))
	_engage(hexer, player)
	# Fluch schon auf dem Ziel, damit der Schattenblitz zuerst kommt.
	player.get_combat().apply_aura(GameData.get_aura(&"gegner_schwaechungsfluch"), hexer)
	hexer.get_ai().step(DT)
	var caster := hexer.get_caster_node()
	check_equal(_casting_id(hexer), &"gegner_schattenblitz", "zaubert Schattenblitz")
	_kick(player, hexer)
	check_equal(_result(hexer), UnitCaster.Result.INTERRUPTED, "test_tritt unterbricht")
	check(not caster.is_casting(), "Zauber gestoppt")
	check_near(caster.get_school_lock(&"schatten"), 4.0, 0.1, "Schule schatten 4 s gesperrt")
	caster._gcd = [0.0, 0.0]
	player.get_combat().remove_aura(&"gegner_schwaechungsfluch")
	for id: StringName in [&"gegner_schattenblitz", &"gegner_schwaechungsfluch"]:
		check_equal(int(caster.check(GameData.get_ability(id), player)[0]), AbilityError.Code.SCHOOL_LOCKED,
				"%s gesperrt" % id)
	check_equal(int(caster.check(GameData.get_ability(&"gegner_verband"), hexer)[0]), AbilityError.Code.OK,
			"Verband (kein Zauber) bleibt wirkbar")
	check(EnemyAiOverlay.ability_status(caster, GameData.get_ability(&"gegner_schattenblitz")).begins_with("gesperrt"),
			"Overlay zeigt die Sperre")
	var used := hexer.get_ai().last_use
	_tick(3.0)
	check(not caster.is_casting(), "während der Sperre kein Schattenzauber")
	check_equal(hexer.get_ai().last_use, used, "wartet")
	check(not hexer.auto_attacking, "schießt nicht")
	check(not hexer.get_ai().is_moving(), "steht")
	_tick(1.3)
	check(hexer.get_ai().last_use != used, "nach der Sperre wirkt er wieder (%s)" % hexer.get_ai().last_use)
	_clear()


func test_kanal_ist_unterbrechbar() -> void:
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, ["gegner_lebensentzug"])
	var player := _player(Vector3(0, 0, -15))
	_engage(hexer, player)
	hexer.get_stats().health = hexer.get_stats().max_health * 0.5
	hexer.get_ai().step(DT)
	check_equal(_casting_id(hexer), &"gegner_lebensentzug", "Kanal läuft")
	_tick(0.5)
	_kick(player, hexer)
	check_equal(_result(hexer), UnitCaster.Result.INTERRUPTED, "Kanal unterbrochen")
	check(hexer.get_caster_node().get_school_lock(&"schatten") > 3.0, "Schule gesperrt")
	_clear()


# --- Kontrolle ---------------------------------------------------------------

func test_betaeubung_und_umwerfen_stoppen_alles() -> void:
	for aura: StringName in [&"test_betaeubung", &"test_umwerfen"]:
		var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, ["gegner_schattenblitz"])
		var player := _player(Vector3(0, 0, -15))
		_engage(hexer, player)
		hexer.get_ai().step(DT)
		check_equal(_casting_id(hexer), &"gegner_schattenblitz", "%s: zaubert" % aura)
		_control(hexer, aura, player)
		check(not hexer.get_combat().can_act(), "%s: keine Aktionen" % aura)
		check_equal(_result(hexer), UnitCaster.Result.INTERRUPTED, "%s: laufender Zauber endet" % aura)
		hexer.get_caster_node()._gcd = [0.0, 0.0]
		_tick(1.0)
		check(not hexer.get_caster_node().is_casting(), "%s: wirkt nichts" % aura)
		# Nahkämpfer: kein Schlag, keine Bewegung.
		var bandit := _enemy(&"bandit", 3, Vector3(40, 0, 0), ["gegner_wuchtschlag"])
		var other := _player(Vector3(40, 0, -10))
		_engage(bandit, other)
		_control(bandit, aura, other)
		var start := bandit.global_position
		_tick(1.0)
		check(bandit.global_position.distance_to(start) < 0.01, "%s: Nahkämpfer bewegt sich nicht" % aura)
		check_equal(bandit.get_ai().last_use, "", "%s: Nahkämpfer setzt nichts ein" % aura)
		_clear()


func test_festhalten_stoppt_nur_die_bewegung() -> void:
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, ["gegner_schattenblitz"])
	var player := _player(Vector3(0, 0, -15))
	_engage(hexer, player)
	hexer.get_ai().step(DT)
	_control(hexer, &"test_fessel", player)
	check(hexer.get_combat().can_act() and not hexer.get_combat().can_move(), "festgehalten: handeln ja, laufen nein")
	check(hexer.get_caster_node().is_casting(), "Zauber läuft weiter")
	_tick(2.2)
	check_equal(_result(hexer), UnitCaster.Result.DONE, "Zauber wird fertig")
	# Nahkämpfer: Ziel 10 m entfernt, er kann nicht hinlaufen.
	var bandit := _enemy(&"bandit", 3, Vector3(40, 0, 0), [])
	var other := _player(Vector3(40, 0, -10))
	_engage(bandit, other)
	_control(bandit, &"test_fessel", other)
	var start := bandit.global_position
	_tick(1.0)
	check(bandit.global_position.distance_to(start) < 0.01, "Nahkämpfer bleibt stehen")
	_clear()


func test_stille_sperrt_zauber() -> void:
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, ["gegner_schattenblitz", "gegner_verband"])
	var player := _player(Vector3(0, 0, -15))
	_engage(hexer, player)
	hexer.get_ai().step(DT)
	check_equal(_casting_id(hexer), &"gegner_schattenblitz", "zaubert")
	_control(hexer, &"test_stille", player)
	check_equal(_result(hexer), UnitCaster.Result.INTERRUPTED, "Stille beendet den Zauber")
	var caster := hexer.get_caster_node()
	caster._gcd = [0.0, 0.0]
	check_equal(int(caster.check(GameData.get_ability(&"gegner_schattenblitz"), player)[0]), AbilityError.Code.SILENCED,
			"still: kein Schattenblitz")
	_tick(1.0)
	check(not caster.is_casting(), "still: wartet")
	hexer.get_stats().health = hexer.get_stats().max_health * 0.3
	_tick(0.3)
	check_equal(_casting_id(hexer), &"gegner_verband", "Verband (kein Zauber) geht trotz Stille")
	_clear()


func test_elite_ohne_kontroll_immunitaet() -> void:
	var grizzly := _enemy(&"grizzly_alt", 5, Vector3.ZERO, [])
	var player := _player(Vector3(0, 0, -3), 5)
	check(grizzly.get_base_immunities().is_empty(), "Elite: keine Immunitäten in gegner.csv")
	for aura: StringName in [&"test_betaeubung", &"test_umwerfen", &"test_fessel", &"test_stille"]:
		_control(grizzly, aura, player)
		check(grizzly.get_combat().get_stacks(aura) > 0, "Elite: %s wirkt" % aura)
		grizzly.get_combat().remove_aura(aura)
		grizzly.get_combat()._process(DT)
	var rare := _enemy(&"grauschnauze", 5, Vector3(10, 0, 0), [])
	_control(rare, &"test_betaeubung", player)
	check(rare.get_combat().can_act(), "Selten behält die Betäubung-Immunität")
	_clear()


# --- Anzeige und Übertragung -------------------------------------------------

func test_zauberleiste_am_gegner() -> void:
	var hexer := _enemy(&"banditenhexer", 3, Vector3.ZERO, ["gegner_schattenblitz"])
	var player := _player(Vector3(0, 0, -15))
	var config := (hexer.get_node(^"CastSync") as MultiplayerSynchronizer).replication_config
	check(config.has_property(^"Caster:cast_state"), "CastSync überträgt cast_state")
	check(config.has_property(^"Caster:cast_end"), "CastSync überträgt cast_end (Abbruch)")
	var bar: CastBar = CAST_BAR_SCENE.instantiate()
	_root.add_child(bar)
	bar.set_unit(hexer)
	bar._update()
	check(not bar.visible, "ohne Zauber unsichtbar")
	_engage(hexer, player)
	hexer.get_ai().step(DT)
	bar._update()
	check(bar.visible, "Zauberleiste am Gegner sichtbar")
	check(bar._text.text.begins_with("Schattenblitz"), "Text: %s" % bar._text.text)
	_kick(player, hexer)
	check(bar.visible, "Abbruch wird gezeigt")
	check(bar._text.text.contains("Unterbrochen"), "Text: %s" % bar._text.text)
	check_equal(bar._bar.theme_type_variation, &"CastBarFailed", "Leiste CastBarFailed")
	bar.free()
	_clear()
