# Notas de `scripts/ui/wave_hold_plaque.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O AVISO DE TELA do JUNTAR (2026-09-14, pedido do usuário depois de jogar com
o botão pronto: "ta ruim esse aviso ficar somente no botão... deveria ter algo
bem na tela avisando o player que a wave vai ser guardada, usando as caixas de
aviso que temos no tutorial").

Ele tem razão pelo motivo mais simples: o dock é onde o DEDO está, e o campo é
onde o OLHO está. Um rótulo de 6 letras no canto inferior direito não compete
com a briga no meio da tela.

POR QUE NÃO REUSAR A PLACA DA GUIA DIRETO
BuildCallPlaque e CombatCallPlaque são acopladas ao coach (elas perguntam
`coach.combat_call_active()`, leem etapas, e vivem na CanvasLayer que o
FirstMatchCoach cria). O coach só existe na PRIMEIRA partida; este aviso vale
pra sempre. O que se reusa é a CASCA — CoachChrome, que é desenhador estático
puro (halo concêntrico + miolo + borda + Ls de canto + texto). Mesma língua
visual, zero acoplamento.

O FUNDO ESCURO É NOSSO, não do CoachChrome
O miolo do CoachChrome é a COR DO AVISO por cima do que estiver atrás. Verde
em cima da grama verde não lê — deu pra ver na primeira foto. Por isso o
_draw pinta TUNING.notice_backdrop antes da casca, na mesma tinta do fundo dos
botões do dock.
```

<a id="watch-state"></a>
## `_watch_state`

```
Dispara na BORDA do estado, não todo quadro. Duas bordas merecem placa:

  armou (false -> true)   "LEVA PRESA / NADA NASCE ESTE TURNO"
  soltou (held -> 0)      "LEVA DOBRADA / SAI TUDO JUNTO"

Segurar é decisão do jogador e ele precisa saber que pegou. Soltar acontece
SOZINHO na virada seguinte — e é justamente por ser sozinho que precisa ser
anunciado: ninguém apertou nada, mas o dobro de corpos entrou no campo.

  desfez (armed cai SEM virar leva presa)   "DESFEITO / A LEVA NASCE NORMAL"

A borda de "guardou de verdade" (held 0 -> 1, a virada em que nada nasce) NÃO
tem placa de propósito: o campo vazio já conta, e um terceiro aviso no mesmo
ciclo vira ruído.

O DESFAZER virou placa em 2026-09-14 (2ª passada da placa), quando o usuário
jogou: "quando clica de novo pra não fazer mais, não aparece nenhum aviso que
foi desfeita a ordem". Eu tinha deixado de fora achando que o botão voltando
pra JUNTAR bastava — é o MESMO erro do rótulo fixo, e pelo mesmo motivo: o
dedo está no dock, o olho está no campo.

A ARMADILHA DESTA BORDA: na virada em que a leva é presa de verdade, `armed`
TAMBÉM cai (ver WaveHold._resolve_team). O que separa os dois casos é o
`held <= _was_held` — desfazer não mexe no held, guardar sobe ele. Sem essa
guarda, toda leva guardada anunciaria "DESFEITO" logo depois de "LEVA PRESA".

A COR do desfazer não é o verde: verde quer dizer "está guardado". Cinza
claro é o "voltou ao normal", e evita o vermelho, que no dock já é o
INTERROMPER.
```

<a id="camada"></a>
## `camada`

```
CanvasLayer própria (WaveHoldNoticeLayer), criada em MatchBootstrap junto do
WaveHold. Layer 7: acima da HUD da partida, abaixo da guia (8), do
TutorialLayer (9) e da tela de fim (10).

RELÓGIO DE PAREDE em tudo (Time.get_ticks_msec, nunca o delta do _process): a
placa nasce durante a janela de decisão, e lá Engine.time_scale é 0 — o delta
seria zero e o fade nunca correria. Mesma armadilha de
[[feedback_frozen_block_wall_clock]]. Vale também pra respiração dos Ls.
```
