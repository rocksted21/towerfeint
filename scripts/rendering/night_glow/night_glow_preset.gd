extends Resource
## night_glow_preset.gd — a CARA de uma luz de mentira da NOITE: cor, tamanho,
## força e como ela mexe. Um arquivo por fonte (caldeirão, herói, núcleo, torre);
## skin de loja no futuro = outro arquivo destes.
## ver docs/notas/rendering__night_glow__night_glow_preset.md#cabecalho

## Desligado = esta fonte não acende (as outras seguem).
@export var enabled: bool = true
## Cor da luz. Com `team_tint` acima de 0 ela puxa pra cor do time.
@export var color: Color = Color(1.0, 0.6, 0.25)
## 0 = só `color`; 1 = azul/vermelho puro do time.
@export_range(0.0, 1.0, 0.05) var team_tint: float = 0.0
## Força no pico (quanto de cor a luz SOMA no chão).
@export_range(0.0, 2.0, 0.01) var energy: float = 0.5
## Raio da luz no chão, em pixel de MUNDO (a tela é zoom 2).
@export_range(8.0, 200.0, 1.0) var radius: float = 48.0
## 1 = círculo; menor = elipse deitada no chão (visão de cima).
@export_range(0.3, 1.0, 0.01) var squash: float = 0.7
## Centro da luz em relação ao ponto da peça (mundo).
@export var offset: Vector2 = Vector2.ZERO

@export_group("Brilho na própria peça")
## Brilho pequeno POR CIMA da peça (0 = sem): é o que faz ela parecer a fonte da luz.
@export_range(0.0, 2.0, 0.01) var over_energy: float = 0.0
@export_range(4.0, 60.0, 1.0) var over_radius: float = 12.0
## Centro do brilho em cima da peça, a partir do ponto da peça (mundo).
@export var over_offset: Vector2 = Vector2.ZERO

@export_group("Movimento")
## Respiração lenta: ciclos por segundo e quanto apaga no vale (0 = parada).
@export_range(0.0, 3.0, 0.05) var breathe_hz: float = 0.5
@export_range(0.0, 1.0, 0.05) var breathe_depth: float = 0.15
## Tremida de chama: 0 = luz firme, 1 = chama nervosa (força e tamanho).
@export_range(0.0, 1.0, 0.05) var flicker: float = 0.0
@export_range(1.0, 20.0, 0.5) var flicker_hz: float = 8.0
