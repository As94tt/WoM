extends TestSuite
## Rauchtest (Ticket #34): Die Szenen und Skripte, die Kampftext, Kampflog
## und Spielmenü betreffen, lassen sich laden und erzeugen (fängt Parse- und
## Ladefehler, die beim Start ohne Fenster sonst nicht auffallen). Fehler der
## Engine dabei meldet der TestRunner als fehlgeschlagenen Test.

const SCENES := [
	"res://scenes/ui/hud.tscn",
	"res://scenes/ui/hud/message_log.tscn",
	"res://scenes/ui/hud/game_menu.tscn",
	"res://scenes/ui/style_preview.tscn",
	"res://scenes/ui/hud/death_window.tscn",
	"res://scenes/ui/hud/talent_panel.tscn",
	"res://scenes/ui/hud/inventory_panel.tscn",
	"res://scenes/ui/hud/item_slot.tscn",
	"res://scenes/ui/build/build_toolbar.tscn",
	"res://scenes/ui/build/build_catalog.tscn",
	"res://assets/welt/zaeune/zaun.tscn",
	"res://assets/welt/baeume/baum_klein.tscn",
	"res://assets/welt/steine/stein.tscn",
]
const SCRIPTS := [
	"res://scripts/world/game_world.gd",
	"res://scripts/combat/unit_caster.gd",
	"res://scripts/player/player_character.gd",
	"res://scripts/combat/revival_service.gd",
	"res://scripts/ui/death_window.gd",
	"res://scripts/talents/player_talents.gd",
	"res://scripts/talents/talent_dev_section.gd",
	"res://scripts/ui/talent_panel.gd",
	"res://scripts/items/inventory_dev_section.gd",
	"res://scripts/ui/split_stack_dialog.gd",
	"res://scripts/bau/build_mode.gd",
	"res://scripts/bau/build_camera.gd",
	"res://scripts/bau/build_tool.gd",
	"res://scripts/bau/build_changes.gd",
	"res://scripts/bau/build_history.gd",
	"res://scripts/bau/build_selection.gd",
	"res://scripts/bau/build_overlay.gd",
	"res://scripts/bau/build_select_tool.gd",
	"res://scripts/bau/build_edit_settings.gd",
	"res://scripts/bau/scene_text_patcher.gd",
	"res://scripts/bau/build_saver.gd",
	"res://scripts/bau/asset_catalog.gd",
	"res://scripts/bau/asset_catalog_data.gd",
	"res://scripts/bau/asset_catalog_entry.gd",
	"res://scripts/bau/asset_thumbnails.gd",
	"res://scripts/bau/build_place_tool.gd",
	"res://scripts/ui/build/build_catalog.gd",
]


func test_szenen_laden() -> void:
	for path: String in SCENES:
		var scene := load(path) as PackedScene
		check(scene != null, "%s lässt sich laden" % path)
		if scene == null:
			continue
		var node := scene.instantiate()
		check(node != null, "%s lässt sich erzeugen" % path)
		if node != null:
			tree.root.add_child(node)
			node.free()


func test_skripte_laden() -> void:
	for path: String in SCRIPTS:
		var script := load(path) as GDScript
		check(script != null and script.can_instantiate(), "%s lässt sich laden" % path)


## #93: Mit Subpixel-Positionierung zeichnete die Standardschrift bei
## skalierter Ansicht (z. B. 1600 × 900) einzelne Ziffern falsch („286 / 236“
## statt „286 / 286“). Die Einstellung muss deshalb aus bleiben.
func test_schrift_ohne_subpixel_positionierung() -> void:
	check_equal(int(ProjectSettings.get_setting("gui/theme/default_font_subpixel_positioning", -1)),
			int(TextServer.SUBPIXEL_POSITIONING_DISABLED), "Subpixel-Positionierung der Standardschrift aus")


func test_kampflog_reiter() -> void:
	var log: MessageLog = (load("res://scenes/ui/hud/message_log.tscn") as PackedScene).instantiate()
	tree.root.add_child(log)
	check(not log.is_combat_tab_shown(), "Start im Reiter „Allgemein“")
	var result := HitResult.new()
	result.source_name = "Arthas"
	result.target_name = "Schadenspuppe"
	result.ability_name = "Feuerball"
	result.school = &"feuer"
	result.amount = 1000.0
	log.show_hit(result)
	var lines := log.get_node("%CombatLines") as VBoxContainer
	check_equal(lines.get_child_count(), 1, "Kampfereignis landet im Reiter „Kampf“")
	if lines.get_child_count() > 0:
		var text := (lines.get_child(0) as Label).text
		check(text.ends_with("Arthas: Feuerball trifft Schadenspuppe: 1.000 Schaden (Feuer)"),
				"Zeile im Kampflog mit Uhrzeit davor: %s" % text)
	(log.get_node("%CombatTab") as Button).button_pressed = true
	check(log.is_combat_tab_shown(), "Reiter „Kampf“ umschaltbar")
	log.free()
