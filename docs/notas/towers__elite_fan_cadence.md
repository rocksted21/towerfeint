# Notas de `scripts/towers/elite_fan_cadence.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O LEQUE EM LEQUE, criado em 2026-09-18.

O PEDIDO
"não faça esses attacks serem disparados no mesmo frame!!! eu quero que seja
em Leque... ajuda no processamento e fica mais bonito." Duas razões, as duas
válidas: 9 projéteis nascendo no mesmo quadro é um pico de spawn (regra de
ouro do CLAUDE.md: nada de trabalho empilhado num quadro só), e um leque que
sai em sequência LÊ como leque — todos juntos leem como um flash.

POR QUE FRAÇÃO DA RECARGA, E NÃO SEGUNDOS FIXOS
Era assim que o Infernal fazia (INFERNAL_CAULDRON_SHOT_STAGGER, 0,35s fixos) e
quebrou no mesmo dia em que o teto do leque virou 3/6/9: 9 tiros × 0,35s =
2,8s de salva contra 1,4s de recarga — a salva atropelava a seguinte, para
sempre, e a torre nunca mais fechava um ciclo.

Com fração (elite_fan_spread_of_cooldown, 0,5 = metade da recarga) a salva
INTEIRA sempre cabe no mesmo espaço: 3 tiros ficam a 0,23s um do outro, 9
ficam a 0,078s. O que muda com o nível é a densidade do leque, não a duração.
Subir o teto do leque nunca mais vai poder estourar a recarga.

QUEM USA
- orc_tower._orc_brute_punch_release (era um for solto, mesmo quadro)
- slime_tower._slime_acid_fire (era um for solto, mesmo quadro)
- infernal_tower._infernal_cauldron_fire (era o passo fixo de 0,35s)
- vampire_tower._vampire_launch_skeleton_wave usa só o `step_for` — ela tem
  cadeia própria de tween porque o caixão só esvazia depois do ÚLTIMO
  esqueleto, e esse encadeamento precisa do passo, não do disparo.

CUIDADO AO MEXER
- `fire` guarda contra a torre morrer/trocar de dono/apagar entre um tiro e o
  próximo, mas NÃO checa se o alvo morreu — cada chamador checa, porque o
  Infernal passa CÉLULA e os outros passam TROPA.
- Lambda em GDScript captura por VALOR: o alvo sai do array ANTES do lambda
  (ver feedback_gdscript_lambda_capture na memória do usuário). Não mover
  `targets[index]` pra dentro do corpo.
- Online: o host é quem roda isto, e cada tiro atrasado passa pelo
  record_projectile normal na hora em que sai — o cliente recebe os eventos
  espalhados do mesmo jeito. Nada de novo pro retrato.
```

<a id="step-for"></a>
## `step_for`

```
Devolve 0 quando há 1 tiro só (ou quando elite_fan_spread_of_cooldown é 0) —
e `fire` trata 0 como "solta tudo agora", que é o comportamento velho em 1
clique no Inspector.

A recarga vem de core._tower_stats(cell), não do elite_cooldown cru: assim o
passo acompanha qualquer modificador de recarga que a torre tenha no momento.
```
