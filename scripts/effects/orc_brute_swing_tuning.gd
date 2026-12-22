extends Resource
class_name OrcBruteSwingTuning
## orc_brute_swing_tuning.gd — tuning da varrida do cutelo do Brutamontes
## (Torre_Orc_MeleeEspecial nível 1, arte PixelLab 2026-09-16), num Resource
## editável pelo Inspector. Instância em res://tuning/orc_brute_swing_tuning.tres.
## ver docs/notas/towers__orc_brute_swing.md#cabecalho

## Nome do AnimatedSprite2D do orc dentro de torre1/NivelN (igual ao "Cultista"
## da Infernal). Nível sem esse nó cai no soco antigo, sem animação.
@export var sprite_node_name: String = "Orc"

## Nó da arma deitada na bigorna (instância do WeaponBuffEffect na cena). Some
## no frame de contato — é ela que "vira" o projétil — e volta quando a
## martelada acaba. Sem esse nó o projétil nasce no centro da célula.
@export var weapon_node_name: String = "Arma"

## Em qual frame do "attack" o martelo BATE na bigorna (0-based), por nível
## [n1, n2, n3]. O soco, o tranco e a arma voando só saem nesse frame —
## antes disso ele está erguendo. Nos 3 ferreiros chibi (2026-09-16) a
## faísca sai no quadro 4.
@export var contact_frame_by_level: PackedInt32Array = PackedInt32Array([4, 4, 4])

## Contato por ANIMAÇÃO, quando difere do nível ("attack_up" do Totem N2 solta
## no quadro 4, os outros no 6). Chave = "<anim>@<nível>" (só aquele nível) ou
## "<anim>" (todos), valor = quadro.
@export var contact_frame_by_anim: Dictionary = {}

func contact_frame(level: int, anim: String = "") -> int:
	if not anim.is_empty():
		var por_nivel := "%s@%d" % [anim, level]
		if contact_frame_by_anim.has(por_nivel):
			return int(contact_frame_by_anim[por_nivel])
		if contact_frame_by_anim.has(anim):
			return int(contact_frame_by_anim[anim])
	var i := clampi(level, 1, contact_frame_by_level.size()) - 1
	return contact_frame_by_level[i] if contact_frame_by_level.size() > 0 else 0

## Animações por direção do alvo (2026-09-16, Totem: "torre com direção").
## Vazio = usa "attack" pra todo lado. Alvo mais acima que ao lado = up;
## mais abaixo = "attack" (a arte sul); senão left/right pelo x.
## ver docs/notas/towers__orc_brute_swing.md#direcoes
@export var attack_anim_up: String = ""
@export var attack_anim_left: String = ""
@export var attack_anim_right: String = ""

## Se o frame de contato nunca chegar (sprite liberado, animação curta), o
## soco sai sozinho depois disto, em segundos.
@export var contact_timeout: float = 1.0
