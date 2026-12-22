# Notas de `scripts/rituals/ritual_ai.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="ai-min-towers-to-upgrade"></a>
## `AI_MIN_TOWERS_TO_UPGRADE`

```
Quantas torres a IA precisa ter antes do primeiro upgrade entrar na
prioridade — é exatamente o que a abertura fixa entrega (torre neutra +
melee base + elite), então a alternância construir/evoluir começa logo
depois da abertura.
```

<a id="bloco-2"></a>
## `bloco-2`

```
─── ULTIMATE DE HERÓI (vermelho) ──────────────────────────────────────
Solta o ultimate quando a carga está cheia e há pelo menos 2 tropas
inimigas na lane. É o botão de pânico, corta na frente de qualquer
outro lance. O ritual que ela deixar canalizando vira pausa recuperável
(ver _begin_order -> _maybe_abandon_departed_project).
```

<a id="upgrade-order"></a>
## `upgrade_order`

```
Upgrade vem ANTES de interromper/capturar na prioridade (ver
_ai_upgrade_order) — senão o ouro é drenado antes do upgrade ter a vez,
e a IA nunca evolui torre nenhuma. Alterna de verdade com construir via
game.red_last_tower_action.
```

<a id="ai-spendable-gold"></a>
## `_ai_spendable_gold`

```
Ouro que a IA pode REALMENTE comprometer numa ordem nova. game.red_gold
cru mente quando existe um INTERROMPER pendente: o custo só é cobrado no
instante em que ele cancela um ritual, então entre "mandei o herói
interromper" e "cancelei" o ouro continua no cofre e não pode ser
oferecido de novo.
```

<a id="primeira-torre-sorteada"></a>
## 1ª TORRE SORTEADA (2026-09-24)

"Remove essa leitura dela de sempre criar torre no primeiro turno igual à
minha... faça random."

A torre inicial do jogador nasce na hora e já solta tropa (`beat_cycle`
`_spawn_initial_tower_reinforcement`) ANTES de a IA escolher a dela. As duas
IAs escolhiam a fileira pela pressão de tropas por metade
(`AIBrain._row_need`, `TowerAIPlacement._wide_ai_tower_foot_rows`) — então a
única pressão no campo era a do jogador e ela construía sempre do mesmo lado.

Agora, enquanto a IA não tem torre nenhuma, a fileira é sorteada uma vez por
partida (`opening_row`). DIFÍCIL: a fileira sorteada ganha +40 no lugar do termo
de pressão (±13). FÁCIL: a fileira sorteada vai pra frente da lista da abertura.
Da 2ª torre em diante a pressão volta a mandar. A partida guiada
(`CoachAiMirror.forced_rows`) continua espelhando de propósito.
# Estratégia dos cinco heróis — 2026-10-01

`hero_ai` dirige as partidas normais dos cinco heróis com skill, incluindo
build, mana, skill/ULT, ataque e reação à defesa. A abertura fixa e o cérebro
genérico permanecem como fallback. Ver [IA por herói](rituals__hero_ai.md).
