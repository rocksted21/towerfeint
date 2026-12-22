# Notas de `scripts/towers/tower_damage_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_damage_tuning.gd — O PAINEL DE DANO DE TODAS AS TORRES, em três
andares de porcentagem, num Resource só (regra do projeto: valor de tuning
vira .tres editável no Inspector, não const espalhada pelo script).
Instância padrão em res://tuning/tower_damage_tuning.tres.

2026-09-06, pedido do usuário: a briga voltou a EMPACAR no meio da lane, e
a suspeita é que as torres dizimam as tropas rápido demais pra frente
andar. Antes existia UM número só (a const TOWER_DAMAGE_MULT = 0.5 dentro
de tower_system.gd): dava pra abaixar o jogo inteiro, mas não dava pra
dizer "o Slime é que está pesado" ou "é a torre ESPECIAL de todo mundo".

─────────────────── OS TRÊS ANDARES ───────────────────
O dano final de qualquer torre é o dano da tabela (TowerStats, intacta)
multiplicado pelos três, em cascata:

    dano final = dano da tabela × global% × herói% × torre%

  1. GLOBAL ......... regula o jogo inteiro de uma vez. É o botão que se
                      mexe primeiro quando a leitura é "torre está forte".
  2. POR HERÓI ...... todas as torres de um herói. É o botão de EQUILÍBRIO
                      entre heróis ("o Slime está pesado demais").
  3. POR TORRE ...... um arquétipo de um herói só. É o botão de AJUSTE FINO
                      ("a ESPECIAL do Infernal é que passa do ponto").

100 = não mexe. 50 = metade. 150 = uma vez e meia. Deixar os andares 2 e 3
em 100 e mexer só no global reproduz exatamente o comportamento antigo.

NADA DISTO FOI JOGADO — são os números da conta (ver feedback_no_game_
testing). O Inspector existe pra ajustar depois de sentir.
```

<a id="bloco-2"></a>
## `bloco-2`

```
─────────────────────────── 1. GLOBAL ───────────────────────────
Porcentagem aplicada a TODA torre do jogo. Herda o papel da antiga const
TOWER_DAMAGE_MULT, e a razão dela continua valendo:

uma torre NÍVEL 1 faz 4 de dano a cada 1.5s = 2.67/s. Uma tropa faz 1 a
cada ~1.3s = 0.77/s. Sem nenhum corte, a torre nível 1 vale 3.5 TROPAS.
Isso ficava escondido enquanto cada torre despejava 5 corpos por batida (o
fogo se dividia entre ~20 alvos); desde que virou UMA tropa por torre por
batida (ver TOWER_REINFORCEMENT_LEVELS), o fogo inteiro cai num alvo só.

50 era o valor de 2026-08-29 (torre nv1 em 1.33/s, ~1.7 tropas).
Se a frente EMPACAR no meio da lane, este é o número pra baixar: as tropas
precisam SOBREVIVER ao caminho pra que a marcha ande. Se as torres virarem
enfeite e ninguém mais defender nada, subir.
```

<a id="bloco-3"></a>
## `bloco-3`

```
───────────────────── 3. POR TORRE ─────────────────────
Ajuste fino: UM arquétipo de UM herói. Os quatro arquétipos são os quatro
botões do dock esquerdo (ver TOWER_SLOT_LABELS):
    melee_base ...... PORRADA
    melee_especial .. ELITE
    alcance ......... DISTÂNCIA
    especial ........ ESPECIAL
```
