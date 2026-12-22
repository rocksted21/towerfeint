extends Resource
class_name TurnPhaseDockTuning
## turn_phase_dock_tuning.gd — números da MOLDURA DE FASE dos docks (ver
## scripts/ui/turn_phase_dock.gd) num Resource próprio, editável pelo
## Inspector. Instância padrão em res://tuning/turn_phase_dock_tuning.tres.

## Espessura da moldura que esvazia durante a janela de decisão.
@export var border_width: float = 5.0

## Alpha da moldura durante a SUB-FASE DE LEITURA (as placas de revelação ainda
## estão subindo e o dock continua travado): ela já está inteira na tela, só
## que apagada — "seu turno já é seu, mas ainda não começou a correr".
@export_range(0.0, 1.0, 0.05) var read_alpha: float = 0.35

## Alpha da moldura no COMBATE.
## ver docs/notas/ui__turn_phase_dock_tuning.md#bloco-1
@export_range(0.0, 1.0, 0.05) var combat_alpha: float = 0.12

## ─────────── MOLDURA PULSANTE DO INTERROMPER (o botão vivo do combate) ─────── Com o…
## ver docs/notas/ui__turn_phase_dock_tuning.md#interrupt-border-width
@export var interrupt_border_width: float = 4.5
## Ciclos por segundo do pulso.
@export var interrupt_pulse_hz: float = 1.6
## Alpha no fundo e no topo do pulso. Ver acima: é a distância entre os dois
## que chama o olho, então mexa no MÍNIMO antes de mexer no máximo.
@export_range(0.0, 1.0, 0.01) var interrupt_alpha_min: float = 0.12
@export_range(0.0, 1.0, 0.05) var interrupt_alpha_max: float = 1.0
## Folga entre o botão e a moldura dele, em pixels de tela.
@export var interrupt_padding: float = 5.0

## HALO: quantos anéis extras nascem por fora da moldura, cada um mais largo e
## mais fraco que o anterior. 0 desliga e devolve a moldura sozinha de antes.
@export_range(0, 5, 1) var interrupt_glow_passes: int = 3
## Quanto cada anel do halo se afasta do anterior, em pixels de tela.
@export var interrupt_glow_spread: float = 4.0
## Opacidade do PRIMEIRO anel do halo, como fração do alpha do pulso. Os
## seguintes vão apagando sozinhos.
@export_range(0.0, 1.0, 0.05) var interrupt_glow_alpha: float = 0.45

## Raio dos cantos da moldura. Casa com o corner_radius dos painéis em
## MatchHUD.tscn; se mexer lá, mexa aqui.
@export var corner_radius: float = 8.0

## ─────────── BANCO DE TEMPO NA MOLDURA (2026-09-16, ver DecisionBank) ───────────
## A moldura da janela tem DOIS trechos: os segundos normais na cor do time e o
## banco guardado em OURO, no começo do perímetro — é o último pedaço a sumir,
## porque é o último tempo a ser gasto.
@export var bank_color: Color = Color(1.0, 0.83, 0.42)
## Quando os segundos normais acabaram e o banco está sendo COMIDO, o trecho
## de ouro que resta troca pra esta cor (e pulsa) — "você está pagando agora".
@export var bank_spending_color: Color = Color(1.0, 0.36, 0.28)
@export var bank_spending_pulse_hz: float = 2.2
