extends Resource
class_name InterruptSceneTuning
## interrupt_scene_tuning.gd — os números NOVOS da cena de cancelamento (ver
## scripts/rituals/cancel_scene.gd). Instância em
## res://tuning/interrupt_scene_tuning.tres.
## ver docs/notas/rituals__interrupt_scene_tuning.md#cabecalho

## ─────────────────────── A PALAVRA CONDENADA ─────────────────────── O rótulo do…
## ver docs/notas/rituals__interrupt_scene_tuning.md#cancel-zoom-lift
@export var cancel_zoom_lift: float = 22.0
## Até que distância do ritual um herói ainda "está na cena" e, portanto, conta pro…
## ver docs/notas/rituals__interrupt_scene_tuning.md#cancel-zoom-reach
@export var cancel_zoom_reach: float = 110.0

@export var word_font_size: int = 7
## Folga entre a base da barra e a linha da palavra (espelha
## MatchRenderer.RITUAL_WORD_BAR_GAP, o do ritual vivo).
@export var word_gap_under_bar: float = 3.0
## Risco vermelho passando por cima dela.
@export var strike_width: float = 2.2

## ─────────────────────────── "CANCELADO" ───────────────────────────
## Um degrau maior que a palavra condenada: é a manchete da cena.
@export var cancelled_font_size: int = 10
## Corpo com que ele NASCE, antes de assentar no tamanho acima (o tranco de
## entrada).
@export var cancelled_pop_font_size: int = 14
## 0.12 -> 0.17 em 2026-09-05: com a cena mais espaçada (ver
## game.INTERRUPT_FREEZE_SECONDS) o tranco de entrada estava rápido demais
## perto de tudo o mais.
@export var cancelled_pop_seconds: float = 0.17
## Quantos pixels por segundo ele sobe (ou desce, perto do topo do mapa)
## enquanto apaga.
@export var cancelled_rise: float = 9.0

## ──────────────────── TIRAR AS COISAS DA FRENTE ──────────────────── Pedido do…
## ver docs/notas/rituals__interrupt_scene_tuning.md#plate-hide-enabled
@export var plate_hide_enabled: bool = true
## Em segundos de RELÓGIO DE PAREDE — a cena acontece com Engine.time_scale em zero…
## ver docs/notas/rituals__interrupt_scene_tuning.md#plate-hide-seconds
@export var plate_hide_seconds: float = 0.14

## ──────────── O GOLPE ATRAVESSANDO O VÃO (2026-09-05) ────────────
## Ver scripts/rituals/cancel_strike.gd. O projétil de tribo que sai do herói
## que interrompeu e pousa na barra inimiga no frame exato da quebra.
@export var strike_enabled: bool = true
## Em que fração da PREPARAÇÃO o braço fecha e a coisa sai (o resto do tempo é o voo).
## ver docs/notas/rituals__interrupt_scene_tuning.md#strike-launch-t
@export var strike_launch_t: float = 0.64
## Tamanho do projétil em pixels de mundo (a célula tem 32).
@export var strike_size: float = 9.0
## Altura da parábola. Fixa em pixels, não proporcional à distância: um cancelamento…
## ver docs/notas/rituals__interrupt_scene_tuning.md#strike-arc
@export var strike_arc: float = 8.0
## Cópias apagando pra trás, mesma gramática do rastro da investida.
@export var strike_trail: int = 4
@export var strike_trail_alpha: float = 0.5
## Distância entre uma cópia e a seguinte, em fração do caminho.
@export var strike_trail_spread: float = 0.09
## Altura do PEITO do herói (de onde o arremesso sai), relativa ao centro da
## célula dele. Negativo = pra cima.
@export var strike_origin_y: float = -18.0
## Cor: a assinatura do herói (HeroUltimates.COLORS) em vez da cor do time —
## mesmo critério do rastro da investida, é o golpe DELE. Desligue pra usar a
## cor do time.
@export var strike_hero_color: bool = true
## Troca a forma de um herói sem mexer em código (chaves: "axe", "comet",
## "crescent", "glob", "bolt" — ver CancelStrike.SHAPE_BY_HERO).
@export var strike_shape_by_hero: Dictionary = {}
## ESTOURO na chegada: espinhos saindo da barra na cor da tribo.
## ver docs/notas/rituals__interrupt_scene_tuning.md#strike-burst-seconds
@export var strike_burst_seconds: float = 0.34
@export var strike_burst_spikes: int = 9
@export var strike_burst_radius: float = 21.0
## RECUPERAÇÃO do golpe (2026-09-05).
## ver docs/notas/rituals__interrupt_scene_tuning.md#strike-recover-seconds
@export var strike_recover_seconds: float = 0.3

## ─────────────────────── HIT STOP (2026-09-05) ─────────────────────── Pedido do…
## ver docs/notas/rituals__interrupt_scene_tuning.md#strike-hitstop-seconds
@export var strike_hitstop_seconds: float = 0.18

## ─────────────── SELOS QUEBRANDO (2026-09-16) ─────────────── EVOLUIR, CAPTURAR e…
## ver docs/notas/rituals__interrupt_scene_tuning.md#glyph-break-enabled
@export_group("Selos quebrando")
## Desligado = evoluir/capturar/vender voltam pra barra antiga.
@export var glyph_break_enabled: bool = true
## Da rachadura até sumir tudo, em segundos.
@export_range(0.2, 2.2, 0.05) var glyph_break_seconds: float = 1.1
## Quanto do fim é o sumiço.
@export_range(0.05, 1.0, 0.05) var glyph_break_fade_seconds: float = 0.4
## Velocidade dos cacos pros lados (px/s).
@export var glyph_break_spread: float = 38.0
## Velocidade dos cacos pra cima no instante da quebra (px/s).
@export var glyph_break_lift: float = 60.0
## Giro dos cacos (rad/s).
@export var glyph_break_spin: float = 5.0
## Gravidade dos cacos (px/s²).
@export var glyph_break_gravity: float = 320.0
## Tremor da preparação, multiplicando game.CANCEL_WINDUP_SHAKE.
@export_range(0.0, 4.0, 0.1) var glyph_shake_scale: float = 1.0
## Clarão da piscada e do golpe: 0 = sem clarão.
@export_range(0.0, 4.0, 0.1) var glyph_flash_boost: float = 1.6
