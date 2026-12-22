# Notas de `scripts/towers/tower_outline.gd`

<a id="cabecalho"></a>
## `cabecalho`

O contorno de time ajuda a distinguir torres no tabuleiro. Algumas artes
precisam ser vistas sem o shader para avaliar o sprite original. A cena da
Torre Infernal de Alcance marca o nó raiz com `disable_team_outline`; o helper
respeita essa metadata também quando o contorno é aplicado a um nível filho,
sem alterar as outras torres.

<a id="apply"></a>
## `apply`

Antes de construir o `ShaderMaterial`, percorre o nó recebido e seus pais em
busca de `disable_team_outline`. Isso permite que uma subcena de nível herde a
opção definida na raiz da torre.

<a id="bloco-2"></a>
## `_apply_material`

O material só é aplicado aos corpos parados de torre (`TileMapLayer` e
`AnimatedSprite2D`), sem atingir efeitos e projéteis anexados à árvore.

<a id="tuning"></a>
## `TUNING` (2026-09-16)

```
Pedido dele com print em campo (Ferreiro N1+N2 lado a lado): "tira essa
linha azul em volta das torres, tá atrapalhando mais que ajudando".
O contorno ficou DESLIGADO por tuning/tower_outline_tuning.tres
(enabled = false); apply() sai antes de criar material. A espessura
(0.7) foi pro mesmo .tres. O meta disable_team_outline por cena continua
valendo quando religar.
```
