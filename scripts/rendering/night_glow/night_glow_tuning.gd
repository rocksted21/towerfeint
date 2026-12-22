extends Resource
## night_glow_tuning.gd — LUZ DE MENTIRA, ciclo dia/noite por relógio (2026-09-28):
## brilho desenhado (sprite somado ao chão), nunca luz da engine. `_amount` do
## night_glow_layer segue só o tempo de parede, em loop de `cycle_seconds` — sem
## fase do turno, sem aviso, sem texto.
## Instância em res://tuning/night_glow_tuning.tres.
## ver docs/notas/rendering__night_glow__night_glow_tuning.md#cabecalho

## A CHAVE: desligado, a Noite volta a ser só o chão escurecido.
@export var enabled: bool = true
## Duração de um ciclo completo (dia + noite), em segundos.
@export_range(10.0, 300.0, 1.0) var cycle_seconds: float = 60.0
## A imagem da luz: bola branca com alpha sumindo até 0 na borda.
@export var texture: Texture2D
## Pixel duro (NEAREST) ou liso. Liso combina com textura de degradê suave.
@export var pixel_filter: bool = false

@export_group("Véu da Noite")
## Escurece o CHÃO na Noite (as peças ficam acesas), senão a luz vira névoa no gramado.
@export var veil_enabled: bool = true
## Cor que MULTIPLICA o chão no pico da noite: branco = nada; azul escuro = noite de lua.
@export var veil_color: Color = Color(0.55, 0.6, 0.8)

## A sombra pintada embaixo do núcleo some na Noite (ele é quem emite a luz).
@export var core_shadow_off: bool = true

@export_group("Fontes")
## Cada uma é um night_glow_preset (res://tuning/night_glow/*.tres).
@export var cauldron: Resource
@export var hero: Resource
@export var core: Resource
@export var tower: Resource
## Quais torres acendem. "Todas" = dos dois lados + Forja; "Só o que o ouro paga" = as SUAS.
@export_enum("Nenhuma", "Só o que o ouro paga", "Todas") var towers_mode: int = 2
## De quanto em quanto tempo rechecar onde há luz (nada de varrer por quadro).
@export_range(0.1, 1.0, 0.05) var scan_seconds: float = 0.5
