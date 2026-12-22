# Notas de `scripts/ui/MatchConfig.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="difficulty"></a>
## `Difficulty`

```
Dificuldade da IA. O sistema antigo de três níveis (Normal/Difícil/Muito
Difícil) foi removido em 2026-08-28 — os três só mudavam pequenos números da
MESMA cadeia de prioridades, e o usuário pediu uma IA só.

Voltou em 2026-08-30 com DOIS níveis que são duas IAs DIFERENTES de verdade,
não a mesma com números trocados:
  FACIL   = a cadeia de prioridade de sempre (abertura fixa de 3 lances +
            fila de "se der, faz isso") — ver ritual_system
            ._choose_enemy_order. Previsível de propósito.
  DIFICIL = scripts/rituals/ai_brain.gd. Sem roteiro e sem abertura: toda
            virada ela lista TODOS os lances legais, dá nota a cada um pelo
            estado do tabuleiro, e escolhe. Blefa, interrompe, profana,
            disputa relíquia e guarda ouro quando acha que deve — e aprende
            a jogar contra ESTE jogador (o quanto ele blefa e o quanto ele
            interrompe).
O empurrão de renda que antes só valia no Muito Difícil (AI_INCOME_BONUS,
arcane_feint_match.gd) continua valendo pros dois — ele é do mapa clássico,
não do nível.
```

<a id="ai-difficulty"></a>
## `ai_difficulty`

```
Default virou DIFÍCIL em 2026-09-02 (pedido do usuário, junto com esconder
a linha de dificuldade da tela de herói — ver hero_select.gd): a IA fácil
era só o degrau de entrada de quem abria o jogo pela 1ª vez, e agora que o
seletor sumiu da UI o padrão precisa ser o modo "de verdade". O toggle de
FÁCIL/DIFÍCIL continua existindo em código, só não aparece por padrão.
```

<a id="map-lanes"></a>
## `map_lanes`

```
Layout do tabuleiro escolhido na tela de herói (ver hero_select.gd, pedido
do usuário 2026-08-24, ampliado no mesmo dia). O mapa clássico sempre teve
7 fileiras jogáveis; existem hoje 8 índices de fileira (0-7) — os dois
extremos (0 e 7) são flancos que só entram no jogo se o mapa escolhido os
ligar (ver min_active_row/inactive_row em arcane_feint_match.gd).

  1 = Rota Central — mapa clássico. Só as duas rotas centrais existem.
  2 = + Rodapé — abre um flanco na zona de BAIXO (fileira 7, "grid 8" na
      contagem 1-based). Só alimenta quem constrói mirando a fileira 6 (a
      linha da zona de baixo colada nele) — a fileira 5 (a outra linha da
      mesma zona) continua alimentando a rota central inferior.
  3 = + Rodapé e Topo — abre TAMBÉM um flanco espelhado na zona de CIMA
      (fileira 0, "grid 1"). Mesma regra: só quem mira a fileira 1 (a
      linha da zona de cima colada nele) alimenta esse flanco; a fileira 2
      continua alimentando a rota central superior. Não existe modo "só
      topo" — o flanco de cima só aparece junto com o de baixo.

Em qualquer flanco: uma melee (1 célula no nível 1) dá a escolha na hora de
construir (clique numa linha ou na outra da zona); alcance/especial já
nascem grandes e a ÂNCORA delas sempre cola na linha colada ao centro da
zona, mas a linha MIRADA continua decidindo a lane (ver
arcane_feint_match.gd/tower_feeder_row) — construídas mirando a linha do
flanco, elas também alimentam o flanco. O núcleo NUNCA manda reforço pra
um flanco (ver _spawn_base_reinforcements) — ele só existe na partida se
alguém construir na linha certa ou pagar uma WAVE por ele.

Online ainda NÃO sincroniza esta escolha (nem herói nem dificuldade são
sincronizados hoje — NetManager não conhece MatchConfig); os dois lados
precisam escolher o mesmo mapa manualmente até isso existir.
```

