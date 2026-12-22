# +MANA e +OURO — o herói medita ou minera em casa (2026-10-01)

<a id="cabecalho"></a>

─── DE ONDE VEIO ───
"Construir torre por construir torre" empatava: faltava mecânica de VANTAGEM sobre o
outro. Ele tirou os painéis de ouro/mana do topo ("não olho a dock inimiga, olho a mana
no meio") e pôs um botão em cada canto liberado:
- **+MANA (esquerda) = MEDITAR**: 10 s, a mana enche DOBRADO.
- **+OURO (direita) = MINERAR**: custa 1 de mana no toque, 10 s, ouro no fim (+10).
A MINA DE OURO (torre de renda passiva, igual pra todos) é outra peça, separada.

─── A REGRA (custo que mantém a decisão) ───
- Só começa com o herói LIVRE EM CASA: a mesma régua da mana (`HeroMana.resting`: na
  casa, sem ordem, sem caminho), sem tarefa rodando. MEDITAR com mana cheia não acende.
- QUALQUER outra ação tira o herói de casa e INTERROMPE (construir, ATAQUE, DEFESA, SKILL,
  ULT). A DEFESA continua acendendo quando te atacam — tocar nela só cancela a tarefa.
- MINERAR paga só no FIM: interrompeu, perdeu o ouro (e a mana paga não volta). É isso que
  dá o que ler pro rival ("tá minerando → hora de atacar"). Ele aprovou: "é o preço, senão
  vira obrigação clicar sempre".
- CUSTO = 1 de mana no toque (`mine_mana_cost`), com pips na carta. Até 10-01 o custo era a
  mana PARADA durante a mineração, mas jogando ele não percebeu — a barra continuava
  piscando como se enchesse. Ele: "é só colocar o custo de 1 de mana... não é bem mais
  fácil e intuitivo?". Mana agora enche normal minerando (`mine_regen_mult` 1).
- MEDITAR acaba sozinho quando a mana enche (`meditate_ends_when_full`).
- O prazo só corre com o combate rodando (igual à mana).

<a id="preso"></a>
─── +MANA PRESO NO CAST (10-01) ───
Jogando: "o +MANA virou clique obrigatório... temos que pôr custo, ou ouro ou ficar preso nele...
com um cast". Ficou PRESO: meditando, nada sai — ATAQUE, DEFESA, SKILL, ULT, obra (as cartas
apagam; ordem selada espera). A BARRA DE CAST no herói (lado do campo) mostra pros dois quanto
falta: o custo deixa de ser escondido e vira LEITURA ("tá preso meditando → ataco agora").
Faz sentido meditar quando o rival não tem mana pra ATAQUE — lendo a placa dele.
- Uma trava só: `HeroHomeTask.locked(team, for_defense)` → `ActionLocks.meditating`, que entra
  em `orders_wait`, `attack_blocked`, `ult_blocked`, `defense_blocked`; mais `TowerHealth.
  can_shield/try_shield` (carta, IA, cliente), `HeroSkills.can_use` e o filtro de
  `CardRules.state` (nenhuma outra carta acende).
- Chaves: `meditate_locks_hero` (true), `meditate_allows_defense` (false = preso de verdade;
  true = a DEFESA sai e quebra a meditação), `meditate_gold_cost` (**10 desde 2026-10-03**, pedido
  dele: "tá apelão ainda" mesmo com a SABOTAGEM de 1 punindo; antes 0. A carta mostra moeda+número
  no lugar do "x2" e o toque sem ouro treme o ouro; a IA paga igual).
- +OURO não prende: custa 1 de mana e interrompe normal.
- Jogando (10-02): "gostei!! meditando realmente tem que ficar exposto". Pedidos atendidos:
  rótulo MEDITANDO junto da barra (`meditate_label`; `mine_label` vazio = +OURO sem rótulo),
  carta tocada com o herói preso = "Erro" + o rótulo TREME e fica vermelho
  (`HeroHomeTask.refuse_tap/refusal`, relógio de parede, só local), e as faíscas da mana
  voltaram: da casa pra barra de mana DO QUADRO (`hero_house_layer._draw_sparks`,
  `spark_plate_arc`), em dobro e mais rápidas meditando (`spark_meditate_mult`) — o x2 à vista.

<a id="exposta"></a>
─── EXPOSTA, 1 TORRE E A IA (10-02) ───
Jogando: meditar ficou forte demais (ULT na virada 2) e a IA não punia. Pedidos dele:
- Aviso pro RIVAL nas TORRES de quem medita: "EXPOSTA 10s" piscando e contando
  (`exposed_label`, `hero_home_task_layer._draw_exposed_towers`). O MEDITANDO segue no herói.
- A carta ATAQUE do rival pulsa forte, rápido e BRILHA enquanto ele está exposto
  (`card_hand_tuning`: exposed_pulse_mult/speed/flash).
- Só medita com 1 torre pronta (`meditate_needs_tower`; a mina conta); o toque sem torre
  avisa "ERGA 1 TORRE" em cima do herói.
- IA: azul exposto = bate antes de tudo, sem reserva nem sorteio (`LiveOrders._try_red`,
  `AiTowerAssault.pick`); rival meditando = ela medita junto (`ai_try`).
- Anel: meditando, CONSTRUIR/EVOLUIR/ENVIAR/VENDER/ATACAR saem cinza; o toque dá "Erro" e
  treme o MEDITANDO (`BoardRingOptions.held_of`), mesmo padrão do sem ouro.
