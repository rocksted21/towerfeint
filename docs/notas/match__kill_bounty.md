# match/kill_bounty.gd — OURO DE ABATE

## cabecalho

2026-09-28, pedido dele: o jogo ficou mais corrido e falta ouro; matar tropa
inimiga paga ouro pra dar a SENSAÇÃO de ganho (a renda por virada não mudou).

- Onde paga: `TroopCombatDamage._on_group_killed` (funil de toda morte),
  depois da decapitação do Vampiro (corpo sem cabeça não conta como morte).
- Quem recebe: o time RIVAL da tropa morta. Como quem mata é quem está
  sendo atacado, o ouro cai mais em quem está atrás — segura a partida.
- Quanto: `gold_by_level` (nv1..nv4) em `tuning/kill_bounty_tuning.tres`.
  Pedaço de slime da divisão não paga (`pay_split_children`).
- Online: só o host paga (ouro vai no retrato); a moeda vai como vfx `kcoin`
  (net_match.record_kill_coin → net_vfx_replay).
- Chave: `enabled`.

## selo

2026-09-28: a moedinha voando saiu (não aparecia e ele não quer poluição no
campo). Agora é o selo "(moeda) +N" do lado do painel de OURO
(`scripts/ui/gold_gain_chip.gd`, filho do HUD, lê `SideResourcesHUD.gold_rects`):
desliza pra fora do painel com passo a mais, abates seguidos SOMAM no mesmo
selo com um pulo cada, parado `chip_hold_seconds` depois do último abate, e
sai subindo e apagando. Só o do time local (`show_rival_chip`). Sem som
(com 20 tropas vira só "tlim"). Depende do painel fixo ligado.

## selo (2026-10-01)

O selo agora é do PAINEL (`scripts/ui/gold_flow_fx.gd`): ele vê o número mudar
e manda `+N` em todo ganho (abate, renda, venda), `-N` em todo gasto e
`FALTAM N` no toque sem ouro. Por isso `show_coin` sai cedo quando
`gold_flow_fx_tuning.enabled` e `chip_gains` estão ligados (senão o abate
contava duas vezes). Os knobs de tamanho/tempo do selo continuam aqui. Ver
docs/notas/ui__gold_flow_fx.md#selo.
