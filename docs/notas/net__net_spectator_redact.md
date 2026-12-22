# net/net_spectator_redact.gd

<a id="cabecalho"></a>
## `cabecalho`
VISÃO NEUTRA (escolha do usuário em 2026-09-25, entre "esconder o blefe do
espectador" e "espectador escolhe um lado"): cada lado aparece pra plateia do
jeito que o RIVAL o vê. Motivo: com um lado escolhido, dava pra passar cola pro
outro jogador, e segurar isso pedia atraso de uma virada inteira. Assim a
plateia também joga o "é real ou blefe?".

O retrato do host leva a verdade dos dois lados (o `type` "feint..." do ritual
viaja cru; quem esconde é o desenho do lado de lá). Pra plateia o retrato sai
trocado AQUI, antes de sair do aparelho:
- rituais (`*_active`, `*_project`, `*_paused_project`): `feint_*` vira a ação
  que imita (`feint` -> `tower`, `feint_upgrade` -> `upgrade`...);
- ouro: desconta a aposta da mentira em pé, a mesma conta de
  `GoldLedger.reserved_display` + `HeroPlateMetrics.spendable_gold` pro lado
  que não é o local — sem isto o ouro que NÃO caiu entregaria a mentira;
- `reveal_entries` / `combat_intro_entries`: sem marca `bluff`;
- `hero_prepare`: dos dois lados só "tem preparo" (a virada), nunca O QUÊ.

Fica como está: `cancel_marks`/`freeze_bluff` (é o ERA FEINT!, já público),
`bluff_record` (só conta mentira resolvida), cargas de interromper.

**Regra pra frente:** estado NOVO de segredo que entrar no `build_snapshot`
precisa passar por aqui também (ver o checklist do ONLINE no CLAUDE.md).
