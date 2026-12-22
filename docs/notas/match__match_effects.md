# Notas de `scripts/match/match_effects.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_effects.gd — EFEITOS soltos da partida (quebra de
arcane_feint_match.gd, 2026-09-09). O que sobrou de VFX no arquivo grande
porque mais de um delegate usa: o pulso do núcleo quando ele apanha, o
estouro do míssil e do osso, o nó do APAGÃO (criado tarde de propósito, ver
furo #7 do checklist do ONLINE) e a atualização do estado de animação de
tropa e herói.
```

<a id="stunned"></a>
## `stunned`

```
ATORDOADO ganha um modo próprio e ele vem PRIMEIRO: o herói de estrela
na cabeça não anda e não canaliza nada (o dock dele está travado, ver
TurnPhase.can_act), mas um ritual PAUSADO com o herói parado ao lado
ainda passaria no teste de `casting` e o deixaria batendo na torre com
a animação de stun por baixo. Ver scripts/match/hero_stun.gd.
```

<a id="bloco-3"></a>
## `bloco-3`

```
PARADO NO CANTINHO OLHA PRA FRENTE (2026-09-06, pedido do usuário:
"que eles retornem pra base e fiquem em idle down"). A pose de espera
herdava a direção do ÚLTIMO passo, então bastava o caminho de volta
terminar de lado pro herói ficar a virada inteira de perfil, olhando
pra parede. Só na casa dele e só parado: andando e castando a direção
continua sendo a do movimento/alvo.
```

<a id="bloco-4"></a>
## `bloco-4`

```
NASCE ESCONDIDO. A cena vem com visible = true e quem decide de fato é
o renderer, uma linha depois desta chamada — mas nesse frame de
diferença o nó já existe e já responde `visible == true` pra quem
perguntar, o que já causou marcador de apagão aceso fora de hora.
```

<a id="bloco-5"></a>
## `bloco-5`

```
SENSAÇÃO AUDITIVA DE "TOMANDO / ACERTANDO" (2026-09-06). Este é o chokepoint
único do pulso de dano: roda no host (troop_movement) E no cliente (queda de
*_core no retrato, ver net_match._apply_snapshot). Cada lado toca a PRÓPRIA
perspectiva — `team == _local_build_team()` = foi o MEU núcleo. amount 0 é o
re-pulso do golpe fatal (core_death_sequence), que já soou no golpe real.
```
