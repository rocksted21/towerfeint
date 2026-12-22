extends Resource
class_name HeroNameplateTuning
## hero_nameplate_tuning.gd — todos os números da PLACA DE NOME do herói (ver
## scripts/heroes/hero_nameplate_layer.gd) num Resource editável pelo
## Inspector, regra do projeto: valor de tuning vira .tres, não const
## espalhado pelo script (mesmo padrão de TroopVisualTuning/ComebackLaneTuning).
## Instância padrão em res://tuning/hero_nameplate_tuning.tres.
## ver docs/notas/heroes__hero_nameplate_tuning.md#cabecalho

## ─────────────────────────── REPOUSO ───────────────────────────
## Altura de cada glifo em pixels de mundo (a célula do tabuleiro tem 32 e o
## herói é desenhado com ~64 de altura, ver MatchRenderer.HERO_DRAW_SIZE).
@export var glyph_height: float = 11.0
## Respiro entre a cabeça do herói e a base do nome.
@export var gap_above_head: float = 4.0
## FOLGA VAZIA NO TOPO DO SPRITE, em fração da altura de desenho dele (2026-09-03…
## ver docs/notas/heroes__hero_nameplate_tuning.md#head-inset-ratio
@export var head_inset_ratio: float = 0.28
## Opacidade da placa parada — de propósito abaixo de 1: em repouso ela é
## legenda, não protagonista.
@export var idle_alpha: float = 0.62
## Cor do nome em repouso (marfim, não branco puro: branco puro em cima de
## pixel art clara some).
@export var base_color: Color = Color(0.95, 0.94, 0.88)
## Sombra dura atrás das letras — é o que garante leitura por cima de
## qualquer chão/torre, em vez de contorno (contorno em glifo de 11px come a
## forma da letra).
@export var shadow_color: Color = Color(0.02, 0.02, 0.05, 0.75)
@export var shadow_offset: Vector2 = Vector2(1.0, 1.5)
## Flutuação lenta pra placa não parecer adesivo colado na tela.
@export var bob_amplitude: float = 0.8
@export var bob_speed: float = 1.5

## ─────────────────────────── FLOREIO ───────────────────────────
## Risquinho na cor do time embaixo do nome, com um losango em cada ponta —
## o que faz a coisa ler como BRASÃO de campeão e não como debug label.
@export var flourish_enabled: bool = true
@export var flourish_thickness: float = 1.5
@export var flourish_gap: float = 3.0
## Sobra do risco pra cada lado do nome (0 = exatamente a largura da palavra).
@export var flourish_overhang: float = 4.0
@export var flourish_diamond: float = 2.6
@export var flourish_alpha: float = 0.85

## ─────────────────────────── IGNIÇÃO ───────────────────────────
## Cor do nome quando a música dele está tocando (ouro).
@export var ignite_color: Color = Color(1.0, 0.86, 0.42)
## O quanto a placa cresce no auge (1.0 = não cresce).
@export var ignite_scale: float = 1.34
## Velocidade de subida/descida do "calor" (por segundo) — subir rápido,
## baixar devagar, senão o fim da música corta o brilho num tranco.
@export var heat_attack: float = 5.0
@export var heat_release: float = 1.2
## Onda por letra (as letras "cantam" em sequência, como vocal).
@export var wave_amplitude: float = 2.4
@export var wave_speed: float = 6.5
@export var wave_phase: float = 0.55
## Halo: N cópias do nome desenhadas maiores por trás, cada uma mais fraca.
@export var glow_passes: int = 3
@export var glow_expand: float = 0.34
@export var glow_alpha: float = 0.30
## Brilho corrido atravessando a palavra (ver hero_nameplate.gdshader).
@export var sweep_cycles_per_second: float = 0.85
@export var sweep_width: float = 26.0
@export var sweep_strength: float = 1.5
@export var sweep_color: Color = Color(1.0, 0.95, 0.72)

## ──────────────────── QUANTO DURA A IGNIÇÃO ──────────────────── Em VIRADAS, não em…
## ver docs/notas/heroes__hero_nameplate_tuning.md#ignite-beats
@export var ignite_beats: int = 1
## Brasa que SOBRA no dono do hino depois da ignição passar — o hino continua
## no ar, então dá pra deixar a placa dele levemente dourada marcando isso.
## Zero (padrão) = apaga por completo, igual ao ultimate.
@export var crowned_heat: float = 0.0

