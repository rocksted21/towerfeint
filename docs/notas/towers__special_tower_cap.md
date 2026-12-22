# Notas de `scripts/towers/special_tower_cap.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-28, pedido do usuário: "torre especial tem que ser 1 só por herói!
coloque a trava!!"

A REGRA: cada herói tem no máximo `special_tower_limit` torres ESPECIAIS
(economy_tuning.tres, padrão 1; 0 = sem teto). Conta:
  - a especial em pé no tabuleiro (game.towers do time + tower_archetypes);
  - a obra de especial (projeto ativo OU pausado);
  - o herói a caminho de erguer uma (blue_active/red_active, *_arrived_order).
A ordem ainda na fila (queued_order) não entra na conta — é ela que está
sendo julgada.

Torre que CAIU (ruína, tower_health._fall) ou foi VENDIDA sai de game.towers,
então a vaga volta: dá pra erguer outra especial.

ONDE A TRAVA MORDE
  - anel CONSTRUIR (board_ring_options.build): a especial sai apagada; tocar
    nela solta "SÓ 1 ESPECIAL" em cima da casa (board_ring._on_chosen);
  - commit do azul (BeatCycle.consume_blue_queued_order): ordem descartada,
    sem cobrar ouro — rede de segurança pra qualquer outro caminho de
    construir (dock antiga, fila);
  - commit do vermelho (BeatCycle.start_red_order) e ordem do cliente online
    no host (NetMatch.host_enemy_order).
A IA já não constrói especial (RitualAI._ai_tower_slot_allowed), então hoje
a trava do vermelho só vale pro jogador online.

MENTIR saiu do jogo (feint_off), então o blefe de especial não é contado.
Backup: ../backups/fix-especial-rainha-abertura-2026-09-28/
```