<a id="hero-rosters"></a>
## `HERO_ROSTERS`

```
Elenco de heróis disponível na tela de escolha (GAME_DESIGN.md seção 11,
Rascunho A) — Religiosos fica de fora até ter pose de ataque/morte.
Cada valor é o roster de 4 tropas daquele herói (ver TROOP_TYPES em
arcane_feint_match.gd); HERO_TROOP_ROSTER é montado a partir daqui em
_build_hero_troop_roster() usando player_hero (time "blue") e ai_hero
(time "red").
```

<a id="bloco-5"></a>
## `bloco-5`

```
"especial" trocado com o Infernal em 2026-08-27 (pedido do usuário: "eu
confundi, achei que o Lich era o especial do Infernal" — o Lich já
tinha sido retematizado pra fogo achando isso, e agora encaixa melhor
no Infernal mesmo). Beholder (era do Infernal) veio pro Vampire.
```

<a id="bloco-6"></a>
## `bloco-6`

```
Demônio e Ossos Amaldiçoados trocaram de slot em 2026-08-24 (pedido do
usuário): a tropa de linha do Infernal passou a ser o esqueleto
amaldiçoado — mais fraco e mais numeroso, que é o papel da melee_base —
e o Demônio subiu pra elite melee, onde o tridente/fogo dele (ver
"demon_fire"/"burn_damage" em troop_registry.gd) pesa como unidade
especial em vez de ser o soldado comum. Diabrete ficou onde estava;
Beholder saiu daqui pro Vampire e o Lich veio no lugar dele
(2026-08-27, ver comentário acima do roster "vampire").
```

<a id="hero-display-names"></a>
## `HERO_DISPLAY_NAMES`

```
Nomes PRÓPRIOS dos campeões (2026-09-02, pedido do usuário) — antes eram
nomes de EXÉRCITO ("Horda Orc", "Vampiro"). HeroAnthems.hero_name_of lê
daqui em vez de guardar uma 2ª tabela (o nome do hino é o mesmo nome do
card) — ver o cabeçalho de hero_anthems.gd.
```

<a id="hero-epithets"></a>
## `HERO_EPITHETS`

```
EPÍTETO do herói: a linha pequena que aparece ACIMA do nome no splash de
abertura da partida (ver TurnZeroScreen._add_name_block, 2026-09-03). A
gramática é a das telas de apresentação do Enter the Gungeon, que foi a
referência que o usuário mandou: um epíteto curto em cima, o nome grande
embaixo ("MASTER THIEF / RESOURCEFUL RAT").

Duas regras pra escrever um: no máximo três palavras (acima disso o texto
fica menor que o nome e a hierarquia inverte) e ele diz o QUE o herói faz
no tabuleiro, não a biografia dele — quem lê isso está a 1,4s de começar a
jogar.

Herói sem entrada aqui simplesmente não mostra a linha de cima; o bloco de
nome continua funcionando. Estes cinco são CHUTES, escritos junto com a
tela — trocar é editar a string.
```

<a id="hero-icons"></a>
## `HERO_ICONS`

```
Frame (0,0) do Idle nível 1 da tropa mais reconhecível do herói (nem
sempre melee_base — Vampiro usa a tropa "vampire", não o Zumbi, por ser
mais icônica).

DESATUALIZADO como fonte do retrato (2026-09-04): o card de HeroSelect e o
splash de abertura ("VS") agora desenham o herói ANIMADO direto de
HeroAvatarArt.HERO_AVATAR_ART (ver HeroSelectCard.build_preview /
scripts/ui/hero_sprite_preview.gd/[[project_herois_pixellab]]), não mais
este dict. Fica só como referência pra natureza/reino_humano, que ainda
não têm entrada em HERO_AVATAR_ART (arte própria de herói) — se um dos
dois ganhar arte e voltar pra HERO_IDS, ele precisa ganhar entrada em
HERO_AVATAR_ART também, copiar daqui não basta mais.
```

