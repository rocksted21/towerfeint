extends Resource
## card_hand_tuning.gd — números da MÃO DE CARTAS (2026-09-28): tamanho, quanto
## cada carta aparece, salto, pulso, cores e textos. Instância em
## res://tuning/card_hand_tuning.tres. ver docs/notas/ui__card_hand__card_hand.md

## A mão existe? Desligada, voltam os botões de SKILL/ULTIMATE, o INTERROMPER na
## obra e o toque na torre que ataca/defende (tudo ficou dormente, nada apagado).
@export var enabled: bool = true

@export_group("Tamanho")
## Carta em pixels de arte; a tela mostra `pixel_scale` vezes isso. Carta INTEIRA,
## um toque usa (09-29: "o defender tem que ser dois cliques agora... simplificar").
## 60×52 = rascunho dele de 09-29 (2 cartas maiores por lado); 60 de largura é o
## mínimo pro ULTIMATE caber no pergaminho sem letra miúda.
@export var card_pixels: Vector2i = Vector2i(60, 52)
@export_range(1, 4, 1) var pixel_scale: int = 2
## Custo EMBAIXO da arte (carta alta do rascunho); false = custo do lado da arte
## (carta baixa, 60×38).
@export var cost_below_art: bool = true
## Vão de dedo entre uma carta e a de cima (09-29: "tá muito junto, vai ter misclick").
@export var gap: float = 10.0
@export var bottom_margin: float = 8.0
@export var side_margin: float = 2.0
## ATAQUE escolhido (esperando a torre): a carta anda este tanto pro campo.
@export var selected_nudge: float = 14.0
## Velocidade com que a carta corre pro lugar novo (maior = mais seca).
@export_range(1.0, 40.0, 0.5) var settle_speed: float = 14.0

@export_group("Lados")
## Cartas embaixo de cada NÚCLEO, de cima pra baixo: 2 por lado (rascunho 09-29).
## 10-03: SABOTAR entrou no lugar da DEFESA; a DEFESA virou carta de TORRE (ver `site_cards`).
@export var left_cards: PackedStringArray = PackedStringArray(["attack", "sabotage"])
@export var right_cards: PackedStringArray = PackedStringArray(["ultimate", "skill"])
## Na OBRA do rival: o ROMPER vira a BARRA no lugar da barra de vida (ver romper_bar.gd).
## DEFESA (10-03): aparece do lado da SUA torre atacada, só enquanto dá pra defender.
@export var site_cards: PackedStringArray = PackedStringArray(["interrupt", "defend"])

@export_group("ULT na barra de mana (10-03)")
## DORMENTE (ele mandou o ULT de volta pra coluna no mesmo dia). ["ultimate"] = o ULT vira um
## SELO no fim da barra de mana do quadro (tirar ele de `right_cards`). ver docs/notas/ui__card_hand__ult_seal.md
@export var plate_cards: PackedStringArray = PackedStringArray()
## Tamanho do selo em pixels de arte (× pixel_scale) e o vão até o quadro (px de tela).
@export var ult_seal_pixels: Vector2i = Vector2i(26, 18)
@export var ult_seal_gap: float = 4.0
## Empurrão fino do selo (px de tela). O ouro anda junto pra direita.
@export var ult_seal_nudge: Vector2 = Vector2.ZERO
@export var ult_seal_text: String = "ULT"
@export_range(16, 28, 1) var ult_seal_font: int = 17

@export_group("DEFESA na torre (10-03)")
## A carta DEFESA aparece do LADO da torre atacada (só com ataque vindo). Tocar na própria torre
## também defende. ver docs/notas/ui__card_hand__card_hand.md#defesa-na-torre
## Tamanho em pixels de arte; ZERO = a carta NORMAL da mão (10-03: "jogo pra cel tem que ser grande").
@export var defend_site_pixels: Vector2i = Vector2i.ZERO
## Vão entre a torre e a carta (px de tela) e o empurrão fino.
@export var defend_site_gap: float = 6.0
@export var defend_site_nudge: Vector2 = Vector2.ZERO
## true = do lado de FORA da torre (rumo à borda da tela, longe do meio); vira se não couber.
@export var defend_site_outward: bool = true

