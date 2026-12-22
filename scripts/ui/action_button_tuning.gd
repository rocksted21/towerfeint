extends Resource
class_name ActionButtonTuning
## action_button_tuning.gd — as CORES dos quatro botões de ação do dock direito
## (FEINT / CAPTURAR / PROFANAR / INTERROMPER) num Resource editável pelo
## Inspector, sem mexer em código (regra do projeto: valor de tuning vira .tres
## — ver [[feedback_tunable_via_inspector]]). Instância padrão em
## res://tuning/action_button_tuning.tres, carregada por preload em
## ver docs/notas/ui__action_button_tuning.md#cabecalho

## FEINT — ciano. Blefe é a cor da casa.
@export var feint_color: Color = Color(0.35, 0.88, 1.0)
## CAPTURAR — dourado, a mesma família do ouro/GOLD do jogo (tomar torre é
## ganho de território).
@export var capture_color: Color = Color(1.0, 0.80, 0.35)
## PROFANAR — roxo de podridão, a cor do selo que a ação deixa na torre.
@export var profane_color: Color = Color(0.75, 0.43, 1.0)
## INTERROMPER — vermelho de negação. É a única ação que DESFAZ algo.
@export var interrupt_color: Color = Color(1.0, 0.35, 0.35)
## JUNTAR — verde de tropa guardada. Fica longe das outras quatro de
## propósito: é o único botão do dock que não mira nada no campo.
@export var hold_color: Color = Color(0.45, 0.95, 0.6)
## EVOLUIR — verde, a cor da seta de upgrade (o JUNTAR, dono antigo dela, está
## dormente desde 2026-09-23).
@export var upgrade_color: Color = Color(0.45, 0.95, 0.6)
## ENVIAR — roxo, livre desde que o PROFANAR saiu do jogo.
@export var send_color: Color = Color(0.75, 0.43, 1.0)

@export_group("Aviso do INTERROMPER travado")
## Frase ao lado do INTERROMPER quando ele apaga COM carga porque há blefe seu
## de pé (FeintLock, "ou blefa, ou interrompe"). 2026-09-23, pedido do usuário.
## ver docs/notas/ui__interrupt_lock_notice.md#cabecalho
@export var interrupt_lock_text: String = "OU BLEFA, OU INTERROMPE!"
## A mesma caixa ao lado do ULTIMATE (2026-09-23): ultimate só sem blefe de pé.
@export var ultimate_lock_text: String = "OU BLEFA, OU ULTIMATE!"
## Dourado do selo do ULTIMATE (HeroUltimateSeal).
@export var ultimate_lock_color: Color = Color(1.0, 0.82, 0.3)
## Mesmo corpo da frase embaixo da barra do meio (TouchAimTuning.hint_font_size).
@export_range(16, 32, 1) var interrupt_lock_font_size: int = 20
@export var interrupt_lock_backdrop: Color = Color(0.04, 0.05, 0.09, 0.88)
## Folga entre a caixa e o botão, em pixel de tela.
@export_range(0.0, 40.0, 1.0) var interrupt_lock_gap: float = 10.0
## Só aparece quando o jogador TOCA no botão travado: entra (desliza + cresce +
## acende), fica um tempo e some sumindo. Relógio de parede, imune ao 3x.
@export_range(0.05, 1.0, 0.01) var interrupt_lock_in_seconds: float = 0.2
@export_range(0.3, 5.0, 0.1) var interrupt_lock_hold_seconds: float = 1.6
@export_range(0.05, 1.5, 0.01) var interrupt_lock_out_seconds: float = 0.4
## De quantos pixels à direita a caixa desliza ao entrar.
@export_range(0.0, 60.0, 1.0) var interrupt_lock_slide: float = 18.0
@export_group("")

## ────────── SELOS DE CARGA DENTRO DO BOTÃO INTERROMPER (2026-09-06) ────────── O…
## ver docs/notas/ui__action_button_tuning.md#charge-pip-size
@export var charge_pip_size: float = 13.0
@export var charge_pip_spacing: float = 4.0
## Altura dos bloquinhos de recarga (um por virada que falta) e o respiro entre eles e…
## ver docs/notas/ui__action_button_tuning.md#charge-meter-height
@export var charge_meter_height: float = 8.0
@export var charge_meter_gap: float = 2.5

## O medidor ocupa a FILEIRA INTEIRA de selos, ou só a largura do selo que está…
## ver docs/notas/ui__action_button_tuning.md#charge-meter-spans-row
@export var charge_meter_spans_row: bool = true
## Opacidade do selo já gasto, como fração da cor cheia.
@export_range(0.0, 1.0, 0.01) var charge_empty_alpha: float = 0.26

## Espessura do anel colorido desenhado por dentro da borda do botão.
## ver docs/notas/ui__action_button_tuning.md#bloco-5
@export_range(1.0, 6.0, 0.5) var ring_width: float = 3.0

## Lado do selo de forma no canto do botão (o X, a bandeira, o círculo, a
## máscara). É a TERCEIRA camada de leitura, depois de cor e silhueta: serve
## pra quem já jogou reconhecer sem ler o rótulo.
@export_range(14.0, 40.0, 1.0) var badge_size: float = 24.0
## DESLIGADO desde 2026-09-05, pedido do usuário ("tem muita informação em cada botão…
## ver docs/notas/ui__action_button_tuning.md#badge-enabled
@export var badge_enabled: bool = false
## Opacidade da lápide escura atrás do selo (sem ela o selo some em cima de um
## ícone claro, tipo a caveira do PROFANAR).
@export_range(0.0, 1.0, 0.05) var badge_backdrop_alpha: float = 0.55
