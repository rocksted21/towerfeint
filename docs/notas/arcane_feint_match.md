# Notas de `scripts/arcane_feint_match.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="top-feeder-row"></a>
## `TOP_FEEDER_ROW`

```
Fileira 1 (a colada na nova lane do topo, "grid 2" na contagem 1-based) —
só a torre cuja linha MIRADA é esta alimenta o topo; a fileira 2 (a outra
da mesma zona) continua alimentando a rota central superior. Espelha
FOOTER_FEEDER_ROW/FOOTER_LANE abaixo.
```

<a id="footer-lane"></a>
## `FOOTER_LANE`

```
A fileira mais baixa (índice 7). Ela SEMPRE existiu no tabuleiro, só era
espaço morto; no mapa de 2 ou 3 lanes (ver MatchConfig.map_lanes, escolhido
na tela de herói) ela vira uma rota de verdade — um flanco, não uma
terceira rota igual às outras.
```

<a id="min-active-row"></a>
## `min_active_row`

```
Limites (INCLUSIVO embaixo, EXCLUSIVO em cima) da faixa jogável — usados por
_valid_cell e pelos laços de desenho. Fecham em [1, 7) no mapa clássico
(fileiras 0 e 7 mortas), abrem pra [0, 7) só com o rodapé, ou [0, 8) com os
dois flancos.
```

<a id="camera-y-both-lanes"></a>
## `CAMERA_Y_BOTH_LANES`

```
Mapa com os dois flancos abertos (topo E rodapé) — o tabuleiro fica mais
alto dos dois lados, então o enquadramento senta mais perto do centro
geométrico que os outros dois (que só crescem de um lado). Valor inicial;
like CAMERA_Y_FOOTER, é o tipo de número que se ajusta jogando.
```

<a id="world-tag-font-size"></a>
## `WORLD_TAG_FONT_SIZE`

```
BEAT_PULSE_DURATION / BEAT_PULSE_MAX_SCALE / beat_pulse_left saíram em
2026-09-06: eram o relógio do anúncio de virada, contado em `delta`. A virada
cai dentro do congelamento dramático (Engine.time_scale = 0), onde delta é
zero — o contador nunca andava e o anúncio ficava preso no primeiro quadro.
O anúncio passou a ter relógio de PAREDE próprio e a disparar na borda de
`beat`; ver scripts/ui/match_beat_flight.gd. Sem leitor nenhum, o campo só
ocupava lugar no retrato de rede.
Tamanho ÚNICO de todo rótulo desenhado no mundo (rótulo de ritual e aviso
flutuante). Existe pra que nenhum dos dois volte a ter fonte própria: se um
dia o texto de mundo mudar de corpo, muda aqui e os dois acompanham.
```

<a id="match-tuning"></a>
## `MATCH_TUNING`

```
Tabela ÚNICA da economia da partida (ouro inicial, renda, ritmo, preço de
torre E de ação) — ver scripts/match/economy_tuning.gd e
res://tuning/economy_tuning.tres. Preço só quer dizer alguma coisa lido junto
da renda, então mora tudo num Resource só, editável pelo Inspector. (A antiga
PriceTuning foi dissolvida aqui em 2026-09-06.)
```

<a id="tower-cost-by-slot"></a>
## `TOWER_COST_BY_SLOT`

```
Custo de construção por slot: a especial não pode custar igual à base,
senão vira sempre a primeira compra. Continua sendo lido como
`game.TOWER_COST_BY_SLOT` por TowerSystem — virou `var` só porque agora
nasce do .tres em vez de estar escrito aqui.
```

<a id="interrupt-cost"></a>
## `INTERRUPT_COST`

```
Interromper apaga um ritual inteiro; precisa custar quase uma torre e não
pode ser barato. Fica FIXO em 30 enquanto o ritual alvo escala (30/40/50):
é isso que cria os degraus de decisão — cancelar uma torre nova empata,
cancelar um upgrade de nv3 lucra 20, e cair num blefe de 10 perde 20.
```

<a id="cancel-voice-delay"></a>
## `CANCEL_VOICE_DELAY`