## ────────────────── OURO E VIDA NA PLACA (2026-09-04) ────────────────── Pedido do…
## ver docs/notas/heroes__hero_nameplate_tuning.md#status-pip-enabled
@export var status_pip_enabled: bool = true

## ─────────── A FAIXA EMBAIXO DOS PÉS DO HERÓI (2026-09-08) ─────────── O layout que…
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-enabled
@export var strip_enabled: bool = true
## Onde ficam os PÉS dentro da caixa de desenho do herói, em fração da altura dela…
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-foot-ratio
@export var strip_foot_ratio: float = 0.34
## Onde fica o TOPO DA CABEÇA na mesma régua — usado quando a faixa espelha pra
## cima (o herói ao sul da relíquia, ver HeroStatusStrip.above_head). Medido no
## jogo, igual ao de baixo: 0.37 da altura da caixa acima do centro.
@export var strip_head_ratio: float = 0.37
## Folga entre os pés do herói e a faixa. Pequena de propósito: a faixa tem que
## caber ENTRE a bota e a barra de progresso da construção, e esse vão é curto.
@export var strip_gap: float = 2.0
## Quanto a faixa anda pra FORA DA DOCK quando o herói está estacionado na base. ZERO…
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-parked-shift
@export var strip_parked_shift: float = 0.0
## Corpo do número de ouro. Grande de propósito: o jogo é de celular, e este é
## o número que o adversário lê de relance pra decidir.
@export var strip_gold_size: float = 11.0
## A MOEDINHA antes do número de ouro (2026-09-26). Sem ícone = só o número.
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-coin-icon
@export var strip_coin_icon: Texture2D = preload("res://ui/icones/moeda.png")
@export var strip_coin_size: float = 12.0
@export var strip_coin_gap: float = 1.0
## Folga entre o conteúdo e a borda da caixa preta. Apertada a pedido do
## usuário ("pode diminuir as bordas das barras de pips") — cada pixel de borda
## aqui é pixel de campo tapado.
@export var strip_pad: Vector2 = Vector2(2.0, 1.5)
## A RÉGUA DE CARGAS: o sublinhado do número de ouro, um segmento por carga
## (ver InterruptChargeTuning.max_charges e hero_charge_rule.gd). A barra ao
## LADO do número saiu em 2026-09-21 — ela dobrava a largura da faixa.
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-rule-height
@export var strip_rule_height: float = 7.0
## Folga entre a base dos dígitos e a régua.
@export var strip_rule_lift: float = 1.0
## Respiro entre um segmento e o seguinte. A separação É a informação: quem
## conta as cargas conta os cortes, então isto nunca vai a zero.
@export var strip_rule_gap: float = 2.0
## PISO de largura: com 1 dígito na tela o sublinhado do número sozinho sairia
## curto demais pra se ler de relance num celular.
@export var strip_rule_min_width: float = 18.0
@export var strip_rule_radius: float = 1.0
## A RÉGUA É OPACA. A carga vazia é uma COR sólida (trilho vermelho-escuro), e…
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-rule-empty-color
@export var strip_rule_empty_color: Color = Color(0.36, 0.12, 0.14, 1.0)
## Quanto o pisca ESCURECE no fundo do ciclo, em fração do caminho até a cor da
## carga vazia. Substitui o alfa: 0 = não pisca, 1 = a carga cheia some no
## trilho no fundo do ciclo.
@export_range(0.0, 1.0, 0.01) var strip_rule_dim_mix: float = 0.7
## OS ENTALHES DAS VIRADAS dentro do segmento que está recarregando (ver…
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-rule-beat-width
@export var strip_rule_beat_width: float = 4.0
@export var strip_rule_cut: float = 1.0
@export var strip_rule_cut_color: Color = Color(0.03, 0.02, 0.04, 1.0)
## O entalhe passa DE FORA A FORA: sobra 1px pra cima e pra baixo do corpo da
## régua, senão um corte de 1px no meio de uma massa vermelha some.
@export var strip_rule_cut_overshoot: float = 1.0
## O PISCA DA CARGA PRONTA.
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-ready-blink-hz
@export var strip_ready_blink_hz: float = 1.1
@export_range(0.0, 1.0, 0.01) var strip_ready_blink_min: float = 0.42
## O FUNDO da faixa: preto a 50%, sem contorno de time. O contorno saiu a
## pedido do usuário ("tem que sair esse contorno da borda azul") e não faz
## falta — o sprite do herói já carrega o outline do time.
@export var strip_plaque_enabled: bool = true
@export var strip_plaque_bg: Color = Color(0.0, 0.0, 0.0, 0.5)
## Quanto o TETO da caixa sobe além do pad, sem mover o conteúdo. A Press Start…
## ver docs/notas/heroes__hero_nameplate_tuning.md#strip-plaque-rise
@export var strip_plaque_rise: float = 1.0
@export var strip_plaque_radius: float = 2.0
## ONDE a plaquinha mora: no VÃO DA DOCK, colada no núcleo (true), ou acima da cabeça…
## ver docs/notas/heroes__hero_nameplate_tuning.md#status-pip-at-core
@export var status_pip_at_core: bool = false
## DESLIGADO desde 2026-09-06: os DOIS heróis mostram a plaquinha.
## ver docs/notas/heroes__hero_nameplate_tuning.md#status-pip-enemy-only
@export var status_pip_enemy_only: bool = false
## Altura dos dígitos — menor que glyph_height do nome (o nome é o
## protagonista da placa), mas não MUITO menor: o jogo é de celular e esta
## linha é a única fonte de ouro/vida dos DOIS lados, tem que ler de relance.
@export var status_pip_height: float = 9.0
## Respiro entre o floreio (o risco embaixo do nome) e a linha dos números.
@export var status_pip_gap: float = 5.0
## Lado da moeda e do coração.
@export var status_pip_icon_size: float = 6.4
## Espaço entre um ícone e o número dele.
@export var status_pip_spacing: float = 2.5
## Espaço entre o par do OURO e o par da VIDA — maior que o de dentro de cada
## par, senão os quatro elementos leem como uma coisa só.
@export var status_pip_group_gap: float = 6.0
## Mesmo ouro que os números da HUD usavam (o rótulo saiu do dock em
## 2026-09-06, a cor ficou) e mesmo verde do coração (ui/icones/maiores/vida.png) — o jogador já associa essas
## duas cores a "moeda" e "vida", não vale inventar outras aqui.
@export var status_pip_gold_color: Color = Color(1.0, 0.827451, 0.419608)
@export var status_pip_life_color: Color = Color(0.51, 0.88, 0.55)
## COR DA DÍVIDA (2026-09-07).
## ver docs/notas/heroes__hero_nameplate_tuning.md#status-pip-debt-color
@export var status_pip_debt_color: Color = Color("e01f45")
## Opacidade em repouso. Diferente do idle_alpha do NOME (0.62, que pode ser
## discreto porque é decoração): estes números são informação de jogo em cima
## de um sprite colorido, então nascem quase opacos.
@export var status_pip_alpha: float = 0.95
## ────────────── CARGAS DE INTERROMPER NA PLACA (2026-09-06) ────────────── Pedido do…
## ver docs/notas/heroes__hero_nameplate_tuning.md#bloco-13

