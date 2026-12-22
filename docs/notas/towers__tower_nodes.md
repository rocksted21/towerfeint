# Notas de `scripts/towers/tower_nodes.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_nodes.gd — pedaço de tower_system.gd (quebra de 2026-09-09): o CORPO
da torre na cena. Criar/casar/limpar o nó de cada célula, o pisca-pisca da
torre selada e o tom frio do APAGÃO, achar o nó do nível certo e os
marcadores de boca/raiz, e todo o ciclo de animação do ATIRADOR (pegar o
sprite, tocar o ataque, voltar pro idle).

É o único módulo de torre que mexe em Node de verdade — por isso todo
`add_child`/`create_tween` aqui leva `game.` na frente (furo #4 do
REFACTOR_NOTES).
```

<a id="disabled-fx-towers"></a>
## `_disabled_fx_towers`

```
Torres com efeito de "torre calada" aplicado agora — selada (profanada) ou
apagada (APAGÃO TOTAL). cell -> {"scale"} BASE do nó, pra restaurar a escala
original; a cor vem de base_modulate(cell). Ver
_update_disabled_tower_fx.
```

<a id="purge-orphan-tower-nodes"></a>
## `_purge_orphan_tower_nodes`

```
Libera o CORPO de torre cujo `cell` não existe mais em game.towers. Nunca
acontecia numa partida normal (torre é permanente — captura só troca dono,
a chave nunca é removida), então nunca precisou disto até agora: um
REINICIAR do menu de opções, hoje sem coordenação NENHUMA com o outro lado
(ver options_screen._on_restart_pressed — só recarrega a CENA LOCAL), deixa
o lado que NÃO reiniciou recebendo o retrato de uma partida NOVA
(game.towers praticamente vazio) na cena ANTIGA, que nunca recarregou —
sem este laço os corpos de torre da partida anterior ficavam presos no
mapa pra sempre, "instanciados mas sem uso" (relatado pelo usuário
2026-09-03). game.tower_levels/tower_variants/etc. não precisam do mesmo
tratamento: são Dictionary de DADO, sobrescritos inteiros a cada retrato
(ver net_match._apply_snapshot) — só tower_nodes guarda referência de NÓ
de verdade, que ninguém mais limpa sozinho.
```

<a id="scene"></a>
## `scene`

```
Torre neutra (ver game.NEUTRAL_TOWER_SCENE): usa a placeholder genérica
fixa, não mais emprestada do azul. O nó nasce uma vez só e nunca é
recriado (ver game.tower_nodes), então essa é a arte que ela mantém pro
resto da partida, capturada ou não — só o modulate abaixo muda de
game.NEUTRAL pra branco quando alguém captura.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Bug 2026-08-21: as torres placeholder (ColorRect "N1/N2/N3", ver
game.NEUTRAL_TOWER_SCENE) são nós Control — por padrão um Control
engole o clique do mouse antes dele virar game._unhandled_input, então
clicar bem em cima da torre nunca abria o menu de interação (as
torres de verdade usam TileMapLayer, que não intercepta clique).
Desliga o mouse_filter de qualquer Control dentro da cena da
torre pra deixar o clique passar direto pro tabuleiro.
```

<a id="bloco-6"></a>
## `bloco-6`

```
Torre NOVA no mapa (este ramo roda uma vez só por torre): esmaga o
adorno que estava pintado ali — tumba, osso, esqueleto — e deixa à
mostra a zona de construção pelada de baixo. Ver
scripts/rendering/terrain_adorno_sair.gd.
```

<a id="bloco-7"></a>
## `bloco-7`

```
2026-08-22: tingir a torre neutra de game.NEUTRAL (roxo claro) lavava a
arte colorida do Altar (laranja/vermelho de fogo) pra um tom sujo —
modulate é multiplicativo, cor nunca "vira" outra, só suja. Por isso
ficou branco sempre por um tempo. 2026-08-28: usuário pediu cinza
especificamente pra torre AINDA neutra (sem dono nenhum) — cinza
multiplica sem brigar de matiz com o vermelho/laranja (só escurece e
dessatura), então não sofre do mesmo problema do roxo. Capturada/P1/P2
continuam SEM tingimento — só a bandeira (match_renderer.gd,
TowerHintChips._draw_forge_marker) marca quem é a dona nesses casos.
```

<a id="shown-node"></a>
## `shown_node`

```
Compara por NÓ, não por número de nível: com o Altar no nível 4 (virada
100, ver game.NEUTRAL_TOWER_MAX_LEVEL) a cena não tem `nivel4`, e
_tower_level_node_at devolve a arte do maior nível que ela TEM. Comparando
`level == _tower_level(cell)` nenhum nó batia com 4 e o Altar sumia do
tabuleiro. O range vai até 5 (exclusivo) pra já acender um `nivel4` de
verdade no dia em que a arte existir.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Avental de chão (ver Torre_Orc_Especial.tscn, 2026-08-30): o usuário
pintou um TileMapLayer com os tiles do PRÓPRIO terreno pra a caverna
encaixar no chão em vez de parecer colada. Eram DOIS até 2026-09-08 — um
"terreno_sul" e um "terreno_norte", e este bloco acendia o da zona da
torre. O usuário apagou os dois e deixou um "terreno" só ("um node que
não é ambíguo pra ninguém"), que fica sempre visível: não há mais nada
pra alternar aqui. Quem ainda mexe no avental é a PRÉVIA de construção,
que esconde qualquer filho "terreno*" enquanto a torre cresce (ver
ritual_system._sync_tower_grow_preview).
```

<a id="blackout-tower-tint"></a>
## `BLACKOUT_TOWER_TINT`

```
Torre profanada: pisca de leve e dá uma pulsada leve de tamanho, pra o
jogador sentir "essa torre está calada" sem depender do texto "SELADA N"
(pedido do usuário 2026-08-27, removendo textos do jogo). Roda todo frame
(ver game._process). Quando a torre volta ao normal, DEVOLVE a escala original
e a cor canônica — _sync_tower_node não roda por frame, então a limpeza é aqui.
APAGÃO TOTAL: cor que multiplica a arte da torre enquanto ele dura
(2026-08-30, pedido do usuário: "deixar elas esmaecidas"). Escuro e frio, e
de propósito SEM piscar — torre selada pisca, torre apagada fica apagada; é
o contraste entre os dois que deixa claro qual estado é qual.
```

<a id="bloco-11"></a>
## `bloco-11`

```
APAGÃO: desde o GERADOR (2026-09-03, ver blackout_shield.gd) o estado é
POR TIME, não do tabuleiro inteiro — a torre esmaecida é a de quem não
religou. Por isso a pergunta virou por célula (game.blackout_hits do dono
dela) em vez de um único bool aqui em cima.
1) Torres que DEIXARAM de estar seladas/apagadas: restaura e esquece.
```

<a id="base"></a>
## `base`

```
A escala ORIGINAL é guardada na entrada. A cor é recalculada por
base_modulate(cell): a torre neutra ainda sem dono volta a NEUTRAL_FLAG_GRAY,
e a torre construída ou relíquia capturada volta a branco normal.
```

Correção de 2026-10-03: a sabotagem desliga a torre e dispara o flash de
impacto (modulate 2.2) no mesmo quadro. Guardar essa cor como original fazia
a torre voltar permanentemente clara quando religava. Apagão e sabotagem
guardam somente a escala; a restauração consulta a cor canônica atual,
inclusive se a relíquia mudou de dono durante o efeito.

<a id="bloco-13"></a>
## `bloco-13`

```
2a) Apagão: torre esmaecida, escala intocada (a arte não pulsa — o
movimento do momento é o X piscando por cima, ver MatchRenderer.
_draw_sealed_tower_marks). Continua passando pelo mesmo
_disabled_fx_towers, então a restauração do passo 1 devolve tudo ao
normal assim que o apagão termina, sem caminho de limpeza próprio.
Só as torres do lado APAGADO entram: quem religou o gerador segue com a
arte normal, e é esse contraste que mostra quem escapou.
```

<a id="tower-level-node-at"></a>
## `_tower_level_node_at`

```
Nó de um nível de uma torre — é dentro dele que o usuário desenha, por
nível, os marcadores de disparo e os corpos que atiram.

