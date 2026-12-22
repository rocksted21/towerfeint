# PREPARAR (2026-09-24)

## cabecalho

A jogada da BASE. Em vez de sair pro campo, o herói gasta a vez em casa
mexendo o caldeirão. Ideia do usuário a partir da base: "evita o herói ficar
ocioso quando tá sem dinheiro ou quer guardar grana".

Três preparos (anel da base, toque nas colunas da base):
- **AFIAR** — adianta 1 PIP da régua de recarga do INTERROMPER
  (`sharpen_pips`, `InterruptCharges.advance_recharge`). Na 1ª versão era +1
  carga inteira e ele cortou: "tá apelona, tem que ser apenas 1 pip".
  Apagado com as cargas no teto.
- **RECRUTAR** — +1 tropa (`recruit_slot`, do exército do herói) que sai DA
  BASE junto com a leva seguinte.
- **GUARDAR** — juros: `save_rate` (20%) do ouro, teto `save_cap` (10).
  Apagado quando renderia 0.

O número no anel é o que o preparo DÁ ("+1", "+1", "+N").

**Não é interrompível** (decisão dele: "é algo bem simples"). Por isso não é
ritual/projeto: a ordem `{"type": "prepare", "recipe", "target": casa}` só leva
o herói pra casa; na chegada (`RitualOrders.finish_order` → `arrive`) o
preparo vai pro fogo em `game.hero_prepare_state[time]`. O INTERROMPER nunca o
enxerga porque ele não está em `_project`.

**Quando cai:** na CONCLUSÃO da virada seguinte (`BeatCycle.conclude_beat`),
antes da renda — mesma cadência da torre (manda na N, pronta na N+1). O
GUARDAR rende sobre o que ficou guardado, não sobre a renda nova. O RECRUTA
entra na fila de spawn, que não anda na janela, e sai com a leva no commit.

**Segredo:** a revelação diz só "PREPARAR" (`REVEAL_VERBS`, `_order_label`).
Os dois lados veem o caldeirão borbulhar; só o dono sabe O QUÊ. No online o
retrato leva do HOST (azul) só "tem preparo" (`net_state`), nunca a receita.

**Fluxo de toque:** anel da base → opção → `_select_action("prepare_<x>")` →
`_plan_at(casa)` sela na hora e fecha a janela (decidiu, acabou). No combate
vira clique GUARDADO (alfinete âmbar no caldeirão) e entra quando a janela
abre. Cliente online: `client_send_click("prepare_<x>", casa)`, o host traduz
em `NetMatch._translate_intent` (antes do `_valid_cell`, a casa é fora do grid).

**Turno Zero:** os três ficam apagados na abertura (regra própria da 1ª torre).

## caldeirao

`hero_base_cauldron.gd`: Sprite2D + bolhas (`EmberParticles`, gradiente até
alfa 0), na camada Y-ordenada das torres. Arte PROVISÓRIA: a caldeirola do
Infernal (`Torre_Infernal_MeleeEspecial_Nivel2/tile_002.png`, 32px) — troca no
Inspector (`cauldron_texture`) quando a arte da base sair no PixelLab. Sem
`_process`: o HeroPrepare liga/desliga as bolhas só quando o estado muda.

A pose: `render_heroes` — em casa com preparo no fogo, "attack" em laço, de
lado, virado pra panela.

## aviso

Enquanto o preparo está no fogo, uma caixinha ao lado do herói diz o que vem,
curto e grande (pedido dele: "+1 tropa prox. turno"). Só o DONO vê — o rival
continua só com o caldeirão. Textos `notice_*` no hero_base_tuning.tres
(`hero_prepare_notice.gd`, reescreve só quando texto/posição mudam).

## destaque

Com o anel da base aberto, o caldeirão PULSA (brilho, `highlight_*` no tuning)
em vez dos cantos amarelos do alvo; o anel abre ao lado do herói
(`base_ring_offset`) pra ele e a plaquinha de ouro ficarem à vista, e o PASSAR
some enquanto o anel está aberto. A caixinha do preparo fica `notice_seconds`
(4s) e some em fade.

## passar

O PASSAR da janela (`reveal_skip_button.gd`) virou a porta do caldeirão: com
a base ligada ele abre o anel do PREPARAR (`BoardRing.open_base`) em vez de
fechar a janela sem jogada. Ideia dele: "o PASSAR agora é o caldeirão".

## pendente

- IA não usa PREPARAR ainda.
- GOLEIRO (herói em casa segura o 1º inimigo que chega no núcleo): aprovado
  como ideia, fica pra próxima.
- Aviso "+N OURO" do GUARDAR não aparece no CLIENTE online (ele não sabe o
  valor exato; AFIAR/RECRUTAR aparecem).
- Nada testado ao vivo.

## online

Auditado 2026-09-24 (sem teste em 2 máquinas):
- CLIENTE: `_select_action("prepare_x")` → `client_send_click` com a casa como
  alvo. HOST: `_on_order_received` guarda a intenção; `_translate_intent` monta a
  ordem ANTES do `_valid_cell` (a casa é fora do grid); `host_enemy_order` entrega
  no commit e o herói vermelho executa no host.
- Resolução (carga, tropa, ouro) só no host; chega no cliente pelos campos de
  sempre (`ic_*`, tropas, `red_gold`).
- `hero_prepare` no retrato: do azul só "tem preparo"; do vermelho o preparo
  inteiro (é do próprio cliente). Cliente aplica em `load_net_state` → bolhas,
  pose de mexer e a caixinha "+1 ... PROX. TURNO"; o aviso "+N" quando cai é
  local (sem o valor do GUARDAR).
- Achado junto: o HINO do cliente nunca chegava ao host (era planejado só
  local em `_select_action`). Agora vai por `client_send_click("hero_anthem")`.

<a id="ouro-fixo"></a>
## Caldeirão +OURO com barra (2026-09-26)

Pedido do usuário jogando o SÓ COMBATE: "o caldeirão tem que ter barra também...
faça ele dar sempre 5 de gold... o caldeirão não pode ser anulado".

Com `hero_base_tuning.tres -> fixed_gold > 0` (padrão 5):
- o anel da base oferece UM preparo só, GUARDAR, mostrando "+5";
- ao chegar em casa, enche uma barra de `brew_seconds` (5 s, o mesmo da obra)
  em cima da panela e paga `fixed_gold` no fim (não depende mais do ouro que
  se tem, e não espera a virada);
- começou, paga: a barra corre mesmo se o herói sair de casa, e nada corta
  (continua não sendo ritual; INTERROMPER nunca pegou). Enquanto ferve não dá
  pra pôr outro;
- a caixinha de aviso ao lado do herói fica muda (a barra já diz).

A barra do azul viaja no retrato (só o tempo, nunca o QUÊ). `fixed_gold = 0`
volta AFIAR/RECRUTAR/GUARDAR como eram.

## caldeirao-desligado

2026-09-28: o CALDEIRÃO saiu do jogo (decisão dele: decisão demais pro jogador;
o espaço físico fica pra uma possível 2ª skill de herói). Chave
`cauldron_enabled` no `hero_base_tuning.gd` (default false). `HeroPrepare.on()`
responde false: sem panela, sem anel do PREPARAR, PASSAR/ESPAÇO voltam ao
comportamento sem base, a onda do convite não acende a panela. O herói segue
morando na base (`enabled`). Nenhum arquivo apagado.