Se continuar forte depois disso: `meditate_regen_mult` 2 → 1,5.

─── ONDE MORA ───
- `scripts/heroes/base/hero_home_task.gd` (`game.hero_home_task`, preload): estado por
  time, `can_start/request/start/cancel/tick`, `regen_mult` (lido por `HeroMana.tick`),
  `pose` (desenho), `ai_try`, `net_state/load_net_state`.
- `tuning/hero_home_task_tuning.tres`: tempos, mult da mana, ouro, IA e o efeito.
- Cartas: `card_rules.gd` (`_home_task`), `card_hand.gd` (cantos de cima), números do
  card no grupo "+MANA / +OURO" do `card_hand_tuning.tres`.

<a id="cartas"></a>
─── AS CARTAS ───
Mesmo desenho das outras (CardView), menores: 50×38 px de arte × 2 = 100×76, o vão exato
do painel antigo, alinhadas com a placa de VIDA (`edge_margin`). Sem custo: no lugar dele
a promessa ("x2", "+10"). Rodando: acesa, parada, contando os segundos ("7s"). Ícone do
+MANA = Icon38 do pack de buffs (cabeça azul), do +OURO = a moeda do jogo.

<a id="ia"></a>
─── IA ───
`LiveOrders._try_red`: quando nada saiu na vez dela (sem ouro/sem jogada), `ai_try` —
medita com mana abaixo de `ai_meditate_below`, senão minera (`ai_chance` por vez).
Enquanto medita/minera ela não pensa em ordem nova (senão se interromperia sozinha);
o ESCUDO dela continua (e interrompe, como o seu).

<a id="efeito"></a>
─── O EFEITO (provisório, por código) ───
A meditação do PixelLab (Gorlas, 10-01) saiu "agacha e acende" e ele mandou apagar e
fazer por código. `hero_home_task_fx.gd` + `hero_home_task_layer.gd` (duas camadas na
HeroLayer, fora do shader de contorno, igual ao CARREGAR):
- MEDITAR: herói sobe `levitate_px` e balança, tinta azul respirando, aura atrás, marca
  no chão e faíscas azuis subindo.
- MINERAR: martelada `mine_strike_hz` (afunda `mine_dip_px` e volta), pó no chão e
  faísca dourada + cascalho a cada golpe.
`render_heroes.gd` grava `home_fx[team]` (centro já com o deslocamento); a camada só
redesenha por quadro com alguém meditando/minerando.

─── ONLINE ───
Cliente: `NetMatch.client_send_home_task(kind)` → host `"home_task"` → `start("red")`.
Estado no retrato (`htk_/htl_/htt_` b/r); chave ausente mantém o valor (igual à mana).
O cliente não simula: a carta dele lê `resting` e a tarefa do retrato.

─── ESTADO ───
Entregue SEM rodar (10-01). Backup `../backups/mana-ouro-mina-2026-10-01/`.

## Estratégia econômica dos cinco heróis — 2026-10-02

Substitui os atalhos descritos nas seções IA/EXPOSTA para as cinco políticas:
`HeroAiEconomy` escolhe +MANA/+OURO pela segurança, orçamento e reserva.
O diretor executa `start` somente quando a opção ganha a arbitragem. A mina
também deixa de atropelar a estratégia. A cadeia legada conserva `ai_try`;
o seu ataque prioritário exige janela real de exposição, incluindo trajeto,
carga, prazo da defesa e fim antecipado por mana cheia.

+OURO não fica preso artificialmente até o fim: ameaça/oportunidade libera
a decisão, e só uma ação aceita cancela. Skill e ULT cancelam no mesmo
comando para evitar pagamento no frame da saída. +MANA permanece bloqueado,
inclusive para o INTERROMPER reativo. Valores dos dois botões preservados.

<a id="sem-defesa"></a>
## SEM DEFESA — 2026-10-03

Pedido dele: trocar "EXPOSTA" por "SEM DEFESA" e "faça os cálculos do tempo de ataque até o hit
que dá dano na torre... esse tempo deve ser subtraído do estado de SEM DEFESA". Motivo: com 3 s de
meditação faltando, um ATAQUE que leva 9 s pra bater chega com ele já livre pra DEFENDER — o aviso
mentia, mandava atacar sem chance.
- `hero_home_task_open.gd` (`hero_home_task.open`): por torre de quem medita,
  `segundos = janela do +MANA − prazo do golpe`. Janela = `Exposure.window_seconds` (o que falta,
  ou menos se a mana encher antes). Prazo = `Exposure.estimate(cell, rival).defense_deadline_seconds`
  = pré-aviso (1,5) + caminho do herói rival até a casa de ataque daquela torre + carga até a
  pancada − `guard_click_cutoff` (1,5). Desconta até o ÚLTIMO TOQUE de DEFESA, não até a pancada:
  se ele sair da meditação 1 s antes da pancada já não consegue defender, então ainda é SEM DEFESA.
  É a mesma conta que a IA já usava pra punir (`Exposure.attack_value`).
- Cada torre mostra o próprio número (a mais longe do herói rival some antes); <= 0 = some.
- Caminho relido a 4 Hz (`REFRESH_MS`); o número desce todo quadro pela janela.
- A carta ATAQUE/SABOTAR do rival só pulsa forte se ALGUMA torre ainda pega (`open.any`).
- Texto `exposed_label` "SEM DEFESA %ds" (EN "NO GUARD %ds").
