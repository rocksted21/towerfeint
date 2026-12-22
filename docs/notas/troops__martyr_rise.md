# Notas de `scripts/troops/martyr_rise.gd`

<a id="cabecalho"></a>
## `cabecalho`

A VOLTA do MÁRTIR (skill do Vossan, 2026-09-30). Copiado do molde da Reanimação dos Ossos
(`skeleton_reanimate.gd`):

- `try_rise` é chamado de `TroopCombatDamage._on_group_killed`, logo depois de
  `_reanimate_dying_troop`. Só vale se `martyr_team` == time atual da tropa (encantada pela Velara
  depois de ungida não levanta). Apaga a chave na hora (trava contra disparo duplo).
- O cadáver fica no chão `martyr_rise_delay` (min_hold) enquanto a coluna de luz desce; aí
  `_rise` cria a MESMA tropa (tipo, nível, lugar exato, chaves `variant*` menos prazos `_until`)
  com `martyr_rise_hp_ratio` da vida, intro `reanim` (morte tocada ao contrário) e
  `martyr_risen` = true (nunca mais é ungida).
- Sem teste de lane cheia (diferente do esqueleto): é troca de um por um, o morto já saiu.
- Entra em `TroopAbilities.has/resolve/discard_pending_end_of_turn_effects`: a virada não fecha
  com um mártir prestes a levantar.
- O ouro de abate (`KillBounty`) continua pago a quem matou — o golpe matou de verdade.

## Porcentagem da bênção — 2026-10-01

O phantom guarda `hp_ratio` da tropa ungida; `_rise` usa esse valor. A
porcentagem depende do nível da skill no uso (50%, ou 75% no nv4), não do
nível do herói na hora da morte. A chave é escalar e acompanha a rede.
