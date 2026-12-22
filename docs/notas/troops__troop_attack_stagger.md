# Notas de `scripts/troops/troop_attack_stagger.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_attack_stagger.gd — ESPAÇA OS GOLPES DAS TROPAS no tempo, pra eles
pararem de sair todos no mesmo quadro (2026-09-07; o porquê, com os números
do playtest, está em attack_stagger_tuning.gd, que é onde se ajusta).

São dois mecanismos independentes, e eles resolvem coisas diferentes:

1. DESSINCRONIZAÇÃO (phase_offset) — cada tropa nasce com um deslocamento
   de fase próprio, então uma leva que encostou junta na linha inimiga já
   entra batendo em quadros diferentes. É a correção da CAUSA: uma vez
   fora de fase, elas não voltam a coincidir sozinhas.

2. TETO POR QUADRO (allow_swing) — no máximo N golpes COMEÇAM no mesmo
   quadro. É a válvula: mesmo com o campo lotado e o delta esticado por um
   quadro ruim, o custo de golpe (som + VFX + números) fica limitado, e o
   quadro seguinte volta a ser curto. Ninguém perde o golpe — só espera o
   próximo quadro, segurando o relógio no limiar.

Vive dentro de TroopCombat (`ts.combat.stagger`) e só é consultado na
simulação do HOST — o cliente online não roda _troops_fight (ver o modelo
no CLAUDE.md), ele só desenha o retrato.
```

<a id="phase-offset"></a>
## `phase_offset`

```
Deslocamento de fase DESTA tropa, em segundos, a descontar do relógio na
hora de armá-lo (ver TroopCombat._arm_attack_clock). Determinístico: sai de
"attack_phase", sorteado uma vez no nascimento da tropa — a mesma tropa
sempre devolve o mesmo valor, então nada treme de quadro a quadro.
```
