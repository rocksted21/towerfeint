# Notas de `scripts/progression/progression_manager.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
progression_manager.gd — autoload `Progression` (ver project.godot
[autoload] e scenes/progression/ProgressionManager.tscn).

É o único lugar que RESPONDE "isto está travado?". Ele junta três peças que
não se conhecem:
  ProgressionStore    os contadores crus no disco (user://progression.cfg)
  ProgressionTuning   as metas, num .tres editável no Inspector
  ProgressionCatalog  a leitura dos dados do jogo (variantes/ultimates/emotes)

É CENA (.tscn) e não script solto de propósito: só cena tem Inspector, e o
`tuning` abaixo precisa aparecer lá pro usuário trocar os números sem abrir
conversa (mesmo motivo de LightingManager ser cena).

Os quatro eixos têm moedas diferentes (decisão do usuário 2026-09-02):
  variante de torre -> construir/evoluir aquele ARQUÉTIPO N vezes
  ultimate extra    -> N vitórias COM AQUELE HERÓI
  variante de hino   -> N vitórias COM AQUELE HERÓI (mesma moeda do ultimate)
  provocação        -> NÍVEL DE CONTA (XP por partida, vitória vale mais)
```

<a id="account-level"></a>
## `account_level`

```
═══════════════════════════ NÍVEL DE CONTA ═══════════════════════════
O XP é acumulado pra sempre; o nível é derivado dele toda vez (não fica
salvo em separado). Assim, mexer na curva no Inspector recalcula o nível de
quem já jogava, em vez de deixar o save preso na curva antiga.
```

<a id="variant-loadout-entries"></a>
## `variant_loadout_entries`

```
As variantes que a seção TORRES do loadout deve LISTAR: todas as liberadas,
mais UMA travada — a próxima da fila (decisão do usuário 2026-09-02:
"aparece só a próxima, com nome oculto e a meta legível"). Devolve pares
{key, unlocked} na ordem do dicionário, pra linha não precisar reordenar
nada.

Chamava-se `variant_flyout_entries` até 2026-09-04, quando o flyout de
variante saiu da partida e esta lista passou a alimentar o loadout (ver
scripts/ui/hero_select/tower_loadout_row.gd). Mesma regra, outra tela.
```

<a id="selected-variant"></a>
## `selected_variant`

```
A variante que o jogador equipou naquele arquétipo PARA AQUELE HERÓI — a
build dele. Cai na PRIMEIRA da fila (a defensiva, ver
project_tower_variant_axis) quando não há escolha salva, quando a escolha
salva é de uma variante que ainda não está desbloqueada, ou quando é chave
de um arquétipo que não existe mais. Nunca devolve "": desde 2026-09-04 toda
torre construída sai com variante, porque não há mais como escolher uma
dentro da partida.

Herói sem entrada própria herda o save ANTIGO, de quando a build era única
pra todos (ver ProgressionStore.legacy_variants) — e ganha a entrada dele na
primeira troca. O DESBLOQUEIO continua sendo da conta: `variant_unlocked`
olha `builds_of(slot)`, que não separa por herói.
```

<a id="selected-variants"></a>
## `selected_variants`

```
O loadout inteiro de torres daquele herói, {arquétipo: variante}, pronto pra
ir pra MatchConfig.player_tower_variants. No online não precisa viajar: a
variante de cada torre vai dentro da própria ordem de construção (ver
net_match._pending_intent).
```

<a id="selected-ultimate-index"></a>
## `selected_ultimate_index`

```
Qual ultimate daquele herói vai pra partida. Sempre devolve um índice
VÁLIDO e DESTRAVADO — save antigo apontando pra um índice que não existe
mais (ou que a curva nova ainda não liberou) cai no 0 em vez de levar um
ultimate travado pro jogo.
```

<a id="equipped-emotes"></a>
## `equipped_emotes`

```
Os emotes que vão pro leque da partida. Filtra o que está travado (a curva
pode ter mudado depois do save) e, quando o jogador NUNCA escolheu, enche
os slots com os padrões pra o leque não nascer vazio.

O preenchimento vale só pro caso "nunca escolheu" (2026-09-03). Antes ele
rodava SEMPRE, e com isso a tela de provocações do Codex não conseguia
tirar nada do leque: o jogador tocava num emote equipado, set_equipped_emotes
gravava a lista com um a menos, e a leitura seguinte recompletava até 4 —
às vezes com o MESMO emote que ele tinha acabado de tirar, porque o
preenchimento anda na ordem do catálogo. O "toque para equipar ou tirar"
escrito na tela simplesmente não acontecia.

Tirar TODAS volta pro padrão, e não pro leque vazio: lista vazia no save é
indistinguível de "save novo", e um leque vazio na partida seria um botão
de provocação que abre em nada.
```

<a id="force-new-player"></a>
## `force_new_player`

```
═══════════════════════ EVENTO DA RUN (TURNO ZERO) ═══════════════════════
O sorteio da abertura só entra depois de um marco (ver
ProgressionTuning.event_unlock_wins/event_unlock_level). Antes dele a run
começa sem evento nenhum — quem lê esta resposta é TurnZeroSystem
._events_allowed(); o codex usa a mesma pra desenhar o eixo como "???".

ONLINE não pergunta aqui direto: lá vale o MENOR dos dois lados (basta um
iniciante na sala pra a partida rodar sem evento), e quem junta as duas
respostas é o lobby — ver lobby_screen._events_for_match.
TESTE DE MESA (2026-09-03): duas instâncias na MESMA máquina dividem o
mesmo user://progression.cfg, então as duas são a mesma conta — não dá pra
pôr veterano de um lado e novato do outro, que é justamente o caso que
precisa de teste (o modal NOVO JOGADOR, ver lobby_screen).

Dois jeitos de ligar, os dois só em build de debug e NENHUM deles toca no
disco (é máscara de leitura, não reset):
  - `-- --novato` na linha de comando, pra segunda instância nascer novata;
  - o interruptor MODO NOVATO nas Opções (ver
    scripts/ui/dev/new_player_switch.gd), pra ligar e desligar no meio do
    teste sem fechar o jogo.
```

<a id="accepts-beginners"></a>
## `accepts_beginners`

```
═══════════════════ ACEITAR NOVATO (preferência de conta) ═══════════════════
A DECISÃO PERMANENTE do jogador experiente: ele topa cair numa partida com
quem ainda está aprendendo? Custa a ele o evento da abertura, a escolha de
variante e um punhado de ouro (ver ProgressionTuning.veteran_gold_handicap).

Existe além do aviso NOVO JOGADOR (scripts/ui/lobby/new_player_prompt.gd)
porque um dia vai existir PROCURAR SALA: numa fila não há a quem perguntar
na hora — os dois são juntados e a partida começa —, então a resposta tem
que estar dada antes. Com sala por código os dois convivem: quem deixou
LIGADO não é perguntado, quem DESLIGOU recebe o aviso e pode abrir exceção
só naquela partida.

Ligado por padrão, senão o novato não acha com quem jogar.
```

<a id="tower-aim-default"></a>
## `tower_aim_default` / `set_tower_aim_default`

```
═══════════════════ MIRA PADRÃO DAS TORRES (2026-09-18) ═══════════════════
A ordem (ver TowerAim) que uma torre NASCE tendo, escolhida na aba TORRES
do loadout — não é desbloqueio, é preferência: as três ordens estão sempre
disponíveis, só a ESCOLHA muda. Lê/escreve store.chosen_tower_aims direto
(sem indireção por herói, ao contrário de selected_variant) porque a mira
padrão é de CONTA — mesma regra de "TORRES não recebe hero_id" do loadout.

`set_tower_aim_default` normaliza pela mesma TowerAim._key que o resto do
sistema usa e apaga a chave quando a escolha volta a ser PERTO, espelhando
como `game.tower_aims` trata a ordem padrão em partida (ver
docs/notas/towers__tower_aim.md#cabecalho) — ausência de chave custa menos
save do que gravar o caso mais comum toda vez.

ONDE PEGA: tower_build.gd::_start_tower_build lê isto no instante em que o
jogador escolhe o arquétipo pra construir (ver
docs/notas/towers__tower_build.md#pending-tower-aim).
```

<a id="tower-aim-common-default"></a>
## `tower_aim_common_default` — REMOVIDA em 2026-09-22

```
Existia só pra semear a prévia da faixa de MIRA no menu da célula vazia.
A faixa e o menu de CONSTRUIR no tabuleiro saíram (a mira agora é só do
loadout), então ela ficou sem chamador e foi apagada.
```

<a id="record-tower-built"></a>
## `record_tower_built`

```
═══════════════════════════════ REGISTRO ═══════════════════════════════
Chamado quando uma torre do JOGADOR fica pronta (ver RitualSystem
._complete_project). Só o lado azul e só fora do tutorial — torre da IA e
torre de roteiro não são progresso de ninguém.
```

<a id="all-unlocked-ids"></a>
## `_all_unlocked_ids`

```
═════════════════════════ AVISO DE DESBLOQUEIO ═════════════════════════
Tudo que já está liberado, como unlock_ids. A comparação com a lista de
"já anunciei" (no disco) é o que faz o aviso aparecer UMA vez só —
inclusive pro que destravou no meio da partida, que é justamente o caso das
variantes de torre.
```
