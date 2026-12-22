extends Resource
class_name FirstMatchCoachTuning
## first_match_coach_tuning.gd — os números da GUIA DA PRIMEIRA PARTIDA (ver
## scripts/ui/first_match/first_match_coach.gd). Só o BEAT 2 por enquanto: a
## placa "ERGA SUA TORRE" no halo da zona de construção.
## ver docs/notas/ui__first_match__first_match_coach_tuning.md#cabecalho

## Liga/desliga a guia inteira. Desligado, o botão da tela de herói ainda entra
## na partida — só não acende nenhuma dica.
@export var enabled: bool = true

@export_group("Placa: construir torre (beat 2)")
## Título na fonte do jogo (Press Start 2P). Curto de propósito — REGRA ZERO:
## não coube grande, resume a frase, nunca encolhe a fonte.
@export var call_headline: String = ""
## Linha de apoio, logo abaixo do título. "" esconde a segunda linha.
## Encurtada 2026-09-17 (relato do usuário: "TA MTO GRANDE") — a placa tinha
## título + 4 linhas (corpo, dica, regra de lane, pagamento); ficou só a
## instrução crua, igual ao que o próprio usuário leu na tela.
## ver docs/notas/ui__first_match__first_match_coach_tuning.md#call-body
## 2026-09-23: torre só nasce pela dock (dock = verbo, barra do meio sela).
@export var call_body: String = "toque na torre da dock"
## Relação entre a posição da torre e a lane que ela alimenta. A linha aparece
## antes do jogador escolher a célula, junto da instrução principal.
@export var call_hint: String = "e depois em CONSTRUIR"
## Regra de combate que evita a leitura errada de que as duas lanes se cruzam.
## "" desde 2026-09-17 — REGRA ZERO, a placa não cabia mais com esta linha.
@export var call_lane_rule: String = ""
## 3ª linha: texto + a moeda de ouro logo depois (a MESMA moeda que aparece
## antes do custo das torres, pra associar). "" esconde a linha e a moeda.
## "" desde 2026-09-17 — o preço já aparece no próprio botão da torre.
@export var call_note: String = ""
## Corpo do título e da linha de apoio, em pixels de TELA (a placa é desenhada
## numa CanvasLayer, não no mundo — não sofre o zoom da câmera).
@export_range(18, 44, 1) var call_headline_size: int = 26
@export_range(16, 32, 1) var call_body_size: int = 18

@export_subgroup("Halo e moldura")
## Camadas do halo concêntrico atrás do texto (mesmo truque do grid azul: pilha
## translúcida, sem shader). 0 = sem halo.
@export_range(0, 8, 1) var call_halo_layers: int = 4
## Passo em pixels entre uma camada do halo e a de dentro.
@export_range(2.0, 24.0, 1.0) var call_halo_step: float = 9.0
## Alfa da camada mais interna do halo (as de fora caem por depth²).
@export_range(0.0, 1.0, 0.02) var call_halo_alpha: float = 0.22
## Preenchimento chapado do miolo, pra separar a placa do fundo.
@export_range(0.0, 1.0, 0.02) var call_fill_alpha: float = 0.16
## Espessura da moldura da placa.
@export_range(0.0, 6.0, 0.5) var call_border_px: float = 2.0
## Folga entre a borda da moldura e o bloco de texto.
@export_range(4.0, 40.0, 1.0) var call_padding: float = 16.0
## Espaço vertical entre o título e a linha de apoio.
@export_range(0.0, 24.0, 1.0) var call_line_gap: float = 6.0
## Grossura do contorno preto do texto (o passe `ring` de NameplateText) — a
## Press Start 2P é fina e some no fundo sem isso.
@export_range(0.0, 5.0, 0.5) var call_text_ring: float = 2.0

@export_subgroup("Cantos em L")
## Comprimento dos "L" de canto no vale e no pico da respiração.
@export_range(4.0, 40.0, 1.0) var call_corner_min: float = 12.0
@export_range(4.0, 60.0, 1.0) var call_corner_max: float = 20.0
@export_range(1.0, 6.0, 0.5) var call_corner_width: float = 3.0

