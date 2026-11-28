extends TestSuite
## Tests der Zaubereffekte (Ticket #77):
## - jede Magier- und Krieger-Fähigkeit (Grundfähigkeit, Variante jeder
##   Spezialisierung, Talentfähigkeit; ohne passive und Testfähigkeiten) hat ein
##   gültiges VfxSet mit sichtbaren Bausteinen,
## - Varianten der Spezialisierungen haben ein eigenes Set (eigener Effekt),
## - alle Bausteine verweisen auf existierende Texturen aus game/assets/vfx/,
##   alle Farbschemata stehen in data/vfx/farben.tres,
## - Flipbooks: 4×4-Raster und Bildrate aus dem Dateinamen,
## - die acht Zustände aus dem Ticket haben einen andauernden Effekt,
## - Projektil-Fähigkeiten haben Flugeffekte, Flächenzauber Bodeneffekte,
## - Effekte entstehen ohne Fenster nicht (Tests, Server) und folgen der
##   Partikel-Obergrenze sowie „Effekte reduzieren“.

const CLASSES := ["res://data/classes/mage.tres", "res://data/classes/warrior.tres"]
const VFX_ROOT := "res://assets/vfx/"
## Zustände aus dem Ticket → Aura-ID.
const STATUS_AURAS := {
	"Brand": &"brand",
	"Verlangsamung": &"kaelte",
	"Ladung": &"ladung",
	"Bollwerk-Haltung": &"bollwerk_haltung",
	"Rache": &"rache",
	"Raserei": &"raserei",
	"Blutrausch": &"blutrausch",
	"Tiefe Wunde": &"tiefe_wunde",
}


func _class_abilities() -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	for file in ResourceLoader.list_directory("res://data/abilities/"):
		if not file.ends_with(".tres"):
			continue
		var ability := load("res://data/abilities/" + file) as AbilityData
		if ability == null or ability.passive or ability.dev_only:
			continue
		if ability.class_id == &"mage" or ability.class_id == &"warrior":
			result.append(ability)
	return result


func test_jede_magier_und_krieger_faehigkeit_hat_ein_gueltiges_vfx_set() -> void:
	var abilities := _class_abilities()
	check(abilities.size() >= 60, "mindestens 60 Fähigkeiten gefunden (%d)" % abilities.size())
	var palette := load("res://data/vfx/farben.tres") as VfxPalette
	check(palette != null, "Farben data/vfx/farben.tres laden")
	for ability in abilities:
		var vfx := ability.vfx
		check(vfx != null, "%s hat ein VfxSet" % ability.id)
		if vfx == null:
			continue
		check(vfx.has_visible_phase(), "%s: VfxSet hat Bausteine" % ability.id)
		check(not vfx.release.is_empty() or not vfx.swing.is_empty() or not vfx.cast.is_empty(),
				"%s: sichtbarer Wirk-/Auslöseeffekt" % ability.id)
		if palette != null:
			check(palette.has_scheme(vfx.palette), "%s: Farbschema %s existiert" % [ability.id, vfx.palette])
		if Vfx.ability_has_projectile(ability):
			check(not vfx.projectile.is_empty(), "%s: Projektil hat Flugeffekt" % ability.id)
			check(not vfx.impact.is_empty(), "%s: Projektil hat Treffereffekt" % ability.id)
		elif ability.target_kind != AbilityData.TargetKind.NONE:
			check(not vfx.impact.is_empty(), "%s: Treffereffekt am Ziel" % ability.id)


func test_basis_und_varianten_haben_eigene_effekte() -> void:
	for class_path: String in CLASSES:
		var data := load(class_path) as ClassData
		for spec in data.specializations:
			for t in spec.transformations:
				check(t.variant.vfx != null, "%s: Variante %s hat ein VfxSet" % [spec.id, t.variant.id])
				if t.base != null and t.variant.vfx != null and t.base.vfx != null:
					check(t.variant.vfx != t.base.vfx, "%s: %s hat einen eigenen Effekt (nicht der von %s)" % [
							spec.id, t.variant.id, t.base.id])


