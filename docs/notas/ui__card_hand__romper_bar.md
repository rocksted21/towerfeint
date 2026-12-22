# romper_bar.gd — o ROMPER na barra da obra

## cabecalho

2026-09-29 (3ª rodada do dia). O rascunho dele pôs 2 cartas MAIORES por lado e tirou
o ROMPER da coluna. Pedido: "ele tem que aparecer sempre quando uma torre for
construída ou upgrade, mesmo que não tenha mana, que é pra lembrar que pode ser
usado... não pode ficar em cima da construção pra não tapar o tile... na lane fica
feio o botão em cima das tropas... eu não tenho esse espaço".

Saída (proposta minha, aceita com "vamos fazer o teste"): enquanto o rival tem OBRA
(`tower` = construção nova, `upgrade` = evolução), a barra de vida embaixo da torre
vira a barra do ROMPER, no MESMO lugar (`TowerHealthLayer.bar_point`, a conta da barra
de vida). Não sobe no tile, não desce na lane, não gasta espaço novo.

- Aparece em TODA obra do rival (`CardRules._interrupt` → `show` = há obra), com ou
  sem mana. Sem poder usar: moldura CINZA (`dim_tint`) e os pips de mana acendendo.
  Usável: roxa (`interrupt_color`), brilho pulsando igual às cartas.
- Desenho: moldura da carta (`CardView.frame`), poço escuro, "ROMPER" (fonte pixel
  16, `site_bar_font`) e os 5 pips embaixo do nome. 56×19 px de arte × 2
  (`site_bar_pixels`) — da altura da barra de vida, mais larga.
- Toque na barra = a carta ROMPER de sempre (`CardHand._on_card("interrupt")`):
  usável → `OrderPlanning._interrupt_now()`; sem mana → painel de mana treme + pips
  vermelhos (`SideHud.refuse_mana`); outro motivo → som de erro. Nenhum aviso novo,
  nenhum sumiu (regra "trocar entrada mantém avisos").
- Toque na PRÓPRIA OBRA (a casa inteira dela) = o mesmo toque (`site_bar_taps_obra`).
  Com o ATAQUE escolhido, o toque segue sendo o do ATAQUE.
- Evolução: a barra de vida daquela torre some enquanto o ROMPER está em cima
  (`CardHand.covers_cell`, lido por `tower_health_layer.gd`). Construção nova ainda
  não tem barra de vida — a do ROMPER ocupa o lugar onde ela vai nascer.
- Posição por quadro (segue a câmera), sem correr atrás: colada na torre.

Chaves: `tuning/card_hand_tuning.tres` → `site_cards` (tirar "interrupt" daí e pôr
em `left_cards` devolve a carta do lado), grupo "ROMPER na obra".
Backup: `../backups/romper-na-barra-2026-09-29/`. Não conferido rodando.

## Adormecido (2026-09-29)

O ROMPER inteiro dorme (`interrupt_charge_tuning.interrupt_enabled = false`): a barra
não nasce. Ver `match__interrupt_charge_tuning.md#interrupt-enabled`.
