# Notas de `scripts/effects/rune_core_drag_effect.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
rune_core_drag_effect.gd — o tentáculo do Núcleo de Runas (torre "especial"
do herói infernal — a cena é Torre_Infernal_Especial.tscn (ver TOWER_SCENES).
Quando um tiro do Núcleo mata um inimigo nível 1 ou 2, o tentáculo busca o
cadáver e o revive para o dono da torre, respeitando o limite de conversões
por nível (ver _rune_core_on_kill em vampire_tower.gd). Este efeito:
  1. dispara uma corrente do núcleo até o corpo (que continua VISÍVEL — era
     esse o problema antes: a tropa morria, sumia, e o tentáculo pegava o
     nada);
  2. a corrente acompanha o corpo enquanto troop_movement o reboca até o
     marcador "revive";
  3. segura ~1s ali: brasa subindo, corrente tremendo — "sendo corrompido"
     (a tinta vermelha no CORPO é feita por troop_visuals via "rune_corrupted");
  4. flash, a corrente recolhe, o efeito se libera. A tropa volta a marchar
     como aliada (troop_movement).

Setado antes do add_child: `anchor` (marcador "revive", mundo), `grab`
(posição inicial do corpo, mundo), `tint` (cor do dono), `follow_troop` (o
Dictionary da tropa capturada — a ponta viva da corrente vira a posição do
corpo dele), `drag_time`/`hold_time` (em sincronia com RUNE_DRAG_DUR/
RUNE_HOLD_DUR do match). Sem `follow_troop` cai num modo autônomo com uma
"vítima" desenhada (não usado hoje, deixado pra reaproveitar). Se autodestrói.
```
