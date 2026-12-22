# Notas de `scripts/effects/tower_upgrade_shockwave.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Clarão que ESTOURA saindo da torre no instante em que um upgrade termina —
pedido do usuário 2026-08-28: "igual a explosão da estrela da morte de star
wars". Puramente visual, sem barra de progresso, sem dano. Autodestrói
sozinho: quem instancia (ver ritual_system._complete_project) não precisa
dar queue_free().

─── CONSERTO 2026-09-06 ───
O script apontava pra dois nós que NÃO EXISTEM MAIS na cena: um Line2D
"Ring" e um "CPUParticles2D". A cena foi redesenhada em algum momento e
ficou só com o CPUParticles2D "Clarao"; o script não acompanhou. O estrago
era pior do que dois erros no console: `_ring` vinha null, e o `_ready`
tratava isso como "cena quebrada" e dava queue_free() NA HORA — ou seja, o
nó morria no mesmo quadro em que nascia e o efeito simplesmente não existia
há tempos. Só apareceu agora porque o ritual de 1 virada (ver
EconomyTuning.project_ticks) fez os upgrades ficarem duas vezes mais
frequentes e o console encheu.

Agora o script lê a cena com get_node_or_null e trabalha com o que achar:
qualquer CPUParticles2D filho é tingido e disparado, e o nó se apaga sozinho
quando a partícula mais longa termina. Renomear ou somar nós na cena não
volta a quebrar nada — no pior caso o efeito fica mudo, nunca com erro.
```