Aceita os DOIS jeitos de montar a cena (2026-08-24): quase todas as
torres embrulham os níveis num nó "torre1" ("torre1/Nivel1"), mas nem
todas — a Torre_Infernal_MeleeEspecial pendura Nivel1/2/3 direto na raiz.
Antes só o caminho com "torre1" era procurado, então nessa torre o nível
nunca era encontrado: os marcadores de tiro sumiam (ela não atirava nada)
e a troca de visibilidade por nível também não rodava. Procurar os dois
sai mais barato que exigir que toda cena nova siga uma convenção que não
está escrita em lugar nenhum.
```

<a id="bloco-15"></a>
## `bloco-15`

```
Nível sem arte própria: cai no maior nível que a cena TEM. Existe pelo
nível 4 do Altar (virada 100, ver game.NEUTRAL_TOWER_MAX_LEVEL) — a
torre_neutra_forja.tscn só desenha até `nivel3`, e sem esta descida o
_sync_tower_node apagaria o nível 3 sem ter nada pra acender no lugar: o
Altar simplesmente sumiria do tabuleiro na virada 100.
```

<a id="vampire-marker-position"></a>
## `_vampire_marker_position`

```
Posição global de um nó filho da torre pelo NOME EXATO, procurado dentro
do nível visual atual (torre1/NivelX/<node_name>) — usado pra achar os
marcadores Area2D que o usuário já desenhou nas cenas do vampiro ("tiroN",
"revive"). Sem marcador, cai na própria célula da torre (nunca crasha).
```

<a id="tower-take-shooter"></a>
## `_tower_take_shooter`

```
De quem é a vez de atirar nesta rajada, pras torres de dois atiradores
(ver game.TOWER_SHOOTER_PAIRS). Devolve {"marker": Node2D, "body": Node2D} do
par escolhido e JÁ AVANÇA a vez, ou {} quando o nível visível da torre não
tem nenhum marcador desses — aí quem chama segue no fluxo de sempre.

