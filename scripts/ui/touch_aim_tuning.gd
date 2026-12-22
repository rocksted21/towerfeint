extends Resource
class_name TouchAimTuning
## touch_aim_tuning.gd — os números da MIRA POR TOQUE (ver
## scripts/ui/touch_place_aim.gd) num Resource editável pelo Inspector, regra do
## projeto. Instância padrão em res://tuning/touch_aim_tuning.tres.
## [[feedback_tunable_via_inspector]]
## ver docs/notas/ui__touch_aim_tuning.md#cabecalho

@export var enabled: bool = true

## Liga a mira por toque TAMBÉM no desktop, com o mouse. Só pra playtest: dá pra
## sentir o fluxo de duas etapas sem exportar pro celular. Em jogo de verdade
## fica false — no PC o hover já resolve.
## ATENÇÃO (2026-09-23): o MENTIR de construção mora na barra do meio agora.
## Desligado no PC, a construção volta ao clique direto e fica SEM blefe.
@export var force_on_desktop: bool = false

## Quais ações armadas passam pela mira de duas etapas.
## ver docs/notas/ui__touch_aim_tuning.md#actions
@export var actions: PackedStringArray = ["tower", "feint_tower"]

@export_group("Dedo")
## Mantido por compatibilidade com ajustes antigos. A colocação atual usa a
## célula exatamente sob o toque, porque o fantasma já nasce em uma célula livre.
## ver docs/notas/ui__touch_aim_tuning.md#finger-offset
@export var finger_offset: Vector2 = Vector2.ZERO

@export_group("Fantasma")
## Opacidade do fantasma da torre enquanto se mira (0.55 até 2026-09-24:
## "muito transparente, deixa 75%").
@export_range(0.1, 1.0, 0.05) var ghost_alpha: float = 0.75
## Opacidade depois de selado (ordem AGENDADA, esperando a virada).
@export_range(0.1, 1.0, 0.05) var ghost_sealed_alpha: float = 0.35

@export_group("Botões")
## O que está escrito neles.
## ver docs/notas/ui__touch_aim_tuning.md#confirm-label
@export var confirm_label: String = "CONSTRUIR"
@export var cancel_label: String = "X"
## Lado do quadrado de cada botão, em pixel de TELA. 44 é o alvo de toque mínimo
## confortável — o jogo é pra celular, [[project_padrao_layout_telas]].
@export_range(24.0, 96.0, 1.0) var button_size: float = 44.0
## Folga entre o ✓ e o ✗.
@export_range(0.0, 40.0, 1.0) var button_gap: float = 10.0
## Folga entre a base do footprint mirado e o topo dos botões.
@export_range(0.0, 80.0, 1.0) var gap_below_footprint: float = 14.0
## Verde de "pode plantar".
@export var confirm_color: Color = Color("7ce88a")
## Vermelho apagado de "desistir" — mesma família do X da ordem agendada.
@export var cancel_color: Color = Color("ff7a7a")

@export_group("Botão central")
## Alvo grande no meio da lane, longe das células de construção para evitar
## confirmações acidentais.
@export var confirm_button_size: Vector2 = Vector2(220.0, 64.0)
@export var confirm_center_offset_y: float = 0.0

@export_group("Barra: MENTIR")
## A MENTIRA ao lado da VERDADE na barra do meio (2026-09-23, ver
## scripts/ui/verb_bar.gd). Mesmo alvo de toque do botão da verdade.
@export var lie_label: String = "MENTIR"
@export var lie_button_size: Vector2 = Vector2(200.0, 64.0)
## Folga entre VERDADE e MENTIRA: um custa ouro, o outro é aposta — o dedo
## escorregando de um pro outro sai caro.
@export_range(0.0, 80.0, 1.0) var bar_gap: float = 24.0
## Rótulo da VERDADE de cada verbo que age numa torre de pé (a construção usa
## confirm_label).
@export var verb_labels: Dictionary = {"upgrade": "EVOLUIR", "send": "ENVIAR", "capture": "CAPTURAR", "sell": "VENDER"}