@export_subgroup("Ritmo")
## Frequência da respiração (Hz) — alfa e cantos pulsam nela. RELÓGIO DE
## PAREDE: a fase de decisão congela Engine.time_scale.
@export_range(0.1, 2.0, 0.05) var call_pulse_hz: float = 0.55
## Quanto a respiração TIRA do alfa no vale (0 = sem pulso, 0.4 = some 40%).
@export_range(0.0, 0.8, 0.02) var call_pulse_depth: float = 0.28
## Quanto a placa leva pra aparecer quando a janela de decisão abre.
@export_range(0.0, 1.5, 0.05) var call_fade_in: float = 0.30
## E pra sumir quando a fase de combate volta (mais rápido que a entrada).
@export_range(0.0, 1.5, 0.05) var call_fade_out: float = 0.18

@export_subgroup("Contador regressivo (preparação)")
## Mostra os segundos que faltam na preparação numa caixinha à DIREITA da
## placa. Só na fase "prep" do Turno Zero.
@export var call_timer_enabled: bool = true
@export_range(16, 48, 1) var call_timer_size: int = 30
## Espaço entre a borda direita da placa e a caixinha do contador.
@export_range(0.0, 60.0, 1.0) var call_timer_gap: float = 14.0
## Abaixo de quantos segundos o número vira âmbar de aviso.
@export_range(0.0, 15.0, 1.0) var call_timer_warn_at: float = 5.0

@export_group("Aula do ouro (1ª compra de torre)")
@export var lesson_enabled: bool = true
## Quanto tempo a aula segura o foco (escurecido + legenda). Não congela o
## mundo — o caça-níquel do ouro gira por baixo.
@export_range(1.0, 6.0, 0.5) var lesson_seconds: float = 3.0
## Quão escuro fica o resto da tela no auge.
@export_range(0.0, 0.95, 0.05) var lesson_dim_alpha: float = 0.74
## Empurrão vertical em pixels de tela a partir da âncora do herói até o centro
## do recorte da plaquinha (o ouro fica abaixo dos pés).
@export_range(-60.0, 160.0, 4.0) var lesson_plate_offset_y: float = 58.0
## Tamanho do recorte claro em volta da plaquinha.
@export_range(60.0, 420.0, 4.0) var lesson_hole_w: float = 230.0
@export_range(30.0, 220.0, 4.0) var lesson_hole_h: float = 84.0
## Legenda logo acima do recorte. "" esconde.
@export var lesson_caption: String = "SEU OURO"
@export_range(16, 40, 1) var lesson_caption_size: int = 24
## SOM enquanto o número do ouro CAI na aula — o tilintar de moeda saindo.
## Evento em AudioManager/UI (MoedaPerda = o rolo pra baixo de sempre).
## "" desliga.
@export var gold_sfx_event: String = "MoedaPerda"
## Ajuste aplicado só ao tilintar da aula, sem baixar o mesmo evento no resto do jogo.
@export_range(-30.0, 0.0, 1.0) var gold_sfx_volume_offset_db: float = -10.0
## De quanto em quanto re-toca ENQUANTO o número ainda está caindo. O evento já
## é um rolo de ~1s; ~0.4 dá tilintar contínuo sem eco demais.
@export_range(0.1, 2.0, 0.05) var gold_sfx_interval: float = 0.4

@export_group("Placa: construir torre (beat 2)")

@export_subgroup("Posição")
## Placa no MEIO DA TELA (09-29: herói foi pro vão do topo e levava a placa junto).
## false = âncora na cabeça do herói. ver docs/notas/ui__first_match__build_call_plaque.md#meio-da-tela
@export var call_screen_center: bool = true
## Empurrão vertical em pixels de tela a partir da CABEÇA DO HERÓI local (a
## âncora da placa). Negativo sobe — a placa mora acima da cabeça pra as duas
## zonas de construção ficarem livres.
@export_range(-240.0, 60.0, 2.0) var call_screen_nudge_y: float = -104.0
## Margem até a borda ESQUERDA da tela (pro time azul) — grande o bastante pra
## a placa não subir em cima do dock lateral.
@export_range(0.0, 260.0, 4.0) var call_edge_margin_left: float = 140.0
## Margem até a borda DIREITA (pro time vermelho, no cliente).
@export_range(0.0, 260.0, 4.0) var call_edge_margin_right: float = 140.0
## Margem até o topo da tela.
@export_range(0.0, 120.0, 2.0) var call_edge_margin_top: float = 40.0
## VÉU ESCURO atrás da placa (2026-09-13): quanto a tela escurece enquanto a
## aula está na frente, pra o texto ser a única coisa em foco. 0 desliga.
@export_range(0.0, 0.85, 0.05) var call_dim_alpha: float = 0.78
## Folga (px) em volta do recorte POUPADO pelo véu (o alvo da setona, o botão
## do dock) — o escuro para antes de encostar na peça.
@export_range(0.0, 80.0, 2.0) var dim_hole_pad: float = 18.0
## Folga EXTRA (px) entre o texto quebrado e a borda da tela, além das margens
## de borda — é o que garante que a frase longa nunca saia do celular.
@export_range(0.0, 120.0, 4.0) var call_wrap_slack: float = 16.0
## Quando o menu de torre abre, a placa desliza este tanto (px) pro lado OPOSTO
## da zona clicada — pra CIMA se foi na zona sul, pra BAIXO se foi na norte.
## É o ÚNICO knob desse desvio: mudar aqui move os dois sentidos junto.
@export_range(0.0, 320.0, 4.0) var call_menu_dodge: float = 110.0

