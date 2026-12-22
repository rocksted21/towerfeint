# Notas de `scripts/ui/hero_select/skins/ultimate_skins_page.gd`

Texto completo dos comentários que o `.gd` só aponta (`## ver ...#ancora`).

<a id="cabecalho"></a>
## `cabecalho`

```
SKINS > ULTIMATE. Uma aba por golpe liberado; a vitrine é o ícone + nome do
golpe na cor da skin. UltimateSkinCatalog só tem a padrão por enquanto; a
chave de posse é "ultimate<índice>" por herói.
```

<a id="tag"></a>
## `tag`

A lista de itens não tem descrição (ver `skin_shop_row.gd`): quem descreve é
a vitrine. Até 2026-09-21 ela só repetia o nome do golpe, o que bastava
enquanto toda skin era roupa. O MAESTRO (ver `heroes__hero_maestro.md`) muda
REGRA, e o jogador precisa ler isso antes de gastar — daí o campo `tag` no
catálogo: uma linha curta que substitui o nome do golpe na vitrine. Skin sem
`tag` continua exatamente como era.
