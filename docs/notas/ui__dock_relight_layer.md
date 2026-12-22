# Notas de `scripts/ui/dock_relight_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
dock_relight_layer.gd — os botões da dock RELIGANDO EM CASCATA quando a
fase de combate acaba (2026-09-06).

─── DE ONDE VEIO ───
Pedido do usuário: "o botão de INTERROMPER que fica piscando quando pode
ser usado me deu uma ideia... no turno de combate os botões da dock estão
desligados; na volta do turno, onde eu posso agir de novo, quero um efeito
como se eles estivessem religando em cascata, de cima pra baixo, mexendo no
tamanho deles — usando as camadas que a gente tem de botão + ícone +
bordas, efeito de cebola".

Em 2026-09-28, a pedido do usuário, a cascata visual da dock foi desligada por
padrão (`RelightTuning.buttons_enabled = false`): a virada agora anima só o
grid do chão. O código da dock continua disponível se essa chave for ligada.

A separação decisão/combate (ver scripts/match/turn_phase.gd) ensinou o
jogador a NÃO olhar pro dock durante a luta. O preço disso é que a volta do
turno virava um evento invisível: os botões simplesmente estavam claros de
novo na próxima vez que ele olhasse. Isto aqui dá um INSTANTE a essa volta —
e a cascata de cima pra baixo faz o olho descer o dock inteiro, que é
exatamente o caminho que ele precisa percorrer pra escolher a ação.

─── AS TRÊS CAMADAS DE UM BOTÃO ───
  1. BORDA  — as cascas saindo do retângulo (ver OnionRing), desenhadas
              AQUI, por cima da HUD, porque elas passam POR FORA do botão e
              um filho dele seria cortado pelo clip_contents.
  2. ÍCONE  — pula um pouco mais que o botão (ver TUNING.icon_pop). É a
              camada que dá a sensação de "peça mecânica assentando".
  3. BOTÃO  — sai do cinza morto pro tint normal (ver `tint`) com um clarão
              por cima no auge, e um pop de escala.

─── QUEM MANDA NO TINT ───
O `modulate` dos botões é reescrito TODO QUADRO por MatchUI._update_ui (é
lá que moram armado/guardado/apagado). Brigar com isso seria perder. Então
este arquivo não escreve tint nenhum: MatchUI PERGUNTA (ver `tint`) e
continua sendo o dono da linha. Escala e ícone, sim, são daqui — ninguém
mais mexe neles.

Nasce em MatchUI._make_ui, antes da TurnPhaseDock (que desenha a moldura de
fase e tem que ficar por cima). Ver scripts/fx/relight_wave.gd pro relógio.
```

<a id="locked"></a>
## `locked`

```
O cinza de "não é a sua vez". A COR mora no Inspector (RelightTuning.
locked_tint, ver o comentário lá) desde 2026-09-06 — ela virou um botão de
ajuste de RITMO, não uma constante de estilo: o quanto o dock apaga é o
quanto o jogador para de vigiá-lo durante o combate.

Continua sendo lida daqui por todo mundo (MatchUI, os selos de carga do
INTERROMPER) porque são vários arquivos usando a MESMA cor: lá ela apaga o
dock na fase de combate, aqui ela é o PONTO DE PARTIDA de cada botão que
ainda não acendeu. Duas cópias divergiriam no primeiro ajuste.
```

<a id="step-tolerance-px"></a>
## `STEP_TOLERANCE_PX`

```
Dois botões estão no MESMO DEGRAU se os centros deles estão a menos disto
de distância vertical. Os dois docks usam os mesmos offsets (ver
MatchHUD.tscn), então na prática isto só existe pra tolerar um ajuste de
1 ou 2px no layout sem quebrar o pareamento esquerda/direita.
```

<a id="buttons-cache"></a>
## `_buttons_cache`

```
A lista de botões e o atraso de cada um. Montados UMA vez (o layout do dock
não muda no meio da partida) em vez de varrer a árvore duas vezes por
quadro — a onda roda no quadro mais caro do turno (a janela abrindo, com o
congelamento e as placas de revelação nascendo juntos), então tudo que dá
pra não fazer ali, não se faz.
```

<a id="tint"></a>
## `tint`

```
─────────────────────── O QUE MATCHUI PERGUNTA ───────────────────────
Cor final do botão, dado o tint que MatchUI já decidiu (`base`: branco,
âmbar de armado, cinza de guardado...). Fora da onda devolve `base` intacto
— nenhum efeito colateral no resto da partida.

Durante a onda: o botão que a frente ainda NÃO alcançou continua no cinza
de fase travada, mesmo com a fase já aberta. É essa mentirinha de alguns
quadros que constrói a cascata — sem ela todos acenderiam juntos e só as
bordas/escala fariam o efeito.
```

<a id="bloco-6"></a>
## `bloco-6`

```
O botão de ULTIMATE tem dono próprio de escala/modulate
(HeroUltimateButtonFx, que reescreve os dois TODO quadro conforme a
carga). Escrever escala aqui também seria dois donos brigando pelo
mesmo campo — e quem ganha depende da ordem da árvore, que é o tipo
de bug que só aparece meses depois. Ele fica de fora da escala e
continua ganhando as cascas no _draw, que são só desta camada.
```

<a id="rebuild-delays"></a>
## `_rebuild_delays`

```
Agrupa os 10 botões por ALTURA e dá um degrau a cada altura: o par de cima
(ULTIMATE e EMOTE) sai em 0, o par seguinte em step_seconds, e assim por
diante. Os dois docks acendem juntos degrau a degrau — foi exatamente o que
o usuário pediu ao ver a primeira versão, que era contínua pela altura em
pixel e por isso acendia esquerda e direita em tempos ligeiramente
diferentes e sem "batida".

No fim, entrega a FRENTE pro relógio (ver RelightWave.set_front): do centro
do primeiro degrau ao do último, no tempo que os degraus levam. É o que faz
o chão acender na mesma linha descendo.
```
