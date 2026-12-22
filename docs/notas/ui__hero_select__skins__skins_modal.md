# Notas de `scripts/ui/hero_select/skins/skins_modal.gd`

Texto completo dos comentários que o `.gd` só aponta (`## ver ...#ancora`).

<a id="cabecalho"></a>
## `cabecalho`

```
A janela de SKINS (2026-09-19). Pedido do usuário: "fiz a parte de skins de
torres dentro da janela de BUILDS.. quero tirar isso de lá, criar um novo
botão no card de personagens, abaixo de BUILDS, colocar SKINS; quando clicar
em SKINS aparecer uma nova janela apenas para as skins do personagem".

─── O QUE ELA MOSTRA ───
Só COSMÉTICO, comprado com cristais (a moeda que o Codex tinha criado pra
skin de torre, `ProgressionStore.tower_skin_shards`, 1200 de partida):
  · HERÓI    — skins do boneco (HeroSkinCatalog; hoje só a padrão, as do
               PixelLab entram na lista);
  · TORRES   — as skins de torre que já existiam (TowerSkinCatalog), com a
               vitrine de verdade (TowerSkinArena);
  · NÚCLEO   — as 4 skins de scenes/nucleos/skins/ que estavam sem loja
               (CoreSkinCatalog) — a IDEIA A MAIS pra vender: arte pronta,
               aparece a partida inteira na base do jogador;
  · ULTIMATE — a roupa do golpe (UltimateSkinCatalog; só padrão por ora).

─── O DESENHO ───
Mesma moldura/cabeçalho/trilha da janela de BUILDS (LoadoutModal), com a
borda em OURO pra ser lida como "loja". Cada página é uma SkinShopPage:
vitrine à esquerda + botão de ação embaixo, lista à direita. Zero texto de
descrição — o usuário mandou "tirar tudo que tem letrinha pequena, deixar
tudo intuitivo": a vitrine mostra o que o texto explicaria.

─── O QUE FOI REMOVIDO ───
tower_skin_loadout_row.gd (a loja dentro de BUILDS > TORRES, com catálogo
de descrições) e tower_skin_preview.gd (o desenho falso "SIMULAÇÃO DE
COMBATE": texturas do PNG copiadas num _draw com bolinha de projétil). O
usuário: "o preview ficou uma bosta, apague e crie uma nova, que apareça
realmente como a torre ataca e o projétil bate numa tropa".
```
