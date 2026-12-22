# notas — scripts/ui/kit/studio_mark.gd

## cabecalho

Nasceu em 2026-09-13, no dia em que o nome e o logo do estúdio fecharam
(BAIT GAMES + A MORDIDA). Ficou em módulo próprio, e não dentro de
`title_screen.gd`, pelo mesmo motivo de `GameLogo`: a assinatura vai reaparecer
em splash, tela de fim de partida e créditos, e nenhuma dessas telas deve
recopiar o desenho.

Duas marcas diferentes, não confundir:

- **GameLogo** = a marca do JOGO (Tower Feint). Grande, no meio da tela.
- **StudioMark** = a marca do ESTÚDIO (Bait Games). Pequena, no rodapé.

## build

`scale` é inteira porque a marca é bitmap: em escala fracionária o Godot
distribui os pixels de forma desigual (uns com 2 telas de largura, outros com
3) mesmo com `TEXTURE_FILTER_NEAREST`, e o desenho perde o contorno da
mordida. Regra completa em `docs/GAMEDESIGN_marca.md`, seção 4.

Escala 2 na tela de título = 220x32, com a palavra em 20px de altura — acima
do piso de 17 da REGRA ZERO. Se um dia a marca subir pra escala 3, conferir se
o rodapé ainda não encosta no botão CODEX.

O PNG `ui/logo/bait_games_lockup.png` é **gerado**, nunca editado à mão:

```bash
python3 tools/marca/gerar_marca.py
```
