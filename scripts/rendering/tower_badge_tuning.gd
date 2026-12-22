extends Resource
class_name TowerBadgeTuning
## tower_badge_tuning.gd — todos os números da IDENTIDADE VISUAL da torre no
## tabuleiro (ver tower_base_badges.gd e tower_hint_chips.gd) num Resource
## editável pelo Inspector, regra do projeto: valor de tuning vira .tres, não
## const espalhada pelo script (mesmo padrão de HeroNameplateTuning/
## TroopVisualTuning). Instância padrão em res://tuning/tower_badge_tuning.tres.
## ver docs/notas/rendering__tower_badge_tuning.md#cabecalho

## ─────────────────── FILEIRA DE IDENTIDADE (pé da torre) ─────────────────── O selo…
## ver docs/notas/rendering__tower_badge_tuning.md#identity-always
@export var identity_always: bool = false
## A fileira fica na BORDA EXTERNA do tabuleiro, não sempre embaixo da torre…
## ver docs/notas/rendering__tower_badge_tuning.md#identity-outer-edge
@export var identity_outer_edge: bool = true
## Distância entre a borda da torre e a fileira — era a const BADGE_BASE_OFFSET_Y do…
## ver docs/notas/rendering__tower_badge_tuning.md#identity-offset-y
@export var identity_offset_y: float = 20.0
## Distância da torre do SUL até a fileira, separada da do norte (2026-09-05, pedido…
## ver docs/notas/rendering__tower_badge_tuning.md#identity-offset-y-south
@export var identity_offset_y_south: float = 32.0
## Folga entre a fileira e a borda da TELA (não do tabuleiro — ver…
## ver docs/notas/rendering__tower_badge_tuning.md#identity-screen-margin-top
@export var identity_screen_margin_top: float = 2.0
## 6 e não 12: com a fileira do sul indo pra 32, a folga antiga virava a trava
## que a impedia de chegar perto da barra.
@export var identity_screen_margin_bottom: float = 6.0
## ARQUÉTIPO (os 4 do dock esquerdo: PORRADA/ELITE/DISTÂNCIA/ESPECIAL) ou ÍCONE no…
## ver docs/notas/rendering__tower_badge_tuning.md#identity-show-icon
@export var identity_show_icon: bool = true

## VARIANTE (MURALHA/PÓLVORA/…) no selo da torre?
## ver docs/notas/rendering__tower_badge_tuning.md#identity-use-archetype-icon
@export var identity_use_archetype_icon: bool = true
## Lado do ícone quadrado.
## ver docs/notas/rendering__tower_badge_tuning.md#identity-icon-size
@export var identity_icon_size: float = 13.0
## Respiro entre o ícone e o primeiro pip.
@export var identity_gap: float = 2.5
## Opacidade da fileira numa torre qualquer x na torre em foco (mouse/menu).
## Em repouso ela é legenda, não protagonista — mesma ideia da placa do herói.
@export var identity_alpha_idle: float = 0.72
@export var identity_alpha_focus: float = 1.0
## PULSO da torre em foco (mouse em cima ou menu aberto) — 2026-09-05, pedido do…
## ver docs/notas/rendering__tower_badge_tuning.md#identity-focus-pulse-speed
@export var identity_focus_pulse_speed: float = 0.006
## Quanto a chapa incha no auge do pulso, em pixels de cada lado.
@export var identity_focus_pulse_grow: float = 2.0
## Piso da opacidade no pulso (o teto é identity_alpha_focus).
@export var identity_focus_pulse_min: float = 0.55
## Chapa escura atrás da fileira, pra ela ler por cima de qualquer chão.
@export var identity_plate_color: Color = Color(0.05, 0.03, 0.09, 0.66)
@export var identity_plate_pad: Vector2 = Vector2(1.5, 1.5)

## ─────────────────────────── NÍVEL DA TORRE ─────────────────────────── NÚMERO, não…
## ver docs/notas/rendering__tower_badge_tuning.md#level-as-number
@export var level_as_number: bool = true
## 10 -> 16 em 2026-09-07, mesmo pedido do ícone acima.
## ver docs/notas/rendering__tower_badge_tuning.md#level-font-size
@export var level_font_size: int = 16
## Uma cor por nível, do 1 em diante. O 4º só existe na Forja central (ver
## game.NEUTRAL_TOWER_MAX_LEVEL). Nível acima da lista reusa a última.
@export var level_colors: Array[Color] = [
	Color(0.81, 0.84, 0.90),
	Color(1.00, 0.83, 0.42),
	Color(1.00, 0.42, 0.35),
	Color(0.55, 0.91, 1.00),
]

