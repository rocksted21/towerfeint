# Notas de `scripts/match/hero_xp.gd`

## `cabecalho`

XP E NÍVEL DO HERÓI (2026-10-01). Pedido dele: mostrar o nível do herói na base ("pra
saber o nível do ULTIMATE") e, já que o nível fica à mostra, fazer o herói UPAR jogando.
Antes o nível era só relógio e igual pros dois (`HeroLaneUnitTuning.level_for_turn`:
nv2 na virada 5, nv3 na 10, nv4 na 15) e só mexia no ULT.

Regra fechada com ele (proposta "XP do herói", aprovada com "sim pode fazer"):

- **XP** (`tuning/hero_xp_tuning.tres`, grupo "De onde vem o XP"; números em `#numeros`):
  - virada que passa (`xp_per_turn`; a 1ª vale 0). É derivada de `game.beat`, não somada
    num contador — por isso o online não precisa mandar nada pra ela.
  - ATAQUE que ACERTA a torre (`xp_per_hit`): pancada que tirou vida ou derrubou. Quicou no
    escudo/defesa = nada. Uma vez por ataque (`xp_paid` no registro do ataque).
  - abate do herói em campo no ULTIMATE (`xp_per_kill`), pelo funil `WarHero.note_blow`.
- **Defesa NÃO dá XP**: ATQ 2 x DEF 2 já pende pra defesa (ele mesmo viu em 09-29); XP por
  defender engordaria a tartaruga. Defender já paga (torre salva, rival -2 de mana).
- **Construção NÃO dá XP**: ouro = torre, XP = herói, sem misturar as duas economias.
- **Piso pela virada**: só com as viradas o herói chega no nv2 (virada 9); nv3/nv4 só jogando.
  Sem piso nenhum quem fica pra trás nunca sobe e o ULT dele vira papel.
- **Skills ficaram de fora** (5 regras = 5 balanços). Se o nível pegar, cada skill ganha
  um sabor no nv3, igual às torres.

`enabled` false = tudo volta: nível pelo relógio, ninguém ganha XP. A placa continua
mostrando o nível (do relógio), sem régua.

Online: o XP GANHO viaja no retrato (`xp_b`/`xp_r`, delta genérico); a parte da virada
sai do `beat`, que já viaja. Não é segredo — a plateia vê igual.

## `dano`

O nível escala o dano do ATAQUE na torre: `tower_assault_tuning.attack_damage` (0,5 vida
de nv1) × `attack_mult_by_level` (1 / 1,5 / 2 / 2,5). A escada é a MESMA da vida da torre
(`life_lv1/2/3` = 1 / 1,5 / 2), então **mesmo nível = 2 ataques**:

- herói nv1 em torre nv3 cheia = 4 ataques (o de hoje);
- herói nv2 = 3; herói nv3 ou nv4 = 2;
- herói nv3 em torre nv1 = 1 ataque (a pancada derruba).

Motivo dele: "atacar uma torre nível 3 com life cheio é bem demorado". Efeito colateral
avisado na proposta: o fim de jogo fica mais destrutivo pros DOIS (todo mundo chega no nv3
na virada 10 só pelo relógio). Desligar `attack_scales` = sempre o dano de nv1.

Quem aplica: `tower_assault.gd::_damage` (carregado e golpes picados; o cliente só usa no
desenho).

## `ult-ao-vivo`

Subiu de nível no meio do ULTIMATE (abate dá XP) = a tropa dele troca de degrau na hora
(`HeroLanePower.relevel`): vida na MESMA %, ataque do degrau novo, e o multiplicador de
vida do modo de loja (ATIRADOR/MAESTRO/SAQUE) continua por cima. O selo em campo
(`visual_level`) muda junto, então o número dele bate com a placa da base. Só sobe, nunca
desce. Chave `ult_levels_up_live`.

Conferido em clone (bancada XpUlt): abate que fecha o nível no meio do ULT troca o selo da
tropa na hora (2 -> 3) e o LEVEL UP sai no herói em campo. A testar por ele: o ritmo das
viradas com o ATAQUE mais forte no fim e os números da `#numeros`.

## `numeros`

2026-10-01, 2ª rodada (ele jogou a 1ª): "no ULT se mata muito... vai upar quase pro lvl 4 — a
não ser que cada nível aumente mais 1 de XP pra conseguir upar". Na 1ª rodada era +1 de tudo e
degraus 4/9/14 (o relógio de antes): só as viradas já levavam todo mundo ao nv4 na 15 e um ULT
cheio de abate pulava 2 níveis. Medido em bancada (clone, XpLab): ULT com o campo cheio dá de
1 a 3 abates na virada 5-9; ele viu bem mais jogando (late game, tropa de nível baixo).

Escala nova (XP maior, abate barato, nível mais caro a cada degrau — a ideia dele):
- virada **+2**, ATAQUE que acerta **+5**, abate no ULT **+1**;
- custo do nível (`level_cost`): nv2 **15**, nv3 **20**, nv4 **25** (acumulado 15/35/60).
- Só relógio: nv2 na virada 9, nv3 na 19, nv4 nunca. Um ULT com 15 abates = no máximo 1 nível.

## `xp-na-tela`

O XP agora se VÊ sendo ganho (pedido dele: "player gosta de ver a XP sendo conseguida") e o
nível tem LEVEL UP de verdade ("sentimento de progressão e força"): ver
`heroes__base__hero_xp_fx.md` (o "+XP" voando e o estouro) e
`heroes__base__hero_level_plate.md` (o quadro da base). O XP que entra na BARRA é o MOSTRADO
(`HeroXpFx.shown_xp` = real − o que ainda voa): a barra enche quando a bolinha pousa e o LEVEL UP
dispara nesse quadro. A regra (ULT, dano) usa o XP real na hora — ~0,8 s antes do desenho.

## `progressao-sincronizada` — regra ativa, 2026-10-01

Substitui o ganho por ATAQUE/abate descrito no histórico acima. Escolha do jogador:
XP somente pelas viradas, ambos os heróis sempre no mesmo nível. +3 XP por
virada passada (primeira = 0); custos 12/15/18, acumulados 12/27/45.
Nv2 na virada 5, nv3 na 10, nv4 na 16 (pedido: nv4 no turno 15 ou 16).
`turns_only = true` ignora `_earned` e bloqueia `gain`, mesmo com dados antigos.
`xp_per_hit` e `xp_per_kill` ficam 0. A régua, os +XP das viradas e LEVEL UP
continuam. Dano de ATAQUE e ULT seguem o nível, além das cinco skills.
Ver `heroes__hero_skill_progression.md` para a tabela aprovada.

## `ult-gratis` — 2026-10-01

O nv4 dá 1 ULTIMATE sem mana (`free_ult_level` / `free_ults`, grupo "O que o nível faz"): carta
com GRÁTIS no lugar dos pips e linha "ULT GRATIS!" no LEVEL UP (`free_ult_text`). Ver
`heroes__hero_ultimate_gift.md`. E o dano do ATAQUE por nível agora se VÊ antes de cair: o pedaço
pisca na barra da torre durante a carga (`rendering__tower_hit_preview.md`).
