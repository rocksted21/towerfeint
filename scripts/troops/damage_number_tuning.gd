extends Resource
class_name DamageNumberTuning
## damage_number_tuning.gd — números do DANO FLUTUANTE (ver
## scripts/troops/damage_numbers.gd) num Resource próprio, editável pelo
## Inspector sem mexer em código (regra do projeto: valor de tuning vira .tres,
## não const espalhada). Instância padrão em
## res://tuning/damage_number_tuning.tres.
## ver docs/notas/troops__damage_numbers.md#cabecalho

## Desliga a coisa inteira, inclusive a chave das Opções. Serve pra comparar
## partida com e sem número num playtest só.
@export var enabled: bool = true

## O HP interno roda multiplicado por TroopCombatDamage.DAMAGE_SCALE (x10) — um
## esqueleto nv1 tem 30, não 3. 1.0 mostra esse número cheio (leitura de RPG,
## pancada grande); 0.1 mostra a escala "de ficha".
## ver docs/notas/troops__damage_numbers.md#display-scale
@export var display_scale: float = 1.0

## Corpo da fonte EM UNIDADE DE MUNDO — a câmera está em zoom 2 (ver
## CAMERA_ZOOM_CLASSIC), então 10 aqui chega na tela como 20px.
## ver docs/notas/troops__damage_numbers.md#font-size
@export var font_size: int = 8

## O pulo do número: quanto ele sobe da cabeça da tropa até apagar, e quanto
## ele pode escorregar de lado (sorteado por número, pra dois golpes seguidos
## não empilharem na mesma coluna).
@export var rise_pixels: float = 22.0
@export var drift_pixels: float = 8.0

## Onde o número NASCE em relação ao centro do corpo (negativo = acima).
@export var spawn_offset_y: float = -16.0

## Tempo de vida total e a fração dele em que a opacidade começa a cair.
@export var life_seconds: float = 0.9
@export var fade_start: float = 0.5

## ESTOURO DE NASCIMENTO — o número entra maior e encolhe até o tamanho normal.
## É zoom de transform, NUNCA font_size animado (font_size animado vaza atlas
## de glifo, ver feedback_corpo_de_fonte_animado).
## ver docs/notas/troops__damage_numbers.md#pop
@export var pop_seconds: float = 0.13
@export var pop_scale: float = 1.55

## JANELA DE FUSÃO — golpes na MESMA tropa dentro desta janela somam no número
## que já está no ar em vez de abrir outro. Sem isso um pelotão de 4 membros
## levando respingo vira uma nuvem ilegível. 0 desliga a fusão.
## ver docs/notas/troops__damage_numbers.md#merge-seconds
@export var merge_seconds: float = 0.12

## Teto de números vivos ao mesmo tempo; o mais velho cai fora. O segundo valor
## vale quando o PerformanceGovernor já rebaixou a qualidade.
@export var max_active: int = 40
@export var max_active_low_end: int = 14

## Espessura do contorno preto. O número anda por cima de sprite claro e de
## sprite escuro; sem contorno ele some em um dos dois. Anda JUNTO com
## font_size: contorno grosso demais num corpo pequeno come o glifo.
@export var outline_size: int = 4

@export_group("Cores")

## LIGADO (padrão desde 2026-09-13, pedido do usuário "ficou meio bagunça"): a
## cor diz DE QUEM é a tropa que apanhou — uma pro P1, uma pro P2, e só. O
## tipo de dano continua sendo contado pelo VFX no corpo (fogo, gosma), não
## por mais uma cor de texto. DESLIGADO volta à paleta por tipo abaixo, pra
## comparar as duas numa partida sem trocar de build.
## ver docs/notas/troops__damage_numbers.md#color-by-team
@export var color_by_team: bool = true

## Times (VisualTheme.BLUE / RED clareados, pra aguentar o contorno preto).
@export var color_p1: Color = Color("8fdcff")
@export var color_p2: Color = Color("ff97a5")

@export_subgroup("Paleta por tipo (só com color_by_team desligado)")
@export var color_hit: Color = Color("fff3d6")
@export var color_fogo: Color = Color("ff8a3d")
@export var color_acido: Color = Color("b6f24a")

@export_subgroup("Quem bateu")
## TROPA escurece e TORRE clareia a cor do time — com DANO TROPAS e DANO TORRES
## ligados juntos nas Opções, é isto que separa um do outro.
## ver docs/notas/troops__damage_numbers.md#source
@export_range(0.0, 0.8, 0.05) var troop_darken: float = 0.3
@export_range(0.0, 0.8, 0.05) var tower_lighten: float = 0.35

@export_subgroup("")
## CURA fica FORA do esquema de time nos dois modos: ela não é dano, é o número
## que sobe quando a suga-vida enche alguém. Verde em qualquer time.
@export var color_cura: Color = Color("5fd97a")
@export var color_outline: Color = Color(0.04, 0.02, 0.06, 1.0)
