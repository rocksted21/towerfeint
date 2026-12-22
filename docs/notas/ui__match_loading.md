# Notas de `scripts/ui/match_loading.gd` (scenes/ui/MatchLoading.tscn)

<a id="cabecalho"></a>
## `cabecalho`

```
match_loading.gd — a tela de load entre a escolha de herói e cena2.tscn
(2026-09-10, ver docs/TAREFA_musica_sob_demanda.md). Não existia NENHUMA
antes disso — as 5 portas (ver docs/notas/ui__match_load.md) trocavam de
cena direto pra cena2.tscn, e a primeira tropa/torre que precisava de arte
sob demanda (LazyArt) engasgava no meio do jogo.

REESCRITA EM 2026-09-12 em DUAS ETAPAS, a pedido do usuário ("ter duas
etapas: uma de loading normal e a outra de aguardando jogadores"). O
arquivo virou só o MAESTRO; o desenho mora em
scripts/ui/loading/loading_panel.gd e a espera em
scripts/ui/loading/loading_peer_gate.gd.

ETAPA 1 (barra JOGO) — os passos de load REAIS deste aparelho, um por vez,
com TUNING.step_frames quadros de respiro entre eles. A barra é o número de
passos cumpridos, não uma animação inventada:
  CENA     nós da tela anterior saíram (marca do MemProbe);
  PARTIDA  só na revanche/reinício: solta os caches da partida que morreu;
  MENU     solta os caches de Title/HeroSelect/BUILDS;
  MUSICA   resolve os nomes dos hinos e chama MusicManager.preparar_partida.
Cada passo é um `func` próprio, e não um lambda dentro do literal da lista:
lambda multilinha dentro de Dictionary dentro de Array é exatamente onde o
parser do GDScript morde.

ETAPA 2 (barra JOGADOR) — só no online. Espera o outro aparelho terminar a
etapa 1 dele antes de trocar de cena; ver
docs/notas/ui__loading__loading_peer_gate.md. Vale igual pra AULA: o
tutorial é a mesma cena2 com MatchConfig.teaching_match carimbado, então
esperar aqui é o que garante que a primeira lição não começa com o boneco do
veterano parado.

A SAÍDA da partida (MatchLoad.sair) usa a mesma tela com uma etapa só — não
há ninguém pra esperar.

TUDO aqui conta tempo por RELÓGIO DE PAREDE (Time.get_ticks_msec). Esta tela
pode nascer com Engine.time_scale em 0, herdado de um congelamento dramático
da partida que acabou de morrer; com o delta do _process a barra ficaria
parada e a espera nunca venceria.
```

<a id="preparar-menu"></a>
## `preparar-menu`

```
MusicManager.preparar_menu() (não mora aqui, mora em music_manager.gd —
ver docs/notas/audio__music_manager.md) é chamada no _ready() de
title_screen.gd, hero_select.gd, lobby_screen.gd e codex_screen.gd, sempre
IMEDIATAMENTE antes do play("Menu") que já existia. As 4 cobrem por
transitividade todo caminho que "volta pro título/loadout" que a tarefa
pedia (seção 4.4): tutorial e fim de partida mandam pra Title.tscn,
options e net_endgame mandam pra HeroSelect.tscn/Title.tscn — nenhum
desses precisou de uma chamada própria.
```