## Os pips antigos, mantidos atrás de `level_as_number = false` — um losango
## por nível, cheio = conquistado, vazio = o que ainda cabe.
@export var pip_radius: float = 2.0
@export var pip_gap: float = 1.5
@export var pip_filled_color: Color = Color(1.0, 0.84, 0.42)
## JUNTAR (2026-09-14, ver scripts/match/wave_hold.gd): os losangos da LEVA
## GUARDADA, na mesma fileira do nível mas depois de um vão maior, pra ninguém
## ler "nível 4". Verde é a cor do botão JUNTAR (ver ActionButtonTuning.
## hold_color) — o par cor+lugar é o que gruda a leitura.
@export var hold_pip_color: Color = Color(0.45, 0.95, 0.6)
@export_range(0.0, 12.0, 0.5) var hold_gap: float = 4.0
@export var pip_empty_color: Color = Color(0.86, 0.88, 1.0, 0.28)

## ───────────────────── FILEIRA DE BUFFS (só em foco) ───────────────────── Ela desce…
## ver docs/notas/rendering__tower_badge_tuning.md#buff-row-gap
@export var buff_row_gap: float = 14.0
@export var buff_entry_gap: float = 6.0
## 9 -> 16 em 2026-09-07, mesmo pedido. Era o menor número da tela inteira.
@export var buff_value_font_size: int = 16

## ─────────────────── SELOS DE CANTO (capturável/evoluível) ───────────────────…
## ver docs/notas/rendering__tower_badge_tuning.md#chip-offset
@export var chip_offset: Vector2 = Vector2(0.0, -34.0)
## Raio da chapa redonda do selo e lado do ícone dentro dela.
## ver docs/notas/rendering__tower_badge_tuning.md#chip-radius
@export var chip_radius: float = 13.5
@export var chip_icon_size: float = 18.0
## A CHAPA REDONDA + ANEL saiu (2026-09-05, pedido do usuário: "ficou muito grande o…
## ver docs/notas/rendering__tower_badge_tuning.md#chip-plate-enabled
@export var chip_plate_enabled: bool = false

## ─────────────────────────── AURA DO SELO ─────────────────────────── O halo na cor…
## ver docs/notas/rendering__tower_badge_tuning.md#chip-aura-radius
@export var chip_aura_radius: float = 13.0
@export var chip_aura_alpha: float = 0.85
## Quantos anéis compõem o degradê. Mais = mais suave e mais caro.
@export var chip_aura_steps: int = 6
## O quanto a aura encolhe do anel mais de fora pro mais de dentro (0,45 = o
## anel interno tem 55% do raio externo).
@export var chip_aura_falloff: float = 0.45
@export var chip_plate_color: Color = Color(0.03, 0.02, 0.07, 0.82)
## Pisco em tempo REAL (a pausa da revelação congela o animation_clock, ver
## MatchRenderer._draw_forge_capture_hint): ~1,4 Hz, o mesmo de quando isso
## era a palavra "CAPTURÁVEL".
@export var chip_blink_speed: float = 0.009
@export var chip_blink_min: float = 0.45
## Anel na cor de ouro em volta do selo — é o que o separa de um ícone de
## buff qualquer e o liga ao botão do dock que ele manda apertar.
@export var chip_ring_width: float = 2.0

## ─────────────── FLÂMULA DE POSSE (a bandeirinha, agora no selo) ─────────── A…
## ver docs/notas/rendering__tower_badge_tuning.md#pennant-enabled
@export var pennant_enabled: bool = false
@export var pennant_length: float = 14.0
@export var pennant_half_height: float = 7.5
## ─────────────── SETA DE POSSE DA FORJA (2026-09-13) ───────────────
## A MESMA seta da guia (core_arrow_marker), agora no meio da relíquia neutra,
## apontando pro lado de quem a capturou e na cor dele. Sem dono não aponta.
## ver scripts/rendering/forge_owner_arrow.gd
@export var forge_arrow_enabled: bool = true
## O SELO ANTIGO da forja (aura + chapa + ícone de captura) saiu de cena em
## 2026-09-13: "pode tirar esse ícone antigo dela, a seta é muito melhor".
## Ligue de novo aqui se quiser comparar.
@export var forge_chip_enabled: bool = false
## O CONTORNO (shader) da FORJA — desligado em 2026-09-13 a pedido do usuário,
## só pra ver como fica. As outras torres seguem contornadas.
@export var forge_outline_enabled: bool = false
## Onde a seta nasce em relação à ÂNCORA DO SELO (chip_offset — acima da
## cabeça do ferreiro).
@export var forge_arrow_offset: Vector2 = Vector2(0.0, 0.0)
## De quanto o bico já começa afastado do meio.
@export_range(0.0, 60.0, 1.0) var forge_arrow_reach: float = 6.0
## Quanto o bico avança e volta no pulso.
@export_range(0.0, 40.0, 1.0) var forge_arrow_travel: float = 6.0
@export_range(4.0, 60.0, 1.0) var forge_arrow_length: float = 13.0
@export_range(4.0, 60.0, 1.0) var forge_arrow_height: float = 14.0
@export_range(0.0, 40.0, 1.0) var forge_arrow_tail: float = 5.0
@export_range(0.0, 6.0, 0.5) var forge_arrow_outline: float = 1.5
@export_range(0.1, 1.0, 0.05) var forge_arrow_alpha_min: float = 0.55
@export_range(0.1, 4.0, 0.1) var forge_arrow_pulse_hz: float = 0.9

