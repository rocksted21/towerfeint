# Torre_Slime_MeleeBase — o POTE (2026-09-16)

**Tudo abaixo desta seção é HISTÓRICO do tonel (2026-09-12).** A base do Slime
virou personagem, como manda GAMEDESIGN_torres.md §1: um slime chibi vestindo
um pote de barro, com bracinhos — porque um dia as torres base vão MARCHAR.
Backup do tonel em `../backup_torres_2026-09-16_slime_base/`.

## O que ela faz no ataque

Ergue as duas mãos, agarra a PRÓPRIA CABEÇA e arremessa. O "attack" (9 quadros,
12 fps) mostra o pote erguendo a cabeça e, do quadro 6 em diante, o pote SEM
cabeça. Quando a animação acaba volta pro "default" e a cabeça "brotou".

- O projétil É a cabeça: `Projectile_Slime_Cabeca_Nivel<N>.tscn`, um
  `AnimatedSprite2D` com a cabeça recortada do quadro erguido do ataque
  (`tools/recorta_cabeca_slime.py`) e animada pelo `animate_image` (1 crédito).
- Não tem nó `Arma` pra esconder (a cabeça está DESENHADA no corpo). O tiro
  nasce no `Tiro1`, posto onde a cabeça senta no idle.
- O golpe espera o quadro de contato pelo mesmo módulo do Ferreiro/Totem
  (`orc_brute_swing.gd`), tuning em `tuning/slime_head_throw_tuning.tres`
  (`sprite_node_name = "Slime"`, `weapon_node_name = ""`, contato 6/6/6).
  Chamada em `slime_tower.gd::_slime_pool_fire` → `_slime_pool_release`.
- O verbo continua GRUDA (gosma em todo inimigo no alcance, dano zero) — o
  que mudou foi só a arte e o momento do tiro.

## Receita (custo: 3 créditos por nível)

1. `create_character` v3, tela 36/44/52, prompt em GAMEDESIGN_torres.md §4
   (Pote C: id 47fc1e68… / N2 3098995c… / N3 73d58a98…).
2. `animate_character` v3 south: idle + "head throw attack … after the throw
   the jar body is HEADLESS". 1 crédito cada.
3. `reduce_colors` 16, idle+ataque juntos.
4. `recorta_cabeca_slime.py` no quadro em que a cabeça está erguida (N1 q5,
   N2 q4, N3 q5) → `animate_image` "tumbling, squash and stretch".
5. `tools/monta_torre_slime_base.py <red16> <cabeca> <nivel>` (N2, N3 e por
   ÚLTIMO o N1, que aponta pros três projéteis).

Pegadinhas: o N3 desenhou a cabeça estatelando na frente do pote no quadro 6
(`DROP_ATK`); a gosma que escorre no N3 é contínua, então o centro da cabeça
se mede até onde o verde AFINA, não até acabar. **Sem tapete**: a poça no pé
saiu junto com o tonel (torre é personagem, sem chão).

Skins PRONTAS (N1-N3 animadas, cabeça voando, mas sem sistema de troca ainda):
`scenes/torres/skins/slime/base/pote_b/` (cabeça PULA, contato 8/5/8) e
`.../tonel_b/` (arremessa, contato 6/6/6). Convenção em `scenes/torres/skins/README.md`.
Grades e quadros crus em `arte_ideias/slime_base_bracos/`.

## Sentido (2026-09-16, GAMEDESIGN_torres.md §9)