```
Quanto a FALA do herói que interrompeu espera depois do estalo (2026-09-05).
Antes ela saía na mesma deixa de som que o "CancelarEstalo" e os dois se
empilhavam num borrão só. Um quarto de segundo é o bastante pro estalo
terminar e a voz entrar limpa por cima do quadro parado.
```

<a id="bluff-laugh-sound-delay"></a>
## `BLUFF_LAUGH_SOUND_DELAY`

```
A risada entra um tiquinho DEPOIS do estalo: primeiro o jogador entende que
acertou, só então descobre que caiu numa isca. Deboche antes da
compreensão é só barulho. Subiu de 0.35 pra 0.55 em 2026-09-05 pra cair
DEPOIS da fala do herói (ver CANCEL_VOICE_DELAY) em vez de por cima dela.
```

<a id="coin-texture"></a>
## `COIN_TEXTURE`

```
COIN_TEXTURE fica: quem usa hoje é o menu de contexto da torre
(tower_context_menu) via game.COIN_TEXTURE. As moedas do cancelamento —
CANCEL_PRICE_DELAY/SECONDS, CANCEL_COIN_COUNT/GRAVITY — foram removidas em
2026-09-05; ver o mapa da cena em INTERRUPT_FREEZE_SECONDS.
```

<a id="profanar-beats"></a>
## `PROFANAR_BEATS`

```
2026-08-29: 3 -> 4 (pedido do usuário: "pro profanar ser usado mais"). Uma
torre selada não atira NEM gera reforço (ver TowerSystem._is_tower_disabled,
usado nos dois caminhos), então cada turno a mais é um turno inteiro de lane
aberta pra empurrar por aquele lado.
```

<a id="capture-immunity-beats"></a>
## `CAPTURE_IMMUNITY_BEATS`

```
Turnos de proteção anti-captura logo após uma torre neutra/relíquia mudar
de dono (ver capture_immune_towers acima). 2 turnos dá tempo do dono novo
reagir (construir defesa, tirar o herói de perto) sem travar a torre
disputável pra sempre.
```

<a id="troop-draw-size"></a>
## `TROOP_DRAW_SIZE`

```
Caminho de DESENHO na unha (tipos ainda sem cena de corpo propria) --
tem que acompanhar TROOP_VISUAL_SCALE, senao placeholder e tropa de
verdade ficam de tamanhos diferentes lado a lado.
32 -> 40 (2026-08-26): 64 * 0.625 = 40px exatos, pixels continuam nitidos.
```

<a id="buff-icon-textures"></a>
## `BUFF_ICON_TEXTURES`

```
Ícones de status (BUFF_ICON_TEXTURES) foram pro próprio arquivo em
2026-08-21 (ver visual_theme.gd) — mesmo nome de sempre, só re-exportado.
`static var` (não `const`) porque visual_theme monta o dict com load()
tolerante a arquivo faltando, não mais preload().
```

<a id="status-icon-size"></a>
## `STATUS_ICON_SIZE`

```
Medidas da fileira de status (ícone + número) atrás da unidade. Ficam
juntas aqui porque _draw_icon_count e _draw_troop_buff_icons PRECISAM
concordar: uma desenha o bloco, a outra calcula onde ele termina pra
encostar a coluna de buffs do lado certo.
```

<a id="core-pos-blue"></a>
## `CORE_POS_BLUE`

