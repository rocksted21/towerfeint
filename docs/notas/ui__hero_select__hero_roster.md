# Notas de `scripts/ui/hero_select/hero_roster.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
hero_roster.gd — a FILEIRA de heróis (2026-09-22), ver
ui__hero_select.md#palco-e-fileira.

  - Grade 3×2 = 6 por página (pedido: "se tiver mais de 6 heróis poder ter
    um botão > pra passar pro lado").
  - 6 VAGAS FIXAS (Control de TILE_SIZE) na GridContainer, e os retratos
    são reparentados entre vaga e banco. Motivo: página pela metade com a
    grade encolhendo faria o JOGAR embaixo pular a cada virada de página.
  - Cada retrato tem vaga fixa (índice % 6): trocar de página é esvaziar as
    vagas pro banco e puxar os da página nova, sem recriar nada.
  - O banco é invisível e PROCESS_MODE_DISABLED: o idle animado
    (HeroSpritePreview redesenha todo quadro) de quem está fora da página
    não gasta quadro — regra de ouro dos 60 FPS.
  - O pager (RosterPager) some sozinho com uma página só; escondido, o
    VBox nem conta a separação dele.
  - reveal(): o herói de entrada pode morar na 2ª página.
```
