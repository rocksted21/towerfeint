# Notas de `scripts/heroes/hero_anthem_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_anthem_system.gd — o HINO (pedido do usuário 2026-09-02): "fiz as
músicas dos 4 heróis, o nome deles repete em vocal — quero que o time
RIVAL ouça o nome do herói tocando"). Castável na célula do evento central
(mesma âncora da Relíquia/Célula de Atributo, ver MapEventSystem.event_
cell) — ROUBA a trilha de fundo da partida inteira pro hino do herói, e a
deixa lá até alguém trocar de novo (ver MusicManager.play_hero_anthem/
_anthem_locked): é a "briga de ego" que o usuário pediu, não um timer que
volta sozinho.

RESOLVE NA HORA, sem esperar o herói chegar nem sustentar cast nenhum
(2026-09-05, pedido do usuário: "eu não quero esse turno adicional do
herói parado ali" — pedido feito olhando célula/relíquia, mas que valeu
pro hino também, já que ele era o pior caso: chegar lá NÃO bastava, ainda
precisava sustentar PROJECT_TICKS viradas de canto antes de completar).
`claim(team)` é chamado direto por
arcane_feint_match._consume_blue_queued_order no instante em que a ordem
sai da fila — não mais por ritual_system._complete_project (o caminho de
ritual/projeto com barra, cast ring, pausa e cancelamento pelo INTERROMPER
que o resto dos rituais usa nunca chega a rodar pro hino: sem ritual em
andamento, não há o que interromper, e o herói nem chega a sair andando
(arcane_feint_match._consume_blue_queued_order intercepta ANTES de chamar
ritual_system._begin_order) — ele canta do lugar onde já está. Quem marca
visualmente "o hino é deste time agora" continua sendo só o músico NPC
plantado na célula do evento (ver _spawn_busker). `target_cell()` continua
vivo só pra order_planning montar o alvo da ordem (o "SEM ESPAÇO" de
_order_requires_adjacent_cell/_find_free_adjacent_cell também ainda roda em
cima dele — resto herdado do modelo antigo, inofensivo: só bloqueia o clique
se a célula central estiver cercada, o que não deveria acontecer no mapa
atual).

─── ESCOPO 2026-09-02 ───
Só o time AZUL (jogador) casta hino — mesma limitação de HeroUltimateSystem
(`TEAM := "blue"` lá): a IA não responde com o hino dela ainda. `claim`
aceita `team` e resolve o herói certo mesmo assim (lê MatchConfig.ai_hero
pro vermelho, índice 0 sempre) só pra não quebrar no dia em que a IA ganhar
essa resposta — mas hoje ninguém chama isto com team == "red".
```

<a id="dance-scene"></a>
## `DANCE_SCENE`

```
DUPLA NA CÉLULA DO EVENTO (reescrito — pedido do usuário: "eu só queria tunar
o hino que nós já temos"). Antes plantava só o SPRITE de um violonista
(folha `Animation_Lute_player_full.png`). Agora instancia a CENA INTEIRA
res://scenes/NPCs/tocando.tscn — que o usuário montou com `guitarrista`
(violonista) + `jacare` (dançarino) — removendo só os dois TileMapLayer de
chão de taverna que vêm junto (`Taverna`/`Taverna2`, era o cenário do teste
do usuário, não o produto). O herói dança a pose de vitória no meio deles
(ver MatchRenderer._draw_hero, ramo `dancing`, e is_dancing() abaixo).
```

<a id="target-cell"></a>
## `target_cell`

```
Célula-alvo da ordem: a própria Relíquia. O herói para do lado dela (ver
ritual_system._find_free_adjacent_cell, a mesma busca de "vaga ao lado" que
torre/captura/profanação já usam) — exatamente o "único spot vazio que dá
pro herói ir" que o usuário pediu pra reaproveitar, sem inventar célula
nova nem sistema de colisão novo.
```

<a id="claim"></a>
## `claim`

```
Chamado quando o ritual de hino COMPLETA. Toma a trilha (crossfade dentro
de MusicManager) e estoura o nome do herói no centro da tela pros dois
lados verem — o "aparecer o nome dele na lane" que o usuário pediu, junto
com a música.
```

<a id="bloco-5"></a>
## `bloco-5`

```
TIMESTOP antes de trocar de disco (pedido do usuário 2026-09-02):
res://audio/Tempo_Stop.mp3 — o mesmo som usado no grito do Ultimate (ver
HeroUltimateSystem._begin) — como se o tempo parasse um instante pra
trocar a trilha, transição mais encorpada que um corte seco.
```

<a id="bloco-6"></a>
## `bloco-6`

```
Estado replicável (padrão de game.event_grab — ver CLAUDE.md item 1): o
host escreve, viaja no retrato, e sync_band() cria/segue/libera o nó da
dupla nos DOIS lados a partir dele. `beat` marca o prazo curto do
tabuleiro (a trilha continua tocando depois).
```

<a id="sync-band"></a>
## `sync_band`

```
Cria / segue / libera o nó da dupla de tocando.tscn a partir de
game.anthem_dance_band. Chamado todo frame no CLIENTE (net_match.client_
process) e nos momentos-chave no host (claim / on_beat_start) — mesmo
desenho de EventGrab.sync_visuals. game.anthem_dance_band vazio = ninguém
tocando.
```

<a id="on-beat-start"></a>
## `on_beat_start`

```
Chamado por game._start_beat a cada virada nova — derruba a dupla assim que
o turno em que ela nasceu vira passado. `beat` já foi incrementado pra
virada nova ANTES desta chamada (ver _start_beat), então "> _band_spawn_beat"
é exatamente "não é mais o turno do cast". SÓ RODA NO HOST; o cliente vê
game.anthem_dance_band esvaziar pelo retrato e sync_band() solta o nó.
```

<a id="is-dancing"></a>
## `is_dancing`

```
O herói deste time está PLANTADO na célula do evento cantando o hino (chegou
e está sustentando o projeto "hero_anthem"). Lido por MatchRenderer._draw_
hero pra trocar a pose por dança, e serve pros dois lados: no cliente
game.blue_project/_hero_cell chegam no retrato.
```

<a id="announce"></a>
## `_announce`

```
O nome do herói estourando no centro da tela — mesmo efeito visual do leque
de emote (ver EmoteSystem._show_popup: nasce pequeno e transparente, salta
um pouco maior que o final, acomoda, segura e desvanece). CÓPIA
deliberada, não chamada: emote é puramente cosmético e não deve depender de
nada que aconteça aqui, e este grito segura mais tempo na tela (custou uma
virada inteira e é visível dos dois lados da mesa, não é um clique livre).
```