```
ver arcane_feint_match_notes.md → CORE_POS_BLUE

2026-09-06: os dois saíram DE CIMA DO TABULEIRO e foram morar no VÃO da
dock (pedido do usuário: "agora que liberamos o espaço do meio ali,
posiciona o núcleo P1 dentro do GAP, e o P2 também"). Antes o azul ficava
em x=32 — em cima das colunas 0 e 1, que são zona de construção: a arte do
núcleo comia duas casas onde dá pra plantar torre. Agora ele fica na coluna
da dock, entre o bloco de botões de cima e o de baixo, e as duas casas
voltaram pro jogo.

As contas, pra quem for mexer: câmera em x=176 com zoom 2 num viewport de
960x540, então tela = (mundo - 176) * 2 + 480. O vão da dock esquerda vai
de x=0 a 112 na tela (mundo -64 a -8) e de y=196 a 318 (mundo 60 a 121).

x = -36 é o CENTRO EXATO da coluna da dock (tela 56, metade de 112) — não é
chute. Estava em -26 até o print do usuário de 2026-09-06: "o núcleo está
fora de simetria com o dock", e estava mesmo, 20px de tela pra direita do
eixo. A arte é centrada na posição (medido: ela ocupa uns 24px de mundo em
volta do ponto), então centrar o ponto centra a peça.

y = 85 põe a arte E a barra de vida (que fica em +26, ver
CoreGateTuning.bar_offset) dentro da janela de 61px de mundo do vão, com
folga parecida em cima e embaixo — em 90 a barra encostava na moldura de
baixo.

O vermelho é o espelho exato em torno de 176.

É posição só de DESENHO: quem usa CORE_POS é a arte/barra do núcleo
(core_gate.gd) e a luz fixa dele (match_lighting_system). O dano no núcleo
é blue_core/red_core e sai de tropa chegando na COLUNA da base, não de
distância até este ponto — por isso dava pra mover sem tocar em regra
nenhuma.
```

<a id="core-hit-vignette-alpha"></a>
## `CORE_HIT_VIGNETTE_ALPHA`

```
Sangria vermelha nas bordas da tela quando o SEU núcleo (time local) leva
dano — ver MatchUI._update_core_hit_vignette e o nó CoreHitVignette em
MatchHUD.tscn. É o alpha de pico; escala com o mesmo "calor" do pulso e
some junto com CORE_PULSE_DURATION.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Beholder trocou de lugar com o Lich em 2026-08-27 (ver
HERO_ROSTERS["vampire"]/["infernal"] em MatchConfig.gd) — este
fallback só entra em testes que instanciam a cena sem passar pelo
MatchConfig, mas precisa bater com o roster real do Vampire.
```

<a id="double-throw-stagger"></a>
## `DOUBLE_THROW_STAGGER`

```
Arremesso duplo do Goblin Lanceiro (ver orc_hunter_behavior.gd, pedido
2026-08-22): atraso curto (visível, mas "quase junto") e deslocamento
vertical pra a segunda lança não nascer perfeitamente sobreposta à
primeira e sumir visualmente.
```

<a id="shield-projectile-spin-turns"></a>
## `SHIELD_PROJECTILE_SPIN_TURNS`

```
Voltas completas que o escudo gira durante o voo — pedido do usuário pra
"soltar" o visual (antes ficava com a rotação fixa apontando pro alvo,
"duro" demais pra algo que devia rodopiar tipo o escudo do Capitão
América).
```

<a id="troopregistry"></a>
## `TroopRegistry`

```
Dados de tropa (stats) foram pro próprio arquivo em 2026-08-21 — primeiro
passo do refactor pra tirar dado puro deste arquivo gigante. TROOP_TYPES
continua com o MESMO nome e conteúdo de antes (ver troop_registry.gd) —
nenhum outro lugar deste arquivo precisa mudar.
```

<a id="hero-ultimate-active"></a>
## `hero_ultimate_active`

```
Estado do ultimate em andamento (hero/lane/tick/next_tick_ms/until_ms) —
{} quando nenhum está rolando. Escrito por HeroUltimateSystem._begin, lido
por match_renderer._draw_hero (força a animação de ataque em loop) e por
HeroUltimateSystem._process_ticks (relógio dos golpes).
```

<a id="blue-core-pulse-via-lane"></a>
## `blue_core_pulse_via_lane`

```
O golpe que abriu o pulso ATUAL veio pela FAIXA DE VIRADA? (2026-09-06,
queixa do usuário: a tropa pontua no PORTAL da faixa mas quem treme é o
núcleo do meio). Enquanto > 0, o núcleo central não sacode nem desenha o
impacto — quem faz isso é o nó do portal (ver PortalPulseFx) e o
core_gate desenha o "-N"/lascas na célula do portal. Decai junto com
*_core_pulse_left. Online: viaja como blue_portal_hit/red_portal_hit
(segundos que faltam), o cliente regenera pelo mesmo caminho de _pulse_core.
```

