# Notas de `scripts/tower_badge_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Camada dos selos do PÉ da torre — identidade (ícone da variante + pips de
nível) e buffs (ícone + número), ver scripts/rendering/tower_base_badges.gd.

2026-09-05: saiu daqui o _draw_tower_hover_info, o rótulo de texto
"Nv 1 · PORRADA · PÓLVORA" que aparecia acima da torre sob o mouse. Ele era
desktop-only, repetia o que o menu de clique já diz, e nos prints do usuário
era ele que apanhava da barra do CastRing e da placa de ordem agendada. O
único dado dele sem figura equivalente era o NÍVEL — que virou os pips da
fileira de identidade.
Mesmo motivo das outras camadas do projeto (hero_layer.gd,
world_alert_overlay.gd): draw_rect/draw_texture_rect desenham no CanvasItem
do NÓ que os chama, e o _draw() do tabuleiro tem z_index -1 — o selo ficava
atrás da arte da própria torre (z_index 1). Pedido do usuário 2026-08-26:
"coloque o z_index dos ícones acima das torres".

z_index definido no _ready de arcane_feint_match.gd: acima de torre (1),
tropa (2), projétil (3), herói (4) e fantasma de colocação (5), e ainda
abaixo dos avisos flutuantes (world_alert_overlay, 10) — o aviso
"TORRE NÍVEL 2!" continua sendo a coisa mais na frente da tela.
```

<a id="bloco-2"></a>
## `bloco-2`

```
A marcha tracejada da torre em ritual SAIU daqui em 2026-09-07: ela é
marcação de CHÃO, não selo, e nesta altura passava por cima do sprite da
própria torre. Agora mora na RitualDashLayer (z 0, abaixo das torres) —
ver scripts/rendering/ritual_dash_layer.gd.
APAGÃO/GERADOR. Esta chamada foi tirada em 2026-09-03 (print do usuário:
a plaquinha competia com a placa do relógio) e VOLTOU em 2026-09-04 sem
as caixas de texto — porque tirar a função inteira levou junto o TILE do
evento, que é a única coisa que desenha a célula do GERADOR (
MapEventSystem._show_marker não cria marcador pra esse prêmio de
propósito, ver blackout_shield.gd). Sem tile não havia o que clicar, e o
apagão voltou a ser um evento que "simplesmente acontece". Ver
MatchRenderer._draw_blackout_marker.
```
