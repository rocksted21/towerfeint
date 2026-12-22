extends Resource
class_name CoreGateTuning
## core_gate_tuning.gd — os números do NÚCLEO desenhado no tabuleiro (ver
## core_gate.gd), num Resource editável pelo Inspector: regra do projeto, valor
## de tuning vira .tres e não const espalhada pelo script. Instância padrão em
## res://tuning/core_gate_tuning.tres.
## ver docs/notas/rendering__core_gate_tuning.md#cabecalho

## Desligue pra voltar ao tabuleiro sem núcleo desenhado. A MECÂNICA não passa
## por aqui: isto é arte, vida e impacto.
@export var enabled: bool = true

## ───────────────────────────── a arte ───────────────────────────── As cenas do…
## ver docs/notas/rendering__core_gate_tuning.md#scene-blue
@export var scene_blue: PackedScene = preload("res://scenes/NucleoP1.tscn")
@export var scene_red: PackedScene = preload("res://scenes/NucleoP2.tscn")
## Núcleo POR HERÓI (2026-09-17): o que cada herói defende. Vazio cai no
## scene_blue/scene_red do time. Skins moram em scenes/nucleos/skins/.
@export var scene_infernal: PackedScene = preload("res://scenes/nucleos/NucleoInfernalOvo.tscn")
@export var scene_vampire: PackedScene = preload("res://scenes/nucleos/NucleoVampiroCalice.tscn")
@export var scene_orc: PackedScene = preload("res://scenes/nucleos/NucleoOrcTambor.tscn")
@export var scene_slime: PackedScene = preload("res://scenes/nucleos/NucleoSlimeNinho.tscn")
@export var scene_religiosos: PackedScene = preload("res://scenes/nucleos/NucleoReligiososSacrario.tscn")
@export var art_scale: float = 1.0
## z_index RELATIVO dentro da camada Y-ordenada das tropas, onde a arte mora desde…
## ver docs/notas/rendering__core_gate_tuning.md#art-z-index
@export var art_z_index: int = 0
## A LINHA DE CORTE do y-sort, em pixels a partir do centro do núcleo.
## ver docs/notas/rendering__core_gate_tuning.md#art-sort-bias
@export var art_sort_bias: float = 6.0

## ─────────────────────── o tamanho do núcleo ─────────────────────── Raio em pixels…
## ver docs/notas/rendering__core_gate_tuning.md#core-radius
@export var core_radius: float = 21.0
## Quanto o núcleo SOBE (px de mundo) em relação à calibragem CORE_POS_* (2026-09-29:
## engrenagem e relógio saíram das colunas, tudo subiu e sobrou lugar pras cartas).
@export var core_raise: float = 25.0

## ────────────────────────── a vida (a barra) ────────────────────────── A vida VIVE…
## ver docs/notas/rendering__core_gate_tuning.md#bar-enabled
@export var bar_enabled: bool = true
## 56 = a LARGURA DA DOCK em mundo (112px de tela / zoom 2).
## ver docs/notas/rendering__core_gate_tuning.md#bar-width
@export var bar_width: float = 52.0
@export var bar_height: float = 6.0
## ABAIXO da arte, no pé do núcleo.
## ver docs/notas/rendering__core_gate_tuning.md#bar-offset
@export var bar_offset: Vector2 = Vector2(0, 10)
@export var bar_border: float = 1.5
## EM PÉ (2026-09-16): a barra vira coluna e enche de baixo pra cima. Com ela
## desligada volta a tira deitada de bar_width × bar_height em bar_offset.
@export var bar_vertical: bool = true
## Tamanho da coluna: comprimento (vertical) e espessura (horizontal).
@export var bar_vertical_length: float = 34.0
@export var bar_vertical_thickness: float = 6.0
## Centro da coluna a partir do centro do núcleo (valor do AZUL; o vermelho
## espelha o X). X negativo = atrás do núcleo, pro lado de fora do campo.
@export var bar_vertical_offset: Vector2 = Vector2(-17, 0)
## ATRÁS DA ARTE (2026-09-16): a barra mora dentro do invólucro da arte e é
## desenhada antes dela. Desligado, volta pra camada do núcleo, por cima.
@export var bar_behind_art: bool = true
@export var bar_border_color: Color = Color(0.05, 0.03, 0.08, 0.9)
@export var bar_track_color: Color = Color(0.13, 0.10, 0.18, 0.95)
## Cor pra onde o preenchimento puxa conforme a vida cai: o mesmo aviso que a
## arte dá escurecendo, na peça que o jogador realmente olha.
@export var bar_low_color: Color = Color(0.95, 0.35, 0.30)
@export var bar_gloss: float = 0.28
## O pedaço perdido AGORA, branco, sumindo junto com o pulso do golpe. É o que
## transforma "a barra está menor" em "a barra encolheu nesta pancada".
@export var bar_ghost_color: Color = Color(1.0, 0.95, 0.90, 0.85)
## Marcas internas a cada N de vida: dão escala sem escrever denominador.
## bar_tick_total precisa bater com game.CORE_MAX_HP (30).
@export var bar_tick_step: int = 10
@export var bar_tick_total: int = 30
@export var bar_tick_color: Color = Color(0, 0, 0, 0.45)