@export_group("+MANA / +OURO (10-01)")
## Cartas dos CANTOS DE CIMA (onde morava o ouro/mana), embaixo da engrenagem e do 2x.
## ver docs/notas/heroes__base__hero_home_task.md#cartas
@export var top_left_cards: PackedStringArray = PackedStringArray(["meditate"])
@export var top_right_cards: PackedStringArray = PackedStringArray(["mine"])
## Tamanho em pixels de arte (× pixel_scale): 50×38 = o vão do painel antigo (100×76).
@export var top_card_pixels: Vector2i = Vector2i(50, 38)
@export var meditate_name: String = "+MANA"
@export var meditate_color: Color = Color("2f6fd6")
@export var meditate_icon: String = "res://ui/icones/diversos/buff-skill-pixel-art-icons/PNG/Icon38.png"
## O que a carta promete, escrito no lugar do custo (o +N da mineração vem do tuning dela).
@export var meditate_note: String = "x2"
@export var mine_name: String = "+OURO"
@export var mine_color: Color = Color("c9962e")
@export var mine_icon: String = "res://ui/icones/moeda.png"
## RIVAL EXPOSTO (meditando preso, 10-02): o ATAQUE pulsa mais forte, mais rápido e BRILHA.
@export_range(1.0, 8.0, 0.25) var exposed_pulse_mult: float = 3.0
@export_range(1.0, 4.0, 0.25) var exposed_pulse_speed: float = 2.0
## Quanto a carta clareia no pico do brilho (0 = só o tamanho).
@export_range(0.0, 1.5, 0.05) var exposed_flash: float = 0.6

@export_group("ROMPER na obra")
## A barra em pixels de arte (× `pixel_scale`), centrada onde a barra de vida mora.
@export var site_bar_pixels: Vector2i = Vector2i(56, 19)
## Corpo do nome ROMPER dentro da barra (encolhe até 13 só se não couber).
@export_range(13, 24, 1) var site_bar_font: int = 16
## Empurrão fino da barra, em px de tela (0 = em cima da barra de vida).
@export var site_bar_nudge: Vector2 = Vector2.ZERO
## Tocar na própria obra também ROMPE (o mesmo toque da barra).
@export var site_bar_taps_obra: bool = true

@export_group("Vida")
## Acendeu (virou usável): salto desta altura. 0 desde 09-29 ("não é pra subir elas").
@export var jump_px: float = 0.0
@export_range(0.05, 1.5, 0.05, "suffix:s") var jump_seconds: float = 0.4
## Acesa: o brilho pulsa entre estes alfas, nesta frequência.
@export_range(0.0, 4.0, 0.05, "suffix:Hz") var pulse_hz: float = 1.1
@export_range(0.0, 1.0, 0.05) var glow_min: float = 0.35
@export_range(0.0, 1.0, 0.05) var glow_max: float = 0.95
## Acesa: a carta também respira de tamanho (0 = parada).
@export_range(0.0, 0.1, 0.005) var pulse_scale: float = 0.02
@export var glow_color: Color = Color("8fe0ff")
@export var glow_px: float = 10.0
## Apagada: a carta inteira escurece (nada de transparência, ver regra do alfa).
@export var dim_color: Color = Color(0.42, 0.4, 0.5, 1.0)
## Apagada CINZA (rascunho 09-29): moldura, pergaminho e arte cinzas, os pips de
## mana seguem acesos. false = o escurecido de `dim_color`.
@export var dim_grey: bool = true
@export var dim_tint: Color = Color("2e3237")
@export var dim_parchment: Color = Color("636260")
## A arte apagada vira cinza e é multiplicada por isto.
@export var dim_art: Color = Color(0.7, 0.7, 0.74, 1.0)

@export_group("Cores")
@export var attack_color: Color = Color("c4402f")
@export var defend_color: Color = Color("3f78c2")
@export var interrupt_color: Color = Color("9646c8")
@export var skill_color: Color = Color("ce7a2e")
@export var ultimate_color: Color = Color("e3b341")
## SABOTAGEM (10-03): roxo do raio (o do ROMPER, que está dormindo).
@export var sabotage_color: Color = Color("8a4fd0")
@export var parchment: Color = Color("e8dbbc")
@export var parchment_text_box: Color = Color("ded0b0")
@export var ink: Color = Color("1b1422")
@export var mana_gem: Color = Color("3e78ff")
@export var ult_gem: Color = Color("f0be46")
## ULT GRÁTIS do nv4 (10-01): a palavra no lugar dos pips (verde da paleta = estado bom).
@export var ultimate_free_color: Color = Color("afe3a0")
## Cantos sobre as torres que a carta escolhida pode atingir.
@export var target_color: Color = Color(1.0, 0.45, 0.35, 0.95)

