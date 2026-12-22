# hero_xp_fx — o XP sendo ganho e o LEVEL UP (2026-10-01)

Pedidos dele na 2ª rodada do XP: "tem que ter sinalização de LEVEL UP... o que os jogadores
gostam é de ver a evolução do herói ocorrendo... sentimento de progressão e força" e "não tá
sendo intuitivo o que é essa barra amarela, precisamos mostrar algo como +1 XP quando consegue
XP... player também gosta de ver isso".

Camada `HeroXpFx` (Node2D, z 11 = teto do tabuleiro, junto dos números de dano), criada no
`match_bootstrap`. Só desenho; redesenha por quadro SÓ com algo no ar.

- **"+N XP"** (`popup`): sobe de onde o XP saiu — do HERÓI no ATAQUE que acerta, da TROPA no
  abate do ULT — e uma bolinha dourada (cauda de cometa) voa até a ponta do enchimento da
  barra de XP do quadro. Só quando ela POUSA o XP entra na barra (`shown_xp` = real − voando),
  então a barra ensina o que é. Teto de 24 no ar (ULT cheio): o mais velho pousa na hora.
- **Virada**: "+N XP" sobe à DIREITA do quadro (em cima tampava o quadro), sem bolinha.
- **LEVEL UP** (o nível MOSTRADO subiu): só o texto "LEVEL UP" à ESQUERDA do contador
  existente da base, com 8 px de respiro e alinhado ao número na mesma linha nos dois times.
  Fica parado e apaga no fim, sem segundo selo, zoom, subida, coluna de luz, anel ou faíscas.
  Um aviso por time. Som `level_up_sound` em `hero_xp_tuning.gd` (PROVISÓRIO:
  `sfx_movement_portal3.wav` do pack 8-bit; trocar no Inspector de `hero_xp_tuning.tres`).
  `AudioManager._play` reproduz no canal SFX local nos dois lados.
- **Online**: o host chama `popup` e grava `record_xp_gain` (vfx `"xpg"`: time, valor, ponto);
  o cliente toca pelo `NetVfxReplay`. O XP viaja no retrato (`xp_b`/`xp_r`) no MESMO pacote,
  então o "voando" do cliente bate com o do host. LEVEL UP e "+N XP" da virada saem do estado
  (cada lado vê o próprio), sem evento.
- Fonte: corpo 12 pros três (selo, "+XP", LEVEL UP) = um atlas de glifo só.

Conferido em foto no clone (bancadas XpShot/XpUlt, só no clone). Não testado em 2 aparelhos.

## Simplificação pedida no print — 2026-10-01

O jogador pediu somente "LEVEL UP" à esquerda do contador. Saíram as linhas de
desbloqueio da skill e de ULT grátis; os benefícios continuam funcionando e a carta
continua indicando o ULT grátis. O aviso usa a geometria do quadro, mesmo com o herói
em campo. Revisão estática; esta simplificação não foi testada ao vivo.