<a id="vampire-coffins-by-tower"></a>
## `vampire_coffins_by_tower`

```
Caixões vivos da torre de alcance do vampiro, por TORRE (ver
_vampire_ranged_fire/projectile_caixao_vampire.gd) — Dictionary[Vector2i,
Array[{node, x, lane}]]. Cada caixão fica plantado batendo em área por
segundos, então este registro é o que trava o teto de 2/4 por torre.
```

<a id="vampire-coffin-landing-toggle"></a>
## `vampire_coffin_landing_toggle`

```
Alterna 0/1 a cada caixão disparado por torre (ver _vampire_ranged_fire) —
grid do alvo (0) ou 2 grids adiante dele (1), sempre alternando entre os
dois pousos em vez de só empilhar mais longe a cada novo caixão. Dictionary
[Vector2i, int], mesmo padrão de vampire_ranged_shot_toggle.
```

<a id="last-beat-tower-spawns"></a>
## `last_beat_tower_spawns`

```
Corpos que as TORRES de cada time despejaram na batida atual (preenchido no
fim de tower_system._spawn_tower_reinforcements). Existe pro portal da faixa
de virada saber quanto mandar pra lá — ele manda uma fração DISTO, não um
número fixo (ver ComebackLaneSystem._tick_portal_spawn).
```

<a id="last-beat-tower-spawns-by-type"></a>
## `last_beat_tower_spawns_by_type`

```
Mesma coisa, quebrado POR TIPO DE TROPA: {"blue": {troop_type: n}, "red": …}.
O portal da faixa espelha metade da produção do campo TIPO A TIPO (4 porrada
no campo → 2 porrada na faixa), então precisa da produção por tipo, não só do
total (ver ComebackLaneSystem._tick_portal_spawn).
```

<a id="freeze-interrupter-hero"></a>
## `freeze_interrupter_hero`

```
Herói de QUEM INTERROMPEU (2026-08-28, fala de voz do INTERROMPER — ver
AudioManager.play_fala/"Cancelar"). Separado de freeze_bluff_hero: aquele é
de quem BLEFOU (ri quando o blefe dá certo), este é de quem executou a
ação de cancelar de fato.
```

<a id="reveal-stagger"></a>
## `REVEAL_STAGGER`

```
Quanto tempo depois do início da pausa cada herói acende. O azul primeiro,
o vermelho depois: revelar os dois no mesmo instante vira um cartaz de duas
colunas (o olho não sabe onde pousar); em sequência vira leitura — "eu vou
ali... ele vai lá".
```

<a id="reveal-enabled"></a>
## `reveal_enabled`

```
Desligado pelos testes de lógica (tests/arcane_feint_logic_test.gd), que
chamam _start_beat() direto e esperam a virada inteira resolvida na mesma
chamada — sem isto a metade de baixo ficaria pendurada esperando uma pausa
que nunca roda fora da árvore de verdade.
```

<a id="world-camera"></a>
## `world_camera`

```
Câmera do mundo (ver _ready) e o par posição/zoom de repouso dela — guardados
à parte porque CAMERA_Y_* muda por layout (clássico/rodapé/lanes largas), e
o zoom da RELÍQUIA (ver _update_event_dim_and_zoom) precisa saber pra ONDE
voltar, não só "zoom = 1".
```

<a id="hero-taunts"></a>
## `hero_taunts`

```
Falas dançando em cima de um herói (ver HERO_TAUNT_DURATION/
_draw_hero_taunts). Cada entrada segue o herói dela onde quer que ele
esteja no momento do desenho — não trava a posição do instante em que
nasceu, senão o balão ficaria pra trás se o herói andasse.
```

<a id="surrender-reason"></a>
## `surrender_reason`

```
POR QUE a partida acabou sem núcleo derrubado: "quit" (apertou VOLTAR) ou
"lost" (a conexão do outro sumiu). Só muda a frase do subtítulo da tela de
fim; NÃO viaja no retrato de propósito — no caso "lost" não sobrou ninguém
do outro lado pra mandar nada, e cada máquina escreve o próprio.
```