<a id="hero-ids"></a>
## `HERO_IDS`

```
Balanceamento 2026-08-21: só orc/vampire/infernal estão prontos pra jogar
de verdade (torres com arte própria, tropas com animação completa) — os
outros continuam definidos acima em HERO_ROSTERS/HERO_DISPLAY_NAMES/
HERO_ICONS (nada foi apagado), só ficam fora da lista de escolha até
ficarem prontos. "infernal" ganhou identidade de TORRE em 2026-08-22 (ver
TowerStats.INFERNAL_ALTAR_STATS/INFERNAL_IMP_STATS e TowerSystem.
_infernal_*_fire) e voltou pra lista em 2026-08-24 por pedido do usuário —
as 4 tropas ainda são genéricas (sem habilidade própria, ver conversa
sobre dar uma skill tipo o Grimório do Lich pra alguma delas). Reativar
outro herói é só devolvê-lo a esta lista.
"slime" entrou em 2026-08-26 (pedido do usuário, "crie o exército dos
slimes"): as 4 tropas ganharam identidade própria — hoje uma tropa, um
verbo: Divisão / Corrosão / Quique / Boca do Chefe (reescrita de 2026-09-05,
ver o bloco do Exército Slime em troop_registry.gd) — e as 4 torres também
(slime_tower.gd), que era exatamente o que faltava pra ele sair da
prateleira. A ARTE das torres dele ainda é o placeholder de ColorRect —
joga e funciona, só não está desenhada.
"natureza" entrou em 2026-09-30 (pedido do usuário) SÓ PRO GM: está em
HeroUnlocks.ADMIN_GATE e FORA de AI_HERO_IDS de propósito — torres ainda são
ColorRect, núcleo/casa/skill/ULT caem nos genéricos e a passiva ESPINHOS
ainda não roda. Herói = Guardiã-Cogumelo (PixelLab 5da78385, sem contorno,
paleta-mestra); nome próprio ainda não escolhido.
"reino_humano" voltou em 2026-10-02 (pedido do usuário) do mesmo jeito, SÓ PRO
GM: ADMIN_GATE, chip EM TESTES, FORA de AI_HERO_IDS. Torres de CraftPix
(tools/monta_torres_reino_humano.py), skill ESCUDO REAL
(hero_skill_royal_shield.gd), herói = Espadachim nv1 provisório (corpo na lane
em scenes/herois/ReinoHumano/, folhas de tools/monta_heroi_reino_humano.py).
Nome próprio, núcleo, casa e ULT próprios ainda não existem.
```

<a id="ai-hero-ids"></a>
## `AI_HERO_IDS`

```
Quem o PC pode sortear pro time "red" — NÃO é a mesma lista de cima.
"slime" ficou de fora entre 2026-08-26 e 2026-08-30 (o usuário queria
jogar COM o exército novo, não contra ele, enquanto testava). Devolvido
à lista 2026-08-30, pedido do usuário: "libere o slime pra IA poder
jogar também, acho que ela não tá jogando com ele" — a identidade das 4
torres/4 tropas já está fechada (ver troop_registry.gd/slime_tower.gd),
então agora dá pra ver a IA jogando com ele de verdade.

Herói que está aqui mas não em HERO_IDS não existe — esta lista é sempre
um subconjunto da de cima.
```

<a id="player-hero"></a>
## `player_hero`

```
Time "blue" (ver HERO_TROOP_ROSTER em scripts/arcane_feint_match.gd) — quem
o jogador humano controla continua sendo sempre "blue"; escolher um herói
só troca QUAL dos 6 exércitos "blue" usa. Deixar qualquer herói em
qualquer lado exigiria revisar as ~80 referências a "blue" espalhadas por
arcane_feint_match.gd — decidido que fica pra depois (2026-08-20).
```

