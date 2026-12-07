class_name SpeechBubble
extends PanelContainer
## Sprechblase über einer Einheit (Ticket #80), gezeichnet im HUD in der
## Namensplaketten-Schicht (NameplateLayer) über der Namensplakette.
##
## - Aussehen nur über das Theme: Fläche SpeechBubblePanel, Text
##   SpeechBubbleText (beide neutrale Platzhalter, Stil OFFEN).
## - Höchstens MAX_WIDTH breit; längere Texte brechen um, kurze Texte
##   machen die Blase schmaler.
## - Klicks gehen durch (die Plakette darunter bleibt anklickbar).
## Rein lokal; den Text schickt der Host (Enemy.speak).

## Größte Breite des Textes in Pixeln (darüber Zeilenumbruch).
const MAX_WIDTH := 220.0
## Abstand zwischen Blase und Namensplakette in Pixeln.
const GAP := 4.0

var _text := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Text setzen (nur bei Änderung neu messen).
func set_text(text: String) -> void:
	if text == _text:
		return
	_text = text
	var label := %Text as Label
	label.text = text
	# Breite des Textes mit Schrift und Größe aus dem Theme, höchstens MAX_WIDTH.
	var font := label.get_theme_font(&"font")
	var font_size := label.get_theme_font_size(&"font_size")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if font != null else MAX_WIDTH
	label.custom_minimum_size.x = ceilf(minf(width, MAX_WIDTH))
	reset_size()


func get_text() -> String:
	return _text


## Setzt die Blase so, dass ihre Unterkante mittig GAP Pixel über
## screen_point liegt.
func place_above(screen_point: Vector2) -> void:
	reset_size()
	position = screen_point - Vector2(size.x / 2.0, size.y + GAP)
