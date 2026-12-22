# Notas de `scripts/ui/hero_select/tower_loadout_row.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_loadout_row.gd — a seção TROPAS da janela de LOADOUT (ver
loadout_modal.gd). Uma variante equipada por ARQUÉTIPO: é aqui, e só aqui,
que a build do jogador é montada.

─── POR QUE "TROPAS" E NÃO "TORRES" ───
O arquivo se chama tower_ e a chave é o arquétipo de TORRE, mas o rótulo na
tela diz TROPAS a pedido do usuário: "TORRES me confundiria, achando que são
as torres que mudam e não as tropas". Ele está certo sobre o que a variante
faz — `_apply_variant_mods` (ver tower_variants.gd) escreve no dicionário da
TROPA: vida, velocidade, comportamento, dano de núcleo. A única exceção é o
`target_mode` do CERTEIRO, que muda a mira da própria torre.

O vínculo "vem da torre" não se perde porque cada ABA carrega o ÍCONE DA
TORRE que o jogador aperta no dock durante a partida (ver
ProgressionCatalog.archetype_hero_icon_path) — o desenho diz de onde a tropa
sai sem precisar da legenda miúda no canto que o usuário reprovou.

─── POR QUE ESTA TELA EXISTE (2026-09-04) ───
A variante era escolhida DENTRO da partida, em dois lugares: um flyout que
abria ao lado do dock a cada construção (4 cartões pra ler, em tempo real,
toda vez) e um "virar variante" no upgrade. Os dois saíram.

O flyout era leitura no pior momento possível, pra uma decisão que o jogador
quase sempre já tinha tomado antes de clicar. E o "virar" do upgrade
desmanchava o que a escolha comprava: se dá pra trocar no meio da partida, a
build não é uma escolha, é uma sugestão.

─── FITA DE ABAS, NÃO SANFONA DENTRO DE SANFONA (2026-09-08) ───
São 4 arquétipos × até 4 variantes = 16 cartões, e nunca couberam de uma
vez. Até aqui cada arquétipo era uma sanfona DENTRO da sanfona das cinco
categorias, e abrir uma escondia as irmãs — o que deixava a janela com o
mesmo desenho em todo nível (uma pilha de pílulas), e foi essa a queixa do
usuário no print: "parece que nem mudou de tela".

Agora os 4 arquétipos são uma FITA HORIZONTAL de abas no alto da coluna da
direita, e os cartões da aba escolhida ficam embaixo. A fita não some
nunca. O eixo é o que separa os dois níveis de escolha sem nenhum texto
explicando: categoria desce pela ESQUERDA (ver loadout_rail.gd), arquétipo
atravessa em CIMA, e o que dá pra tocar são os cartões do meio.

─── É POR HERÓI ───
Cada herói guarda a própria build (pedido do usuário 2026-09-04), igual
ultimate e hino — daí esta linha ter `show_hero` como as irmãs. O que
continua da CONTA é o DESBLOQUEIO: variante destrava por construir aquele
arquétipo N vezes, sem separar por herói. Quem escolhe é o herói, quem
conquista é o jogador.

─── O SLOT TRAVADO ───
Variante custa CONSTRUIR aquele arquétipo N vezes (ver
ProgressionTuning.builds_for_locked_variant). Mesma regra visual do
ultimate/hino e do codex, e o mesmo desenho de cartão (MetaCard): cadeado,
nome oculto, meta legível. A lista mostra as liberadas + UMA travada, a
próxima da fila. O catálogo inteiro continua no Codex.
```

<a id="tab-font"></a>
## `TAB_FONT`

```
16 -> 18 em 2026-09-08 (REGRA ZERO do CLAUDE.md: nenhum rótulo de botão
abaixo de 18). O ícone e o recuo encolheram junto pra "DISTÂNCIA", que é o
rótulo mais comprido dos quatro, continuar cabendo inteiro em um quarto da
coluna — ver `pad_h` em _build_strip.
```

<a id="tab-caption"></a>
## `TAB_CAPTION`

```
2026-09-26, pedido do usuário: o título azul TROPAS saiu do modal e no lugar
dele cada aba ganhou o nome do tipo EM CIMA dela — RAPIDA / AREA / SNIPER /
ESPECIAL. Dentro da fita não cabia (ver cabeçalho), fora dela cabe inteiro
em corpo 18. SNIPER é só desta tela; o resto do jogo segue DISTANCIA
(TowerScenes.TOWER_SLOT_LABELS). A aba aberta pinta o rótulo na cor de título.
A seção TORRES (TowerAimLoadoutRow) usa os mesmos captioned/paint_captions;
o título TORRES e a legenda MIRA COM QUE A TORRE NASCE saíram junto.
```

<a id="show-hero"></a>
## `show_hero`

```
Redesenha a fita e os cartões pro herói dado e sincroniza MatchConfig com o
save dele. Chamada a cada abertura da janela (ver LoadoutModal.open) e a
cada escolha — reconstruir é barato (4 abas e no máximo 4 cartões) e evita
sincronizar estado cartão a cartão.

A FITA também é reconstruída, e não só os cartões: o ícone de cada aba é o
do botão de torre DAQUELE herói (ver ProgressionCatalog), então trocar de
herói troca os quatro desenhos.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Recuo e ícone menores que os da trilha: com os 14+32 dela,
"DISTÂNCIA" não cabia na quarta parte da coluna e saía cortada
em "DISTÂN..." (visto no primeiro teste desta tela). Apertaram
de novo quando o rótulo subiu pra 18.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Sem borda branca no segundo nível: ela é a marca mais forte da
tela e já está em uso na trilha (onde estou) e no cartão
equipado (o que levo). Um terceiro aro branco na mesma tela não
acrescenta informação, só divide a atenção — aqui basta o miolo
aceso e o halo.
```

<a id="bloco-6"></a>
## `bloco-6`

```
Ao contrário do ultimate (onde o nome já explica o golpe), a
descrição da variante FICA mesmo liberada: é ela que diz se a
variante é a defensiva ou a agressiva, e é essa leitura que monta a
build. Travada, o corpo vira a meta, como em toda a metaprogressão.
```