## Devolve a VIDA DO NÚCLEO à plaquinha, ao lado do ouro. Desligada em
## 2026-09-06 pra abrir espaço pras cargas (ver acima). Ligue de volta e as
## duas convivem — a plaquinha cresce sozinha pra caber.
@export var status_pip_show_life: bool = false
## Mostra as CARGAS DE INTERROMPER.
## ver docs/notas/heroes__hero_nameplate_tuning.md#status-pip-charges-enabled
@export var status_pip_charges_enabled: bool = true
## Lado do selo de carga (a cruz de espadas, ver scripts/ui/interrupt_charge_pips.gd).
## ver docs/notas/heroes__hero_nameplate_tuning.md#status-pip-charge-size
@export var status_pip_charge_size: float = 14.0
## Espaço entre um selo e o próximo.
@export var status_pip_charge_spacing: float = 3.0
## Opacidade do selo VAZIO, como fração da cor cheia. Não é um cinza neutro de
## propósito: o slot vazio tem que continuar lendo como "aqui vai uma carga", e
## não como sujeira na placa.
@export_range(0.0, 1.0, 0.01) var status_pip_charge_empty_alpha: float = 0.26
## Altura do MEDIDOR DE RECARGA — os bloquinhos embaixo do selo que está
## voltando, um por virada de recarga (ver InterruptChargePips._draw_meter). É
## ele que mostra "faltam 3 turnos" sem escrever número nenhum.
@export var status_pip_charge_meter_height: float = 3.0
## Respiro entre o selo e o medidor dele.
@export var status_pip_charge_meter_gap: float = 2.0

