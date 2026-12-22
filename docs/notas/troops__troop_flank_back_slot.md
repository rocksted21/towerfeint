# Notas de `scripts/troops/troop_flank_back_slot.gd`

> **ATUALIZAÇÃO (2026-09-17, mesmo dia): NÃO É MAIS 2x1.** O usuário viu a elite
> entrando em briga 1x1 alheia. A elite agora só rodeia a PRÓPRIA briga
> ([[troops__troop_flank]]#so-a-propria-briga), e quem tem esta vaga CONTA como
> dona da vaga única em `TroopBandDodge._slot_taken` (antes era pulada). O nome
> ficou; o papel agora é "a vaga é da elite enquanto ela rodeia e bate". O texto
> abaixo é o histórico da primeira versão.

<a id="cabecalho"></a>
## `cabecalho` — A VAGA DE COSTAS (2026-09-17)

─── O SINTOMA ───
Pente fino do movimento pedido pelo Lucian ("inconsistência principalmente
nos Elite que fazem o flanco"). O flanco numa briga que JÁ EXISTE
(`fight_exists` em `TroopFlank._flank_opportunity`, o caso "o tanque segura
de frente e a elite dá a volta") nunca virava luta.

─── A CAUSA ───
Duas regras do mesmo dia brigando entre si:
- a VAGA DE BRIGA ([[project_vaga_de_briga]]) dá 1 vaga por inimigo, e o
  porrada da frente segura essa vaga com `combat_target_lock`;
- o flanco só termina quando `TroopReach._troop_is_blocked` diz "estou em
  briga", e essa conta pergunta a mesma vaga — que é do porrada.

Resultado: a elite rodeava, agarrava o alvo (TroopFlankStun), chegava nele e
ficava PARADA DENTRO DO CORPO dele sem bater (quem flanqueia não mira, e depois
da manobra a mira também via a vaga ocupada) até estourar `FLANK_TIMEOUT`
(4,5s). Aí andava embora. O pedido do agarrão ("stune o inimigo até chegar
nele — aí eles começam a luta") nunca chegava na parte da luta.

─── A REGRA ───
A elite que ganha a VAGA DE FLANCO (`flank_slots`, 1 por alvo) ganha junto
uma vaga de COSTAS nesse alvo:
- ela pode bater nele mesmo com a vaga da frente ocupada;
- ela NÃO ocupa a vaga da frente (`TroopBandDodge._slot_taken` pula quem tem
  vaga de costas), então o porrada continua dono da dele;
- teto: 1 frente + 1 costas = 2x1, e só via flanco. A marcha normal continua 1x1.

─── CICLO DE VIDA ───
- `claim` no começo da manobra (`_start_flank_maneuver`);
- manobra abortada (timeout, alvo morto, reta final do núcleo) → `release`
  em `_finish_flank_maneuver(troop, {})`;
- manobra concluída → a vaga fica;
- `holds` solta sozinha quando o alvo morre ou quando a elite, fora da
  manobra, passa de `alcance + MELEE_IMPACT_REACH_GRACE` do alvo.

`_flank_slot_taken` conta quem está rodeando E quem já está batendo pelas
costas, senão uma segunda elite entrava no mesmo alvo e virava 3x1.

Quem está batendo pelas costas também não desvia (`TroopBandDodge.tick`) nem
dispara outro flanco (`_flank_opportunity`): o alvo ficou ATRÁS dela, e o
inimigo "da frente" que o desvio enxergava não era a briga dela.

─── REDE ───
`flank_back_ref` é referência viva a outra tropa: está em
`NetMatch._SKIP_KEYS` (item 6 do checklist online). Decisão só do host.

─── REVERTER ───
Tirar o `claim` de `_start_flank_maneuver` desliga tudo: sem a chave, as
outras chamadas devolvem false.
