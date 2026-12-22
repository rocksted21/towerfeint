# Notas de `scripts/ui/first_match/match_start_call.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-28, pedido do usuário: "no início de cada jogo aparecer o filminho
inicial do tutorial mostrando que tem que atacar o núcleo inimigo... ela
trava por 10 segundos... modificar de um jeito que se os dois players
construírem a primeira torre esse aviso desapareça... e também um jeito de
colocar que é pra construir a primeira torre na zona de construção... casar
esses dois quando começar o jogo".

O QUE É: a abertura de TODA partida (fora da aula e fora do aparelho do
veterano na partida de ensino) junta três peças que já existiam:
  - a PLACA da 1ª torre em cima do herói (BuildCallPlaque, sem mudança);
  - o FILMINHO (CombatDemoFilm): tropa marcha, bate e derruba o núcleo —
    "ASSIM VOCÊ VENCE";
  - a SETONA (CoreArrowMarker) numa casa livre da zona de construção local
    (FirstMatchCoach._free_cell_rect), só com o anel fechado e enquanto a
    placa ainda pede a torre.

NÃO PARA O MUNDO. A etapa "spawn" da aula segurava 10 s (holding_time);
aqui nada entra em holding_time e o véu escuro do filme é
`start_film_dim_alpha` (0). O filme sai da frente enquanto o jogador escolhe
(anel/menu/mira abertos) e volta depois.

QUANDO SOME: os DOIS lados com torre ERGUIDA em game.towers (a Forja neutra
ou capturada não conta). Varredura a cada 0,5 s (SCAN_MS). No solo a torre
da IA entra logo depois da sua; no online espera a do outro jogador.
Teto de segurança opcional: `start_film_max_seconds` (0 = sem teto).

CHAVES (first_match_coach_tuning.tres, grupo "Filminho da tropa" →
"Abertura de TODA partida"): start_film_enabled, start_film_delay (1 s
depois que a entrada do Turno Zero sai), start_film_dim_alpha,
start_film_max_seconds. Posição/tamanho da janelinha = os film_* de sempre.

A tropa do filme (Esqueleto.tscn) carrega no boot da partida via LazyArt
(MatchStartCall._init), não no primeiro quadro do aviso.
Backup: ../backups/fix-especial-rainha-abertura-2026-09-28/
```

<a id="janela-desligada"></a>
## `janela-desligada` (2026-09-29)

```
Pedido do usuário (print da abertura): "tira esse modal preto ensinando a
destruir o núcleo". A janelinha preta do CombatDemoFilm saiu da abertura:
chave nova `start_film_window` (false) no first_match_coach_tuning.
A SETONA e o resto da abertura seguem iguais: `opening_active()` é o antigo
film_active() e continua segurando a BuildCallPlaque como antes
(coach.start_film_active). A tropa do filme não carrega mais no boot com a
janela desligada. A aula (etapa "spawn") não mudou.
Backup: ../backups/tirar-janela-filme-abertura-2026-09-29/
```