func test_flaechenzauber_haben_bodeneffekte() -> void:
	for ability in _class_abilities():
		if ability.vfx == null:
			continue
		var radius := ability.get_number_for(null, "werte.radius")
		if radius > 0.0 and ability.target_kind == AbilityData.TargetKind.NONE:
			check(not ability.vfx.ground.is_empty() or not ability.vfx.zone.is_empty(),
					"%s (Radius %s m): Bodeneffekt" % [ability.id, radius])


func test_alle_texturen_der_bausteine_existieren() -> void:
	var count := 0
	for file in ResourceLoader.list_directory("res://data/vfx/bausteine/"):
		if not file.ends_with(".tres"):
			continue
		var layer := load("res://data/vfx/bausteine/" + file) as VfxLayer
		check(layer != null, "%s ist ein VfxLayer" % file)
		if layer == null:
			continue
		count += 1
		check(layer.texture != null, "%s hat eine Textur" % file)
		if layer.texture != null:
			var path := layer.texture.resource_path
			check(path.begins_with(VFX_ROOT), "%s: Textur %s liegt unter %s" % [file, path, VFX_ROOT])
			check(ResourceLoader.exists(path), "%s: Textur %s existiert" % [file, path])
			check(not path.contains("/noise/"), "%s: Rauschen ist keine Partikeltextur" % file)
		if layer.noise != null:
			check(layer.noise.resource_path.contains("/noise/"), "%s: Rauschmuster aus noise/" % file)
		if layer.kind == VfxLayer.Kind.GROUND:
			check(layer.texture != null and layer.texture.resource_path.contains("/decals/"),
					"%s: Bodeneffekt nutzt ein Decal" % file)
	check(count > 50, "Bausteine gefunden (%d)" % count)


func test_alle_sets_verweisen_auf_gueltige_bausteine() -> void:
	var palette := load("res://data/vfx/farben.tres") as VfxPalette
	for file in ResourceLoader.list_directory("res://data/vfx/sets/"):
		if not file.ends_with(".tres"):
			continue
		var vfx := load("res://data/vfx/sets/" + file) as VfxSet
		check(vfx != null, "%s ist ein VfxSet" % file)
		if vfx == null:
			continue
		check(palette.has_scheme(vfx.palette), "%s: Farbschema %s existiert" % [file, vfx.palette])
		if vfx.palette_from_ability != &"":
			check(GameData.get_ability(vfx.palette_from_ability) != null,
					"%s: Fähigkeit %s für das Farbschema existiert" % [file, vfx.palette_from_ability])
		for layer in vfx.get_all_layers():
			check(layer.texture != null and ResourceLoader.exists(layer.texture.resource_path),
					"%s: Baustein mit gültiger Textur" % file)


func test_flipbooks_aus_dem_dateinamen() -> void:
	var layer := VfxLayer.new()
	layer.texture = load("res://assets/vfx/flipbooks/flame_loop_4x4_16fps.png")
	check_equal(layer.get_grid(), Vector2i(4, 4), "Raster aus dem Dateinamen")
	check_near(layer.get_fps(), 16.0, 0.001, "Bildrate aus dem Dateinamen")
	check(layer.is_loop_flipbook(), "„_loop_“ ist eine Schleife")
	layer.texture = load("res://assets/vfx/flipbooks/explosion_burst_4x4_24fps.png")
	layer.lifetime = 0.0
	check(not layer.is_loop_flipbook(), "Ausbruch ist keine Schleife")
	check_near(layer.get_lifetime(), 16.0 / 24.0, 0.001, "Lebensdauer = Dauer der Animation")
	layer.texture = load("res://assets/vfx/particles/spark_soft.png")
	check(not layer.is_flipbook(), "Einzelbild ist kein Flipbook")
	# Alle Flipbook-Dateien: 4×4 und Bildrate im Namen, 512 px.
	for file in ResourceLoader.list_directory(VFX_ROOT + "flipbooks/"):
		if not file.ends_with(".png"):
			continue
		var tex := load(VFX_ROOT + "flipbooks/" + file) as Texture2D
		check_equal(VfxLayer.grid_of(tex), Vector2i(4, 4), "%s: 4×4-Raster" % file)
		check(VfxLayer.fps_of(tex) > 0.0, "%s: Bildrate im Namen" % file)
		check_equal(tex.get_width(), 512, "%s: 512 px breit" % file)