@export_group("Barra: frase embaixo")
## Uma frase EMBAIXO da barra, por verbo ("tower" = construir). Verbo
## sem frase não mostra nada. ENVIAR avisa que perde a torre; EVOLUIR ensina
## que dá pra trocar a torre marcada (2026-09-23, pedidos do usuário).
## Corpo grande para leitura rápida; mantenha a frase direta.
@export var verb_hints: Dictionary = {
	"tower": "ESCOLHA ONDE CONSTRUIR OU MENTIR",
	"send": "VAI PRO COMBATE E NÃO VOLTA",
	"upgrade": "ESCOLHA A TORRE PRA EVOLUIR",
}
## Frase do CONSTRUIR na partida guiada enquanto o MENTIR ainda não foi
## ensinado (game.feint_coached_out). Depois volta a de verb_hints.
@export var build_hint_no_lie: String = "ESCOLHA ONDE CONSTRUIR"
## Cor da frase do CONSTRUIR: a construção não tem verbo na dock, então não
## herda cor e caía no branco. Mesmo verde da frase do EVOLUIR (2026-09-23).
@export var build_hint_color: Color = Color(0.45, 0.95, 0.6)
@export_range(16, 32, 1) var hint_font_size: int = 20
## Folga entre a barra e a frase, em pixel de tela.
@export_range(0.0, 60.0, 1.0) var hint_gap: float = 14.0

@export_group("Barra: legenda do tipo")
## Frase EM CIMA da barra dizendo o que a torre faz (2026-09-25: sem a dock
## os nomes sumiram da tela). Chave = arquétipo no CONSTRUIR, "capture" pra
## Forja no CAPTURAR. Palavra entre *asteriscos* sai em caption_highlight_color.
## Sem acento, a fonte pixel não desenha bem. Corpo e folga são os da frase de
## baixo (hint_font_size / hint_gap), pra ficar simétrico. Ver verb_bar_caption.gd.
@export var tower_captions: Dictionary = {
	"melee_base": "TORRE ATK *RAPIDO*",
	"melee_especial": "TORRE ATK EM *AREA*",
	"alcance": "TORRE *SNIPER*",
	"especial": "TORRE *ESPECIAL*",
	"capture": "ATACA E UPA SOZINHA + 1 TROPA LVL UP ALEATORIA",
}
@export var caption_color: Color = Color("fff0c2")
## Vermelho base da paleta-mestra (paletas/PALETA_MESTRA.md).
@export var caption_highlight_color: Color = Color("ff6579")

@export_group("Barra: torre marcada")
## Moldura em volta da torre que a barra vai afetar (EVOLUIR, ENVIAR,
## CAPTURAR, VENDER). A construção não usa: lá o fantasma já é a marca.
@export var target_frame_color: Color = Color("ffd166")
@export_range(1.0, 6.0, 0.5) var target_frame_width: float = 3.0
## Quanto a moldura sobra pra fora da torre, em pixel de tela.
@export_range(0.0, 24.0, 1.0) var target_frame_pad: float = 6.0
## Quanto a moldura sobe acima do chão da torre, em células. ZERO de fábrica:
## toda torre já reserva as DUAS fileiras da zona (o pé cobre o corpo), e 1.0
## jogava os cantos de cima pra fora da tela na zona norte (print 2026-09-23).
@export_range(0.0, 4.0, 0.25) var target_frame_rise_cells: float = 0.0
## Tamanho de cada canto da moldura, em fração do lado menor.
@export_range(0.1, 0.5, 0.05) var target_frame_corner: float = 0.3

@export_group("Regras")
## Mantido desligado: tocar no tabuleiro reposiciona o fantasma; só o botão
## central CONSTRUIR confirma a ordem e evita missclick.
@export var seal_on_retap: bool = false