@export_group("Aula da fase de combate")
## Liga a aula inteira do combate (as 3 etapas abaixo). Ela abre no PRIMEIRO
## combate, logo que a preparação acaba.
@export var combat_enabled: bool = true

@export_subgroup("Etapa 1: pra que serve a tropa (mundo parado)")
## Quanto tempo o mundo fica PARADO nesta etapa (ver
## first_match_coach.holding_time — o mesmo tipo de pausa do turno zero, nada
## de Engine.time_scale cru). 10s: é a lição mais importante do jogo e ainda
## roda o filminho em laço.
@export_range(2.0, 20.0, 0.5) var combat_spawn_seconds: float = 10.0
## Espera este tanto depois da preparação antes de abrir a cena (pedido do
## usuário: ela nascia por cima do menu da torre / da mira e virava "muitas
## janelas uma em cima da outra"). O relógio só começa com a tela limpa.
@export_range(0.0, 6.0, 0.25) var combat_spawn_delay: float = 1.5
## 2026-09-09: esta placa virou a PRIMEIRA de todas (antes do ERGA SUA TORRE),
## ainda na preparação — então "FASE DE COMBATE" mentia. Agora é o objetivo cru.
@export var combat_spawn_headline: String = "COMO VENCER"
## As linhas de apoio, de cima pra baixo. É AQUI que o jogo diz pra que serve
## uma tropa — sem isso o novato acha que torre é o jogo inteiro.
@export var combat_spawn_lines: PackedStringArray = PackedStringArray([
	"cada torre gera uma tropa",
	"ela marcha no núcleo inimigo",
	"derrube o núcleo e vença",
])
## Altura da placa nesta etapa, em fração da tela (o filminho fica abaixo).
@export_range(0.05, 0.9, 0.01) var combat_spawn_plaque_y: float = 0.26

@export_subgroup("Etapa 2: olhe o oponente")
@export_range(1.0, 12.0, 0.5) var combat_watch_seconds: float = 5.5
## 2026-09-25: fases viraram NOITE (decisão/ritual) e DIA (combate) no texto.
@export var combat_watch_headline: String = "DIA"
@export var combat_watch_lines: PackedStringArray = PackedStringArray([
	"torres levam 1 turno",
	"pra ficarem prontas",
])
## Altura da placa nesta etapa. 0.5 = MEIO DO MAPA (pedido do usuário: no topo
## ficava ruim).
@export_range(0.05, 0.9, 0.01) var combat_watch_plaque_y: float = 0.5

@export_subgroup("Etapa 3: a renda (na CONSTRUÇÃO da virada seguinte)")
## A placa do ouro não é do combate: ela abre na FASE DE CONSTRUÇÃO do turno
## seguinte, que é onde a renda entra e é gasta (pedido do usuário 2026-09-09).
@export_range(1.0, 12.0, 0.5) var combat_gold_seconds: float = 5.0
@export var combat_gold_headline: String = "TODO TURNO"
## REGRA DE OURO do projeto: o mínimo de texto possível (jogo de celular,
## ninguém lê). `{n}` vira o número VIVO da renda (game.TURN_INCOME). A MOEDA
## DOURADA (ui/icones/moeda.png) é desenhada automática no fim da última linha
## das etapas de ouro (gold/evolve) — a palavra "Gold"/"ouro" saiu de
## todo texto do tutorial (pedido do usuário 2026-09-09: "mais intuitivo").
@export var combat_gold_lines: PackedStringArray = PackedStringArray([
	"+{n}",
])
@export_range(0.05, 0.9, 0.01) var combat_gold_plaque_y: float = 0.5

