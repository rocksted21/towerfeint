extends Resource
class_name HeroUltimateBeatTuning
## hero_ultimate_beat_tuning.gd — O COMPASSO DO ULTIMATE: em que segundo da
## música de cada herói entra a BATIDA FORTE, e de quanto em quanto tempo vem
## a próxima. Resource editável pelo Inspector (regra da casa: número de tuning
## vira .tres, não const espalhado). Instância padrão em
## res://tuning/hero_ultimate_beat_tuning.tres.
## ver docs/notas/heroes__hero_ultimate_beat_tuning.md#cabecalho

## ───────────────────────── GORLAS (orc) ─────────────────────────…
## ver docs/notas/heroes__hero_ultimate_beat_tuning.md#orc-downbeat
@export var orc_downbeat := 2.12
## Segundos entre uma batida e a próxima (0,689 = 87 BPM, medido na faixa).
## Cada golpe do ultimate cai numa dessas. 0 = usa o TICK_INTERVAL da receita.
@export var orc_beat := 0.689
## Quantas batidas depois do pouso vem o PRIMEIRO golpe. 1 = o golpe cai no
## pulso seguinte, que na faixa do Gorlas é exatamente onde o corpo da música
## entra (~2,82s).
@export var orc_lead_in_beats := 1.0

## ───────────────────────── VELARA (vampire) ─────────────────────────…
## ver docs/notas/heroes__hero_ultimate_beat_tuning.md#vampire-downbeat
@export var vampire_downbeat := 2.16
@export var vampire_beat := 0.465
@export var vampire_lead_in_beats := 1.0

## ───────────────────────── ZARAK (infernal) ─────────────────────────…
## ver docs/notas/heroes__hero_ultimate_beat_tuning.md#infernal-downbeat
@export var infernal_downbeat := 2.20
@export var infernal_beat := 0.733
@export var infernal_lead_in_beats := 1.0

## ───────────────────────── LUMALI (slime) ─────────────────────────…
## ver docs/notas/heroes__hero_ultimate_beat_tuning.md#slime-downbeat
@export var slime_downbeat := 4.21
@export var slime_beat := 0.525
## ZERO: o relógio do golpe dela começa no downbeat. Quem estoura EM CIMA da
## batida é a cadeia de gosmas, disparada no `on_entry` da receita — o instante
## exato em que o mundo destrava (ver slime_ultimate.gd).
@export var slime_lead_in_beats := 0.0


## ─────────────── QUANDO O CARTÃO SAI (e o herói pousa) ─────────────── 0 = no fim da…
## ver docs/notas/heroes__hero_ultimate_beat_tuning.md#orc-card-seconds
@export var orc_card_seconds := 0.0
@export var vampire_card_seconds := 0.0
@export var infernal_card_seconds := 0.0
@export var slime_card_seconds := 2.11


## Em que segundo da música entra a batida deste herói (0 = não sincronizado).
func downbeat_of(hero_id: String) -> float:
	match hero_id:
		"orc": return orc_downbeat
		"vampire": return vampire_downbeat
		"infernal": return infernal_downbeat
		"slime": return slime_downbeat
	return 0.0


## Segundos entre batidas (0 = usa a cadência da receita).
func beat_of(hero_id: String) -> float:
	match hero_id:
		"orc": return orc_beat
		"vampire": return vampire_beat
		"infernal": return infernal_beat
		"slime": return slime_beat
	return 0.0


## Quantas batidas entre o pouso e o primeiro golpe.
func lead_in_beats_of(hero_id: String) -> float:
	match hero_id:
		"orc": return orc_lead_in_beats
		"vampire": return vampire_lead_in_beats
		"infernal": return infernal_lead_in_beats
		"slime": return slime_lead_in_beats
	return 1.0


## Quando o cartão sai e o herói pousa. 0 = no fim da abertura (no downbeat).
func card_seconds_of(hero_id: String) -> float:
	match hero_id:
		"orc": return orc_card_seconds
		"vampire": return vampire_card_seconds
		"infernal": return infernal_card_seconds
		"slime": return slime_card_seconds
	return 0.0


## Este herói já está casado com a música dele?
func synced(hero_id: String) -> bool:
	return downbeat_of(hero_id) > 0.0