@export_group("Trilha de setas")
## ATAQUE escolhido: setinhas correm em arco da carta até cada torre marcada
## (09-29, jeito Slay the Spire). Desligada = só os cantos.
@export var trail_enabled: bool = true
## Distância entre uma setinha e a próxima, e o tamanho de cada uma (px de tela).
@export_range(8.0, 80.0, 1.0) var trail_spacing: float = 26.0
@export_range(4.0, 32.0, 1.0) var trail_size: float = 12.0
## A seta grande da ponta, encostada na torre.
@export_range(8.0, 48.0, 1.0) var trail_head_size: float = 22.0
## Velocidade com que as setinhas andam rumo à torre.
@export_range(0.0, 300.0, 5.0, "suffix:px/s") var trail_speed: float = 70.0
## Altura do arco (fração da distância; 0 = reta).
@export_range(0.0, 0.8, 0.05) var trail_arch: float = 0.25
## Contorno escuro das setinhas (lê em cima da grama e da lane).
@export var trail_outline: Color = Color(0.1, 0.06, 0.1, 0.85)

@export_group("Escolha manual de lane")
## Tocar a carta acende as DUAS lanes; UM toque na lane solta o golpe nela (09-29).
## false = solta na hora, na lane com mais inimigos. ver docs/notas/ui__card_hand__card_lane_pick.md
@export var lane_pick_enabled: bool = true
## Só a SKILL tem seleção dormente; o ULT continua pedindo a lane.
@export var skill_lane_pick_enabled: bool = false
## Cor das lanes, dos cantos, das setas e da borda do pino (a da carta do ULTIMATE).
@export var lane_pick_color: Color = Color("f0be46")
## Tinta da lane: as duas respiram IGUAIS entre estes alfas (é pergunta, não aviso).
@export_range(0.0, 1.0, 0.02) var lane_pick_fill_min: float = 0.14
@export_range(0.0, 1.0, 0.02) var lane_pick_fill_max: float = 0.3
## Mouse em cima (PC): a lane apontada ganha isto a mais de tinta.
@export_range(0.0, 0.6, 0.02) var lane_pick_hover_gain: float = 0.16
## Escurece o resto da tela enquanto escolhe (0 = sem véu).
@export_range(0.0, 0.9, 0.05) var lane_pick_veil: float = 0.35
## Os cantos de cada lane encolhem este tanto (px) pra norte e sul lerem como duas.
@export_range(0.0, 16.0, 1.0) var lane_pick_inset: float = 4.0
## PINO com o rosto do herói onde ele pousa. Tamanho em células.
@export var lane_pick_pin: bool = true
@export_range(0.5, 3.0, 0.1, "suffix:células") var lane_pick_pin_cells: float = 1.2
## Pulinho do pino (px de tela) e quantos pulinhos por segundo.
@export_range(0.0, 24.0, 1.0) var lane_pick_pin_bob: float = 6.0
@export_range(0.0, 4.0, 0.1, "suffix:Hz") var lane_pick_pin_hz: float = 1.6
## Setas da carta até cada pino (as do ATAQUE; números no grupo "Trilha de setas").
@export var lane_pick_trail: bool = true
## Perdão do toque pra FORA de cada lane (a zona de torre vizinha), em células.
@export_range(0.0, 2.0, 0.25, "suffix:células") var lane_pick_hit_margin: float = 1.0

@export_group("Textos")
@export_range(16, 28, 1) var name_size: int = 16
@export_range(16, 28, 1) var desc_size: int = 17
@export_range(16, 48, 1) var count_size: int = 32
## Depois do número da recarga da skill ("26s" no rascunho).
@export var count_suffix: String = "s"
@export var attack_name: String = "ATAQUE"
@export var attack_desc: String = "Herói bate na torre"
@export var defend_name: String = "DEFESA"
@export var defend_desc: String = "Escudo na torre"
@export var sabotage_name: String = "SABOTAR"
@export var interrupt_name: String = "ROMPER"
@export var interrupt_desc: String = "Cancela a obra"
## Nome da carta quando o do golpe não cabe (GIRO DE GUERRA).
@export var ultimate_name: String = "ULTIMATE"
@export var ultimate_desc: String = "Desce na lane"
## ULT GRÁTIS do nv4 (10-01): escrito na carta no lugar dos pips de mana.
@export var ultimate_free_text: String = "GRÁTIS"
## Nome e texto da skill de cada herói (chave = id da skill em hero_skills.gd).
@export var skill_names: Dictionary = {"drum": "TAMBOR", "charm": "ENCANTO", "call": "CHAMADO", "fuse": "FUSÃO", "martyr": "MÁRTIR", "bark": "CASCA", "royal": "ESCUDO"}
@export var skill_descs: Dictionary = {"drum": "Tropas correm mais", "charm": "Rouba tropa inimiga", "call": "Torre solta leva extra", "fuse": "Junta 2 tropas", "martyr": "Aliada levanta 1x", "bark": "20% escudo + espinhos", "royal": "Aliada ganha escudo"}
