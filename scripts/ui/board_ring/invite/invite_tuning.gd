extends Resource
## invite_tuning.gd — números do CONVITE DA JANELA (2026-09-25): a onda que sai
## do herói, o brilho do que o ouro paga e o chão sem cor.
## Instância em res://tuning/invite_tuning.tres.
## ver docs/notas/ui__board_ring__invite__invite_tuning.md#cabecalho

## A CHAVE: desligado = grid acende como antes, selo da Forja volta a piscar
## sempre, chão com cor. Só vale com o anel ligado (tela sem dock).
@export var enabled: bool = true
## Também na aula (TUTORIAL e partida de ensino)? A guia tem setona própria.
@export var in_lessons: bool = false

@export_group("Onda")
## Velocidade da onda, em pixel de MUNDO por segundo (a tela é zoom 2).
@export var speed: float = 360.0
## Espera entre a janela abrir e a onda sair do herói.
@export_range(0.0, 1.0, 0.01) var lead: float = 0.05
## Parado sem tocar por isto (segundos), a onda sai de novo. 0 = só na abertura.
@export_range(0.0, 15.0, 0.1) var idle_seconds: float = 3.0
## Intervalo mínimo entre uma onda e a seguinte enquanto ele segue parado.
@export_range(0.5, 10.0, 0.1) var repeat_seconds: float = 2.8
## O ANEL que sai do herói: até onde vai (mundo), espessura, força no começo.
@export var ring_reach: float = 520.0
@export_range(0.5, 6.0, 0.5) var ring_width: float = 1.5
@export_range(0.0, 1.0, 0.05) var ring_alpha: float = 0.5
## Quanto a cor do time puxa pro branco no anel.
@export_range(0.0, 1.0, 0.05) var ring_whiten: float = 0.35

@export_group("O que o ouro paga")
## De quanto em quanto tempo rechecar quem dá pra EVOLUIR/CAPTURAR (nada por quadro).
@export_range(0.05, 1.0, 0.05) var scan_seconds: float = 0.25
## Brilho no chão da torre/Forja: cor, volume e respiração.
@export var glow_color: Color = Color(1.0, 0.83, 0.42)
@export_range(0.0, 1.0, 0.05) var glow_alpha: float = 0.55
@export_range(0.1, 3.0, 0.05) var glow_pulse_hz: float = 1.1
@export_range(0.0, 1.0, 0.05) var glow_pulse_depth: float = 0.45
## O PULINHO do selo (setinhas de EVOLUIR, selo da Forja): altura em mundo e pulos por segundo.
@export_range(0.0, 8.0, 0.5) var chip_bob: float = 3.0
@export_range(0.1, 3.0, 0.05) var chip_bob_hz: float = 1.2
## Quanto o selo da Forja cresce no pico do pulso.
@export_range(0.0, 0.4, 0.01) var chip_pop: float = 0.12

@export_group("Chão sem cor")
## O terreno perde cor na janela; torres, heróis, núcleo e grid seguem coloridos.
@export var ground_enabled: bool = true
## 1 = cor de sempre, 0 = cinza puro.
@export_range(0.0, 1.0, 0.05) var ground_saturation: float = 0.4
## Brilho do chão junto (a lane já escurece pelo BuildFocus).
@export_range(0.3, 1.2, 0.01) var ground_brightness: float = 0.92
@export_range(0.0, 2.0, 0.05) var ground_fade_in: float = 0.35
@export_range(0.0, 2.0, 0.05) var ground_fade_out: float = 0.25