N1: take `attack_head_throw` do Pote C gerado também em north/west/south-west
(mesmo grupo). **left = west** (vira pra esquerda, cabeça sai no q6),
**right = south-west ESPELHADO** (contato q7 — no q6 a cabeça desenhada ainda
voa). Cores encaixadas nas 16 do red16 sul. Subpastas em
`arte_ideias/slime_base_bracos/poteC_n1/red16/left|right`.
**up** = grupo `attack_north_try2` (1º north: cabeça não saía, em
`poteC_n1/norte_cabeca_nao_sai/`; try1: cabeça AFUNDA no pote, em
`poteC_n1/norte_try1_afunda/`). Prompt que funcionou: "back view throw: both
arms reach up and grab the green slime head, raise it HIGH above the jar,
then hurl it forward away from the viewer…". Contato q7.
N2 (grupos `attack_north` / `attack_lados`): up = north (contato 5),
left = west (6), right = **west espelhado** (6) — o south-west do N2 derruba
a cabeça no chão na frente do pote. N3: up = north (8; o último quadro tinha
um resto da cabeça no topo, apagado acima da linha vazia), left = **south-west**
(8), right = south-west espelhado (8) — o west do N3 termina com a cabeça
ainda desenhada. Caixa do N3 cresceu pra 58x60 (pé no mesmo lugar).
Código: `slime_tower.gd::_slime_pool_facing` (inimigo mais perto do Tiro1);
cena sem a direção cai no "attack".
Backup antes: `../backup_torres_2026-09-16_slime_sentido/`.

Pé: `PE = 0` no script (o Ferreiro usa 16) — ajustado em campo por ele.

## ENVIAR TORRE (2026-09-17, towers__tower_march.md)

O Pote JÁ tem pés, então não houve "torre com perna": `transform` é um
pulinho de prontidão (começa e termina no `default`), `walk` vem da rotação
**east** do próprio character (9 quadros, loop; o jogo espelha o lado
esquerdo), `death` é o take "cabeça derrete" + o pote DESABANDO por código
(`tools/desaba_slime_base.py`: achata contra o chão, pé fixo, e desbota até
sumir) — o v3 se recusa a destruir o pote (2 tentativas, o pote ficava
inteiro). `walk_attack*` = ALIAS de `attack*` (mesmos quadros, mesmo contato,
mesmo Tiro1), como o Totem do Orc. 3 créditos por nível (transform, walk,
death). Subpastas `red16/{transform,walk,death}` lidas por
`monta_torre_slime_base.py`; `tools/marcha_slime_base.py` baixa e encaixa
nas 16 cores. A caixa comum cresce com o walk (N1 34→46 de largura) — pé
continua em y=0.

## BUG 2026-09-18: attack sumiu da SpriteFrames (não era falta de arte)

Usuário reportou "a slime não está fazendo a animação de attack". A arte
SEMPRE esteve pronta — `v3_attack.png`/`v3_attack_up/left/right.png` dos 3
níveis já existiam em `tilesets/torres_recorte/...` (gerados 09-17) e as
`AtlasTexture` de cada quadro (`AT_attack_*`, `AT_attack_up/left/right_*`,
`AT_transform_*`) continuavam declaradas nas 3 cenas — só o array
`animations` da `SpriteFrames` não as referenciava mais. Alguém (ou algum
script) reescreveu esse array pra trocar o walk por `v3_walk_left_fit.png`/
`v3_walk_right_fit.png` (mesmo dia, arquivos mais novos) e levou só
`walk_left`/`walk_right`/`death`/`default` — `attack`, `attack_up`,
`attack_left`, `attack_right`, `walk_attack*` e `transform` ficaram órfãos
(sub-resource existindo, mas sem ninguém apontando pra ele — o mesmo padrão
do bug de `[[project_tscn_animations_corrompidas]]`, "balanço de chaves não
detecta"). Corrigido reinserindo os 9 blocos que faltavam (attack + 3
direções + os 4 aliases walk_attack* + transform) apontando pras
AtlasTexture que já estavam lá, nas 3 cenas — nenhuma imagem foi tocada.
Script do conserto (não faz parte do pipeline, uso único):
`fix_slime_attack_anims.py` no scratchpad da sessão.

