# tower_sabotage.gd — SABOTAR (carta SABOTAGEM)

## cabecalho

2026-10-03. O jogo virou SABOTOWERS e não tinha uma ação de sabotar. Numa conversa fora
do projeto (claude.ai, sem ver o jogo) saiu "sabotar = 1 de mana, trava a venda 20 s +
apagão curto, DEFESA não bloqueia". Revisado com o jogo na mão:
- trava de venda JÁ existe (`marked_tower_lock`, do aviso até a pancada);
- "DEFESA não bloqueia" = golpe imbloqueável, que ele já recusou como roubado
  (ver memória `feedback_balanco_simples_nada_roubado`);
- não havia vaga pra 5ª carta.

Escolha dele entre 4 caminhos: **SABOTAR = APAGÃO**. E a carta entra **na vaga do ULT**;
o ULT foi pro fim da barra de mana (ver `ui__card_hand__ult_seal.md`). "Se ficar ruim o
ultimate a gente muda depois."

Lembrete de histórico: a mecânica de torre calada é a do antigo PROFANAR, que ele tirou em
2026-09-13 por "tava muita coisa". Volta agora porque TROCA uma carta (a do ULT) em vez de
somar, e porque o nome do jogo pede.

## regra

- É o ATAQUE inteiro com outra pancada: pré-aviso 1,5 s + balão, caminho com setas,
  carga, hit stop, `marked_tower_lock`, travas entre ações, DEFESA EM PESSOA segura
  (a pancada quica). A ordem é a mesma `{"type": "assault"}` com `"sabotage": true` —
  por isso tudo que pergunta "assault" (DEFESA acende, IA defende, online, trilha) já vale.
- Mana: `sabotage_cost` 1 (ATAQUE 2, DEFESA 2). Cobrada quando o aviso começa.
- Alvo: torre do rival que dá pra atacar E não está apagada (`Sabotage.can_target`).
- Escudo de pé na hora da pancada: quica, nada apaga.
- Sem XP (o `_paid_hit` só paga dano de verdade) e sem prévia na barra de vida
  (`tower_hit_preview` ignora sabotagem: ela não tira vida).

<a id="apagao"></a>
## apagao

`Sabotage.land` escreve `game.disabled_towers[cell] = sabotage_turns + 1` (e o
`disabled_tower_span` igual). A contagem desce no começo de cada virada
(`BeatCycle.start_beat` → `_tick_disabled_towers`), então com `sabotage_turns` 1 a torre
fica apagada **o resto da virada em que a pancada acerta + a próxima inteira**.

O que "apagada" faz já existia (é a mesma conta do PROFANAR/Surto):
- não atira (`tower_combat`), não solta tropa (`troop_spawn._pending_source_is_valid`), mina não paga
  (`gold_mine`), Forja/Infernal/Vampiro/Religiosos/Elite calam;
- desenho: X dourado + contador "1/2" embaixo (`render_towers._draw_sealed_tower_marks`) e
  a torre piscando de leve (`tower_nodes._update_disabled_tower_fx`);
- volta com o aviso "TORRE REATIVADA!"; vender a torre limpa o selo (`tower_sell`).
- Aviso em cima da torre quando apaga: `sabotage_alert` ("SABOTADA!", EN "JAMMED!").
- Online: `disabled_towers`/`disabled_tower_span` já viajam no retrato; o aviso também
  (`floating_alerts`); o balão vai no vfx "atcall" com `s: 1`; o ataque em curso leva a
  marca no 7º campo de `asl_b/asl_r`.

## carta

`card_rules` → `_attack(game, team, true)`; `card_hand` trata "sabotage" igual ao "attack"
(toca a carta, cantos + setas nas torres que dá pra apagar, toca a torre). Com o rival
EXPOSTO (+MANA), ela pulsa e brilha junto com o ATAQUE. Ícone: o raio roxo antigo
(`ui/icones/botoes_ui/acao_sabotar.png`), cor `sabotage_color`.

Lugar (mesmo dia, 10-03, 2ª rodada dele): nome **SABOTAR** (EN "JAM"), coluna da ESQUERDA no
lugar da DEFESA (`left_cards = attack, sabotage`). O ULT VOLTOU pra coluna da direita
(`right_cards = ultimate, skill`; o selo da barra de mana ficou dormente, `plate_cards` vazio).
A DEFESA virou carta de TORRE: aparece do lado da torre atacada só quando dá pra usar
(ver `ui__card_hand__card_hand.md#defesa-na-torre`). A 1ª rodada (SABOTAGEM na vaga do ULT,
ULT no selo) está no backup `../backups/defesa-na-torre-2026-10-03/`.

## meditar

O furo que ele achou (10-03): depois de ATAQUE × DEFESA os dois ficam zerados e meditar sai
de graça, porque o ATAQUE pede 2. Com a SABOTAGEM de 1, em 12 s o rival tem 1 pip e apaga a
torre EXPOSTA de quem medita. Ele achou ainda apelão: `meditate_gold_cost` foi pra 10 no
mesmo dia (+MANA vira o espelho do +OURO).

<a id="ia"></a>
## ia

- IA com política (`hero_ai_director._add_sabotages`): nota `ai_sabotage_score` (30) + 6 por
  nível da torre + risco, +12 se não tem mana pro ATAQUE, +10 pressionando, -18 defendendo,
  mina vale mais, e a oportunidade de quem medita (`Exposure.attack_value(..., true)`).
  `_read_opportunity` também acorda com só 1 de mana.
- IA simples (`AiTowerAssault._pick_sabotage`): sem mana pro ATAQUE, sabota quem medita ou,
  com `ai_sabotage_chance`, a torre de nível mais alto.
- Defender: a chance cai `ai_sabotage_shield_drop` (0,2) quando o golpe é sabotagem.

## desligar

`tower_assault_tuning.sabotage_enabled = false` some com a carta (e aí volte "defend" pra
`left_cards` e tire de `site_cards`, senão a coluna fica com uma carta só).
Backup do antes: `../backups/sabotar-ult-na-barra-2026-10-03/`.
