# Notas de `scripts/match/hero_field.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-26. Depois do playtest com o amigo (não achou ouro nem cargas na
plaquinha, nem entendeu a vida do núcleo), o usuário desistiu do core
INTERROMPER + MENTIR: *"esquece essa merda de interromper e feint... vamos por
o herói pro campo, fazer ele ter skills"*. Decisões dele na mesma conversa:

- o herói anda SOZINHO na lane (tropa forte, igual campeão do Clash Royale);
- 2 skills + ULTIMATE (fase 2, ainda não feita);
- morreu em campo = 1 virada fora (`down_beats`).

**Nada foi apagado.** Tudo mora atrás de `tuning/hero_field_tuning.tres →
enabled`. Desligada, o jogo volta a ser o de antes (INTERROMPER, MENTIR,
cargas, aula completa). Backup dos 16 arquivos tocados em
`../backups/heroi-em-campo-2026-09-26/` (LEIA.md).

Quem pergunta pela chave: `game.hero_field_on()` (fachada, uma linha). O
script é preload e não class_name — o editor fica aberto o tempo todo e um
class_name novo depende do cache de classes estar atualizado.

### O que a chave liga/desliga

| peça | onde |
| --- | --- |
| INTERROMPER some da tela | `dockless_hud._place_interrupt` |
| INTERROMPER recusado | `TurnPhase.can_interrupt`, `NetMatch._translate_intent` |
| IA não interrompe | `AiBrain._add_interrupt_options`, `AIInterruptWatch.tick` |
| MENTIR some (barra, dock, menus, frase) | `game.feint_coached_out()` |
| MENTIR recusado | `FeintAffordability.can_bluff`, `NetMatch._translate_intent` |
| IA não blefa e não desconfia | `AiBrain._add_feint_options`, `AiBrain.bluff_belief` |
| régua de cargas sai da plaquinha | `HeroPlateMetrics.shows_charges` |
| FICHA DO RIVAL (máscaras) sai do relógio | `MatchClockDock` (caixa perde 20px) |
| obra sobe sem o herói do lado | `RitualProgress._advance_projects` |
| aula pula INTERROMPER/MENTIR/placa | `FirstMatchCoach` (EVOLUIR → FINALE) |
| ULTIMATE não larga a obra | `HeroUltimateSystem._activate_now` |

<a id="descida"></a>
## `tick` — a descida

HOST, todo quadro de simulação, logo depois do `CombatPhase.tick`. Uma
descida por combate: `deploy_delay_seconds` (1,2 s) depois do combate armar —
tempo das tropas nascerem pra `HeroUltimateBand.threat_band` escolher a faixa
com mais inimigo (com o campo vazio ela devolveria sempre a do norte). Não
desce no respiro final (`CombatPhase.settling`), no Turno Zero, nem se ele
estiver fora por morte.

A unidade é a MESMA do ULTIMATE (`HeroLaneUnit.deploy`): nível pela virada
(`level_for_turn`), vaga de briga, sai de campo quando a virada fecha
(`withdraw_all`). Se ele já está em campo, ou o show do ULTIMATE vai pô-lo lá,
a virada conta como "já desceu" — senão, depois de pontuar no núcleo, ele
desceria de novo no mesmo combate.

<a id="ultimate"></a>
## ULTIMATE com o herói já em campo

`HeroUltimateSystem._begin` chama `HeroLaneUnit.retire` (sai da faixa sem
contar como morte), o show roda do platô como sempre e o `_finish` do ultimate
o devolve com a vida cheia, na faixa do golpe. É provisório: o papel novo do
ULTIMATE é da fase 2, junto com as 2 skills.

Morto (`down`), o ULTIMATE fica apagado (`TurnPhase.can_use_ultimate`). O
estado `hf_down` entra no retrato online pro botão do cliente concordar.

<a id="pendente"></a>
## Pendente

- Fase 2: 2 skills por herói + papel novo do ULTIMATE.
- HUD de ouro/vida fora do pé do herói: o Codex deixou
  `scripts/ui/side_resources_hud.gd` pronto mas SEM ligar em lugar nenhum.
- Pose de "abatido" na base durante `down` (hoje ele só fica parado).
- Nada rodado: nem SmokeRun, nem online em 2 máquinas.
