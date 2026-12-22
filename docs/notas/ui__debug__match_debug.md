# Notas de `scripts/ui/debug/match_debug.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
match_debug.gd — chaves de OBRA que mudam a partida e sondas de saída.
```

─── O QUE SOBROU NA PÁGINA DEBUG ───
A página mantém opções de cenário e sondas de diagnóstico. As opções de
cenário mudam a partida; as sondas só medem.

O laboratório de fps (`perf_lab.gd`, autoload PerfLab, 11 chaves de esconder
HUD: SEM HUD, SEM DOCKS, SÓ DOCKS, DOCKS + HUD BASE...) foi APAGADO em
2026-09-11 a pedido do usuário — script, autoload, toggles e a linha "LAB" do
painel da sonda. Ele existiu pra caçar o custo de frame do HUD no celular e
pra isolar as camadas dinâmicas na investigação do pico de memória; as duas
perguntas foram respondidas. Se precisar de novo, o padrão está aqui e em
[[reference_bancadas_que_rodam]] — mas a lição de 2026-09-11 é que
`docks_plus_base_hud` ficou ligada e ESCONDEU a camada que estava sendo
medida, dando "sem pico" por motivo errado. Chave de esconder HUD é
traiçoeira; bancada que roda e imprime número, não.

─── DE ONDE ELAS VIERAM ───
Eram constantes hard-coded no `MatchConfig` (`DEBUG_MEMORY_LAB`,
`DEBUG_DISABLE_AI_INTERRUPTS`), ligadas editando o `.gd` e lembrando de
desligar depois. Em 2026-09-11 a investigação do pico de memória acabou com
duas delas ligadas no repositório e a IA passiva sem ninguém notar — o
usuário só percebeu porque a IA não o cancelava mais. Chave que só existe no
código é chave que fica ligada.

Agora são estado salvo em `user://debug_settings.cfg`, com botão em
Opções → DEBUG. As outras cinco constantes daquela leva
(`DEBUG_FORCE_VAMPIRE_TOWER`, `DEBUG_DISABLE_MAP_EVENTS`, e as três
`*_FOR_BOOT_PROBE`) foram APAGADAS junto com os `if` que elas guardavam.
Sobrou só `DEBUG_START_BEAT`, que é de outra época e já tem botão próprio na
tela de herói.

─── O QUE CADA UMA FAZ ───
`rich_gold` — o azul começa com `RICH_GOLD` (300) em vez do
`economy_tuning.starting_gold`. Aplicado no `match_bootstrap`, logo antes do
ramo do tutorial, e SÓ em `Mode.AI`: no online o ouro é estado de rede.

`ai_never_interrupts` — corta o INTERROMPER da IA nos dois pontos da cadeia
(`ai_interrupt_watch.tick` e `ai_brain._add_interrupt_options`). Tudo o mais
continua: ela constrói, evolui, captura, blefa e solta ultimate. É a chave
que deixa uma construção chegar ao fim pra ser medida.

─── CUIDADO ───
`any_active()` existe pra quem quiser marcar na tela que a partida não está
valendo. Ninguém chama ainda. Uma vitória com 300 de ouro não é uma vitória.

<a id="pareamento"></a>
## PAREAMENTO e LINHA DE DUELO (2026-09-17)

Duas chaves pra comparar o PAREAMENTO ([[troops__troop_pairing]]) com a regra
antiga. Guardadas pelo AVESSO (`pairing_off`, `duel_lines_off`): o padrão
`false` — que é o que o build exportado força — deixa as duas coisas LIGADAS.
`pairing_off` só vale contra a IA (muda regra); `duel_lines_off` é visual e vale
em qualquer modo. Nenhuma das duas entra em `any_active()`: comparar a vaga
antiga não é trapaça.

<a id="elite-vs-porrada-test"></a>
## ELITE da Velara x PORRADA do Gorlas

O cenário `elite_vs_porrada_test` nasce ligado em build de obra e pode ser
desligado em Opções > DEBUG. Ao jogar contra a IA, a seleção abre em Velara e
fixa Gorlas no time vermelho. A IA usa a abertura simples e só pode construir
uma torre `melee_base`; depois dela não constrói nem evolui torres. O jogador
continua escolhendo a própria ordem e pode mandar construir a torre ELITE.

`CombatDebugProbe` imprime no Output linhas `[ALVO ELITE]` a cada 0,5 s por
tropa, mostrando decisão, posição, faixa/grid, distância, alcance, vaga de
combate, cooldown e estados que podem pausar o ataque. `GOLPE`, `ACERTO` e
`IMPACTO VAZIO` marcam o caminho entre mira e dano. A instrumentação só roda
nesse cenário em build de debug; build exportada força a chave desligada.

Na bancada controlada, ELITE e PORRADA no mesmo grid iniciam e acertam golpes.
Quando a PORRADA fica em outro grid, a candidata é recusada como `grid/faixa
diferente`, apesar de compartilhar a mesma lane lógica. A linha inclui ambos os
grids e a distância, permitindo conferir se isso também ocorre com as tropas
que nascerem das torres escolhidas na partida.

<a id="mana-cheia-ia-ataque-defesa"></a>
## MANA CHEIA e IA SÓ ATAQUE E DEFESA (2026-09-29)

Pedido dele pra conseguir testar a DEFESA EM PESSOA e o ATAQUE CARREGADO: "começar com mana
cheia e a IA só usar ataque e defesa". Opções → DEBUG, só contra a IA, desligadas no exportado.
- `full_mana`: os DOIS lados abrem com a barra cheia (`match_bootstrap`, junto do OURO 300).
- `ai_attack_defense_only`: a IA constrói uma torre no máximo, não evolui torre, e só usa ATAQUE
  e DEFESA — `ai_hero_skill.try_use` e o ULTIMATE do `ritual_ai` saem na hora. A trava da
  construção é por partida, então ela não reconstrói se a torre for destruída.
Backup: `../backups/debug-mana-ia-2026-09-29/`.


<a id="regras-do-gm"></a>

## REGRAS DO GM (2026-10-01)

Página **Opções → GM**, que só aparece com a conta GM logada (`GmGift.is_gm`,
leandro.rocksted@gmail.com) — em QUALQUER build, inclusive o APK exportado,
diferente da página DEBUG. Pedido dele depois de vencer na virada 11 com o
esquema do K.O.: ligar/desligar o esquema dentro do jogo, antes da partida.

Cada chave volta UMA peça do esquema pra regra antiga (nascem false = vale o
que está no `.tres`; o GM nunca LIGA o que o Inspector desligou):
- ARRANCADA (`gm_rush_off`) — quem vence o 1x1 deixa de disparar.
- DESVIO RÁPIDO (`gm_dodge_slow`) — quem contorna volta a andar
  `gm_old_speed_mult` (0,8) em vez de `dodge_speed_mult` (1,2).
- MIRA EM QUEM ANDA (`gm_aim_marching`) — a torre volta a ignorar o 1x1 e
  focar quem passa ao lado.

A conta é relida em `refresh_gm()` (começo da partida + cada toque), nunca por
quadro; as leituras `rush_off()/dodge_slow()/aim_marching()` são O(1). Valem
onde ESTE aparelho simula: contra a IA, ou no online quando ele é o host (o
cliente não simula). Salvas na seção `gm_rules` do mesmo `debug_settings.cfg`,
lida também em release (`_load_gm`).