@export_subgroup("Etapa 4: evoluir (mesma virada do ouro, OBRIGATÓRIA)")
## Logo depois da placa do ouro, na MESMA fase de construção: o dinheiro que
## acabou de entrar é o que paga o próximo nível da torre. OBRIGATÓRIA: não tem
## cronômetro, só sai quando a ordem de evoluir for selada.
@export var evolve_enabled: bool = true
@export var evolve_headline: String = "EVOLUIR"
## `{n}` vira o custo REAL de subir a primeira torre do jogador (lido de
## tower_system._tower_upgrade_cost, nunca escrito aqui).
@export var evolve_lines: PackedStringArray = PackedStringArray([
	"Torre e Tropas melhores",
	"Toque nela e evolua",
	"{n}",
])
@export_range(0.05, 0.9, 0.01) var evolve_plaque_y: float = 0.5
## Tamanho da marca em cima da torre, em células.
@export_range(0.5, 6.0, 0.25) var evolve_mark_cells: float = 2.0
## Extensão EXTRA da marca para cima, em pixels de tela. A parte inferior fica
## no mesmo lugar para o quadrado não descer junto com o aumento.
@export_range(0.0, 64.0, 1.0) var evolve_mark_top_extension_screen_px: float = 16.0

@export_subgroup("Etapa 5a: SUA CARGA (mundo parado, holofote na sua plaquinha)")
## 2026-09-25 (pedido do usuário: o core passava batido). Antes do botão, o
## mundo para e a SUA plaquinha acende: a régua vermelha debaixo do ouro é a
## carga. Liga/desliga também a etapa CARGA DELE (5b). Sem carga na hora, a
## guia dá uma (partida guiada é solo).
@export var charge_lesson_enabled: bool = true
@export_range(2.0, 15.0, 0.5) var charge_mine_seconds: float = 10.0
@export var charge_mine_headline: String = "SUA CARGA"
@export var charge_mine_lines: PackedStringArray = PackedStringArray([
	"5 Cargas = 1 Interromper",
	"+1 Carga por turno",
])
@export_range(0.05, 0.9, 0.01) var charge_mine_plaque_y: float = 0.38
## TEATRO da régua no SUA CARGA: segundos por carga acesa e pausa com ela cheia.
@export_range(0.2, 2.0, 0.05) var charge_demo_step_seconds: float = 0.7
@export_range(0.0, 4.0, 0.1) var charge_demo_hold_seconds: float = 1.6
## Folga (px de mundo) do recorte em volta da plaquinha nas etapas de carga.
@export_range(0.0, 40.0, 1.0) var plate_mark_pad: float = 4.0

@export_subgroup("Etapa 5: interromper (OBRIGATÓRIA)")
## PARTE 2 da aula do combate: espera o oponente estar LANÇANDO, para o mundo,
## aponta o ritual dele E o botão INTERROMPER, e só sai quando o jogador
## interromper de verdade. É ela que libera o MENTIR (ver feint_suppressed).
@export var interrupt_enabled: bool = true
@export var interrupt_headline: String = "INTERROMPER"
@export var interrupt_lines: PackedStringArray = PackedStringArray([
	"Cancele a torre dele!",
])
@export_range(0.05, 0.9, 0.01) var interrupt_plaque_y: float = 0.5
## Tamanho da marca em cima do ritual do oponente, em células.
@export_range(0.5, 6.0, 0.25) var interrupt_mark_cells: float = 2.5

@export_subgroup("Etapa 6: CARGA DELE (mundo parado, holofote na plaquinha dele)")
## Na noite do MENTIR, antes do cartão: a plaquinha DELE acende. A guia deixa
## ele com UMA carga, pra a mordida zerar a régua na frente do jogador.
@export_range(2.0, 15.0, 0.5) var charge_foe_seconds: float = 9.0
@export var charge_foe_headline: String = "CARGA DELE"
@export var charge_foe_lines: PackedStringArray = PackedStringArray([
	"Cheia? Ele pode te cancelar",
])
@export_range(0.05, 0.9, 0.01) var charge_foe_plaque_y: float = 0.38

@export_subgroup("Etapa 7: mentir (OBRIGATÓRIA)")
## PARTE 3: agora que ele sabe que dá pra cancelar, o blefe faz sentido.
@export var feint_enabled: bool = true
@export var feint_headline: String = "MENTIR"
@export var feint_lines: PackedStringArray = PackedStringArray([
	"Finja uma torre",
	"Ele cancela? Perde a carga",
])
@export_range(0.05, 0.9, 0.01) var feint_plaque_y: float = 0.5
## PRÊMIO no turno do MENTIR: a lição da AÇÃO AGENDADA deixa o novato sem ouro,
## e a torre inicial fica a 20 de propósito (senão a conta da agenda quebra) —
## então a guia solta um trocado pra o blefe caber no cofre. Ver
## FirstMatchCoach._grant_stage_gold (partida guiada é solo, mexer no cofre é ok).
@export_range(0, 60, 1) var feint_grant: int = 5

