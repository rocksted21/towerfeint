# towers__tower_march.gd — ENVIAR TORRE

Criado em 2026-09-17 a pedido do usuário, logo depois de todas as torres base
(PORRADA) ganharem bracinhos: "criar um botão novo no menu de upgrade chamado
ENVIAR TORRE — essa torre vai sair do local dela e ir pra lane de combate! O
player faz uma jogada de alto risco perdendo a torre pra sempre, mas ela vira
uma tropa… continua usando o ataque dela normal… dando suporte pras tropas
durante aquele turno… e até pontuando".

Era a ideia guardada desde o Ferreiro do Orc (GAMEDESIGN_torres §1: "no futuro
uma ação tudo ou nada faz as torres virarem tropa").

## cabecalho

Três regras combinadas com ele antes de escrever:

1. **Vale mais que VENDER.** ~~Pontua o nível no núcleo~~ (revertido
   2026-09-18, ver #fim-sem-pontuar) — hoje o ganho é o suporte na lane
   inteira, e a vida cresce com o nível.
2. **Não trava a lane.** Anda na faixa dela atacando, não disputa vaga de briga
   e não para pra brigar. As torres inimigas miram nela (mira em quem anda).
3. **É ritual.** Igual EVOLUIR/VENDER: o herói vai até a torre, aparece na
   revelação ("ENVIAR TORRE"), pode ser INTERROMPIDO e pode ser MENTIDO
   (`feint_send`).

Adendo dele no meio do trabalho: **sai na faixa da zona dela** (torre do sul
marcha no sul, do norte no norte) e, depois da virada 15, **ignora a faixa de
virada extra** — anda só na dela.

### Como funciona por dentro: torre + sombra

A torre NÃO sai de `game.towers`. Ela continua na mesma célula até o fim —
e por isso o ataque de verdade dela (chicote, caixão, escudo, cabeça do pote,
com animação por direção, quadro de contato e evento de rede) funciona sem
reescrever nada. O que muda:

- uma **tropa-sombra** (`torre_andante` em `TroopRegistry`) entra em
  `game.troops`: é ela que tem vida, marcha, leva dano, toca o HitBox do
  núcleo e segura a virada aberta (o combate só acaba quando ela acaba);
- o **corpo da torre** (`game.tower_nodes[cell]`) é posicionado todo quadro
  em cima da sombra (`_place`), nos dois lados da rede;
- `TowerGeometry._tower_reaches` e `_tower_origin` medem a partir do pé dela
  na lane (círculo de `attack_range_cells`), não do footprint.

Quando a sombra some (morte ou o fim de combate do #fim-sem-pontuar),
`TowerSell.demolish` tira a torre de vez e o platô volta a ser chão livre.

A sombra tem `range 0` e `attack 0`: nunca entra no alcance de briga de
ninguém, nunca ocupa vaga (`TroopBandDodge._slot_taken` pula quem não
alcança), e o laço de briga (`TroopCombat._troops_fight`) e o desvio/bloqueio
(`TroopMovement._move_troops`) pulam ela explicitamente.

## quando-sai

O ritual fecha na CONCLUSÃO da virada (topo, antes da janela). Se ela saísse
ali, marcharia sozinha pela janela inteira antes da leva. Então:

- `RitualProgress._complete_project` → `mark_leaving` (fica **de saída**, com
  um pulinho de impaciência no lugar);
- `BeatCycle.spawn_beat_wave` → depois da leva das torres, `launch_leaving`
  solta a sombra. Ela desce do platô até a faixa andando (`intro
  walking_in`) e segue junto com as tropas.

Até 2026-09-18 a torre de saída/marchando NÃO soltava a própria leva
naquela virada (`TowerReinforcements`): a ideia era "ela É a leva". Pedido
do usuário depois de testar (mandar uma torre nível 3 e ela ir sozinha):
a guarnição normal continua nascendo em paralelo, mesmo com ela marchando
— ver docs/notas/towers__tower_reinforcements.md#enviar-nao-segura-a-leva.

Enquanto está fora do lugar (`away`) nada mira nela: sem menu, sem VENDER,
sem EVOLUIR, sem ENVIAR de novo.

## faixa

`MarchBand.for_tower(cell)` — a mesma regra que manda a leva da torre pra
metade do campo da zona onde ela foi plantada. A sombra nasce direto na lane
do campo (`FIELD_LANE`), nunca na faixa de virada, então a faixa extra da
virada 15 não existe pra ela. `TroopBandLock` segura ela no trilho.

## fim-adiado

`on_troop_death` / `on_scored` são chamados de dentro de laços (dano de torre
pode matar a sombra no meio do `for cell in game.towers` do
`TowerCombat._update_tower_attacks`). Demolir ali mexeria no dicionário que
está sendo percorrido. Por isso eles só marcam `_finish_pending`, e o `tick`
(que roda fora dos laços, logo depois do `_sync_troop_visuals`) fecha.

Rede de segurança: a cada `sweep_seconds` o host confere se a sombra ainda
está em `game.troops` (saiu por caverna, sucção, qualquer caminho sem gancho)
e fecha a torre.

## fim-sem-pontuar

Pedido do usuário em 2026-09-18, depois de testar: "ela não pontua mais, vai
morrer assim que o último tropa morrer ou pontuar". Duas mudanças:

- `TroopMovement._move_troops`: se a tropa que "chegou" no núcleo é a sombra
  (`TowerMarch.is_walker`), o `reached` vira falso de novo — ela só encosta na
  borda (ou no HitBox) e para ali, brigando, sem chamar `_score_on_core`.
  `TowerMarch.on_scored` fica de bandeja (sempre retorna 0) porque esse
  caminho nunca mais dispara pra ela.
- `TowerMarch._sweep` (a cada `sweep_seconds`, host only): confere se sobra
  alguém MAIS que ela brigando ou nascendo (`_field_clear_besides_walkers`,
  igual `CombatPhase.field_clear` mas ignorando sombras). Campo limpo fora
  dela → `hp = 0` + `_queue_troop_death` nela mesma, mesmo caminho de morte
  de qualquer tropa (sem corpo caído, ver `on_troop_death`).

Isso significa que ela pode sobreviver a virada inteira sozinha brigando na
lane (sem travar o combate — `CombatPhase.field_clear` ainda a conta como
tropa viva, então a virada só assenta quando ela também sai).

## gingado

Sem animação `walk` na arte, o corpo ginga em código: pulinho (`hop_pixels`)
e balanço (`sway_degrees`) em `steps_per_second`, só quando andou naquele
quadro. Quando a arte ganhar `walk` (PixelLab), `_play_walk` troca sozinho
entre `default` e `walk` — nunca pisa em cima de um `attack*`.

Enquanto marcha, o nó usa `march_z_index` relativo à camada Y-sort de atores
(0 por padrão), então o pé da torre continua ordenado junto com as tropas.

## anuncio-de-envio

2026-09-18, pedido do usuário: "aproveitar as animações TRANSFORM que já
existem nas torres" pro congelamento de saída, e um modal bonito "TORRE
ENVIADA" durante ele.

- `RISING_ANIM` virou `RISING_ANIMS := ["legs_emerge", "transform"]`.
  `_rising_anim_for(cell)` procura as duas, na ordem, e usa a primeira que a
  arte do nível tiver.
- Primeira tentativa (mesmo dia) foi um mal-entendido: existia `transform`
  pronto nas cenas de **skin** do Orc (totem) e Vampiro (caixão), mas essas
  skins NÃO são a torre ativa hoje (troca de skin ainda não existe — ver
  `project_skins_de_torre` na memória do usuário) e são personagens
  visualmente DIFERENTES da torre padrão (outra paleta, outro tamanho de
  sprite). Colar aquela arte teria trocado a aparência da torre por meio
  segundo — descartado depois de comparar as imagens lado a lado.
- **Vampiro (padrão):** achado melhor — as 3 cenas (`Torre_Vampire_MeleeBase[.
  _Nivel2/_Nivel3].tscn`) já tinham `v3_transform.png` correto (mesmo
  personagem caixão-com-caveira-de-morcego da torre ativa, 7 quadros, gerado
  junto com o resto em 2026-09-17) E as `AtlasTexture` `AT_transform_0..6`
  já existiam nas cenas — só a entrada `animations` com `"name": &"transform"`
  nunca foi escrita. Um `Edit` de 20 linhas por cena resolveu, sem gastar
  PixelLab nenhum.
- **Orc (padrão):** aqui não tinha atalho — o `v3_transform.png` que já
  existia em `Torre_Orc_MeleeBase_Nivel{1,2,3}/` era um LEFTOVER do skin
  antigo (a arte "totem" que era o default antes da skin "armadura" virar
  o padrão), incompatível com o Orc atual. Gerado do zero com
  `pixellab.animate_image` (não precisa de character/object registrado —
  funciona em cima de qualquer PNG solto): recortei o frame 0 do
  `v3_idle.png` de cada nível como `first_frame`, action = "clenching both
  fists tight, hunching shoulders down, tensing muscles... before charging
  forward" (8 quadros gerados + o frame de entrada = 9, mesmo padrão do
  resto da arte desse tower), salvei como `v3_transform_new.png` (nome novo
  pra não colidir com o arquivo velho, que ficou órfão de propósito) e
  costurei ext_resource + AtlasTextures + animação nas 3 cenas. 1 geração
  PixelLab por nível (barato — combos ~54-66px cabem numa geração só).
- Testado batendo as 12 combinações (4 heróis × 3 níveis) num harness que
  chama `mark_leaving`+`launch_leaving` direto, num clone isolado do
  projeto (nunca no editor do usuário) — todas as 12 disparam
  `freeze_kind == "tower_rise"` e o `TowerSendBanner` de verdade.
- `tuning.min_rise_freeze_seconds` (padrão 1.0): piso do congelamento mesmo
  quando a animação em si é mais curta — a torre segura o último quadro até
  vencer, pro modal ter tempo de aparecer inteiro. Sem isso a Infernal (9
  quadros a `speed 8.0` ≈ 1,1s) já bastava, mas as três novas (7 quadros a
  `speed 12.0` ≈ 0,58s) sumiam rápido demais.
- `TowerSendBanner` (`scripts/towers/tower_send_banner.gd`) é o modal: um
  cartão `UIKit.card()` tintado na cor do time, com o texto de
  `tuning.announce_text` na fonte pixel, mais um anel pulsando em cima da
  torre (`_draw()`, convertendo mundo -> tela com
  `game.get_global_transform_with_canvas()`, o mesmo padrão de
  `core_arrow_marker.gd`). Tudo em relógio de PAREDE (`Time.get_ticks_msec`)
  porque `Engine.time_scale` está em 0 durante o congelamento — nunca
  `_delta`.
- `TowerMarch._announce(cell, team, seconds)` chama
  `game.tower_send_banner.announce(...)` com a MESMA duração do
  congelamento (`longest`, calculado em `launch_leaving`), então o modal
  nunca fica "preso" na tela depois que o mundo já descongelou.
- `launch_leaving()` (host) chama `_announce` só pra `newly_rising[0]` — o
  mesmo alvo que o freeze escolhe. `load_net_state()` (cliente) chama de
  novo quando a célula aparece PELA PRIMEIRA VEZ em `_rising` no retrato,
  com a duração restante (`finish_at - animation_clock`) — o congelamento em
  si já chega sincronizado por fora (`freeze_until_ms`/`freeze_kind` no
  retrato geral), então só falta o modal repetir o mesmo aviso dos dois
  lados.
- `tuning.announce_enabled` desliga o modal (mas não o congelamento nem a
  animação) se um dia atrapalhar.
- Sem fila: uma segunda chamada de `announce()` antes da primeira acabar
  troca o alvo na hora (mesmo comportamento de "raríssimo, duas torres na
  mesma virada" que o próprio freeze já trata como caso simples).

## menu

`TowerUpgradeIconRow` virou N colunas: EVOLUIR | VENDER | ENVIAR, cada uma
com a mentira embaixo. Três colunas = painel de ~352px. Ícone: a bota alada
(`ui/icones/buff_velocidade.png`). Sem chip de preço: o custo é a torre.

Só aparece nos tipos de `allowed_slots` (começa em `melee_base`) e some junto
com o VENDER na guia da primeira partida (`sell_coached_out`).

## rede

- Sombra viaja no retrato como qualquer tropa; os campos `tower_march_cell`
  e `tower_march_offset` vão junto (não estão no `_SKIP_KEYS`).
- Cliente: `NetMatch._reconcile_troops` chama `adopt` quando a sombra nasce;
  o `tick` roda também no `client_process`.
- `tower_leaving` (as torres de saída) viaja em `net_state`.
- Efeitos de saída/fim usam `MatchEffects.spawn_wave_release_shockwave`, que
  já grava `record_wave_release`.
- Ordens do cliente: `send` / `feint_send` em `NetMatch._translate_intent`.

## tuning

`tuning/tower_march_tuning.tres`:

| knob | padrão | o quê |
|---|---|---|
| `enabled` | true | desliga = botão some |
| `allowed_slots` | melee_base | tipos que podem ir |
| `hp_porradas_level_1..3` | 4 | vida em PORRADAS do mesmo herói/nível |
| `speed_mult` | 0.4 | < 1 = anda atrás das tropas (era 0.7 na entrega; ele achou rápida demais, 2026-09-17) |
| `attack_range_cells` | 2.0 | alcance andando |
| `rise_freeze_enabled` | true | desliga = sem congelamento nem modal, ela só sai andando |
| `min_rise_freeze_seconds` | 1.0 | piso do congelamento (ver #anuncio-de-envio) |
| `announce_enabled` | true | desliga só o modal, mantém congelamento e animação |
| `announce_text` | "TORRE ENVIADA" | texto do modal |
| `hop_pixels` / `sway_degrees` / `steps_per_second` | 2 / 5 / 2.6 | gingado |
| `body_radius_pixels` | 30.0 | ver #body-radius-pixels |

Nada disso foi testado ao vivo na entrega (2026-09-17).

<a id="walk-attack"></a>
## `walk_attack`

Ao disparar, `OrcBruteSwing.play_attack()` prefere a animação `walk_attack`
da mesma direção quando a cena atual a oferece (`walk_attack_left`,
`walk_attack_up`, etc.) e usa `walk_attack` como fallback. Orc e Slime têm
aliases dos mesmos frames de `attack`; o Caixão do Vampiro tem composições de
walk-attack. A verificação só libera a marcha se todas as animações de ataque
daquela arte tiverem correspondente direcional ou fallback genérico. O quadro
de contato continua sendo o configurado para o golpe original, então o projétil
mantém o mesmo tempo mesmo quando a animação escolhida é `walk_attack`.

Nas cenas sem `walk_attack`, TowerMarch segura o movimento quando há um
inimigo dentro do alcance de marcha e durante a animação do golpe. Ao sair o
alvo, a torre volta a andar. A busca por alvo é cacheada por célula e quadro.

<a id="body-radius-pixels"></a>
## `body_radius_pixels`

```
O raio subiu de 20px para 30px. Cada unidade mantém distância pela soma do
raio dela com o raio de 30px da torre, usando a colisão macia comum a aliados
e inimigos. Isso se aproxima da metade da largura da arte da torre e reduz o
amontoado sem criar uma barreira rígida.
```
