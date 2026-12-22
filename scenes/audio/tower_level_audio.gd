extends Node
class_name TowerLevelAudioProfile

## Perfil de audio de um nivel de torre.
## Selecione este no no editor para escolher os sons que a torre usara.

@export_multiline var descricao: String = "Define os sons do ataque deste nivel da torre."

@export_category("Sons do Ataque")
@export var disparo: AudioStream
## 0 dB preserva o volume original; valores negativos reduzem o volume.
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var disparo_volume_db: float = 0.0
@export var impacto: AudioStream
## Controle independente do som de disparo.
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var impacto_volume_db: float = 0.0
## Só usado pelo Bastião (melee_base): o mesmo escudo que veste o aliado
## ricocheteia e bate num inimigo (ver _ricochet_shield_at_enemy em
## arcane_feint_match.gd) — esse é o som DESSE segundo impacto, separado do
## "impacto" acima (que é o escudo pousando no aliado). Vazio de propósito,
## o usuário escolhe o som.
@export var impacto_ricochete: AudioStream
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var impacto_ricochete_volume_db: float = 0.0
## Só usado pelo caixão da Torre_Vampire_Alcance: som de ele ABRINDO (1s
## depois de pousar, ver projectile_caixao_vampire.gd/_open_coffin) — separado
## do "impacto" acima, que é o som da queda/pouso. Vazio de propósito, o
## usuário escolhe o som.
@export var abertura: AudioStream
@export_range(-60.0, 6.0, 0.5, "suffix:dB") var abertura_volume_db: float = 0.0
