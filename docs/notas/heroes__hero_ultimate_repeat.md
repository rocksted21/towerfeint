# Notas de `scripts/heroes/hero_ultimate_repeat.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-29, junto com o ULT SEM LIMITE (ver `match__hero_mana.md#ult-sem-limite`).
Pedido dele: "tocar a música e a cena do card somente na primeira vez... e nas outras
algum aviso mais singelo?" — "ficar trocando a música fica chato".

- 1º ULT de cada time: a cena de sempre (card + música + tela parada + pouso na batida).
- Do 2º em diante: o herói FALA o nome do golpe num balão (o mesmo da skill/ATAQUE, com o
  ícone do ULT à esquerda) e desce ANDANDO da casa até a lane (`HeroLaneUnit.deploy`, a
  mesma descida da skill). Sem `hero_ultimate_active`: não para o mundo, não mexe na
  câmera, não troca a música, a FILA não entra.
- Só a entrada NORMAL fica curta. Os ULTs de LOJA (SAQUE/MAESTRO/ATIRADOR)
  guardam estado dentro da cena e continuam com ela sempre.
- Online: o host decide e manda o balão pelo retrato (`"ulcall"`); a tropa-herói chega
  no retrato como qualquer outra.
- Chave: `hero_ultimate_stage_tuning.tres` → grupo "Repetição" (`full_show_first_only`
  false = cena inteira sempre; tempo/fonte/altura do balão).

Não conferido rodando.