## Cinza da relíquia SEM dono.
## ver docs/notas/rendering__tower_badge_tuning.md#chip-neutral-color
@export var chip_neutral_color: Color = Color(0.78, 0.80, 0.86)
## Quanto o selo cresce no auge de uma captura em andamento (1.0 = não cresce).
@export var chip_capture_scale: float = 1.6
## O selo de EVOLUÍVEL na primeira torre está DESLIGADO (2026-09-05, pedido do…
## ver docs/notas/rendering__tower_badge_tuning.md#upgrade-hint-enabled
@export var upgrade_hint_enabled: bool = false

## ───────────────────── SELO DA ORDEM AGENDADA ───────────────────── true = ampulheta…
## ver docs/notas/rendering__tower_badge_tuning.md#schedule-compact
@export var schedule_compact: bool = true
## Onde o selo senta em relação ao CENTRO do footprint da ordem.
@export var schedule_offset: Vector2 = Vector2(0.0, -30.0)
@export var schedule_font_size: int = 11
## Altura da pílula; a largura sai da ampulheta + número.
@export var schedule_height: float = 17.0
@export var schedule_pad_x: float = 5.0
@export var schedule_gap: float = 3.0
## Tinta escura por cima do ouro (o inverso do resto do jogo, de propósito:
## uma ordem já paga e esperando é a única coisa no tabuleiro que o jogador
## não precisa mais decidir — ela lê como carimbo, não como aviso).
@export var schedule_ink: Color = Color(0.10, 0.06, 0.02)
## Pulso da versão PRONTA (turno seguinte a ordem sai): só ela pulsa, porque
## só ela tem novidade. A que ainda espera fica parada.
@export var schedule_ready_pulse_speed: float = 0.006
## Empurrão EXTRA do X de cancelar (scripts/ui/scheduled_order_cancel.gd) só nas
## ordens do NORTE — lá o carimbo fica ACIMA da torre e o X caía em cima da arte
## dela. Nas do sul o carimbo já está embaixo e não precisa de nada.
@export var schedule_cancel_north_drop: float = 16.0

## ─────────────────── BLOCO DO RITUAL (palavra + barra) ─────────────────── A palavra…
## ver docs/notas/rendering__tower_badge_tuning.md#ritual-word-gap
@export var ritual_word_gap: float = 3.0
## Y da barra (coordenada local do CastRing, que fica no centro do footprint da torre)…
## ver docs/notas/rendering__tower_badge_tuning.md#ritual-block-below-y
@export var ritual_block_below_y: float = 30.0
## SEMPRE do lado de baixo da torre, em vez de "do lado oposto ao herói" (2026-09-05…
## ver docs/notas/rendering__tower_badge_tuning.md#ritual-block-always-below
@export var ritual_block_always_below: bool = true

## ─────────────── ÍCONE DE ARQUÉTIPO NA PALAVRA DO RITUAL ─────────────── 2026-09-07…
## ver docs/notas/rendering__tower_badge_tuning.md#ritual-type-icon-size
@export var ritual_type_icon_size: float = 16.0
## Respiro vertical entre o ícone e o bloco palavra+barra.
@export var ritual_type_icon_gap: float = 2.0