func test_die_acht_zustaende_haben_andauernde_effekte() -> void:
	for label: String in STATUS_AURAS:
		var aura := load("res://data/auras/%s.tres" % STATUS_AURAS[label]) as AuraData
		check(aura != null, "%s: Aura %s existiert" % [label, STATUS_AURAS[label]])
		if aura == null:
			continue
		check(aura.vfx != null and not aura.vfx.persistent.is_empty(), "%s: andauernder Effekt am Ziel" % label)


func test_ohne_fenster_entstehen_keine_effekte() -> void:
	check(not Vfx.is_enabled(), "ohne Fenster (--headless) sind Effekte aus")
	var layers: Array = [load("res://data/vfx/bausteine/impact_star.tres")]
	check(Vfx.play(layers, {}) == null, "play erzeugt ohne Fenster nichts")


func test_partikel_obergrenze_und_effekte_reduzieren() -> void:
	for key: StringName in [&"vfx_partikel_max", &"vfx_partikel_max_reduziert", &"vfx_reduziert_anteil",
			&"vfx_wackeln_staerke", &"vfx_wackeln_dauer"]:
		check(Data.row("spielkonstanten", key) != null, "spielkonstanten.csv: %s" % key)
	var before := GameSettings.is_effects_reduced()
	var active := Vfx.get_active_particles()
	var normal := VfxLayer.new()
	normal.amount = 20
	var optional := VfxLayer.new()
	optional.amount = 20
	optional.optional = true
	var essential := VfxLayer.new()
	essential.amount = 20
	essential.essential = true
	GameSettings.set_effects_reduced(false)
	var granted := Vfx.request_particles(20, normal)
	check_equal(granted, 20, "normal: alle Partikel")
	Vfx.release_particles(granted)
	GameSettings.set_effects_reduced(true)
	granted = Vfx.request_particles(20, normal)
	check(granted < 20 and granted >= 1, "reduziert: weniger Partikel (%d)" % granted)
	Vfx.release_particles(granted)
	check_equal(Vfx.request_particles(20, optional), 0, "reduziert: Nebeneffekte fallen weg")
	granted = Vfx.request_particles(20, essential)
	check_equal(granted, 20, "reduziert: Warnflächen bleiben vollständig")
	Vfx.release_particles(granted)
	# Obergrenze: über dem Maximum gibt es für normale Bausteine nichts mehr.
	GameSettings.set_effects_reduced(false)
	var cap := int(Data.konstante(&"vfx_partikel_max", 3000.0))
	var big := Vfx.request_particles(cap, essential)
	check_equal(Vfx.request_particles(20, normal), 0, "über der Obergrenze keine weiteren Partikel")
	check_equal(Vfx.request_particles(20, essential), 20, "Warnflächen auch über der Obergrenze")
	Vfx.release_particles(big + 20)
	check_equal(Vfx.get_active_particles(), active, "Zähler wieder auf dem Ausgangsstand")
	GameSettings.set_effects_reduced(before)


func test_farbschema_aus_der_variante_beim_wirker() -> void:
	var fessel := load("res://data/auras/magische_fessel.tres") as AuraData
	check(fessel.vfx != null and fessel.vfx.palette_from_ability == &"magische_fessel",
			"Magische Fessel nimmt das Farbschema der Variante des Wirkers")
	check_equal(Vfx.resolve_palette(fessel.vfx, null), fessel.vfx.palette, "ohne Wirker: eigenes Schema")
