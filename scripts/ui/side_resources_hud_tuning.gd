extends Resource
## Geometria da HUD nas margens existentes, em pixels de tela.
## ver docs/notas/ui__side_resources_hud.md

## O painel existe? Ligado, a plaquinha do pé do herói e a barra vertical do núcleo somem.
@export var enabled: bool = true
@export var panel_width: float = 100.0
@export var edge_margin: float = 6.0
@export var top_gap: float = 8.0
@export var gold_height: float = 50.0
@export var core_height: float = 44.0
@export var core_gap: float = 8.0
@export var label_size: int = 16
@export var gold_size: int = 26
@export var life_size: int = 20
@export var background: Color = Color("17151fec")
@export var border: Color = Color("b29b65")
@export var gold_color: Color = Color("ffd16b")
@export var life_color: Color = Color("d74755")
@export var track_color: Color = Color("3b2530")
## Linha da MANA embaixo do ouro (ver scripts/match/hero_mana.gd).
@export var mana_height: float = 64.0
@export var mana_color: Color = Color("4f8dff")
@export var mana_empty: Color = Color("1d2640")
@export var mana_ready_color: Color = Color("9cc4ff")
## CUSTO NA BARRA: ícones de ATACAR/ESCUDO/INTERROMPER embaixo dos pips que pagam
## cada um. ver docs/notas/ui__side_resources_hud.md#custos
@export var cost_icons: bool = true
@export var cost_icon_size: float = 26.0
## Ícone de custo que a mana ainda não paga (alfa baixo = "ainda não dá").
@export var cost_icon_off: Color = Color(0.55, 0.6, 0.75, 0.35)
## Toque sem mana: o painel treme e os pips que faltam ficam vermelhos.
@export_range(0.1, 2.0, 0.05, "suffix:s") var refuse_seconds: float = 0.5
@export var refuse_shake_px: float = 5.0
@export var refuse_shake_hz: float = 9.0
@export var refuse_missing_color: Color = Color("d74755")

@export_group("Ouro na placa do herói (10-01)")
## Mana no canto de cima. Desligada, a mana mora só no quadro do herói (casa) e o canto
## fica livre pro botão +MANA/+OURO. ver docs/notas/ui__side_resources_hud.md#ouro-na-placa
@export var show_mana: bool = true
## O OURO sai do canto e vai pra direita das barras de mana/XP do herói (o selo de nível
## fica do outro lado). Tudo do ouro (brilho, giro, +N, FALTAM N) vai junto.
@export var gold_on_plate: bool = false
## Folga entre o fim das barras e a caixinha do ouro (px de MUNDO, a placa mora no mundo).
@export var plate_gold_gap: float = 3.0
## Caixinha do ouro na placa, em px de TELA (moeda + número).
@export var plate_gold_size: Vector2 = Vector2(78.0, 28.0)
