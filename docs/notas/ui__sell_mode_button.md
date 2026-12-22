# ui__sell_mode_button.gd — VENDER virou MODO

Criado em 2026-09-18, relato do usuário: *"menu de upgrade de torres... temos o
botão venda e o botão ENVIAR... várias vezes já cliquei errado no vender sendo
q queria enviar"*.

## cabecalho

O menu da torre tinha três colunas idênticas lado a lado — EVOLUIR | VENDER |
ENVIAR, mesmo molde 104×84, 8px de vão. VENDER ficava **no meio**, entre as
duas que mais se apertam, e no celular moeda e bota alada são o mesmo borrão.
Vender é irreversível (a torre some) e cancelar custa uma CARGA de interromper,
que é o recurso mais caro da partida — o clique errado era o mais caro possível.

Alternativas consideradas com o usuário: trocar a ordem das colunas, quebrar a
família visual (VENDER cinza), segurar-pra-vender, desfazer grátis. A escolhida
foi **tirar o VENDER da fileira**, e a forma saiu do próprio usuário: *"colocar
um ícone de vender ali em cima do lado esquerdo no topo ao lado da dock, do
mesmo jeito q temos o botão de aumentar velocidade"*.

Um botão na HUD não sabe QUAL torre, então ele vira **modo**, e é justamente
isso que conserta o problema: dois toques deliberados em lugares diferentes da
tela, impossível de acertar por engano.

1. toca a moeda (canto esquerdo, ao lado da LeftDock);
2. o tabuleiro acende as torres vendáveis (`_valid_action_target_cells` já
   tratava `"sell"` como ação armada, igual a CAPTURAR);
3. toca a torre — e daí pra frente é o ritual de venda de sempre.

## a mentira ficou no menu

Pergunta do usuário: *"mas aí tem q ter o MENTIR tb né?"* — tem, e ele **não
foi junto**. `MENTIR: VENDER` continua sendo uma coluna do menu da torre (ver
`TowerUpgradeIconRow._sell_column`, que hoje desenha só o botão de baixo, sem a
flecha, porque não há real acima pra ligar).

A regra que sobra é legível: **fingir que vende é decisão da torre; vender de
verdade é decisão sua, fora do menu.** O blefe não perde nada com isso — no
campo o adversário vê o mesmo andaime/selo nos dois casos, e só o caminho de
input mudou.

Ordem das colunas agora: `upgrade`, `send`, `sell` (a mentira na ponta). Quando
a coluna da mentira fica sozinha — nível 3 sem ENVIAR — ela sobe pra linha de
cima (`alone`), pra não deixar um menu com uma linha vazia e um botão só.

## sem texto

Pedido do usuário no meio da implementação: *"sem o texto vender... tem q ser
intuitivo"*. O botão nasceu com uma tarja "VENDER" embaixo do ícone e ela saiu
— igual ao SPEED2X, que também perdeu o "1x" no mesmo dia. Quem explica é o
ícone (cifrão) e o próprio modo: ao armar, só as torres vendáveis acendem.

## posição

**Mudou em 2026-09-22: a moeda entrou na dock, no slot do ULTIMATE.** Os dois
verbos nunca valem na mesma fase (vender é do ritual, ultimate é do combate),
então dividem o mesmo retângulo — `LeftDock/Slot_HeroSkill`, 100×62 — e o canto
de cima do tabuleiro voltou a ser tabuleiro. A regra inteira, mais a guarda de
0,4s que impede a troca de fase de gastar o ultimate debaixo do dedo, está em
[ui__phase_slot_swap.md](ui__phase_slot_swap.md).

O vestuário continua o de botão flutuante — `FloatingIconButton` (sem caixa,
sem texto, ícone em escala 1.0, sombra preta 3/4px) —, igual à engrenagem, que
também mora dentro do dock sem moldura própria. `dress()` planta 100×70 (a
altura da arte de 64 com folga) e `build()` devolve os offsets da cena logo
depois, senão a área de clique passaria por cima do `Slot_Especial`.

### onde ela nasceu (2026-09-18 a 2026-09-22)

Espelho EXATO do SPEED2X, que mora em 742..842 de uma tela de 960: daqui
`960 - 842 = 118`, então `118..218`, topo `6..76`.

Foi decisão consciente **não** pôr a moeda ao lado do SPEED2X: aquele botão se
aperta o tempo todo, e vizinhança nova ali só trocaria um clique errado por
outro. Isso continua valendo — o SPEED2X ficou onde estava.

## estados

- **apagado** (`DIMMED`) e `disabled` quando não há nenhuma torre sua de pé;
- **quente** (`ARMED`) enquanto o modo está armado;
- **invisível** durante o guia da primeira partida (`game.sell_coached_out`,
  a mesma trava que já escondia a coluna no menu);
- **invisível** fora da fase de ritual, quando o slot é do ULTIMATE
  (`PhaseSlotSwap.shows_sell`);
- **apagado e sem clique** por 0,4s logo depois de cada troca de fase
  (`PhaseSlotSwap.cooling`).

A varredura de torres é a cada **0,5 s** (`SCAN_MS`), nunca por quadro — regra
de ouro de FPS do projeto — e sai no primeiro achado.

## como sair do modo

Tocar a moeda de novo (o botão é o mesmo lugar pra entrar e sair), ESC, botão
direito, ou tocar numa célula que não serve — todos caem em
`OrderPlanning._cancel_targeting`, que já existia.

## online

Nada novo no retrato: o botão é UI local. A ação armada viaja pelo caminho que
já existia — no cliente, o clique no tabuleiro vira
`NetMatch.client_send_click("sell", cell)`, e `_translate_intent` já traduzia
`"sell"` desde 2026-09-14. Nada foi testado ao vivo em duas máquinas.
