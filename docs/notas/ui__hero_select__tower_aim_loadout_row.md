# Notas de `scripts/ui/hero_select/tower_aim_loadout_row.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
A seção TORRES da janela de LOADOUT, 2026-09-18. Até aqui a aba só tinha um
cartão travado "EM BREVE" (ver docs/notas/ui__hero_select__loadout_modal.md
#soon) — a torre em si (alcance, cadência) continua fora da escolha do
jogador. O que entrou foi mais estreito e mais útil: a ORDEM DE MIRA PADRÃO
(ver scripts/towers/tower_aim.gd) com que cada arquétipo NASCE.

DE ONDE VEIO
No mesmo dia em que a faixa de mira apareceu no menu de contexto (PERTO /
+VIDA / -VIDA, giratória, um toque), o pedido seguinte foi "a configuração
inicial que ele quer começar pra cada torre" — decidir de ANTEMÃO, e não
toda vez que planta, com que ordem cada arquétipo prefere nascer.

COMO FUNCIONA
Mesmo molde de TowerLoadoutRow: fita de 4 abas (PORRADA/ELITE/DISTÂNCIA/
ESPECIAL) em cima, grade de cartões embaixo — só que aqui os "cartões" são
as TRÊS ordens de TowerAim.ORDER, sempre desbloqueadas (não é progressão,
é preferência). O selo do cartão escolhido é "PADRÃO"; tocar num outro
troca a escolha na hora (Progression.set_tower_aim_default) e regrava o
save. `_build_strip` é cópia de TowerLoadoutRow._build_strip SEM o selo
NOVO — não existe "arquétipo com mira nova" pra avisar, então não há
LoadoutNews aqui.

NÃO É POR HERÓI
Ao contrário de TROPAS/ULTIMATES/HINO, esta linha não recebe hero_id — a
build de torres futura já é a mesma pros quatro heróis (ver
loadout_modal.gd#open), e a mira padrão segue a mesma regra: é decisão de
CONTA (ProgressionStore.chosen_tower_aims), não gravada por herói.

ONDE PEGA
tower_build.gd::_start_tower_build lê Progression.tower_aim_default(slot) e
escreve em game.pending_tower_aim no instante em que o jogador escolhe o
arquétipo no dock — a torre nasce com o padrão, mas a faixa do menu de
contexto (na célula vazia) continua livre pra girar SÓ aquela construção
sem tocar na preferência salva. Ver
docs/notas/towers__tower_build.md#pending-tower-aim.

ONDE MORA
ProgressionStore.chosen_tower_aims (slot -> chave de TowerAim), seção
"loadout" do save, chave "mira_torres". PERTO é AUSÊNCIA da chave — mesmo
padrão de game.tower_aims (ver docs/notas/towers__tower_aim.md#cabecalho).
```