Só entram na alternância os pares que ESTA cena realmente tem: um nível
desenhado com um marcador só atira sempre do mesmo ponto em vez de
alternar com um marcador inexistente. "body" pode vir null (marcador sem
corpo irmão) — nesse caso sai projétil do ponto certo, só sem animação.
```

<a id="tower-shooter-animation"></a>
## `_tower_shooter_animation`

```
Nome da animação "<ação>_<direção>_lvl<nível>" que existir no SpriteFrames
do atirador, caindo pro nome sem sufixo de nível quando a arte daquele
corpo não é dividida em níveis. "" quando nenhuma das duas existe — quem
chama simplesmente não troca a animação em vez de travar o sprite.
```

<a id="play-tower-shooter-attack"></a>
## `_play_tower_shooter_attack`

```
Toca o ataque do corpo que acabou de atirar, virado pro alvo, e deixa ele
parado no IDLE DA MESMA DIREÇÃO quando a animação acaba (pedido do
usuário: terminou olhando pra cima, fica em idle_up). O nível da torre
escolhe o sufixo "_lvl1..3" — os 3 níveis do goblin moram dentro do
SpriteFrames dele (ver OrcHunter.tscn), não em cenas separadas.

O idle de volta vem por sinal (animation_finished) em vez de timer: as
animações de ataque do goblin têm "loop": 0, então o sinal dispara sozinho
no último frame; o idle tem "loop": 1 e nunca reemite (looping emite
animation_looped, não animation_finished), então isso não vira laço.
```

<a id="reset-tower-shooter-idle"></a>
## `_reset_tower_shooter_idle`

```
Devolve todo corpo de atirador (ver game.TOWER_SHOOTER_PAIRS) de um nível pro
idle daquele NÍVEL, olhando pra frente. Chamado quando o nível passa a ser
o visível (construção/evolução, ver _sync_tower_node): as cenas nascem com
autoplay "idle_down_lvl1" em todos os três níveis, então sem isto o goblin
do nível 2/3 ficaria parado com a arte do nível 1 até o primeiro tiro.
```

<a id="base-modulate"></a>
## `base_modulate`

```
O modulate CANÔNICO do corpo da torre, num lugar só: cinza de relíquia
(RenderTowers.NEUTRAL_FLAG_GRAY) enquanto ela é neutra e sem dono, branco em
todo o resto (torre construída e relíquia já capturada — a captura tinge a
arte pela bandeira, não pelo modulate).

Virou função em 2026-09-21 por causa do CHAMARIZ DA RELÍQUIA
(tower_capture_lure.gd): quem pinta o modulate por cima precisa saber pra
onde VOLTAR, e uma cópia guardada na entrada do efeito envelhece no instante
em que a relíquia troca de dono — a torre voltaria CINZA depois de ter sido
capturada no meio da respirada. Recalcular é uma leitura de dicionário; a
cópia é um bug esperando a virada.
```
