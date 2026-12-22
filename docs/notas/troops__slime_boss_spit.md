# Notas de `scripts/troops/slime_boss_spit.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_boss_spit.gd — a NINHADA do Slime Chefe (slot especial do Lumali):
ele deixou de cuspir bolotas de partícula e passou a ARREMESSAR SLIMES
VIVAS, uma por tiro no nível 1 e até três no nível 3 (pedido do usuário
2026-09-05, transcrito em slime_boss_spit_tuning.gd junto dos números).

Módulo próprio pendurado em TroopAbilities (ver troop_abilities.gd/_init),
no mesmo naipe de skeleton_reanimate.gd e slime_ricochet.gd.

DIVISÃO DE TRABALHO com quem já existia:
  - o PRIMEIRO filhote é o tiro normal do Chefe, disparado por
    TroopRangedFire._fire_ranged_shot_now como sempre — a única coisa que
    mudou lá é a cena (ver _projectile_scene abaixo, que substituiu as
    cenas de bolota por nível em _slime_ranged_projectile_override);
  - os EXTRAS do nível saem daqui, cada um atrás de um alvo PRÓPRIO e com
    uma fatia do golpe (extra_damage_ratio);
  - a SUCÇÃO (a segunda e última skill dele) mora em slime_boss_suction.gd.
    Não se atropelam: a ninhada é o ataque à distância de sempre, e a sucção
    é o evento — enquanto a boca está aberta, o Chefe nem anda nem atira
    (ver TroopCombat._troops_fight).

O que sai daqui é PROJÉTIL, nunca tropa — ver o cabeçalho do tuning pro
porquê (encher o campo de corpos continua sendo trabalho da torre Núcleo).

`game` é a partida (Node2D); `ts` é a fachada TroopSystem. Dictionary de
tropa por REFERÊNCIA, nunca por índice, pelo mesmo motivo de
slime_ricochet.gd: game.troops se reconstrói inteira a cada morte.
```

<a id="projectile-scene-for"></a>
## `projectile_scene_for`

```
A cena do tiro do Chefe, nos TRÊS níveis — a skin de dentro dela é que muda
(ver Projectile_Slime_Filhote.tscn). Devolve null pra qualquer outra tropa,
que é o que TroopRangedFire._slime_ranged_projectile_override espera pra
seguir com a cena normal do tipo.

As cenas antigas do Chefe por nível (Projectile_Slime_ChefeTerra/ChefeAr)
ficaram sem uso — não apaguei os arquivos, mesma decisão que o
Projectile_infernal_alcance já tinha recebido. O corpo cuspido pela Sucção
não usa nenhuma delas: é a cena da PRÓPRIA tropa engolida voando (ver
SlimeBossSuction._spit_one).
```

<a id="fire-extra-spawnlings"></a>
## `fire_extra_spawnlings`

```
Os filhotes ALÉM do primeiro. Chamado de TroopRangedFire._fire_ranged_shot_now
logo depois do tiro normal, com o mesmo golpe que aquele levou.

Cada extra procura um alvo que ainda não foi mirado nesta rajada; quando
acaba a fila de inimigos, ele repete o alvo principal (é melhor dobrar o
tiro do que a ninhada do nível 3 sumir contra um inimigo só). O arremesso é
escalonado no tempo pra ler como três corpos e não como um só.
```
