# DICAS DE AÇÃO — `scripts/ui/action_hints/` (2026-09-28)

<a id="cabecalho"></a>
## cabecalho

Pedido dele: sem o MENTIR e com o INTERROMPER só cortando obra, o jogo ficou
simples o bastante pra dispensar o tutorial — no lugar, **dicas pequenas** que
ensinam os 4 verbos jogando:

- **DEFENDA** — reação: o herói rival vem/bate numa torre sua (`engaged`, pega
  o pré-aviso de 1,5 s). Fica de pé enquanto a ameaça dura. Some se o ESCUDO já
  está agendado (a plaquinha "ESCUDO EM:" ocupa o lugar).
- **ATAQUE / EVOLUA / CAPTURE** — periódicas, revezando (nessa ordem). Só
  aparecem quando dá pra fazer AGORA (mana/ouro paga, alvo válido) — dica que
  leva a botão apagado vira reclamação (mesma regra do chamariz da Forja).
- **Uma por vez.** DEFENDA passa na frente de qualquer periódica.
- **Toda partida começa com as 4 dicas de novo** (2026-09-28, pedido dele: "é
  pra aparecer sempre em cada partida iniciada"). Fez a ação, aquela dica some
  até o fim DA PARTIDA; na seguinte volta. `remember = false` (padrão): o
  "aprendido" mora só na memória do nó. Antes era "fez uma vez, nunca mais",
  guardado em `user://action_hints.cfg` — a primeira leva de testes marcou os 4
  e as dicas sumiram de vez. `remember = true` religa o arquivo (fora do
  progresso da conta, não entra no merge da nuvem); com os 4 aprendidos o nó
  se apaga sozinho.

Custo SEM TEXTO, igual nos quatro:
- MANA (DEFENDA/ATAQUE): os MESMOS pips do painel do herói
  (`SideResourcesHud.draw_mana_row`), um por pip de custo, enchendo com o que
  ele tem. Foi o que funcionou no ESCUDO agendado (o selo ícone+bolinhas foi
  reprovado como "não intuitivo").
- OURO (EVOLUA/CAPTURE): moedinha + número, vermelho se não paga.

Não é modal de verdade: não para o mundo nem trava toque (partida é tempo real
e online). É a caixa em cima da torre com setinha — tocar na torre já faz a
ação (UM TOQUE, ver `ui__board_ring__board_ring.md#um-toque`).

Onde NÃO nasce: chave `enabled` desligada, anel desligado (dock), TUTORIAL,
partida de ensino, plateia. Some por baixo enquanto o anel está aberto ou uma
mira está armada.

Knobs em `tuning/action_hints_tuning.tres`: ritmo (`first_delay` 15 s,
`gap_seconds` 5 s (entre dicas diferentes), `repeat_seconds` 20 s (a MESMA dica volta, se não fez), `show_seconds` 6 s — relógio da partida, congelou não
conta), textos, cores, caixa. Com `remember` ligado, **pra ver de novo:** `forget_on_start`.

Online: só desenho, só no aparelho local (`_local_build_team`). Lê
`blue/red_active`, `blue/red_project`, `captured_towers`, mana e escudo — todos
já vêm no retrato. Nada novo no retrato, nada pra plateia.

Não rodado.

<a id="watch"></a>
## watch

`action_hints_watch.gd` — "já fez" é lido do ESTADO, a cada 0,5 s, não do
toque: vale igual no host e no cliente.

- attack: ordem ativa `assault` ou `tower_assault.busy`.
- defend: alguma torre sua com escudo de pé.
- capture: ordem/obra `capture` ou torre sua em `captured_towers`.
- evolve: ordem/obra `upgrade` ou torre sua (fora a Forja) nível ≥ 2.

Alvo: DEFENDA = a torre ameaçada; ATAQUE = torre rival mais perto do herói, sem
escudo; EVOLUA = a torre sua de menor nível que o ouro evolui; CAPTURE = a
relíquia que o ouro toma (`invite_affordable.gd`). A dica não pula de torre no
meio: some se a dela deixar de valer.

O TUTORIAL (botão + aviso CONTINUAR | TUTORIAL pra conta nova) continua lá —
tirar é decisão dele.


<a id="repeticao"></a>
## repeticao (2026-09-28)

Pedido dele: "periodicamente... tem que lembrar o usuário de usar". Com UM
`gap_seconds` global (30, depois 12) e as três periódicas revezando, cada dica
só voltava a cada ~2 min (1 min com 12): no teste parecia "aparece uma vez só".
Agora cada verbo tem o relógio dele (`_due`): saiu da tela, volta em
`repeat_seconds` se ainda não fez; `gap_seconds` é só a folga entre dicas
diferentes. Continua valendo "só quando dá pra pagar": sem ouro/mana a dica
espera o recurso, não aparece apagada.
