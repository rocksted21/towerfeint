extends Resource
class_name WaveHoldTuning
## wave_hold_tuning.gd — os números do JUNTAR (ver scripts/match/wave_hold.gd)
## num Resource editável pelo Inspector, regra do projeto.
## Instância padrão em res://tuning/wave_hold_tuning.tres.
## ver docs/notas/match__wave_hold.md#tuning

## Desligado = o jogo volta a ser o de antes: toda torre cospe toda virada e o
## botão some do dock.
@export var enabled: bool = true

## Quantas viradas dá pra guardar. 1 é o desenho pedido: você passa UMA virada
## sem reposição e na seguinte sai tudo junto. Acima de 2 vira bola de neve —
## quem está ganhando guarda até ter exército pra atropelar sozinho.
@export_range(1, 3, 1) var max_held: int = 1

## Quanto vale CADA leva guardada na hora de sair. 1.0 é troca limpa: o que
## não saiu numa virada sai na outra e a leva sai dobrada (a desta virada mais
## a presa), nada se perde nem se cria. Acima de 1 premia o risco de ter
## passado uma virada sem reposição.
@export_range(1.0, 3.0, 0.25) var release_multiplier: float = 1.0

## O JUNTAR fica disponível desde a primeira virada? Ligando isto, ele só
## aparece depois desta virada — serve pra não jogar mais um verbo em cima de
## quem ainda está aprendendo a construir.
@export_range(0, 20, 1) var first_beat: int = 0


@export_group("IA")
## A IA usa o JUNTAR? Desligado, ela joga como sempre jogou e o verbo é só do
## jogador — útil pra medir a mecânica sozinho antes de o PC também usar.
@export var ai_enabled: bool = true

## Quantos CORPOS vivos a IA precisa ter em campo pra guardar a leva. É o
## gatilho certo porque é a leitura de "a frente está saturada": com a lane
## entupida mais um pelotão morre no mesmo ponto, e só um pico atravessa.
@export_range(1, 30, 1) var ai_min_bodies: int = 10


@export_group("Aviso na tela")
## O aviso em placa, no meio do campo (ver scripts/ui/wave_hold_plaque.gd).
## Desligado, o único sinal volta a ser o rótulo do botão — que o usuário já
## disse ser pouco: "ta ruim esse aviso ficar somente no botão".
@export var notice_enabled: bool = true

## Quanto tempo a placa fica de pé, em segundos de RELÓGIO DE PAREDE. Ela
## nasce durante a janela de decisão, onde o mundo está congelado.
@export_range(0.5, 6.0, 0.1) var notice_seconds: float = 2.0
@export_range(0.0, 1.0, 0.02) var notice_fade_in: float = 0.14
@export_range(0.0, 1.0, 0.02) var notice_fade_out: float = 0.25

## Deslocamento vertical a partir do CENTRO da tela. Negativo sobe. O padrão
## põe a placa acima da linha de frente, onde o olho já está.
@export_range(-300.0, 300.0, 2.0) var notice_nudge_y: float = -70.0
## Folga mínima até a borda: os docks laterais têm 112px de largura.
@export_range(0.0, 200.0, 2.0) var notice_edge_margin: float = 120.0

## REGRA ZERO (ver CLAUDE.md): não coube grande, resume a frase — nunca
## diminui a fonte.
@export_range(18, 44, 1) var notice_head_size: int = 26
@export_range(16, 32, 1) var notice_body_size: int = 18
@export_range(0.0, 24.0, 1.0) var notice_line_gap: float = 6.0
@export_range(4.0, 40.0, 1.0) var notice_padding: float = 16.0

## FUNDO ESCURO por baixo do miolo. Sem ele a placa é verde translúcido em
## cima da GRAMA VERDE e o texto perde o contraste (visto na primeira foto).
## Mesma tinta do fundo dos botões do dock, pra falar a mesma língua.
@export var notice_backdrop: Color = Color(0.04, 0.05, 0.09, 0.88)

## O QUE ESTÁ ESCRITO. Curto porque é jogo de celular e ninguém lê (ver
## [[feedback_regra_de_ouro_texto_curto]]): duas linhas, verbo na primeira.
@export var notice_hold_head: String = "LEVA PRESA"
@export var notice_hold_body: String = "NADA NASCE ESTE TURNO"
@export var notice_release_head: String = "LEVA DOBRADA"
@export var notice_release_body: String = "SAI TUDO JUNTO"
@export var notice_undo_head: String = "DESFEITO"
@export var notice_undo_body: String = "A LEVA NASCE NORMAL"

## O desfazer NÃO é verde: verde quer dizer "está guardado". Cinza claro é o
## "voltou ao normal" — e evita o vermelho, que no dock já é o INTERROMPER.
@export var notice_undo_color: Color = Color(0.80, 0.84, 0.92)

