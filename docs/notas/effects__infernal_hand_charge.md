# Notas de `scripts/effects/infernal_hand_charge.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
infernal_hand_charge.gd — a cerimônia de 3 batidas da Torre Infernal
Alcance (Diabrete), pedida pelo usuário 2026-09-05 junto com a arte nova
da torre (duas mãos demoníacas em chamas, dois tiles de largura):

  1. t=0                    nasce uma brasa em CADA mão (MaoEsquerda /
                            "Mao Direita" da Torre_Infernal_Alcance.tscn)
  2. t=converge_duration    as duas convergem no Centro e colidem
  3. no mesmo instante      estouro/clarão — é DAÍ que o sopro sai

A batida 3 acontece aqui só como CLARÃO. O sopro em si (Infernal
DragonBreath) continua sendo disparado por InfernalTower._infernal_imp_
breathe, agendado com o mesmo converge_duration — este nó é puro teatro e
não sabe nada de dano, alvo ou alcance.

Este nó é posicionado NO CENTRO (marcador "Centro") e recebe as mãos como
offsets LOCAIS, não como posições de mundo. Isso é de propósito: quem
instancia é HeroUltimateFx.spawn_ex, que grava o efeito pra rede
automaticamente (ver hero_ultimate_fx.gd/_record) e no cliente recria a
cena na posição gravada — offsets locais viajam certos, posição de mundo
das mãos não viajaria.

Tuning em InfernalHandChargeTuning — ver res://tuning/infernal_hand_charge_tuning.tres.
```

<a id="tween"></a>
## `tween`

```
tween_method num float 0->1 em vez de dois tweens de posição: as duas
brasas precisam andar EM SINCRONIA e pela mesma curva (o arco do
redemoinho depende de `t`), e um tween só garante isso de graça. Método
de verdade, não lambda — lambda em GDScript captura por VALOR e este
passo lê estado do nó a cada frame (ver feedback_gdscript_lambda_capture).
```

<a id="setup-ember"></a>
## `_setup_ember`

```
Prepara uma brasa: leva pro ponto de partida (a mão), liga o rastro e
pinta o miolo com a cor do tuning. O rastro fica em coordenadas de MUNDO
(local_coords = false na cena) pra ficar PRA TRÁS enquanto a brasa anda —
em coordenadas locais ele viajaria grudado nela e não leria como rastro.
```

<a id="converge-step"></a>
## `_converge_step`

```
Um passo da convergência, 0 = na mão, 1 = no Centro. Reta da mão até o
Centro mais um arco perpendicular que abre no meio do caminho e fecha no
fim (sin(t*PI) vale 0 nas duas pontas). As duas brasas usam o MESMO sinal
de rotação: como as direções são opostas, as perpendiculares também são,
e o que se vê é um redemoinho fechando em vez de duas curvas espelhadas.
```

<a id="hold"></a>
## `hold`

```
A PAUSA antes do sopro (ver flash_to_breath_delay no tuning): o clarão
tem que SEGURAR o pico durante ela. Se ele já começasse a apagar, a
pausa viraria um buraco escuro entre a fagulha e o fogo — o contrário
exato de "o fogo saiu ali da fagulha".
```
