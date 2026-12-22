# Notas de `scripts/rendering/render_troops.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
render_troops.gd — camada das TROPAS (quebra de match_renderer.gd,
2026-09-09). O corpo da tropa, a barra de vida (com lasca de dano, cura e
escudo), os contadores de status, o número do pelotão e a morte — sprite de
queda e o corpo caído que fica no rastro da marcha.
```

<a id="status-pos"></a>
## `status_pos`

```
A barra de vida NÃO sai daqui: o _draw() do tabuleiro tem z -1 e a barra
ficava atrás da torre e do corpo grande do elite. É desenhada por
troop_hp_bar_layer.gd (z 8), que chama _draw_all_troop_health_bars.
Selo/ícones usam a posição SEM o jitter (visual_offset): usar o mesmo `pos`
do corpo fazia o selo de cada tropa balançar até ±1.8px, então duas tropas
vizinhas na mesma lane nunca ficavam com os selos na mesma altura.
```

<a id="bloco-3"></a>
## `bloco-3`

```
O ×N só entra quando o grupo passa do que dá pra MOSTRAR
(Visuals.MAX_VISIBLE_MEMBERS_WIDE): até 6 cada membro tem sprite próprio, o
número era informação repetida. Acima disso volta a ser a única pista.
O ×N e a barra de vida esperam a tropa terminar de entrar em cena (ver
TroopEntryFade.fully_in): número opaco flutuando sobre um corpo meio
transparente é pior que não ter número nenhum.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Os ícones de buff/debuff da tropa saíram do tabuleiro em 2026-09-01 (viraram
faixa no rodapé do dock) e a faixa foi removida de vez em 2026-09-08. Só o
buff PERMANENTE (célula de atributo, MatchUI._update_hero_buff_row)
continua. Histórico/como voltar: scripts/ui/_backup/troop_status_strip_2026-09-08.gd.txt
```

<a id="bloco-5"></a>
## `bloco-5`

```
Move/anima os nós reais instanciados de game.TROOP_BODY_SCENES — chamado uma
vez por frame em game._process, não em _draw (aqui a gente MUDA nó de verdade,
não só emite comando de desenho). O pool de nós cresce/encolhe pra acompanhar
game._visible_group_member_count, reaproveitando os offsets de formação do
caminho placeholder.
```

<a id="troop-health-bar-allowed"></a>
## `_troop_health_bar_allowed`

```
Com muita tropa nv1/nv2 na tela as barrinhas viravam poluição. Especial
(qualquer nível) e tropa comum nível 3 sempre mostram. Nv1/nv2 comuns têm
toggle em HealthBarSettings, desligado por padrão. Segurar ALT/CMD revela
todas enquanto a tecla está pressionada (KEY_META é o nome do Godot pra
Command no Mac; checar os dois cobre os dois SOs).
```

<a id="draw-troop-death-sprite"></a>
## `_draw_troop_death_sprite`

```
Corpo caído (TroopMovement._queue_troop_death): o nó de cena já foi liberado —
desenha direto dos frames da CENA do tipo, lendo o SpriteFrames sem
reinstanciar a cena a cada quadro (ver _troop_death_sprite_frames, cacheado).
O fallback por atlas fixo é só rede de segurança pra tipo sem cena.
```

<a id="troop-death-animation-name"></a>
## `_troop_death_animation_name`

```
Nome da animação de morte igual ao que TroopVisuals._update_troop_visual_node
monta pra tropa viva (mesmo padrão "<ação>_<direção>_lvl<N>", cai pro sem
nível, cai pro "default") — tem que ser IDÊNTICO pro corpo caído continuar na
mesma pose que a tropa tinha ao morrer.
```

## heroi-em-campo

`_draw_troop` recebe TODA tropa de `game.troops`, e o desenho na unha
(`_draw_character_frame`) é o caminho de quem tem `visual_nodes` vazio. O HERÓI
EM CAMPO (HeroLaneUnit, o ultimate) tem `visual_nodes` vazio **de propósito** —
`deploy()` solta o corpo de tropa porque quem desenha é a cena dele
(HeroLaneBody) ou `RenderHeroes._draw_hero`.

Sem a saída, ele caía no desenho na unha com `troop.type` = a PORRADA do
exército (`orc_grunt`, `zombie`, `monge`...). Esses tipos não têm folha em
`TroopArt.HERO_SHEET_PATHS`, e o `get(alias, HERO_SHEET_PATHS["skeleton"])` de
lá entregava a folha do **Skeleton1**: um esqueleto marchando no lugar do herói
(relato do usuário 2026-09-22, cliente online da ranqueada — no cliente era o
único corpo andando, porque a cena do herói ficava parada por falta do tick).

A BARRA DE VIDA dele continua saindo daqui (`hp_bar_especial`): a saída é só do
bloco do corpo, não do método.
