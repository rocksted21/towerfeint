# Notas de `scripts/ui/loading/loading_panel.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O DESENHO da tela de loading, e só ele. Nasceu em 2026-09-12 quando o
usuário olhou a tela antiga ("CARREGANDO..." parado no meio do nada) e
pediu barra: "tanto de load do jogo quanto do player carregando e se
conectando".

São DUAS linhas, cada uma com rótulo curto à esquerda, recado de UMA
palavra à direita e a barra embaixo:
  JOGO     — os passos de load deste aparelho (ver match_loading.gd).
  JOGADOR  — só existe no online; nasce apagada (modulate 0.35) e acende
             quando a etapa 1 termina, pra ficar claro que é a VEZ dela.

A barra é a UIKit.bar já existente (as texturas Loading Bar do kit), então
ela combina com a barra de XP do loadout — não é um widget novo.

Duas decisões que valem a pena lembrar:
  • a barra PERSEGUE o alvo (TUNING.bar_speed) em vez de saltar: o passo de
    load é instantâneo, e um salto de 0 pra 1 não se lê;
  • `tick(dt)` recebe delta de PAREDE de quem chama. Esta tela pode nascer
    com Engine.time_scale em 0, herdado de um congelamento dramático da
    partida que acabou de morrer (ver
    docs/notas/feedback_frozen_block_wall_clock), e aí o delta do _process
    é zero e a barra nunca sai do lugar.

Rótulos em PIXEL e grandes (REGRA ZERO do CLAUDE.md) — por isso "JOGO",
"JOGADOR", "PRONTO", "ESPERANDO", e não frases.

ABERTURA (`build(online=false, brand=true)`): usa `ui/MenuBackdrop.tscn` com
uma tinta escura por cima, mantém o nome `TOWER FEINT` e mostra os seis PNGs
de `ui/icones/faixas/` em uma fileira de 64 px, com filtro nearest. O método
`boot_visual_paths()` expõe o fundo e os emblemas para BootLoading aquecê-los
junto com o título e a seleção de heróis.
```