Sobre a direção do arremesso: a esquerda/direita hoje usada é a receita
ANTIGA descrita acima (N1 left=west/right=south-west espelhado; N2
left=west/right=west espelhado; N3 left=south-west/right=south-west
espelhado) — o usuário pediu 2026-09-18 pra SIMPLIFICAR pra "south-west pros
dois lados (direita espelhada)" uniforme nos 3 níveis; isso ainda não foi
refeito (precisa rebaixar de novo do PixelLab pros níveis que não usavam
south-west na esquerda). Perguntar se o resultado atual (já corrigido, mas
com a receita antiga) já serve antes de gastar crédito reprocessando.

---

# Torre_Slime_MeleeBase — nível 1 (2026-09-12)

Arte nova, do eixo TONEL (o eixo RECIPIENTE morreu, mas o usuário aprovou este
formato depois de ver em pé — ver GAMEDESIGN_torres.md seção 7).

## Por que são DOIS nós

- `tile_001` (**AnimatedSprite2D**, 8 quadros de `escorre_n1.png`) — o tonel
  com a gosma escorrendo. **COM contorno.**
- `tapete` (**Sprite2D**) — a poça de gosma no pé. **SEM contorno.**

Conferido por script: depois de `TowerOutline.apply`, só `tile_001` recebe
`material`.

## A animação ESCORRENDO (a que está em campo)

`escorre_n1.png`, **14 quadros** de 32×64, montada por `tools/monta_escorre.py`.

### A primeira versão foi descartada: era shader disfarçado

A tentativa 1 fazia o brilho andar 1px por quadro dentro do traço de gosma.
Loop matematicamente perfeito, e **errado**: o usuário bateu na hora —
*"parece um shader feito na Godot"*. E era: ciclo de paleta, a gosma não se
mexia, só trocava de cor no lugar. **Líquido precisa a FORMA mudar.**

### A receita que ficou: gerar o sprite INTEIRO e recolar o corpo

Pergunta do usuário: *"não dá pra fazer no próprio sprite que ele gerou?"* Dá,
e é melhor — o modelo vê o barril e desenha a gosma no contexto certo.

1. Manda o sprite inteiro pro `animate_image`.
2. Na montagem, **recola o `corpo.png` original por cima de cada quadro**.
3. Aproveita só os pixels da rampa de verde que ele desenhou.

O tonel fica idêntico por construção, e a gosma é desenhada de verdade. Dois
`assert` seguram isso:

- a **silhueta** é idêntica em todos os quadros (contorno de time não treme);
- um pixel de madeira só pode continuar madeira **ou** virar verde da rampa —
  se virar outra cor, o PixelLab redesenhou o tonel e o script quebra.

### TETO: ele entende "escorrer" como JATO

O `animate_image` mandou gosma pra CIMA, um espeto verde saindo do topo. A
montagem joga fora tudo acima da borda do tonel (`TETO`).

### Vai-e-volta, porque a emenda direta salta

Rodando 0→7 direto, a emenda 7→0 pula 22px. A ordem é
`0..7, 6..1` (14 quadros): emenda de **7px** — medido dentro da Godot depois do
import, e os outros 10px de diferença estão em área transparente, invisíveis.

Vale saber: o maior salto não é a emenda, é **3→4, com 36px**, no meio da
animação. O preço do vai-e-volta é a gosma voltar pra cima na metade do ciclo.

## A animação ARROTO (guardada, fora de campo)

`bolha_n1_arroto.png` + `tools/monta_bolha.py`. Foi tirada da cena porque
**briga com o projétil**: a torre arrotando e o tiro saindo disputam o mesmo
momento. A montagem dela está descrita no fim desta nota e volta com 3 nós
(`bolha` Sprite2D + `hframes`, `AnimationPlayer` em `bolha:frame`) se for usada
como animação de DISPARO em vez de idle.

`TowerOutline._apply_material` só põe o shader de contorno em `TileMapLayer` e
`AnimatedSprite2D`. O tapete é `Sprite2D` **de propósito**: assim o contorno da
cor do time contorna só o tonel, e não desenha um anel colorido em volta da
poça no chão.

**A ORDEM DOS DOIS IMPORTA** (corrigido 2026-09-12, depois de ver em campo).
Irmãos desenham na ordem da árvore, então `tapete` vem DEPOIS de `tile_001`:
a gosma fica NA FRENTE e cobre o pé do contorno.

