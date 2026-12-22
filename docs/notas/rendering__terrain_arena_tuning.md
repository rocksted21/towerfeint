# Notas de `scripts/rendering/terrain_arena_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
terrain_arena_tuning.gd — ARENA ÚNICA + ADORNO POR HERÓI (2026-09-08).
Instância padrão em res://tuning/terrain_arena_tuning.tres.

O PROBLEMA (relato do usuário, com print): cada herói trazia o terreno DELE
pra própria metade, e os biomas não conversam — cemitério cinza de um lado,
campina verde do outro, cortados por uma reta no meio do mapa. "Parece que a
tela está dividida."

A SAÍDA: separar o CHÃO do ADORNO.
 - CHÃO (arena): uma cena só, espelhada nos dois lados. Sem costura porque
   não existe emenda entre biomas diferentes.
 - ADORNO: as camadas "Adornos_*" (+ os props/velas) continuam POR HERÓI, só
   na metade dele. É o que mantém a identidade — o vampiro joga num pântano
   de slime e a metade dele tem tumbas.

Nada aqui foi jogado ainda — o Inspector existe pra o usuário calibrar sem
código novo (ver [[feedback_tunable_via_inspector]]).
```

<a id="bloco-2"></a>
## `bloco-2`

```
A arena é o terreno de UM dos dois heróis em jogo, escolhido pelo PAR
(ver TerrainArena._arena_hero_id). Determinístico: as duas máquinas de
uma partida online chegam no mesmo bioma sem trocar recado nenhum, que é
o mesmo problema que a música já teve (ver NetManager.music_received).
Efeito colateral bom: cada confronto ganha "o lugar dele" — vampiro vs
orc sempre no mesmo campo.
```

<a id="bloco-3"></a>
## `bloco-3`

```
A arena é o terreno do herói do time AZUL. Numa partida local o jogador
É o azul, então na prática é "o campo de quem eu escolhi": escolho o
Zarak infernal e caio no terreno dele, escolho a vampira e caio no dela.

"Azul" e não "player_hero" cru por causa do online: cada máquina chama
de `player_hero` o herói DELA, então usar isso direto daria arenas
diferentes nos dois lados da mesma partida (ver o comentário de
PAR_DE_HEROIS). Quem é o azul as duas máquinas sabem — é o que
MatchConfig.online_local_team responde.
```

<a id="prefixo-adorno"></a>
## `prefixo_adorno`

```
Prefixo dos nós que contam como ADORNO dentro de uma cena de terreno. Tudo
que começa com isto viaja com o HERÓI; o resto é chão e viaja com a ARENA.
É prefixo e não caminho porque cada cena foi pintada numa sessão diferente,
com o nó em um lugar diferente da árvore.
```

<a id="agrupa-na-diagonal"></a>
## `agrupa_na_diagonal`

```
Tiles vizinhos na DIAGONAL contam como a mesma peça? Ligado, um esqueleto
desenhado em degrau sai inteiro; desligado, ele sai em pedaços. Ligado é o
que libera o usuário a pintar sem pensar em grade (ver a conversa: "eu devo
fazer 5 nodes de adornos_sair com o tamanho de 1 grid?" — não precisa).
```
