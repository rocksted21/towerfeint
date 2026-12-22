extends Resource
class_name NetMatchTuning
## net_match_tuning.gd — ritmo do sync online (host -> cliente), editável pelo
## Inspector sem mexer em código (regra do projeto: valor de tuning vira
## Resource/.tres, não const espalhada pelo script). Instância padrão em
## res://tuning/net_match_tuning.tres, carregada via preload em net_match.gd —
## mesmo padrão de TroopVisualTuning/ComebackLaneTuning.
## ver docs/notas/net__net_match_tuning.md#cabecalho

## Quantos retratos por segundo o HOST manda pro cliente.
## ver docs/notas/net__net_match_tuning.md#snapshots-per-second
@export var snapshots_per_second: float = 15.0

## A cada quantos retratos o host manda o TABULEIRO INTEIRO (keyframe) em vez de só a…
## ver docs/notas/net__net_match_tuning.md#keyframe-every-n-snapshots
@export var keyframe_every_n_snapshots: int = 0

## ─────────── CONTROLE DE FLUXO DO RETRATO (2026-09-06) ─────────── Quantos retratos…
## ver docs/notas/net__net_match_tuning.md#stream-window
@export var stream_window: int = 3

## TETO da janela quando a linha é lenta.
## ver docs/notas/net__net_match_tuning.md#stream-window-max
@export var stream_window_max: int = 8

## Sem NENHUMA confirmação por este tempo, o host destrava na marra e recomeça por um…
## ver docs/notas/net__net_match_tuning.md#stream-ack-timeout-seconds
@export var stream_ack_timeout_seconds: float = 1.2

## TRAVA DA VIRADA: quanto o host espera o cliente confirmar o fim do combate
## antes de abrir a virada seguinte. 0 desliga.
## ver docs/notas/net__net_turn_gate.md#cabecalho
@export_range(0.0, 10.0, 0.5) var turn_gate_max_seconds: float = 3.0

## Escreve uma linha de rede no HUD de depuração (ver…
## ver docs/notas/net__net_match_tuning.md#debug-hud-net
@export var debug_hud_net: bool = true

## Ver _TOWER_FX_STRIDE (comentário original) em net_match.gd — a cada quantos
## retratos o host recalcula o estado visual íntimo das torres (caixão do
## Vampiro fechado/aberto/vazio, névoa, animação do cultista...).
@export var tower_fx_stride: int = 3

## Teto de sons de tiro único guardados por retrato (ver record_sfx em
## net_match.gd) — trava um pico de combate pra não estourar o pacote.
@export var max_sfx_per_snapshot: int = 24

## Mesmo teto, pros EFEITOS visuais (projétil, bote, cone...).
## ver docs/notas/net__net_match_tuning.md#max-vfx-per-snapshot
@export var max_vfx_per_snapshot: int = 24

## PRECISÃO das posições no retrato — ver float_quantum abaixo.

## DIAGNÓSTICO (2026-09-03): liga um print periódico em host_stream() com nº de…
## ver docs/notas/net__net_match_tuning.md#debug-log-stream-stats
@export var debug_log_stream_stats: bool = false
## 40 desde 2026-09-06 (era 20): com o envio a 20/s, 20 dava um print por
## segundo. 40 devolve o print a cada ~2s, que é a cadência em que ele foi
## lido pela primeira vez.
@export var debug_log_stream_every_n: int = 40

## DIAGNÓSTICO (2026-09-03): imprime uma linha em CADA ponta do canal de pausa (quem…
## ver docs/notas/net__net_match_tuning.md#debug-log-pause
@export var debug_log_pause: bool = true

## Quantiza (arredonda) todo float do retrato antes de mandar — ver…
## ver docs/notas/net__net_match_tuning.md#float-quantum
@export var float_quantum: float = 0.01

## ─────────── JITTER BUFFER DO CLIENTE (2026-09-22, refeito 2026-09-23) ───────────
## O cliente desenha as tropas ATRASADO de propósito, no relógio do HOST
## (estampa "hms" do retrato), interpolando entre as amostras que cercam o instante.
## ver docs/notas/net__net_troop_buffer.md#cabecalho

## Atraso de partida (ms), antes de haver chegada medida. Depois ele segue a linha.
@export var interp_delay_ms: float = 110.0

## Folga (ms) somada ao pior caso medido (intervalo + atraso de chegada).
@export var interp_margin_ms: float = 20.0