<a id="player-ultimate-index"></a>
## `player_ultimate_index`

```
Qual ULTIMATE do herói escolhido vai pra partida (índice em
HeroUltimates.LOADOUT[player_hero]). 0 é o golpe de sempre e é sempre
liberado; do 1 em diante é desbloqueável por vitórias com aquele herói
(ver Progression.ultimate_unlocked). Continua UM ultimate por partida, com
a mesma carga e o mesmo uso único — o loadout troca QUAL, não QUANTOS
(decisão do usuário 2026-09-02).

Quem grava isto é a tela de herói (ver scripts/ui/hero_select/
ultimate_loadout_row.gd), lendo a escolha salva em Progression; quem lê é
HeroUltimateSystem (_begin/button_label) e RitualSystem (rótulo da ordem).
Fica aqui, e não só no save, porque é escolha de PRÉ-PARTIDA — mesmo lugar
de player_hero, dificuldade e torre extra.
```

<a id="player-anthem-index"></a>
## `player_anthem_index`

```
Qual variante de HINO do herói escolhido vai pra partida (índice em
HeroAnthems.LOADOUT[player_hero].list). 0 é o hino padrão, sempre liberado;
do 1 em diante desbloqueia por vitórias com aquele herói (ver
Progression.anthem_unlocked) — mesma moeda do ultimate, mesmo motivo de
ficar aqui e não só no save (escolha de PRÉ-PARTIDA). Quem grava é
scripts/ui/hero_select/anthem_loadout_row.gd; quem lê é
HeroAnthemSystem (scripts/heroes/hero_anthem_system.gd).
```

<a id="player-tower-variants"></a>
## `player_tower_variants`

```
A BUILD de torres do jogador PARA O HERÓI ESCOLHIDO: {arquétipo: variante},
ex. {"melee_base": "polvora", "alcance": "certeiro", ...}. Nasce de
Progression.selected_variants(player_hero) — cada herói tem a sua desde
2026-09-04 (pedido do usuário), igual ultimate e hino — e é o que faz
"glass cannon" ou "tank" serem escolhas de verdade — desde 2026-09-04 a variante NÃO é mais
escolhida dentro da partida (o flyout do dock e o "virar variante" do
upgrade saíram, pedido do usuário: comprometer a build antes é o que dá
identidade e o que deixa o oponente ler você pelo que você constrói).

Quem grava é a seção TORRES da janela de loadout (ver
scripts/ui/hero_select/tower_loadout_row.gd); quem lê é
MatchUI._on_tower_slot_pressed (constrói já com a variante, sem popup) e
TowerContextMenu (o upgrade herda a variante da torre, não pergunta nada).
Fica aqui, e não só no save, pelo mesmo motivo de player_ultimate_index:
é escolha de PRÉ-PARTIDA e o time "red" online precisa da dele também.
```

<a id="bloco-16"></a>
## `bloco-16`

```
O "red" NÃO tem campo equivalente de propósito: a variante de cada torre já
viaja dentro da própria ordem de construção (campo "variant" de
net_match._translate_intent / _pending_intent), então o host aprende a build
do cliente lance a lance, sem precisar dela no lobby. A IA continua
construindo sem variante (torre crua), como antes disto existir.
```

<a id="ai-ultimate-index"></a>
## `ai_ultimate_index`

```
Índice do golpe de ULTIMATE do time "red" (loadout, ver
HeroUltimates.LOADOUT) — só importa quando "red" é um CLIENTE ONLINE de
verdade (a IA nunca usa ultimate, ver HeroUltimateSystem._try_ultimate, só
dispara por clique de UI de verdade). Mesmo padrão de `ai_hero`: o cliente
manda a PRÓPRIA escolha (feita na tela de herói dele, em
`player_ultimate_index`) pro host via `NetManager.send_client_hero`, e o
host grava aqui (ver `lobby_screen._on_client_hero_received`). 0 = golpe
padrão, sempre liberado — nunca fica sem valor mesmo se a mensagem não
chegar a tempo.
```