<a id="game-over-screen"></a>
## `game_over_screen`

```
Painel de fim de partida (ver _show_game_over_screen) — só existe pra não
somar dois véus se _check_core_destruction rodar de novo depois do
primeiro fim (não deveria, game_over já barra _process, mas custa nada
garantir).
```

<a id="lighting-system"></a>
## `lighting_system`

```
ILUMINAÇÃO NOTURNA (ver scripts/lighting/match_lighting_system.gd) — véu
escuro no tabuleiro + luz por torre construída. Nasce em _ready() ANTES do
primeiro tower_system._sync_tower_nodes(), que já sincroniza a luz da
torre neutra do Altar.
```

<a id="hero-anthem-system"></a>
## `hero_anthem_system`

```
HINO de herói (ver scripts/heroes/hero_anthem_system.gd, 2026-09-02) — nasce
em _ready(); a mira/cast/cancelamento da ordem moram em ritual_system.gd
(mesmo padrão do resto dos rituais), este objeto só sabe tocar a trilha e
anunciar o nome do herói quando o ritual completa.
```

<a id="map-layout"></a>
## `map_layout`

```
Bloco de LAYOUT DO TABULEIRO + SKINS DE TERRENO (ver scripts/match/
map_layout.gd, refactor de lógica 2026-08-31) — nasce e roda no topo do
_ready(), antes de qualquer sistema. O estado (troop_lanes, tower_rows,
starting_tower_row, towers & irmãos) e as consts de geometria ficam AQUI.
```

<a id="match-geometry"></a>
## `match_geometry`

```
Orquestração da partida — extraídos pra scripts/match/ em 2026-09-06 (ver
REFACTOR_NOTES.md). _ready -> MatchBootstrap.run(), _process -> match_loop.
process(), _start_beat/_commit_orders/_conclude_beat/_consume_blue_queued_
order -> beat_cycle (com repasses de 1 linha logo abaixo).
Sub-sistemas do próprio match (quebra de 2026-09-09, ver REFACTOR_NOTES.md).
Nascem aqui e não no MatchBootstrap de propósito: a régua do tabuleiro é
consultada antes mesmo do _ready terminar.
```

<a id="match-time-limit"></a>
## `match_time_limit`

```
Teto de tempo da partida (ver scripts/match/match_time_limit.gd,
2026-09-01): aos 15 minutos de relógio de parede a partida acaba por
pontos, com EMPATE possível. É a outra metade do remédio pro "jogo sem
fim", junto da faixa de virada acima.
```

<a id="economy"></a>
## `economy`

```
Renda e custo das ações por virada (ver scripts/match/economy_system.gd e o
.tres de EconomyTuning). Nasce ANTES de qualquer coisa que leia ouro ou
preço, senão a primeira virada rodaria com os valores de fábrica escritos
nos `var` lá em cima em vez dos do tuning.
```

<a id="interrupt-charges"></a>
## `interrupt_charges`

```
CARGAS DE INTERROMPER (ver scripts/match/interrupt_charges.gd e o .tres de
InterruptChargeTuning, 2026-09-06): cancelar deixou de sair da mesma carteira
que constrói torre, porque torre é juros e cancelar é consumo — enquanto os
dois disputavam o mesmo ouro, guardar pra cancelar era sempre pior e o BLEFE
não valia nada. Nasce junto da economia, e pelo mesmo motivo dela.
```

<a id="hero-stun"></a>
## `hero_stun`

```
ATORDOAMENTO POR MORDER BLEFE (ver scripts/match/hero_stun.gd, 2026-09-07):
quem cancela um feint perde a virada seguinte inteira. É o prêmio do blefe
que substituiu a troca de cargas — invisível num selo, óbvio num herói
parado com estrela na cabeça. Nasce junto das cargas, é o mesmo tuning.
```

<a id="gold-reel-cue"></a>
## `gold_reel_cue`

