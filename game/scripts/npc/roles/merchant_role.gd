extends NpcRole
## Rolle „Händler“ (Ticket #116, Rollen-ID „haendler“): verkauft und kauft
## Gegenstände. parameter = Händler-ID in haendler.csv (Waren, Preise,
## Vorrat). Mauszeiger „merchant“.
##
## Auf der Startseite des Dialogs steht „Zeigt mir Eure Waren.“ (Symbol
## dialog_trade). Die Option öffnet das Händlerfenster an der Stelle des
## Dialogs (PlayerMerchant.open_for → Hud); das Gespräch mit dem NPC bleibt
## offen und endet mit dem Fenster (X, Esc, Entfernung, Tod). Ein NPC ohne
## Begrüßung, dessen einzige Rolle der Handel ist, öffnet das Fenster direkt
## (get_direct_option). Kaufen und Verkaufen laufen als Wünsche an den Host
## (PlayerMerchant); die Rolle selbst ändert nichts.

const TEXT_TRADE := "Zeigt mir Eure Waren."
const ICON_TRADE := "res://assets/ui/icons/interface/dialog_trade.png"
const KEY_TRADE := &"handel"


func get_cursor() -> StringName:
	return &"merchant"


func get_options(_player: Unit, page: StringName) -> Array[NpcOption]:
	var result: Array[NpcOption] = []
	if page == NpcConversation.START:
		result.append(_trade_option())
	return result


## Öffnet das Händlerfenster; der Dialog schließt sich nicht über
## close_requested (das würde das Gespräch beenden), das HUD tauscht ihn gegen
## das Händlerfenster.
func on_option(player: Unit, option: NpcOption) -> bool:
	if option.key != KEY_TRADE:
		return false
	var character := player as PlayerCharacter
	var merchant := character.get_merchant() if character != null else null
	if merchant != null:
		merchant.open_for(get_npc())
	return false


## Reiner Händler (keine Begrüßung, keine weitere Rolle): Fenster direkt.
func get_direct_option(_player: Unit) -> NpcOption:
	var npc := get_npc()
	if npc == null or not npc.get_greetings().is_empty() or npc.get_roles().size() != 1:
		return null
	return _trade_option()


func _trade_option() -> NpcOption:
	return NpcOption.create(TEXT_TRADE, ICON_TRADE, self, &"", KEY_TRADE)
