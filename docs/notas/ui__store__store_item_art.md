# Notas de `scripts/ui/store/store_item_art.gd`

<a id="cabecalho"></a>
## `cabecalho` (2026-09-25)

- Herói: o mesmo `HeroSpritePreview` do card, com a arte da skin
  (`HeroSkinCatalog.art`) — anima o idle.
- Torre e núcleo: a cena da própria skin é INSTANCIADA SÓ PRA LER o primeiro
  `AnimatedSprite2D` (SpriteFrames + animação "idle") e liberada na hora; ela
  nunca entra na árvore, então nenhum script de combate roda na vitrine. O
  SpriteFrames fica em cache por caminho.
- Núcleo e torre vão na MESMA escala do herói (não zoom inteiro): na cena do
  pacote o que importa é a proporção entre os três, igual na partida.
- Tudo preso num ponto no MEIO da caixa (`_pivot`/`_center`): o cartão estica
  a arte e ela continua centrada.
- Ícones do pack (baú, estrela...) são vetoriais exportados grandes: filtro
  LINEAR, igual ao RailButton.

<a id="pacote"></a>
## `pacote` — a cena do pacote (2026-09-25)

Pedido dele: "coloca o núcleo atrás do herói mais pro lado esquerdo e a torre
atrás mais pro lado direito — já usamos as torres nas skins, dá pra
reaproveitar". `bundle_scene`: herói na skin na frente (mais estreito que a
caixa, 60% da largura, pra sobrar lado), núcleo da skin atrás à esquerda e a 1ª
torre do pacote atrás à direita, os dois na MESMA escala do herói
(`caixa / frame_size` do herói) e com a base da arte no pé dele (35% abaixo do
centro). Vale no cartão da aba PACOTES e no largo do DESTAQUES/detalhe.

<a id="oferta"></a>
## `oferta` — a oferta do dia em cena (2026-09-25)

Pedido dele depois de aprovar os pacotes: "na oferta do dia coloca o núcleo e a
torre lá também". `deal_scene` usa a mesma cena do pacote: o item do dia entra
no lugar dele (skin do herói, núcleo ou torre) e o resto é o que o jogador tem
EQUIPADO naquele herói. Skin PADRÃO também aparece: núcleo padrão sai do
`CoreGateTuning` (a cena por herói da partida) e torre padrão da
`TowerScenes.TOWER_SCENE_PATHS` (a torre base de partida do herói).