```
DEIXA SONORA do caça-níquel do ouro, por time (ver scripts/heroes/gold_reel.gd).

O rolo gira em TODA mudança de ouro — é bonito e barato. O SOM, não: o
usuário testou e cortou ("o som da moeda aparece inclusive no início de
turno, e quando é gasto dinheiro com torre também é ativado... ficou chato
esse barulho toda vez, deixe somente quando der FEINT"). Ele está certo: um
tilintar em toda renda e toda compra vira ruído de fundo, e aí não sobra
som nenhum pro momento que importa.

Então o som é OPT-IN: quem paga ou recebe por causa de um blefe incrementa o
contador do time antes de mexer no ouro, e o rolo só toca quando o número
que ele viu mudou. Contador e não bool porque duas deixas no mesmo quadro
(a caução saindo de um lado e entrando no outro) têm que soar as duas.
```

<a id="reveal-phase"></a>
## `reveal_phase`

```
Bloco da FASE DE REVELAÇÃO (ver scripts/rituals/reveal_phase.gd, refactor
de lógica 2026-08-31) — nasce em _ready(). O ESTADO (reveal_*, REVEAL_*,
REVEAL_VERBS) fica AQUI porque renderer/net/ritual/testes leem por
`game.<nome>`; só a lógica mora no delegate.
```

<a id="turn-phase"></a>
## `turn_phase`

```
FASE DE DECISÃO vs. FASE DE COMBATE (ver scripts/match/turn_phase.gd,
2026-09-06) — quem responde "o jogador pode agir AGORA?". Não guarda estado
de partida: deriva tudo de reveal_until_ms/reveal_started_ms/beat, que já
existiam e já viajam no retrato online. Nasce em _ready().
```

<a id="hero-homecoming"></a>
## `hero_homecoming`

```
VOLTA PRO CANTINHO NA FASE DE DECISÃO (ver scripts/heroes/hero_homecoming.gd,
2026-09-06): o herói que fechou o ritual não fica plantado em cima dele os
vinte segundos da janela. Único pedaço do tabuleiro que anda com o tempo
parado — e só ele pode, porque um herói ocioso não muda regra nenhuma.
```

<a id="worldanimationgate"></a>
## `WorldAnimationGate`

```
CONGELAMENTO DO DESENHO (ver scripts/fx/world_animation_gate.gd): quem para
sprite/partícula do tabuleiro na janela de decisão agora que o TEMPO do
motor precisa continuar correndo pra Fusion respirar. Nasce em
MatchBootstrap.
```

<a id="clock-dock"></a>
## `clock_dock`

```
Cronômetro + contador de virada, no topo do dock direito (2026-09-05, pedido
do usuário: tirar a caixa de cima do tabuleiro). Ver
scripts/ui/match_clock_dock.gd; o voo do número da virada até ela é o
scripts/ui/match_beat_flight.gd. Os dois nascem no _make_ui.
```

<a id="turn-phase-dock"></a>
## `turn_phase_dock`

```
Moldura de FASE por cima dos dois docks (2026-09-06, ver
scripts/ui/turn_phase_dock.gd): ela é ao mesmo tempo o "de quem é a vez" e o
cronômetro da janela de decisão. Substituiu a placa escrita no topo do
tabuleiro, que colidia com as placas de revelação. Nasce no _make_ui.
```

<a id="relight-wave"></a>
## `relight_wave`

```
RELÓGIO ÚNICO do religamento em cascata (2026-09-06, ver
scripts/fx/relight_wave.gd): quando a fase de combate acaba, os botões da
dock e as células onde dá pra construir acendem numa onda só, descendo a
tela. As duas camadas que desenham isso (DockRelightLayer, na HUD, e
BuildZoneRelightLayer, no chão) precisam do MESMO instante de partida —
este campo é ele. Nasce em match_bootstrap, antes das camadas.
```

<a id="event-grab"></a>
## `event_grab`

```
COMEMORAÇÃO DE CONQUISTA DE EVENTO (2026-09-05, ver scripts/events/
event_grab.gd). {} = ninguém comemorando; senão {team, cell, prize_key},
vivo enquanto o herói vencedor faz a pose de vitória com o mundo congelado
(freeze_kind "event_grab"). Viaja no retrato.
```

<a id="anthem-dance-band"></a>
## `anthem_dance_band`