## ─────────────── a plaquinha de ouro/cargas (2026-09-08) ─────────────── O OURO e as…
## ver docs/notas/rendering__core_gate_tuning.md#pip-enabled
@export var pip_enabled: bool = true
## Topo da plaquinha a partir do CENTRO do núcleo. +16 a põe logo abaixo da
## barra (que com bar_offset +10 termina em ~+15) e deixa uns 5px de folga até
## a moldura de baixo do vão. Ajuste no Inspector com o jogo rodando.
@export var pip_offset_y: float = 16.0
## Corpo do número de ouro.
## ver docs/notas/rendering__core_gate_tuning.md#pip-gold-size
@export var pip_gold_size: float = 11.0
## Respiro entre o número e a fileira de selos.
@export var pip_group_gap: float = 4.0
## TETO do selo de carga — ele encolhe sozinho até pip_charge_size_min pra fileira…
## ver docs/notas/rendering__core_gate_tuning.md#pip-charge-size
@export var pip_charge_size: float = 9.0
@export var pip_charge_size_min: float = 5.0
@export var pip_charge_spacing: float = 2.0
## A régua da recarga, embaixo dos selos (mesma peça do botão do dock).
@export var pip_charge_meter_height: float = 2.5
@export var pip_charge_meter_gap: float = 1.5

## ───────────────────────── o estrago na arte ─────────────────────────
## Conforme a vida cai, a arte escurece e puxa pro vermelho. É o núcleo virando
## placar: dá pra ver que o do inimigo está pior que o seu sem comparar número.
@export var hurt_tint: Color = Color(0.75, 0.30, 0.30)
## Abaixo desta fração o núcleo entra em RUÍNA: o halo vira pulsação de alarme.
@export var ruin_ratio: float = 0.25
@export var ruin_pulse_hz: float = 1.6

## ─────────────────────────── o golpe ───────────────────────────
## Reusa game.blue_core_pulse_left/heat — o MESMO pulso que já sacode o coração
## do dock desde 2026-08-26. Aqui ele finalmente aparece onde o golpe acontece.
@export var hit_shake: float = 3.5
@export var hit_flash_alpha: float = 0.55
## O "-N" que salta do núcleo. Sem ele o golpe acontece e o jogador não tem o
## que olhar — era exatamente esse o buraco de 2026-09-01 a 2026-09-06.
@export var show_hit_amount: bool = true
@export var hit_font_size: int = 26
@export var hit_rise: float = 26.0
## DESLOCAMENTO LATERAL do "-N", em pixels de mundo, sempre PRA DENTRO DO CAMPO…
## ver docs/notas/rendering__core_gate_tuning.md#hit-side-offset
@export var hit_side_offset: float = 46.0
@export var hit_amount_color: Color = Color(1.0, 0.86, 0.42)
## Lascas saltando no golpe. Determinísticas (hash de seno), pra não tremer.
@export var shard_count: int = 7
@export var shard_spread: float = 30.0
@export var shard_size: float = 3.0


## Cena do núcleo daquele time: a do herói, senão a do time.
func scene_for(hero_id: String, team: String) -> PackedScene:
	var by_hero = get("scene_" + hero_id) if not hero_id.is_empty() else null
	if by_hero is PackedScene:
		return by_hero
	return scene_blue if team == "blue" else scene_red
