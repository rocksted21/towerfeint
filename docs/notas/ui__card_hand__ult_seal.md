# ult_seal.gd — o ULT no fim da barra de mana (DORMENTE)

**2026-10-03, mesmo dia:** "volte o ultimate aonde estava!!!" — o ULT voltou pra coluna da
direita (`right_cards`), `plate_cards` vazio. O código ficou: pôr "ultimate" em `plate_cards`
(e tirar de `right_cards`) religa o selo.

## cabecalho

2026-10-03. A carta SABOTAGEM (ver `towers__tower_sabotage.md`) ficou com a vaga do
ULTIMATE na coluna da direita. Medo dele: "se tirar o ultimate dali o player pode não
saber que existe um ultimate". Resposta: o ULT vira um SELO colado no fim da barra de
mana do QUADRO DO HERÓI (`hero_level_plate.gd`) — a barra é o que o jogador mais olha,
e ela "termina" no ULT. Cinza enquanto a mana enche; com 5/5 acende, brilha e pulsa.
Ele: "se ficar ruim o ultimate a gente muda depois".

## como funciona

- É uma CARTA pequena (`extends card_view.gd`): a mão (`card_hand.gd`) cria, acende,
  apaga em cinza, pulsa, recusa sem mana e abre a escolha de lane igual fazia com a
  carta do ULTIMATE. Só o desenho muda: moldura na cor do ULT + a palavra `ult_seal_text`
  ("ULT", 17 px) — dourada pronta, verde no ULT GRÁTIS do nv4, cinza apagada.
- Lugar: `card_hand_tuning.plate_cards` (["ultimate"]). `UltSeal.screen_target` pega o
  fundo do quadro do herói LOCAL (`LevelPlate.layout(...).back`), vai pra tela e encosta
  o selo `ult_seal_gap` px depois dele, centrado na altura. `ult_seal_nudge` empurra fino.
  Segue o tabuleiro sem atraso (igual à barra do ROMPER).
- O OURO do quadro anda pra direita o tamanho do selo + vão (`CardHand.plate_reserve`,
  lido em `side_resources_hud._plate_gold_rect`). Só no seu quadro; o do rival não tem selo.
- Sem quadro do herói (`hero_xp_tuning.plate_enabled` false): o selo vai pra cima das
  cartas da direita.
- Tamanho: `ult_seal_pixels` 26×18 (× pixel_scale 2 = 52×36 de tela).

## nao conferido

Entregue SEM rodar o jogo: a posição do selo ao lado do quadro (e se encosta na casa ou
no herói) não foi vista. Knobs pra ajustar no Inspector: `ult_seal_gap`, `ult_seal_nudge`,
`ult_seal_pixels`.

## desligar

`plate_cards = []` e "ultimate" de volta em `right_cards` = a carta de antes.