@export_subgroup("Etapa 8: ele caiu (fecha a aula)")
## Desfecho da mentira (2026-09-23): a mordida não atordoa mais — a obra fecha
## na hora e no turno seguinte a torre solta tropa em dobro. Na partida do
## novato a IA é obrigada a morder (ver FirstMatchCoach.force_ai_interrupt).
## A mensagem fica até o próximo turno e é o ÚLTIMO cartão da aula.
@export var feint_bitten_headline: String = "ELE CAIU!"
## 2026-09-25: entra quando a cena do golpe acaba, PARA o mundo e acende a
## plaquinha dele (a régua zerada).
@export var feint_bitten_lines: PackedStringArray = PackedStringArray([
	"Carga dele: ZERO",
	"Torre pronta + tropa x2",
])
@export_range(0.05, 0.9, 0.01) var feint_bitten_plaque_y: float = 0.38
## O +30 do prêmio ajuda a pagar a próxima torre depois que ele cai.
@export_range(0, 90, 1) var feint_bitten_grant: int = 30
## Legado da versão que ensinava a ELITE; mantido no tuning por compatibilidade.
@export var feint_bitten_slots: PackedStringArray = PackedStringArray([
	"melee_especial",
])
## Quantas viradas a guia espera pela mordida antes de desistir em silêncio.
@export_range(1, 8, 1) var bite_wait_beats: int = 3
## Quanto o cartão ELE CAIU segura o mundo (depois da cena do golpe).
@export_range(2.0, 12.0, 0.5) var feint_bitten_seconds: float = 6.0

@export_subgroup("Etapa 8b: LEIA A PLAQUINHA (a regra do core)")
## Logo depois do ELE CAIU, antes do FINALE: a regra que o jogador leva pra
## partida. Mundo parado, holofote na plaquinha dele.
@export_range(2.0, 15.0, 0.5) var read_plate_seconds: float = 7.0
@export var read_plate_headline: String = "LEIA A PLAQUINHA DELE"
@export var read_plate_lines: PackedStringArray = PackedStringArray([
	"Cheia: MINTA",
	"Vazia: CONSTRUA",
])
@export_range(0.05, 0.9, 0.01) var read_plate_plaque_y: float = 0.38

@export_subgroup("Etapa 9: FINALE — o último cartão")
## Virada seguinte ao ELE CAIU (ou quando a IA não mordeu a tempo): manda
## vencer — vencer o tutorial abre um herói novo (TUTORIAL_GATE).
@export var finale_headline: String = "AGORA VENÇA"
## REGRA DE OURO: a linha antiga ("Aproveite e suba uma torre sem ser
## interrompido por ele!") não cabia na placa e saía CORTADA na direita —
## conferido na bancada tools/CoachShot.tscn, etapa=finale (2026-09-12).
@export var finale_lines: PackedStringArray = PackedStringArray([
	"e libere um novo herói",
])
@export_range(2.0, 12.0, 0.5) var finale_seconds: float = 6.0
@export_range(0.05, 0.9, 0.01) var finale_plaque_y: float = 0.42
## PRÊMIO final por concluir o tutorial (entra ao abrir o cartão).
@export_range(0, 90, 1) var finale_prize: int = 15