<a id="debug-start-beat"></a>
## `DEBUG_START_BEAT`

```
─────────────────────────── DEBUG (tela de herói) ───────────────────────────
Virada em que a partida COMEÇA quando o atalho de teste está ligado (0 =
desligado, partida normal na virada 1). Existe por um motivo só: a FAIXA DE
VIRADA (ver scripts/match/comeback_lane_system.gd) abre depois de 8 minutos
de relógio de parede, e esperar 8 minutos toda vez pra bater o olho nela não
é teste, é castigo. Ver arcane_feint_match._apply_debug_start_beat.

Não é uma opção de jogo — o botão que liga isto (ver hero_select.gd) fica à
parte, marcado como DEBUG, e a flag volta pro padrão quando a tela de herói
nasce de novo.
```

<a id="pick-random-ai-hero"></a>
## `pick_random_ai_hero`

```
Sorteia um herói pro time "red", excluindo `exclude_id` quando possível.
Sorteia dentro de AI_HERO_IDS, não de HERO_IDS: o jogador pode escolher
heróis que o PC não tem permissão de usar (hoje o Slime, ver a lista
acima). Se um dia a exclusão esvaziar a lista (herói único), cai de volta
em AI_HERO_IDS inteira em vez de travar — mesmo espírito do fallback
antigo, só que sem nunca deixar um herói barrado escapar pro lado
vermelho.
```

<a id="bloco-20"></a>
## `bloco-20`

```
TEMPORARIO 2026-08-28 (pedido do usuario, teste das falas de voz novas —
ver AudioManager.tscn / Falas): Orc e Vampire viraram um par fixo. Quem
joga de Vampire enfrenta sempre Orc, e vice-versa. Escolher qualquer
outro herói (Infernal/Slime) continua caindo no sorteio de sempre.
```

<a id="online-local-team"></a>
## `online_local_team`

```
────────────────────────────── ONLINE ──────────────────────────────
Preenchido pelo Lobby quando a partida online começa. O jogo em si continua
tratando "blue" como o time do humano local e "red" como o adversário — o
que muda no modo ONLINE é DE ONDE vêm as ordens do "red": da rede, não da
IA (ver ritual_system._choose_enemy_order / arcane_feint_match).

  "blue"  → este aparelho é o HOST (Mac). Roda a simulação inteira.
  "red"   → este aparelho ENTROU (celular). Só desenha o que o host manda e
            envia os cliques de volta.
```

<a id="run-full-systems"></a>
## `run_full_systems`

```
Escolhas do host mandadas pro cliente no início da partida online (o cliente
que ENTRA não passa pela tela de herói). Só dado puro, serializável por RPC.
PARTIDA SIMPLIFICADA — o modo de quem ainda está aprendendo (2026-09-03,
depois de o usuário dar um tutorial ao vivo pra um amigo: "ficou MUITA
informação com feint, cancelar, torres, eventos").

Ela corta as DUAS coisas que não são o laço central do jogo:
  1. o EVENTO da abertura (o caça-níquel do turno zero);
  2. a ESCOLHA DE VARIANTE ao construir — o clique no arquétipo vai direto
     pra mira, com a variante A, sem abrir o flyout.
O que sobra é virada, blefe/cancelamento e os quatro arquétipos, que é o
jogo de verdade. Ela acaba sozinha na PRIMEIRA VITÓRIA (ver
ProgressionTuning.event_unlock_wins).

`run_full_systems` só vale no ONLINE: lá a resposta é dos DOIS lados juntos
(basta um novato na sala) e quem a monta é o host, no lobby, mandando o
resultado no payload — as duas máquinas precisam montar a MESMA partida.
Fora do online ninguém escreve aqui: `simplified_run` pergunta direto ao
save. Ver lobby_screen._simplified_for_match.
```