## ─────────────── SELO DE ESTADO DO RITUAL (constrói / evolui) ───────────────…
## ver docs/notas/rendering__tower_badge_tuning.md#show-ritual-action-word
@export var show_ritual_action_word: bool = false
@export var ritual_state_icon_size: float = 13.0
## Respiro vertical entre o selo de estado e o ícone de arquétipo acima dele.
@export var ritual_state_icon_gap: float = 2.0
## O PAR "1 -> 2" na torre que está evoluindo (ver ritual_level_pair.gd), 2026-09-08.
## ver docs/notas/rendering__tower_badge_tuning.md#ritual-show-level-pair
@export var ritual_show_level_pair: bool = true
## Corpo dos dois números do par. Igual ao `level_font_size` da fileira do pé
## de propósito: é o MESMO dado, e dois tamanhos diferentes pro nível da mesma
## torre leem como duas coisas diferentes.
@export var ritual_level_font_size: int = 17
## Respiro entre cada número e a seta do meio.
@export var ritual_level_gap: float = 2.0
@export var ritual_state_evolve_icon: Texture2D = preload("res://ui/icones/botoes_ui/ritual_estado_evoluir.png")
## CONSTRUIR voltou a ter selo (2026-09-16): martelo na mesma paleta e mesma
## animação da seta de evoluir. Null = construir sem selo, como era antes.
@export var ritual_state_build_icon: Texture2D = preload("res://ui/icones/botoes_ui/ritual_estado_construir.png")
## ENVIAR TORRE (2026-09-17): bota com risco de velocidade, mesma paleta e
## animação da seta. É o aviso de que a torre vai sair andando pra lane.
@export var ritual_state_send_icon: Texture2D = preload("res://ui/icones/botoes_ui/ritual_estado_enviar.png")
## Balanço do selo: ele sobe e desce sozinho, num vai-e-vem senoidal.
## ver docs/notas/rendering__tower_badge_tuning.md#ritual-state-bob-amplitude
@export var ritual_state_bob_amplitude: float = 2.0
@export var ritual_state_bob_period: float = 0.9
## A seta da evolução cresce com o ritual e chega a 50% maior quando conclui.
@export_range(1.0, 2.0, 0.05) var ritual_upgrade_arrow_max_scale: float = 1.5
## Batidas da seta durante a evolução; o pisca de intensidade fica mais forte com o progresso.
## ver docs/notas/rendering__tower_badge_tuning.md#ritual-upgrade-arrow-pulse
@export_range(0.1, 6.0, 0.1) var ritual_upgrade_arrow_pulse_hz: float = 2.6
@export_range(0.0, 0.2, 0.01) var ritual_upgrade_arrow_pulse_scale: float = 0.08
@export_range(0.1, 1.0, 0.05) var ritual_upgrade_arrow_min_intensity: float = 0.45
## Valor I no pico do pisca; enviado direto como intensidade RGB (> 1.0).
@export_range(1.0, 8.0, 0.1) var ritual_upgrade_arrow_peak_intensity: float = 4.5
## Depois deste ponto, o pisca fica mais rápido, escuro no vale e forte no pico.
@export_range(0.5, 0.95, 0.01) var ritual_upgrade_arrow_late_threshold: float = 0.7
@export_range(0.1, 8.0, 0.1) var ritual_upgrade_arrow_late_pulse_hz: float = 4.2
@export_range(0.0, 1.0, 0.05) var ritual_upgrade_arrow_late_min_intensity: float = 0.12
## Força do clarão por cima da seta após o limite (também visível em LDR).
@export_range(0.0, 1.0, 0.05) var ritual_upgrade_arrow_late_flash_alpha: float = 0.9

## ─────────────────── A MOEDA DA VENDA (2026-09-14) ─────────────────── Sobre a torre
## que está sendo VENDIDA (e sobre a que FINGE estar, ver TowerSell) quica uma
## moeda. É o único aviso que o adversário tem de que aquela torre vai virar
## ouro — e a única chance dele de correr pra INTERROMPER.
## ver docs/notas/rendering__ritual_coin_glyph.md#tuning
@export var ritual_coin_icon: Texture2D = preload("res://ui/icones/moeda.png")
@export var ritual_coin_size: float = 18.0
## Respiro entre a barra do ritual e a moeda.
@export var ritual_coin_gap: float = 3.0
## O QUIQUE: altura do pulo, em px, e quanto tempo leva um pulo inteiro.
@export var ritual_coin_hop_height: float = 7.0
@export var ritual_coin_hop_period: float = 0.55
## A PULSAÇÃO: quanto a moeda cresce e encolhe, como fração do tamanho (0.2 =
## ela varia de 80% a 120%), e o período desse respiro.
@export var ritual_coin_pulse: float = 0.18
@export var ritual_coin_pulse_period: float = 0.9
## O NÚMERO ao lado da moeda: quanto o dono vai lucrar com a venda. Mesmo corpo
## dos números de nível da torre, pra ler como o mesmo tipo de informação.
@export var ritual_coin_font_size: int = 17
@export var ritual_coin_text_gap: float = 2.0
@export var ritual_coin_text_color: Color = Color("ffd46b")

## ─────────── O ÍCONE DE CAPTURA DA RELÍQUIA (2026-09-15) ───────────
## Embaixo da seta de posse, SÓ enquanto a captura roda (real ou blefe).
## ver docs/notas/rendering__capture_progress_glyph.md#tuning
@export var capture_glyph_enabled: bool = true
@export var capture_glyph_icon: Texture2D = preload("res://ui/icones/botoes_ui/acao_capturar.png")
@export var capture_glyph_size: float = 22.0
## Respiro entre a base da seta e o topo do ícone.
@export var capture_glyph_gap: float = 3.0
## A animação é a MESMA da seta de evoluir (ritual_upgrade_arrow_* e
## ritual_state_bob_*): cresce com a captura e pisca forte no fim.