@export_subgroup("Trava dos botões")
## A guia trava o dock nas etapas obrigatórias e na preparação (ver
## scripts/ui/first_match/coach_gate.gd). Desligado, tudo fica clicável.
@export var gate_enabled: bool = true
## A ÚNICA torre oferecida na PREPARAÇÃO do modo novato (2026-09-09, pedido do
## usuário: "deixa apenas a torre melee base — senão vai cagar a lição da ação
## agendada"). Preço normal do economy_tuning.tres; com a base a 20 e o upgrade
## a 30 a conta não fecha na hora e a ordem tem que ser AGENDADA.
## TORRE INICIAL de cada lado no tutorial ("" = nenhuma). 2026-09-26.
@export var starter_slot: String = "melee_base"
@export var prep_slots: PackedStringArray = PackedStringArray([
	"melee_base",
])
## VÁLVULA DE SEGURANÇA das etapas obrigatórias: se a ação não puder mais ser
## feita (sem ouro, sem carga, o oponente parou de lançar), a etapa desiste
## depois deste tempo em vez de travar a partida.
@export_range(10.0, 120.0, 5.0) var mandatory_timeout: float = 45.0
## Na aula online, o novato tem 20s para erguer a primeira torre. Se não fizer
## nada, a partida termina e o veterano vence; não deixamos a aula avançar.
@export_range(10.0, 60.0, 1.0) var first_tower_timeout: float = 20.0
## ONDE o quadrado amarelo do prazo aparece, em fração da altura da tela
## (0 = topo, 1 = base). Saiu do CENTRO em 2026-09-12 — lá ele caía em cima das
## placas de texto da própria guia (relato do usuário). 2026-09-23: tinha
## voltado pro 0.50 e cobria o RITUAL DE TORRE — subiu pro terço de cima.
@export_range(0.05, 0.95, 0.01) var clock_y: float = 0.22

@export_subgroup("Anel do botão")
## O anel que pulsa em volta do botão que a etapa manda apertar (INTERROMPER e
## MENTIR). 2026-09-09: reforçado — "É PRA ELE VER" (pedido do usuário).
@export_range(0, 8, 1) var button_ring_count: int = 5
@export_range(0.0, 1.0, 0.02) var button_ring_alpha: float = 1.0
@export_range(1.0, 14.0, 0.5) var button_ring_width: float = 6.0
@export_range(4.0, 160.0, 2.0) var button_ring_spread: float = 52.0
## Folga do anel colado na moldura do botão.
@export_range(-10.0, 20.0, 1.0) var button_ring_inset: float = 4.0
## LAVAGEM DOURADA por dentro do botão, pulsando no mesmo compasso — é o que faz
## o botão "acender" e não só ganhar um anel. 0 = só o anel.
@export_range(0.0, 0.8, 0.02) var button_ring_flash: float = 0.34
## Batidas por segundo do pulso do anel do botão (o do núcleo tem o próprio).
@export_range(0.3, 4.0, 0.05) var button_ring_hz: float = 1.15

@export_subgroup("Placa")
@export_range(18, 44, 1) var combat_headline_size: int = 26
@export_range(16, 32, 1) var combat_body_size: int = 18
## Mostra o cronômetro regressivo da etapa numa caixinha à direita da placa (o
## mesmo da preparação).
@export var combat_timer_enabled: bool = true
## Abaixo de quantos segundos o número vira âmbar. Menor que o da preparação:
## as etapas são curtas e o âmbar valia a etapa inteira.
@export_range(0.0, 10.0, 0.5) var combat_timer_warn_at: float = 3.0

@export_subgroup("Setona do núcleo inimigo")
## Batidas por segundo do pulso (anéis + vaivém da seta).
@export_range(0.2, 3.0, 0.05) var core_pulse_hz: float = 0.9
## Anéis saindo da moldura do núcleo. 0 = só a seta.
@export_range(0, 6, 1) var core_ring_count: int = 3
@export_range(0.0, 1.0, 0.02) var core_ring_alpha: float = 0.85
@export_range(1.0, 10.0, 0.5) var core_ring_width: float = 4.0
## Quanto o anel abre pra fora até sumir.
@export_range(4.0, 160.0, 2.0) var core_ring_spread: float = 36.0
## Folga entre a ponta da seta e a borda do núcleo, no ponto mais perto.
@export_range(0.0, 200.0, 4.0) var core_arrow_gap: float = 14.0
## Vaivém da seta no pulso.
@export_range(0.0, 160.0, 4.0) var core_arrow_travel: float = 20.0
## Tamanho da cabeça da seta.
@export_range(20.0, 200.0, 4.0) var core_arrow_length: float = 40.0
@export_range(20.0, 220.0, 4.0) var core_arrow_height: float = 46.0
## Comprimento do cabo atrás da cabeça.
@export_range(0.0, 200.0, 4.0) var core_arrow_tail: float = 34.0

@export_group("Aviso do 2x (etapa watch)")
## Caixa à esquerda do botão de velocidade no 1º combate, depois da placa
## "olhe o oponente". Sem véu, sem parar o mundo; some quando a aula do ouro
## entra. 2026-09-24, pedido do usuário. Visual = aviso do INTERROMPER travado.
## 2026-09-25: saiu "RIVAL TEM QUE ACEITAR" (pedido do usuário).
@export_multiline var speed_hint_text: String = "TÁ DEVAGAR?\nACELERE AQUI!"
@export var speed_hint_color: Color = Color(1.0, 0.9, 0.35)
## Espera depois que a placa "olhe o oponente" some, pra não ler duas juntas.
@export_range(0.0, 10.0, 0.5) var speed_hint_delay: float = 2.0

