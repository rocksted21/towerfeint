# Notas de `scripts/effects/demon_tail_leash.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
demon_tail_leash.gd — o RABO DE DEMÔNIO da Torre Infernal MeleeBase.

O QUE É: uma corda de brasa PRESA na torre, no ponto de tiro ("Tiro1"),
com uma fagulha na ponta. Sem inimigo, a ponta fica girando devagar em
volta da base — a torre está sempre viva na tela. Quando a torre atira, a
ponta se encolhe um instante (bote), estica até o inimigo, encosta, fica
cravada queimando um pouco e volta a girar.

POR QUE ASSIM (usuário, 2026-09-05): o rabo é um TILE ESTÁTICO e não pode
ser tocado. A primeira versão disto era um PROJÉTIL que nascia e morria a
cada tiro — "estranho isso sumindo e aparecendo". A correção foi tirar o
efeito do ciclo do projétil: agora ele é PERMANENTE, filho da torre, e o
tiro só manda um strike(). Nada nasce, nada some.

COMO A TORRE DISPARA ISTO: tower_projectile_flight._fire_tower_projectile
procura um filho chamado "AtaqueProprio" com método `strike` ANTES de
instanciar projétil nenhum; achando, a torre não tem projétil — o dano sai
no instante em que a ponta encosta (o delay que strike() devolve). Ver
_fire_tower_own_attack lá.

O desenho e as brasas continuam sendo de runtime (`_draw` + `EmberParticles`).
O spritesheet PixelLab foi aplicado somente ao corpo visual da torre; a lógica
do chicote e do ataque permanece a que já existia.
```

<a id="pixellab-animation"></a>
## Animações PixelLab (2026-09-15)

`Torre_Infernal_MeleeBase.tscn` usa o spritesheet `Pilar de Brasa` exportado
do PixelLab como corpo da torre, com `idle` em loop. A animação de ataque do
chicote continua sendo a implementação procedural original, sem alteração no
tempo ou no dano.

<a id="nivel-2-split"></a>
## Cena separada do nível 2

O sino `INFERNAL BASE 03 - Sino da Chama Negra` fica em
`Torre_Infernal_MeleeBase_Nivel2.tscn`, carregada pelo sistema de evolução
quando a torre chega ao nível 2. A cena base e o nível 3 continuam separados;
esta troca não altera a arte da base nem cria uma evolução dentro dela.