## A COR DA CARGA NÃO MORA AQUI (2026-09-06, 2ª passada).
## ver docs/notas/heroes__hero_nameplate_tuning.md#bloco-16

## SUBIDA da placa, em pixels (2026-09-04, print do usuário: "a caixa de gold e vida…
## ver docs/notas/heroes__hero_nameplate_tuning.md#status-pip-lift
@export var status_pip_lift: float = 10.0

## ─────────────── ESTACIONADO NO DOCK (2026-09-08) ─────────────── Quando o herói…
## ver docs/notas/heroes__hero_nameplate_tuning.md#parked-pip-side-offset
@export var parked_pip_side_offset: float = 34.0
## Altura da plaquinha estacionada, relativa ao centro do herói (negativo = mais
## pra cima). Ajuste no Inspector com o jogo rodando.
@export var parked_pip_vertical: float = -4.0

## ─────────────────── PLAQUINHA DA LINHA (2026-09-04) ─────────────────── Um…
## ver docs/notas/heroes__hero_nameplate_tuning.md#status-pip-plaque-enabled
@export var status_pip_plaque_enabled: bool = true
## Folga entre a borda da plaquinha e o conteúdo (horizontal e vertical).
@export var status_pip_plaque_pad_x: float = 4.0
@export var status_pip_plaque_pad_y: float = 2.5
## Raio do canto. Passando de ~metade da altura a plaquinha vira cápsula.
@export var status_pip_plaque_radius: float = 3.0
## Fundo. Bem escuro e quase opaco de propósito: é ele que dá o contraste que
## os dígitos precisam pra ler por cima de qualquer sprite/chão.
@export var status_pip_plaque_bg: Color = Color(0.04, 0.03, 0.09, 0.82)
## Espessura e opacidade da borda. A COR vem do time do herói (passada de
## hero_nameplate_layer, mesma fonte do floreio) — não é campo aqui pra não
## poder divergir do resto da placa.
@export var status_pip_plaque_border: float = 1.0
@export var status_pip_plaque_border_alpha: float = 0.9

## ─────────────── RECOLHIMENTO DO NOME (2026-09-04) ─────────────── Pedido do…
## ver docs/notas/heroes__hero_nameplate_tuning.md#fold-enabled
@export var fold_enabled: bool = true
## Velocidade de recolher e de devolver (por segundo). Recolher é mais rápido:
## ele acontece quando a AÇÃO começa e o jogador está olhando pro alvo do
## ritual, não pra placa; a volta é o momento bonito, então demora mais.
@export var fold_attack: float = 3.6
@export var fold_release: float = 2.4
## Atraso entre a letra da PONTA e a do MEIO, em fração do caminho. 0 = a
## palavra inteira some junto; perto de 0.9 vira quase letra a letra.
@export var fold_stagger: float = 0.45
## O quanto cada letra viaja pro centro (1 = colapsa exatamente no meio).
@export var fold_pull: float = 0.85
## Afundamento em pixels na direção do floreio enquanto recolhe — dá a
## sensação de o nome ser "engolido" pela plaquinha em vez de evaporar.
@export var fold_sink: float = 3.0
## Expoente do fade por letra (>1 = segura a opacidade e só apaga no fim).
@export var fold_fade_bias: float = 1.6
## Largura que o floreio assume quando o nome está todo recolhido — ele não some…
## ver docs/notas/heroes__hero_nameplate_tuning.md#fold-flourish-width
@export var fold_flourish_width: float = 18.0