@export_subgroup("Setinha das caixas de dica")
## SETINHA que sai da caixa e bate no alvo (o raio do 2x, a plaquinha dele, o
## INTERROMPER) — 2026-09-25, pedido do usuário. Comprimento em px de tela; é
## também o vão extra entre a caixa e o alvo.
@export_range(0.0, 120.0, 2.0) var hint_arrow_length: float = 46.0
## Altura da cabeça da seta (o cabo é um terço disso).
@export_range(8.0, 80.0, 2.0) var hint_arrow_height: float = 30.0
## Vaivém em direção ao alvo, px, e o compasso (Hz). Relógio de parede.
@export_range(0.0, 30.0, 1.0) var hint_arrow_bob: float = 8.0
@export_range(0.2, 4.0, 0.05) var hint_arrow_hz: float = 1.6
@export_group("")

@export_group("Aviso da torre neutra (virada depois da aula)")
## Caixa em cima da torre neutra no combate da virada seguinte ao fim da aula.
## Sem véu, sem parar o mundo; entra e sai só em alpha. 2026-09-24, pedido do usuário.
@export_multiline var neutral_tower_hint_text: String = "TORRE NEUTRA: CAPTURE!\nSOBE DE NÍVEL SOZINHA\n+1 NÍVEL NUMA TROPA SUA"
@export var neutral_tower_hint_color: Color = Color(0.95, 0.95, 0.95)
## Quanto a caixa sobe acima do centro da célula da torre, em pixel de tela.
@export_range(0.0, 300.0, 2.0) var neutral_tower_hint_lift: float = 70.0
## No COMBATE: espera, tempo de pé e entrada/saída em alpha (segundos).
@export_range(0.0, 10.0, 0.5) var neutral_tower_hint_delay: float = 2.0
@export_range(1.0, 20.0, 0.5) var neutral_tower_hint_hold: float = 6.0
@export_range(0.1, 3.0, 0.05) var neutral_tower_hint_fade_in: float = 0.8
@export_range(0.1, 3.0, 0.05) var neutral_tower_hint_fade_out: float = 1.0
@export_group("")

@export_group("Depois da aula (dicas sem parar o tempo)")
## 2026-09-25, pedido do usuário: acabada a aula, a partida do tutorial segue
## LEMBRANDO do core — caixa na plaquinha dele toda noite e no INTERROMPER
## quando ele está erguendo. Só no tutorial (first_match_coached).
@export var post_hints_enabled: bool = true
@export_multiline var foe_charge_hint_text: String = "CUIDADO!\nELE PODE\nTE INTERROMPER"
@export var foe_charge_hint_color: Color = Color(1.0, 0.5, 0.45)
@export_multiline var foe_empty_hint_text: String = "SEM CARGA!\nNINGUÉM TE CANCELA"
@export var foe_empty_hint_color: Color = Color(0.55, 1.0, 0.6)
@export_multiline var interrupt_now_hint_text: String = "ELE ESTÁ ERGUENDO!\nINTERROMPA!"
@export var interrupt_now_hint_color: Color = Color(1.0, 0.9, 0.35)
## IA DIDÁTICA (só no tutorial, depois da aula): com carga na mão ela SEMPRE
## morde a mentira do jogador. E ela nunca blefa no tutorial inteiro — o
## INTERROMPER do jogador sempre acerta obra de verdade.
@export var post_lesson_bite: bool = true
@export_group("")

@export_group("Ultimate no tutorial")
## ULTIMATE do jogador apagado até o COMBATE desta virada; nela, caixa ao lado
## do botão. 2026-09-24, pedido do usuário. Entrada/saída = aviso da neutra.
@export_range(1, 20, 1) var ultimate_unlock_beat: int = 8
@export_multiline var ultimate_unlock_text: String = "ULTIMATE ÚNICO\nPOR PARTIDA!\nUSE AGORA!"
@export_group("")

