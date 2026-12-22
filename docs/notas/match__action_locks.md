# match__action_locks.gd — TRAVAS ENTRE AÇÕES

Criado em 2026-09-30, depois da partida em que o amigo tentou vender a torre no
meio do CARREGAR (ver `towers__marked_tower_lock.md`). Pedido dele: olhar todas
as ações ativas cruzadas e travar o que deixa o jogo "não saudável".

## cabecalho

Princípio: **o herói faz UMA coisa por vez, e nenhum toque joga mana fora sem
avisar.** Carta só acende se o herói consegue fazer aquilo AGORA.

Um módulo só de perguntas (`scripts/match/action_locks.gd`); quem decide
continua sendo o dono de cada verbo. Todas as chaves ficam no
`tower_assault_tuning.tres`, grupo **"Travas entre ações (09-30)"**
(desligar uma = volta o jeito de antes).

| chave | regra |
|---|---|
| `marked_tower_lock` | torre atacada: dono não vende/envia/evolui (módulo próprio) |
| `ult_blocks_defense` | herói no ULT: DEFESA apaga · DEFESA armada/de guarda: ULT apaga |
| `attack_holds_orders` | atacando: obra/enviar ESPERAM a pancada, ULT apaga; venda é recusada sem fila |
| `ult_keeps_obra` | ULT no meio da obra: pausa congelada, sem perder progresso |
| `attack_needs_free_hero` | herói na lane (skill ou ULT): carta ATAQUE apaga |

O que ficou SEM trava, de propósito: DEFESA durante a SKILL (custa 1, a skill
acaba) e durante a obra (a obra espera); atacar obra/evolução do rival (com o
ROMPER dormindo, é o único jeito de punir obra); atacando não defende (já era);
SKILL só com herói livre (já era).

<a id="ult-x-defesa"></a>
## ULT × DEFESA

Antes: DEFESA armada com o herói na lane tirava ele de lá no último segundo
(`TowerGuard._lock` → `hero_lane_unit.retire`) e os 5 de mana do ULT sumiam.
Agora `TowerGuard.can_guard` recusa com `ult_on_lane` — pergunta de todo mundo
(carta, IA `ai_tower_shield`, host). "Na lane pelo ULT" = tropa-herói sem a
chave `hero_skill` (a skill também desce, mas é barata e curta).
O inverso fecha o buraco: DEFESA armada apaga o ULT (`ult_blocked`).
Leitura que nasce: "o herói dele desceu = janela pra atacar".

<a id="ult-apagado"></a>
## ULT apagado

`HeroUltimateSystem.is_ready` (host, IA via `ai_wants_ultimate`, cliente pedindo
via `net_match`) e `_client_available` (carta do cliente) perguntam
`ult_blocked`: atacando (indo, avisando ou carregando) ou DEFESA armada.
Antes o ULT no meio do próprio ataque tirava o herói do pé da torre e o
ataque quebrava (`TowerAssault._broken`) — 2 de mana perdidos.

<a id="ordem-espera"></a>
## Ordem espera

Antes: com o ataque rodando, `blue_active` fica vazio, então construir/evoluir/
vender entrava, a ordem ativa quebrava o ataque e a mana sumia calada.
Agora `orders_wait` (batendo na torre OU na lane) segura a ordem:
- azul: `BeatCycle.consume_blue_queued_order` devolve {} e tenta de novo;
- vermelho IA: `LiveOrders._try_red` não pensa;
- vermelho online: `NetMatch.host_enemy_order` deixa o pedido do cliente
  GUARDADO (antes, com o herói na lane, `start_red_order` recusava e o pedido
  já tinha saído da fila — sumia). Mesmo processo do azul;
- `start_red_order` também pergunta (rede de segurança).
ULT passa reto por essas portas: quem barra ele é o `is_ready`.

Desde 2026-10-03, VENDER e MENTIR VENDA são exceções: durante ataque ou
sabotagem, a tentativa é RECUSADA com "Não pode vender durante ataque ou
sabotagem.", sem agendar. Vale para o herói que ataca e para o dono da torre
marcada, desde o aviso/caminho até a carga. `TowerSell` concentra a regra;
clique, commit azul, IA/vermelho e host/cliente online checam antes de guardar
ou esperar. Nenhum ouro/mana é cobrado e a ordem de ataque permanece intacta.
Venda já canalizando antes do aviso continua protegida na conclusão pela
regra de `towers__marked_tower_lock.md`.

Validado no Godot com `tests/sale_attack_rejection_runtime_probe.tscn`:
ataque e sabotagem dos dois lados, clique/commit/IA e intenções online,
durante aviso/caminho/carga; a venda recusada não dispara ao acabar o ataque.

## ULT pausa a obra

`RitualOrders.maybe_abandon_departed_project`: com `ult_keeps_obra`, a obra vai
pra vaga de pausa com `_frozen_pause` (não decai por virada) em vez de
`_abandon_project` (rebobinava pra 0 ou metade). Quando o herói sai da lane,
`send_hero_back_to_paused_ritual` leva ele de volta — que agora ESPERA ele sair
da lane (antes podia tentar mandar a ordem de retomar com ele ainda lá).
Se já havia outra obra pausada, a mais velha cai (mesma regra de
`execute_arrived_order`).

Entregue sem rodar (nem solo, nem online em 2 aparelhos).