Com o tapete atrás, o contorno fechava em volta só do tonel e cortava reto por
cima da poça — a linha da cor do time atravessava a gosma e ficava feia. Botar
a gosma por cima esconde esse pedaço da linha e o tonel parece estar dentro da
poça. A alternativa descartada era juntar tudo num `AnimatedSprite2D` só, que
resolve a linha mas engorda a silhueta.

Os dois PNG estão recortados na MESMA caixa (24×21) e ficam na mesma
`position = Vector2(0, 5)` — é isso que mantém o alinhamento. Mexer num sem
mexer no outro desencaixa.

## O tapete e a regra "SEM CHÃO"

A seção 4 do GAMEDESIGN proíbe chão embutido porque o mesmo herói joga em
Cursed/Forest/Cave. O tapete passa porque **não é terreno, é gosma do próprio
herói** — serve igual nas três arenas.

## Tamanho

Gerado direto no PixelLab em 32×48, **conteúdo 27×40** (os PNG estão recortados
em 27×40, `position = Vector2(0, -4.5)`).

Duas armadilhas, as duas já pisadas:

1. **Reduzir esfarela.** Arte de 49px reescalada pra 24px quebra a borda do
   tonel. Peça pequena se GERA pequena.
2. **Sem proporção no prompt, o PixelLab deita a peça.** A primeira geração
   pequena veio 24×21 (deitada) e o usuário reclamou na hora: *"vc dá o exemplo
   e faz outra coisa?"*. Escrever `TALLER THAN IT IS WIDE` no prompt, sempre.

**Ela ocupa 40 de 64 = 62% da caixa**, e não os ~50% que a seção 5 do
GAMEDESIGN pede pro nível 1. Foi escolha de formato: em 24×24 não cabe silhueta
de torre. Sobra menos espaço pro 2 e pro 3 crescerem.

## Tom — como MEDIR se a peça pertence ao jogo

O usuário disse "tá fora de tom do jogo ainda" e o número confirmou. Medindo
luminância média e quanto da peça é laranja/vermelho (hue < 40, sat > 0.3):

| | luz | laranja |
|---|---|---|
| torres do jogo (média de 5) | 73 | 50% |
| tonel gerado com `neutros_do_mundo(18)` | 96 | 71% |
| tonel regerado com a paleta escura | **83** | 64% |

Saturação bate (0.40 x 0.38) — o desvio é **claridade** e **excesso de salmão**.

Causa: `neutros_do_mundo()` devolve as cores mais FREQUENTES das torres do jogo,
e nelas vêm realces claros como (197,113,85) luz 135 e (170,158,133) luz 159. O
gerador se agarra neles. Receita corrigida em `paletas/torre_slime_escura.png`:
cortar neutros com luz > 90 e guardar só UM realce claro — os neutros caem de
luz média 84 pra 55.

A arte em campo hoje é a REGERADA com `paletas/torre_slime_escura.png`
(seed 7, prompt com `DARK weathered blackened wood, deep shadow, muted`). O
laranja continua em 64% porque a madeira é vermelha mesmo — mas agora é vinho
escuro, não salmão claro, e é isso que o olho lê como "pertence".

**Antes de aprovar torre nova, rodar essa medição contra as torres em campo.**

## Paleta

`paleta_torre.py slime` entrega TEAL: `paletas/slime.gpl` é a rampa da criatura,
que é teal, mas o verde das torres do Slime em campo é (83,138,60)/(140,192,82).
A paleta desta arte foi montada à mão com esses verdes + `neutros_do_mundo()`.
O `paleta_torre.py` ainda não foi corrigido.

## O que falta

- Animação "incha e arrota" (hoje é 1 quadro só; a arte antiga tinha 7).
- **Níveis 2 e 3 ainda são a arte VELHA de recipiente.** Eles não estão nesta
  cena: são `Torre_Slime_MeleeBase_Nivel2.tscn` e `_Nivel3.tscn`, cada uma com
  seu próprio `tilesets/torres_recorte/Torre_Slime_MeleeBase_Nivel{2,3}/`.


