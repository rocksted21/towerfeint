# Notas de `scripts/ui/hero_select/hero_stage.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
hero_stage.gd — o PALCO da tela de escolha (2026-09-22). Veio do redesenho
"palco + fileira" (ver ui__hero_select.md#palco-e-fileira): o card grande
com BUILDS/SKINS por herói virou UM card só, do herói escolhido.

  - STAGE_SIZE 340×452: cabe ao lado da fileira (504) nos 960 da tela com o
    título em cima; sobra ~30px no card, que a coluna centraliza.
  - SPRITE_BOX 256 = 4× o quadro de 64px — escala inteira, pixel limpo.
  - Halo radial (GLOW_PAD/GLOW_ALPHA) atrás do sprite, mesma receita de
    LoadoutHeroBackdrop._glow_texture. Sem ele o palco parecia um retrato
    maior; com ele o card lê como "ele está em cena".
  - show_hero RECONSTRÓI o card: moldura, preenchimento de hover
    (UIKit.wire_interaction) e pílula levam a cor do herói, e retingir tudo
    daria mais código que refazer uma árvore de ~15 nós num toque.
  - Toque no palco = ataque (HeroSelectCard.wire_preview_interaction).
  - Trancado: silhueta, "???", chip com a meta (HeroCardLock.goal_text),
    sem BUILDS/SKINS, botão desligado e modulate HeroCardLock.REST.
  - set_selected_glow(true) sempre: o palco É o escolhido, fica aceso.
```