<a id="veteran-handicap-team"></a>
## `veteran_handicap_team`

```
O time que leva o HANDICAP DE OURO (ver ProgressionTuning
.veteran_gold_handicap): "blue", "red" ou "" (ninguém). Quem decide é o host
no lobby — ele é o único que conhece os dois lados — e o valor viaja no
payload, senão cada máquina descontaria de um time diferente.
```

<a id="player-variant"></a>
## `player_variant`

```
A variante equipada num arquétipo, pro time do JOGADOR deste aparelho.
Cai direto no save do herói escolhido quando `player_tower_variants` ainda
não foi preenchido (jogador que nunca abriu a janela de loadout, tutorial,
teste automatizado) — assim ninguém precisa lembrar de popular o dicionário
antes da partida.
```

<a id="religiosos"></a>
## `religiosos` (HERO_ROSTERS)

```
RELIGIOSOS (2026-09-22, pedido do usuário: "quero criar um novo exército/herói,
quero fazer os religiosos"). Pack tilesets/enemys/Religiosos_4_chars (Monge x4,
Cultista, Padre, Líder), 32 px, só Idle/Walk/Reza — sem ataque nem morte.

Identidade: o exército que APANHA pra devolver. Monge (porrada) tem a
PENITÊNCIA (scripts/troops/monk_penance.gd): cada golpe tomado carrega, com 3 o
próximo soco sai 3x. O usuário rejeitou a primeira ideia ("só regenera" —
"saco de pancada? como vai sobrepujar as lutas na lane inimiga?"); a resposta
foi bater de verdade e devolver o que apanhou.

Cultista = elite, Padre = alcance (making_spell), Líder = especial (summon).
Ataque do Monge/Cultista é PROVISÓRIO (a Reza do pack) até a folha de soco do
PixelLab entrar. Morte também é provisória (ajoelha / prega / summon).

Herói/avatar = o Padre (único com 4 direções), folhas 48x48 montadas por
tools/monta_tropas_religiosos.py em scenes/herois/Religiosos/sprites. Nome
"Vossan, Voz do Alto" é sugestão minha, o usuário ainda não escolheu.

Torres EMPRESTADAS do Reino Humano (tower_scenes.gd) até as dele existirem.
Sem ultimate próprio (cai no FALLBACK do orc), sem hino, sem skin, sem chão
próprio — tudo cai nos fallbacks já existentes.

Pendências conhecidas: 5º card na seleção cai numa 2ª fileira do GridContainer
(columns = 4); perfil de áudio cai em "Comum".
```

<a id="local-pick"></a>
## `_local_pick` / `remember_local_pick` / `restore_local_pick`

```
2026-09-24. Bug achado pelos retratos da sala de amigo: "quando eu entro na
sala e clico no meu boneco, não abre a seleção de herói, eu tenho que clicar
no boneco do P1".

CAUSA: player_hero é "o herói do AZUL" nos DOIS aparelhos durante a partida
online (ver teaching_room.gd apply_sim_swap). O cliente recebe isso em
apply_net_payload, e o host da aula troca os dois em apply_sim_swap. Nada
devolvia depois: o convidado saía da partida com player_hero = herói do P1.
Nos menus player_hero é lido como "o MEU herói" — a sala mostrava o boneco do
P1 no retrato clicável, e _send_client_state anunciava o herói do P1 como se
fosse o do convidado (a revanche sairia com o mesmo herói dos dois lados).

REGRA: quem troca player_hero/ai_hero por causa da partida chama
remember_local_pick() ANTES de trocar; a saída da partida
(match_loading._step_soltar_partida, depois que a cena2 morreu) chama
restore_local_pick(). O "só se vazio" do remember protege o original caso
alguém chame duas vezes antes de restaurar.
```