---

## A animação (2026-09-12)

`anim_n1.png` é uma folha de **8 quadros de 32×64** (256×64), lida por
`AtlasTexture` no `SpriteFrames`. Os PNG agora são do tamanho da CAIXA
(32×64), com a arte encaixada no pé — `position = Vector2(0, -16.5)` nos dois
nós, e acabou a conta de offset.

### A regra que faz a animação não quebrar

**O tonel não é gerado quadro a quadro.** Ele é o MESMO PNG copiado nos 8, e
só a bolha de gosma anima por cima. `monta_anim.py` tem um `assert` que
falha se qualquer quadro mexer num pixel opaco do tonel.

Isso veio de um erro caro: a primeira tentativa mandou o `animate_image` do
PixelLab animar a torre inteira. Ele **não é rig — redesenha tudo a cada
quadro**, e o tonel encolheu de 25×35 pra 19×25 ao longo do loop. Nenhum
prompt conserta, e `last_frame` só atenua.

### A bolha afunda sozinha

Mesmo animando só a gosma, o PixelLab ignora "o pé não se move": o pé da
bolha descia e os 4 últimos quadros sumiam atrás da madeira. `monta_anim.py`
**reancora cada quadro pelo pé** em `BOCA_Y = 30` e centraliza. Sem isso,
metade da animação é invisível.


---

# Níveis 2 e 3 (2026-09-12)

Mesmo pipeline, agora num script só: `tools/monta_nivel.py <prefixo> <corpo> <saída>`.
Ele faz os 5 passos (recolar o corpo, aproveitar só a gosma, cortar o jato acima
da borda, vai-e-volta, os dois asserts) pra qualquer nível.

| | altura | % da caixa | quadros | emenda |
|---|---|---|---|---|
| n1 | 37 | 57% | 14 | 7px |
| n2 | 46 | 71% | 14 | 29px |
| n3 | 54 | 84% | 14 | 20px |

Nos três a emenda **não é** o maior salto do ciclo (no n2 o maior é 49px, no
meio da animação). Escada de altura respeitada e nenhum encosta na borda.

## REGRA: o tapete é do HERÓI, não do nível

O usuário bateu nisso — *"nv1 tem gosma no chão, pq as outras não têm?? segue um
padrão"*. **`tapete.png` é o MESMO arquivo copiado nos três níveis**, mesma
`position = Vector2(0, -16.5)`.

Isso não é detalhe de montagem: **o PixelLab nunca devolve o tapete.** O
img2img come a poça toda vez. Se o tapete dependesse da geração, algum nível ia
sair sem. Sendo camada separada e copiada, é impossível esquecer.

## REGRA: a paleta OFERECE, não força

Os 6 primeiros n2/n3 saíram cinzas mesmo com a paleta forçada — e 100% dos
pixels eram da paleta. O problema: `paletas/torre_slime_escura.png` tem o
vermelho (134,57,57) **e** os cinzas (112,102,94), e o modelo escolheu os
cinzas. O n1 tinha escolhido vermelho.

Medindo "vermelho vivo" na madeira: n1 65%, os 6 primeiros entre 6% e 29%.

**Correção:** forçar as cores do PRÓPRIO nível anterior aprovado —
`paletas/torre_slime_n1.png` (21 cores, tiradas do `corpo.png` do n1). Sem
alternativa cinza na paleta, o vermelho voltou: n2 78%, n3 74%.

## Init pré-esticado, senão o nível não cresce

Primeira tentativa: img2img do n1 com força 110-140 devolveu os 6 **do mesmo
tamanho do n1** (o n2 até menor). O init tem o tonel ocupando os 37px de baixo
e o modelo copia esse footprint.

**Correção:** esticar o n1 pra altura alvo ANTES (46px pro n2, 54px pro n3) e
usar isso como init, com força 160.
