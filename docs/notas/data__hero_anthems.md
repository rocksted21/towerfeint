# Notas de `scripts/data/hero_anthems.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_anthems.gd — registro herói -> HINO (a música de provocação, pedido do
usuário 2026-09-02: "fiz as músicas dos 4 heróis, com o nome deles gravado
em vocal, quero que o time RIVAL ouça o nome do herói tocando"). Mesmo
espírito de hero_ultimates.gd: só a TABELA mora aqui — texto e o NOME DO NÓ
MusicTrack (não o arquivo — ver scenes/audio/MusicManager.tscn, nós
"Hino_<Herói>"/"Hino_<Herói>_VarianteN": arraste o mp3 pelo Inspector lá,
igual Partida_Calma/Partida_Agressiva já funcionam. Nenhum caminho de
arquivo preso em código — pedido do usuário depois de eu ter guardado
`res://...` direto aqui na 1ª versão ("cadê o node das músicas dos herói no
music manager??").

A curva de desbloqueio lida por fora (ver ProgressionTuning.
anthem_unlock_wins e Progression.anthem_unlocked). O motor que TOCA a
música (a ordem de 1 virada, a posse da trilha até alguém trocar de novo)
mora em scripts/heroes/hero_anthem_system.gd.

─── LOADOUT (mesmo molde do ultimate) ───
Índice 0 é o HINO PADRÃO — sempre liberado, escolhido pra partida por
padrão. Do índice 1 em diante são VARIANTES do mesmo hino (tomadas
diferentes gravadas no Suno), desbloqueadas por VITÓRIAS COM AQUELE HERÓI
(ver ProgressionTuning.anthem_unlock_wins) — a mesma moeda do ultimate, faz
sentido junto: é orgulho por personagem. O jogador escolhe qual variante
leva pra partida na tela de herói (ver scripts/ui/hero_select/
anthem_loadout_row.gd), e a escolha vira MatchConfig.player_anthem_index.

─── O GRITO DO ULT (separado do hino) ───
Cada herói também tem UM clipe curto tocado por cima da trilha atual no
instante do ultimate (ver HeroUltimateSystem._begin/MusicManager.
play_ultimate_stinger) — não troca a trilha inteira, só um grito de 1-3s.
Mesmo padrão do hino agora (2026-09-02, pedido do usuário: "cadê o
ultimate ali nos nodes do music manager"): vive num nó "Ultimate" dentro do
MESMO HeroMusicGroup do herói (ver MusicManager.tscn, "Herois/Zarak/
Ultimate"...) — não precisa de entrada na LOADOUT, o nome do nó é sempre
"Ultimate" dentro do grupo de cada herói (ver ultimate_track_of).
```

<a id="track-for"></a>
## `track_for`

```
Caminho completo do nó MusicTrack em MusicManager.tscn (ex.:
"Herois/Zarak/Hino_Zarak_Variante1"), ou "" se o índice não existe (save
antigo / índice ainda travado — quem chama cai no índice 0 nesse caso,
mesma regra do ultimate). Os hinos moram dentro de um HeroMusicGroup por
herói (ver hero_music_group.gd, pedido do usuário 2026-09-02: "que
bagunça" — 17 faixas soltas na raiz viraram 4 grupos com dB próprio), e o
nome desse grupo é sempre o nome próprio do herói — a mesma fonte de
hero_name_of, então nunca diverge.
```

<a id="hero-name-of"></a>
## `hero_name_of`

```
O nome PRÓPRIO do herói (Zarak, Gorlas...). Lido de
MatchConfig.HERO_DISPLAY_NAMES (2026-09-02: virou o nome do CAMPEÃO em vez
do EXÉRCITO — "Horda Orc" virou "Gorlas" — então é a mesma fonte que o card
da tela de escolha usa; não guardamos um 2º nome aqui, pra nunca divergir).
```