```
EMOTE DO HINO (ver scripts/heroes/hero_anthem_system.gd): {} = ninguém
dançando; senão {cell, beat}, vivo o turno em que o herói chegou na célula
do evento pra cantar. Viaja no retrato (padrão de event_grab acima); o
host escreve em HeroAnthemSystem.claim e limpa em on_beat_start.
```

<a id="tower-archetypes"></a>
## `tower_archetypes`

```
cell -> arquétipo escolhido pelo jogador/IA ao construir ali. As 3 torres
de abertura entram explicitamente como melee_base: elas nunca passam pelo
fluxo de construção e o fallback por fileira de tower_system._tower_slot() daria
melee_especial agora que elas estão ancoradas na fileira 1.
```

<a id="tower-variants"></a>
## `tower_variants`

```
Variante A/B escolhida por torre (ver TowerStats.TOWER_VARIANTS), keyed
por célula-âncora igual tower_archetypes. Torre sem entrada aqui usa
TowerStats.TOWER_VARIANT_DEFAULT[arquétipo] — a torre inicial de (5,2), a
IA, o tutorial e as torres de evento nunca escrevem aqui.
```

<a id="auction-payout"></a>
## `auction_payout`

```
CENA DE PAGAMENTO DO LEILÃO (2026-09-08, ver scripts/match/auction_payout_
scene.gd): {winner, loser, amount, mode} enquanto o congelamento kind
"auction" está no ar e as moedas do lance vencedor atravessam a tela da placa
de quem venceu pra a de quem perdeu. Viaja no retrato; limpo em
RitualSystem._thaw quando o freeze era "auction". mode: "river" (uma venceu a
outra) ou "burn" (empate — os dois lances queimam).
```

<a id="dual-confirm-total-seconds"></a>
## `dual_confirm_total_seconds`

```
Prazo TOTAL do aviso aberto agora, em segundos (o que foi passado pra
MatchUI._begin_dual_confirm). Existe porque a barra de tempo dos avisos era
desenhada contra DUAL_CONFIRM_SECONDS fixo, e a janela de chegada de evento
dura 20s (ver EventStageTuning.modal_seconds) — a barra nascia estourada.
```

<a id="ai-tower-feeder-row"></a>
## `ai_tower_feeder_row`

```
Rascunho de uma linha só, lido logo depois de tower_system._find_ai_tower_anchor
retornar — não é estado persistente, é só o jeito mais simples de trazer
de volta a linha que o loop interno da IA mirou (ver o comentário lá) sem
mudar a assinatura da função em todo canto que já a chama.
```

<a id="tower-ghost-confirmed"></a>
## `tower_ghost_confirmed`

```
true entre o clique que sela a ordem de torre e a próxima virada: o
fantasma para de seguir o mouse, fica parado na célula escolhida e mais
transparente, só como confirmação de "vai nascer aqui" (ver
tower_system._confirm_tower_ghost, chamado em _plan_at).
```

<a id="event-cell-ring-node"></a>
## `event_cell_ring_node`

```
Instância viva do CastRing usado pra marcar a célula do evento de mapa (ver
CAST_RING_SCENE e MapEventSystem._sync_cell_ring — mesma cena do ritual de
torre, só com o rodamoinho de partículas ligado via
CastRing.set_particles_active). null quando não há evento vivo ou ele não
deve estar visível agora.
```

<a id="blackout-first-beat"></a>
## `BLACKOUT_FIRST_BEAT`

```
ver arcane_feint_match_notes.md → BLACKOUT_FIRST_BEAT
2026-09-07: eram 20 e 12 — numa partida de ~15 viradas (ver
TurnPhaseTuning.decision_seconds) isso é UM apagão, e bem no fim. Pedido do
usuário: "só está aparecendo uma vez esse evento, faça aparecer pelo menos
outra vez no começo do jogo, pra entenderem isso logo no early game... lá
pra uns 2 minutos". Com ~27s por virada, a virada 6 cai perto dos 2min30 e a
12 perto dos 5min — dois apagões por partida, o primeiro cedo o bastante pra
ensinar o GERADOR enquanto ainda dá pra reagir.
```

