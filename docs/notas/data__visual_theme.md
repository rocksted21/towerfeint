# Notas de `scripts/data/visual_theme.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
visual_theme.gd — quinto pedaço tirado do arcane_feint_match.gd
(2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
Só DADO puro aqui — cor de time e ícones de status/buff — nenhuma
lógica de desenho mora aqui, isso continua todo em
arcane_feint_match.gd. O arquivo grande referencia isto com o MESMO
nome de sempre (ex.: `const BLUE := VisualTheme.BLUE`).
```

<a id="icon-placeholder"></a>
## `_ICON_PLACEHOLDER`

```
Placeholder pra quando o PNG do ícone não existir (o usuário troca/move
arte com frequência). Antes tudo isto era preload() e UM arquivo faltando
quebrava o jogo inteiro no parser — agora só fica sem aquele ícone e
imprime um aviso.
```

<a id="buff-icon-textures"></a>
## `BUFF_ICON_TEXTURES`

```
Ícones da fileira de status acima da unidade (ver _draw_troop_buff_icons e
_draw_group_count em arcane_feint_match.gd) — em res://ui/icones/. Vários
status REAPROVEITAM a arte de outro (ver comentários). NÃO desenham ícone
(mostram efeito no corpo): "shield", "grudado" (GOO_STATUS), "queimando",
"fúria", "armor", "dano" — mas seguem no dict como fallback de textura.
REMOVIDOS 2026-08-31 (mecânicas que não existem no jogo): "sorte" e
"debuff_sorte" (não tem sorte); "grudado" saiu do dict (o slime já mostra
efeito próprio, ninguém lê a textura). "tropas"/"shield" ficam só de
fallback — pelotão desligado, _draw_group_count nunca dispara.
```

<a id="bloco-4"></a>
## `bloco-4`

```
"medo" (névoa do vampiro, ver _apply_status): AINDA desenha ícone.
Reaproveita debuff_sorte.png — hoje é o ÚNICO uso desse arquivo, então
ele precisa continuar existindo (ou troque este caminho por uma arte
de medo dedicada). "preso" some sozinho no _apply_status.
```