@export_group("Filminho da tropa (etapa 1)")
## A janelinha que roda em laço embaixo da placa: a tropa marcha, bate no
## núcleo e o carimbo de vitória sobe. Desligado, sobra só a placa + a setona.
@export var film_enabled: bool = true
@export_range(200.0, 1200.0, 10.0) var film_width: float = 440.0
@export_range(100.0, 600.0, 10.0) var film_height: float = 156.0
## Centro vertical da janelinha, em fração da tela.
@export_range(0.1, 0.95, 0.01) var film_center_y: float = 0.66
## Quanto o fundo da janelinha escurece o campo atrás dela.
@export_range(0.0, 1.0, 0.02) var film_backdrop_alpha: float = 0.93
## Escurecido do campo INTEIRO enquanto o filminho roda — é o que faz a
## janelinha virar tela de cinema em vez de mais um quadro na tela cheia.
@export_range(0.0, 0.9, 0.02) var film_dim_alpha: float = 0.45
## Onde fica o chão dentro da janelinha (fração da altura dela).
@export_range(0.2, 0.98, 0.01) var film_ground_y: float = 0.78

@export_subgroup("Roteiro (segundos)")
## Um laço inteiro: marcha + pancadas + carimbo. Ele reinicia até a etapa acabar.
@export_range(2.0, 14.0, 0.5) var film_cycle_seconds: float = 5.0
@export_range(0.5, 8.0, 0.1) var film_march_seconds: float = 2.2
@export_range(0.3, 4.0, 0.1) var film_hit_seconds: float = 1.2
@export_range(0.3, 4.0, 0.1) var film_win_seconds: float = 1.2
## Quantas pancadas até a barra do núcleo zerar.
@export_range(1, 8, 1) var film_hits: int = 3

@export_subgroup("Atores")
@export_range(0.3, 4.0, 0.05) var film_troop_scale: float = 2.0
@export_range(0.3, 6.0, 0.05) var film_core_scale: float = 2.8
## Velocidade da animação da tropa — é a "câmera rápida" do pedido.
@export_range(0.5, 4.0, 0.1) var film_anim_speed: float = 1.6
## Margem da tropa até a borda esquerda da janelinha.
@export_range(10.0, 300.0, 5.0) var film_troop_inset: float = 56.0
## Margem do núcleo até a borda direita.
@export_range(10.0, 300.0, 5.0) var film_core_inset: float = 84.0
## Onde a tropa para, medido a partir do núcleo.
@export_range(20.0, 300.0, 5.0) var film_stop_gap: float = 54.0
## Empurrão vertical do núcleo em relação ao chão da janelinha.
@export_range(-120.0, 120.0, 2.0) var film_core_nudge_y: float = 0.0
## Tremida do núcleo em cada pancada.
@export_range(0.0, 20.0, 0.5) var film_core_shake: float = 4.0

@export_subgroup("Barra e carimbo")
@export_range(20.0, 300.0, 5.0) var film_bar_width: float = 78.0
@export_range(6.0, 40.0, 1.0) var film_bar_height: float = 12.0
## Altura da barra em relação ao chão (negativo sobe).
@export_range(-220.0, 40.0, 2.0) var film_bar_y: float = -78.0
## A frase que fecha o filme. "" esconde.
@export var film_win_stamp: String = "ASSIM VOCÊ VENCE"
@export_range(16, 48, 1) var film_stamp_size: int = 20
## Altura do carimbo dentro da janelinha (fração da altura dela).
@export_range(0.05, 0.95, 0.01) var film_stamp_y: float = 0.32

@export_subgroup("Abertura de TODA partida")
## Toda partida abre com este filminho + a setona numa casa livre da zona,
## junto da placa da 1ª torre. NÃO para o mundo; some quando os DOIS lados
## ergueram a 1ª torre. ver docs/notas/ui__first_match__match_start_call.md#cabecalho
@export var start_film_enabled: bool = true
## A janelinha preta do filme (tropa derrubando o núcleo). Desligada 09-29; a setona segue.
@export var start_film_window: bool = false
## A setona na casa livre da zona. Desligada 09-29 ("tira a setinha": o azul já diz onde).
@export var start_marker_enabled: bool = false
## Espera depois que o tabuleiro abre, pra não nascer por cima da entrada.
@export_range(0.0, 5.0, 0.25) var start_film_delay: float = 1.0
## Escurecido do campo atrás da janelinha na abertura (0 = nada: o mundo anda).
@export_range(0.0, 0.9, 0.02) var start_film_dim_alpha: float = 0.0
## Teto de segurança em segundos (0 = sem teto: só some com as duas torres).
@export_range(0.0, 120.0, 1.0) var start_film_max_seconds: float = 0.0
