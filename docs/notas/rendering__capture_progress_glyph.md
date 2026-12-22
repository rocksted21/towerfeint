# rendering/capture_progress_glyph.gd

## cabecalho

O ÍCONE DE CAPTURA (2026-09-15, pedido do usuário: "só tem a seta... temos que
pôr algo abaixo dela sinalizando que tá capturando"). Mesmo desenho do botão
CAPTURAR (`ui/icones/botoes_ui/acao_capturar.png`, torre com bandeira), preso
logo abaixo da `ForgeOwnerArrow`, só enquanto existe um projeto `capture` ou
`feint_capture` na célula. O blefe mostra o mesmo ícone, de propósito.

Quem chama: `tower_hint_chips._draw_forge_marker`, logo depois da seta.
Animação: a MESMA da seta de evoluir (2026-09-15, pedido do usuário — o
balanço+pulso próprio da 1ª versão ficou ruim). Chama `RitualStateGlyph.draw`
com o progresso da captura e `capture_glyph_size` como tamanho base.

Memória: 64×64 RGBA sem mipmap = 16 KB, e é o mesmo arquivo do botão
CAPTURAR (`TowerStats.ACTION_ICONS`), então não carrega nada a mais. Relógio de parede.

Online: lê `blue_project`/`red_project`, que já vão no retrato.

## tuning

`tuning/tower_badge_tuning.tres`, bloco `capture_glyph_*`: liga/desliga,
textura, tamanho base e respiro abaixo da seta. O resto vem de
`ritual_upgrade_arrow_*` / `ritual_state_bob_*` (mexer lá muda as duas).
