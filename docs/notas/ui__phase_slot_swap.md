# ui__phase_slot_swap.gd — um retângulo, dois donos

Criado em 2026-09-22, pedido do usuário: *"o botão do ultimate só pode ser
usado na fase de combate! e o botão de vender só pode ser usado na fase de
ritual de construção... vamos otimizar o espaço"*.

## cabecalho

O 5º slot da dock esquerda (`LeftDock/Slot_HeroSkill`, 100×62) ficava **morto
metade da partida**: o ULTIMATE só aceita clique durante o combate, e durante o
ritual ele era só um botão apagado ocupando a moldura. Do outro lado, o VENDER
(nascido em 2026-09-18) flutuava solto no topo do tabuleiro, em 118..218, e
também só serve na fase de ritual.

Duas peças, duas fases opostas, um retângulo só. Agora:

| fase | quem ocupa o slot |
|---|---|
| ritual (janela de decisão) | **VENDER** |
| combate | **ULTIMATE** |

O canto de cima do tabuleiro ficou livre — é tabuleiro de novo, não HUD.

O árbitro é este arquivo: ele não desenha nada e não sabe de botão. Só responde
`shows_sell()` / `shows_ultimate()` / `cooling()`, e cada dono se esconde
sozinho (`SellModeButton.tick`, `MatchUIDock._update_hero_skill_button`).

## quem define a fase

`game.turn_phase.can_act()` — o MESMO predicado que acende o resto do dock. Não
é `deciding()`: `can_act()` já junta as exceções que o jogador enxerga como "dá
pra jogar agora" (turno zero, guia da primeira partida, leilão, atordoado,
chegada de evento). Usar o predicado do dock é o que garante que o VENDER
apareça exatamente com os outros verbos, e nunca sozinho.

Os dois são **complementares por construção**: em qualquer quadro, um dos dois
está na tela. As duas exceções em que o slot fica vazio já existiam antes e
continuam valendo — TURNO ZERO (`HeroUltimateSystem.in_preparation`, o ultimate
some dos dois lados) e a GUIA DA PRIMEIRA PARTIDA (`game.sell_coached_out`, o
vender nem existe pro novato).

## guarda

**A fase vira sozinha.** O jogador não aperta nada pra sair do ritual e entrar
no combate — a janela fecha no prazo, e o retângulo troca de dono debaixo do
dedo dele.

Isso seria inofensivo se o ultimate pedisse confirmação. Não pede: desde
2026-09-18 é *clicou, ultou* (`HeroUltimateSystem._try_ultimate` dispara no
mesmo clique, sem escolher faixa), e é **um uso por partida**. O dedo que
descia no VENDER no último décimo do ritual gastaria o golpe da partida inteira
num lugar aleatório.

Daí `slot_swap_guard_seconds` (em `TurnPhaseTuning`, padrão **0,4 s**): depois
de cada troca o slot nasce **morto**, e apagado — não é o toque sendo engolido
em silêncio, é o botão claramente dormindo por um instante. Vale pros dois
lados: o inverso (perder o ultimate e armar uma venda por engano) é mais barato,
mas seria igualmente confuso.

O relógio é de **parede** (`Time.get_ticks_msec`), não de simulação: a guarda
tem que correr mesmo com o mundo congelado
([[feedback_frozen_block_wall_clock]]).

`slot_swap_guard_seconds = 0` desliga a guarda e devolve a troca seca.

## o que já estava resolvido e não precisou de código

- **Modo de venda armado quando o combate começa**: `TurnPhase._on_decision_closed`
  já chamava `_cancel_targeting()` pra qualquer ação escolhida e não mirada. O
  VENDER armado morre junto com a janela, então o botão nunca some deixando o
  tabuleiro em modo de venda.
- **O religamento em cascata** (`DockRelightLayer`) ignora os dois: ele só
  recolhe nós com prefixo `Slot_`/`Action_`, e ainda pula explicitamente o
  `hero_skill_button`. O `SellMode` tem dono próprio de escala/modulate
  (`FloatingButtonFx`), igual ao ultimate.

## o vestuário não mudou

A moeda continua vestida de **botão flutuante** (`FloatingIconButton`): sem
caixa, sem tarja, ícone de 64 em escala 1.0. Dentro da dock isso não vira um
buraco — é exatamente como a ENGRENAGEM já morava ali desde 2026-09-06.

O que mudou é que `dress()` planta 100×70 (a altura da arte de 64 com folga), e
o slot é 100×62. `SellModeButton.build` **guarda os offsets da cena e devolve
depois do dress**, pra área de clique dos dois donos ser a mesma e não sobrar
borda roubando o toque do slot de baixo (`Slot_Especial`, que começa 6px
abaixo). O ícone fica centralizado, vazando 1px pra cima e pra baixo, com
`clip_contents` desligado — pixel intacto, nada reamostrado.

## não testado ao vivo

Nada rodou: quem abre o editor é o usuário. `PhaseSlotSwap` é `class_name`
novo, então só entra no cache de classes depois da varredura do editor.

<a id="so-combate"></a>
## SÓ COMBATE (2026-09-27)

Playtest: "tirou o botão de ultimate?" e "o speed2x está sempre apagado". Não foi
tirado: com `combat_only` não há janela, `can_act()` é sempre true, `_sell_phase()`
ficava true pra sempre e o slot era eternamente do VENDER (o ULTIMATE nunca
aparecia). Agora `_sell_phase()` devolve false em combate único: o slot é do
ULTIMATE. O VENDER segue no anel da torre. Mesma raiz no 2x: `speed_can_use`
(`match_ui_hud.gd`) exigia `locked_by_phase()`, sempre false; agora vale também
com `combat_phase.running()`. Backup: `../backups/ultimate-e-2x-so-combate-2026-09-27/`.
