# Notas de `scripts/effects/orc_cave_tether.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
orc_cave_tether.gd — a CORRENTE de pedra + o CAMINHO iluminado que ligam a
boca da Caverna do Orc ("especial" do Orc, ver _orc_cave_fire em
orc_tower.gd) ao inimigo que ela agarrou. Pendurado no CORPO da tropa puxada
por _sync_cave_tether (troop_visuals.gd), igual ao RastroCaverna — mas em vez
de só poeira, DESENHA a linha inteira: dá pra ver QUAL tropa foi escolhida
(colchete pulsando em cima dela) e por ONDE ela está sendo arrastada (a
corrente até a boca + a rota tracejada do ponto onde foi pega). Pedido do
usuário 2026-08-30 ("a provocação em texto é legal, mas marca mesmo o
caminho e a tropa que ela escolheu e está puxando").

Dois pontos em coordenada de MUNDO, setados por quem pendura antes do
add_child: `mouth` (boca da caverna, fixo) e `from_pos` (onde a tropa foi
agarrada, fixo). A ponta "viva" é a própria posição deste nó (= corpo da
tropa), que acompanha sozinha. `team_color` = cor do dono da caverna.

NÃO se autodestrói por tempo: _sync_cave_tether chama extinguish() quando
"outro" para de ser "entering_cave" (a tropa chegou na boca ou a torre
sumiu no caminho) — mesma convenção de burning_effect.gd/orc_cave_pull_trail.
```

<a id="parent"></a>
## `parent`

```
Contra-escala: o corpo da tropa é reescrito com escala < 1 TODO frame
(ver _update_troop_visual_node) e este nó herda. Sem isto a corrente sai
fininha e as distâncias erradas; zerando a escala herdada, to_local()
vira só (ponto_mundo - posição_do_corpo).
```