<a id="blackout-immune-team"></a>
## `blackout_immune_team`

```
GERADOR — a interação do apagão (2026-09-03, ver scripts/events/
blackout_shield.gd). Time que religou o gerador nesta rodada de apagão
("blue"/"red"), ou "" se ninguém foi. Só vale pro apagão em vigor: zera
quando o silêncio acaba e quando um novo aviso começa.
```

<a id="blackout-hits"></a>
## `blackout_hits`

```
O apagão apaga as torres DESTE time? Chamada por torre, todo frame, nos
quatro lugares que liam `arcane_blackout_beats > 0` direto (tiro, buff de
suporte, esmaecimento/X e luz) — o evento deixou de ser global no instante
em que um dos lados pode escapar dele.
```

<a id="snap-ai-bid"></a>
## `snap_ai_bid`

```
Encaixa um lance da IA na MESMA grade de 5 que o jogador usa. O lance dela
saía de um randf e caía em qualquer inteiro (23, 41, 7...), e o placar do
leilão ficava sem sentido pro jogador — ele nunca teria como igualar ou
superar um número quebrado com botões de ±5/±10. Arredonda pro múltiplo de
5 mais próximo e trava em [0, ouro].
```

<a id="troop-projectile-scenes"></a>
## `troop_projectile_scenes`

```
Cache por tipo de tropa (ver _troop_projectile_scene) — tropa sem
comportamento próprio (ver scripts/data/troop_behaviors.gd) cai no
projétil do Beholder de sempre; as que têm ficam com a cena já
resolvida aqui pra não reinstanciar o script a cada tiro.
```

<a id="select-action"></a>
## `_select_action`

```
_make_ui/_show_contest_intro/_on_contest_intro_ok_pressed/_toggle_game_
speed/_show_game_over_screen/_on_game_over_replay_pressed/_on_game_over_
menu_pressed/_make_panel/_panel_style migraram pra scripts/ui/MatchUI.gd
em 2026-08-26 (ver REFACTOR_NOTES.md) — chamados via match_ui.<nome>.
```

<a id="debug-hud"></a>
## `_debug_hud`

```
HUD de diagnóstico: FPS + total de nós na cena + nº de AudioStreamPlayers
vivos no AudioManager. Se FPS cai enquanto "Nós" e/ou "Sons" sobem sem
parar, é vazamento. Liga/desliga com F3 — ou CMD+D / CTRL+D, que é o que
funciona no Mac (lá o F3 é do Mission Control). Nasce escondido.
```

<a id="set-online-local-menu-open"></a>
## `set_online_local_menu_open`

```
Chamado por options_screen.gd (via get_tree().current_scene, duck-typed com
has_method — não há class_name aqui) SÓ quando MatchConfig.online_active E
NetManager.is_host, no lugar de get_tree().paused. Ver online_local_menu_open
acima pro porquê.
```

<a id="bloco-69"></a>
## `bloco-69`

```
AudioManager é autoload (sobrevive à troca de cena) — se a partida acabar
com um ritual em andamento, o loop de "castando" (ver
ritual_system._sync_cast_loop_audio) ficaria tocando pra sempre no
menu/próxima partida sem isto.
```

<a id="end-reveal-early"></a>
## `_end_reveal_early`

```
_begin_order_reveal / _reveal_entry / _update_reveal_cues / _reveal_seconds_for_beat migraram pra scripts/rituals/reveal_phase.gd
(2026-08-31) — chamados via reveal_phase.<nome>. _end_reveal_early e
reveal_focus_world ficam como repasse porque order_planning e MatchUI
chamam por game.<nome>.
```

<a id="bluff-record"></a>
## `bluff_record` / `interrupt_final_stretch` (2026-09-23)

```
Só as duas vars; nenhuma regra mora na fachada.
  bluff_record             FICHA DO RIVAL (scripts/match/bluff_record.gd)
  interrupt_final_stretch  INTERROMPER FECHA NA RETA FINAL
                           (scripts/match/interrupt_final_stretch.gd)
Nascem em MatchBootstrap.
```