## Quão rápido (ms por segundo) o buffer ESQUECE um engasgo e volta a encolher.
## Baixo = aguenta Wi-Fi que engasga toda hora; alto = responde mais cedo.
@export var interp_peak_decay_ms_per_second: float = 30.0

## Piso e teto do atraso (ms). O teto é o que separa "amortece o tranco" de
## "o jogo responde tarde".
@export var interp_delay_min_ms: float = 60.0
@export var interp_delay_max_ms: float = 300.0

## Quanto o relógio de desenho pode frear/acelerar pra mudar de atraso (0.1 = 10%).
@export var interp_delay_slew: float = 0.1

## Diferença acima disso (ms) pula seco em vez de deslizar (começo, reconexão).
@export var interp_resync_ms: float = 600.0

## Janela (ms) em que se procura o retrato que chegou MAIS RÁPIDO (a referência).
@export var interp_offset_window_ms: float = 4000.0

## 0 = desliga o jitter buffer e volta ao alcance exponencial antigo (corre
## atrás do último retrato recebido). Rede de segurança pra comparar no
## celular sem reexportar.
@export var interp_buffer_enabled: bool = true

## JANELA DE REVELAÇÃO (os 3s de "o que cada herói vai fazer" no começo da virada)…
## ver docs/notas/net__net_match_tuning.md#reveal-min-client-seconds
@export var reveal_min_client_seconds: float = 1.5

## DIAGNÓSTICO (2026-09-03) — o caso do "aviso de LEILÃO não aparece pro cliente".
## ver docs/notas/net__net_match_tuning.md#debug-log-dual-confirm
@export var debug_log_dual_confirm: bool = true

## ─────────── PULSO DE REDE DENTRO DA JANELA PARADA (2026-09-06) ─────────── Ver…
## ver docs/notas/net__net_match_tuning.md#freeze-pulse-enabled
@export var freeze_pulse_enabled: bool = true

## De quanto em quanto tempo a rede respira, em segundos de PAREDE.
## ver docs/notas/net__net_match_tuning.md#freeze-pulse-seconds
@export var freeze_pulse_seconds: float = 0.0

## Quantos retratos por segundo o host manda DENTRO da janela de decisão (fora dela…
## ver docs/notas/net__net_match_tuning.md#freeze-snapshots-per-second
@export var freeze_snapshots_per_second: float = 6.0

## Quantos QUADROS seguidos de tempo normal cada pulso entrega.
## ver docs/notas/net__net_match_tuning.md#freeze-pulse-frames
@export var freeze_pulse_frames: int = 1

## Que FRAÇÃO do tempo de parede o pulso entrega ao motor (ver…
## ver docs/notas/net__net_match_tuning.md#freeze-pulse-time-fraction
@export var freeze_pulse_time_fraction: float = 1.0

## ─────────── PLATEIA (2026-09-25) ─────────── Quantos segundos quem ASSISTE vê
## atrás da partida (colchão contra engasgo; ver net_spectators.gd).
## ver docs/notas/net__net_match_tuning.md#watch-delay-seconds
@export var watch_delay_seconds: float = 1.0

## Retratos por segundo pra plateia. Menos que o do convidado: quem assiste
## não joga, e cada retrato é upload a mais do celular de quem simula.
## ver docs/notas/net__net_match_tuning.md#watch-snapshots-per-second
@export var watch_snapshots_per_second: float = 5.0

## Espera mínima entre dois TABULEIROS INTEIROS pra plateia (espectador novo
## ou que perdeu o fio). Protege o upload de quem simula.
## ver docs/notas/net__net_match_tuning.md#watch-keyframe-min-seconds
@export var watch_keyframe_min_seconds: float = 1.0

## TORCIDA: quantas reações cada espectador manda por virada (o dono conta).
## ver docs/notas/net__net_match_tuning.md#watch-reacts-per-beat
@export var watch_reacts_per_beat: int = 2

## Quanto tempo os botões de reação ficam na tela de quem assiste depois de
## um lance (ERA FEINT!, interromper, dano grande no núcleo).
## ver docs/notas/net__net_match_tuning.md#watch-react-window-seconds
@export var watch_react_window_seconds: float = 4.0

## "Dano grande": o núcleo perdeu pelo menos isto de vida dentro da janela
## abaixo. Vale uma vez por núcleo por virada.
## ver docs/notas/net__net_match_tuning.md#watch-react-core-damage
@export var watch_react_core_damage: int = 3
@export var watch_react_core_window_seconds: float = 3.0
