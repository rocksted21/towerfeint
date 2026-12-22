# HISTÓRICO — Game design TORRES (versão de 2026-09-11 a 09-15)

Substituído em 2026-09-16 por docs/GAMEDESIGN_torres.md (receita do Ferreiro do Orc). Fica aqui pelas medições e pelo porquê de cada regra.

Regras pra criar torre nova de qualquer herói. Escrito em 2026-09-11, junto
com o redesenho das 4 do Slime.

---

## 1. A lei das duas camadas

- **FORMA e FORÇA vêm do ARQUÉTIPO.** Alcance, dano e cadência.
  Ver `tower_range_shape.gd` e `tower_baseline_tuning.gd`.
- **COR, TEXTURA e VERBO vêm do HERÓI.** Nunca o raio, nunca o dano.

Quem quebra isso faz o que o Slime era antes: quatro torres iguais.

---

## 2. A silhueta É o desenho do alcance

O jogador precisa ler o alcance sem abrir menu. Duas leituras, só duas:

- **ALTURA = DISTÂNCIA.** Quanto mais longe alcança, mais alta e mais fina.
- **VÃO EMBAIXO = PONTO CEGO.** Quem é cega no pé fica em pernas, e o buraco
  aparece.

| Arquétipo | Anel | Ponto cego | Silhueta obrigatória |
|---|---|---|---|
| `melee_base` | 1-2 | nenhum | **rasteira e espalhada**, colada no chão |
| `melee_especial` | só 1 | nenhum | **atarracada com um colar/aba** marcando as 8 casas |
| `especial` | 2-3 | o pé | **média, erguida em tripé**, vão visível |
| `alcance` | 3-4 | 1 e 2 | **alta e fina em pernas**, bico apontado pra fora, vão grande |

Ordem de altura entre arquétipos, sempre: `base ≈ elite < especial < alcance`.

---

## 3. Tamanho de arte

`CELL = 32 px` (`arcane_feint_match.gd`). Footprint em `TOWER_FOOTPRINTS`
(`tower_stats.gd`) — largura varia por arquétipo, **altura é sempre 2 células**,
reservadas desde a construção pra torre crescer sem esbarrar na vizinha.

| Arquétipo | Grids (larg × alt) | Pixels |
|---|---|---|
| `melee_base` | 1 × 2 | 32 × 64 |
| `melee_especial` | 1 × 2 | 32 × 64 |
| `alcance` | 2 × 2 | 64 × 64 |
| `especial` | 3 × 2 | 96 × 64 |

**A arte NUNCA preenche o retângulo.** A caixa é espaço reservado pra torre
crescer sem esbarrar na vizinha — não é alvo a preencher. Ver a seção 5:
margem mínima de 4 px de cada lado e no topo, inclusive no nível 3.

As duas melee no **nível 1 ocupam só 1 célula** (32×32) —
`TOWER_SINGLE_CELL_AT_LEVEL_1`.

---

## 4. SEM CHÃO

Nada de disco de terra, base de pedra, sombra assada no sprite ou tufo de
grama. O mesmo herói joga em arenas de piso diferente (Cursed Land, Forest,
Cave) e um chão embutido cria um remendo quadrado visível.

Prompt no PixelLab: `no ground, no base plate, no shadow, floating on
transparent background`.

---

## 4.5. Perspectiva e direção do tiro

**A perspectiva é LOW TOP-DOWN**, igual ao resto do jogo — você vê o topo do
objeto, não o perfil chapado. No PixelLab: `view="low top-down"`. Side puro
destoa de tudo que já está em campo.

**O corpo da torre NUNCA tem direção de tiro embutida.** Torre da zona norte
atira pra baixo, da zona sul atira pra cima — o mesmo sprite serve os dois
lados. Um cano desenhado apontando pra um lado só quebra metade do tabuleiro.

Quem resolve isso já existe: `TOWER_SHOOTER_PAIRS` (`tower_stats.gd`) +
`_aim_tower_shooter` (`tower_nodes.gd`). O corpo fica parado e um filho
`AnimatedSprite2D` separado — o BICO — mira, com animações nomeadas por
direção e nível (`attack`/`idle` × `up`/`down`/`side`). O `side` é espelhado
por `flip_h`, então só se desenha um lado.

Ou seja: **recipiente = corpo parado; bico = peça separada em 3 direções.**

## 4.6. Paleta, contorno e tamanho — o que faz "pertencer ao jogo"

Três coisas mediram a diferença entre a arte nova e a que já estava em campo:

**PALETA.** Rodar `tools/palette/paleta_torre.py <heroi>` e passar o PNG em
`color_image_base64`. NÃO forçar `paletas/<heroi>.gpl` sozinho — ele é a paleta
da CRIATURA (rampa de cor + escuros), sem neutros, e pinta a madeira da cor do
herói. A receita junta a cor do herói com os marrons/cinzas das torres que já
estão no jogo.

**CONTORNO.** É do jogo, não se pinta à mão: `tower_outline.gd` aplica um shader
na cor do time. Mas ele só pega `TileMapLayer` e `AnimatedSprite2D` — torre
montada com `Sprite2D` NÃO recebe contorno nenhum e fica parecendo colada. Usar
`AnimatedSprite2D` sempre, mesmo com um quadro só.

**CORES.** As torres do jogo têm 9-23 cores. Rampa suave de 40+ tons entrega na
hora que a arte veio de fora. Achatar pra ~12.

E um vício do PixelLab: **ele sempre entrega menor que o quadro pedido.** Pedir
com folga e escrever a proporção na descrição.

## 5. Os três níveis

O nível **não inverte a ordem de altura** da tabela 2 — os quatro crescem
juntos, a ordem entre eles se mantém.

| Nível | Ocupação da altura | O que muda |
|---|---|---|
| 1 | ~50% | o objeto cru, pouco conteúdo, simples |
| 2 | ~65% | **remendado e cheio** — aros, cordas, ferro; transbordando |
| 3 | ~80% | **estourando** — rachado do próprio conteúdo, vazando por todo lado, + uma peça acoplada |

A história é sempre a mesma: *o objeto não dá mais conta do que carrega*.

### NUNCA 100%

**Nem o nível 3 encosta na borda.** A caixa reservada é espaço de segurança, não
alvo a preencher — arte colada na borda encosta na torre vizinha e suja o campo.

- Margem mínima: **4 px vazios de cada lado e no topo**.
- O pé fica **embaixo**, a folga sobra **em cima**.
- Referência boa em jogo: o Caldeirão nível 3 do Infernal (3×2 = 96×64) — sobra
  margem nos dois lados e no topo, e ainda assim lê como torre grande.

Isso vale pros três níveis, mas é no 3 que o erro acontece.

---

## 6. Como gerar sem torrar crédito

1. Gerar só o **nível 1** das quatro (4 gerações). Aprovar silhueta e cor.
2. Nível 2 e 3 saem por **img2img** a partir do nível 1 aprovado
   (`init_image_url` + `init_image_strength` ~150). Mantém estilo e paleta,
   e acerta de primeira muito mais vezes que prompt do zero.
3. Gerar em 64×64 e recortar/reescalar pro tamanho da tabela 3.

---

## 7. O eixo "RECIPIENTE" foi DESCARTADO (2026-09-12)

A primeira tentativa desenhou as 4 do Slime como recipientes: balde, caldeirão,
garrafão, canhão. **Não use isso como ponto de partida.**

Ele matou no fim do dia, depois de ver em campo: *"a ideia base que tá ruim —
um balde é um balde. A gente tem que pensar em ideias de TORRES. O jogo é de
torre."*

O que aconteceu de verdade em campo: a torre **camuflou** entre as pedras e os
cogumelos da arena. Recipiente tem silhueta de adorno, e nenhum ajuste de cor,
sombra, contorno ou tamanho conserta isso — todos foram tentados e medidos.

**A peça tem que ler como CONSTRUÇÃO.** As seções 1 a 6 acima continuam
valendo — elas falam de alcance, tamanho, paleta e perspectiva, não de tema.
O que morreu foi só o tema.

---

## 8. TORRE É VERTICAL (2026-09-12)

**A tabela da seção 2 manda `melee_base` ser "rasteira e espalhada". Isso está
ERRADO e foi o que deixou tudo quadrado.** O usuário abriu conversa nova por
causa disso: *"era pra fazer em formato de torre mesmo"*.

Quando a peça é gerada **em pé** (32 de largura × 64 de altura), ela aprova na
hora. A regra de PONTO CEGO da seção 2 continua valendo — o que cai é só o
"rasteira e espalhada". Toda torre, de qualquer arquétipo, nasce vertical.

## 9. As três armadilhas do PixelLab

### 9.1. Sem proporção no prompt, ele deita a peça

Pedir "tiny wooden tub" devolveu 24×21, deitado. Escrever **`clearly TALLER
THAN IT IS WIDE, standing upright like a tower, not squat, not wide`** no
texto, sempre. O `width`/`height` do quadro não basta.

### 9.2. Reduzir arte ESFARELA. Peça pequena se GERA pequena

Arte de 49px reescalada pra 24px quebra a borda (foi medido, lado a lado). Se o
alvo é pequeno, gerar num quadro pequeno (32×32 é o mínimo de área do PixelLab)
em vez de gerar grande e encolher. Isso CONTRADIZ a seção 6 item 3.

### 9.3. `animate_image` NÃO é rig — ele redesenha

Mandar animar a torre inteira fez o tonel **encolher de 25×35 pra 19×25** ao
longo do loop, e o último quadro não volta pro primeiro. Nenhum prompt conserta
e `last_frame` só atenua.

**A receita que funciona:** o corpo da torre é UM PNG copiado em todos os
quadros (cópia, não geração) e só o efeito — a gosma, a chama, o que for —
anima por cima. Deixar um `assert` no script de montagem que falha se algum
quadro mexer num pixel opaco do corpo.

E mesmo animando só o efeito, ele **ignora "o pé não se move"**: a bolha
afundava e metade dos quadros sumia atrás da madeira. Reancorar cada quadro
pelo pé na montagem.

## 10. TOM — como medir se a peça pertence, antes de aprovar

"Tá fora de tom do jogo" virou número. Medir luminância média e a fração de
pixels laranja/vermelho (hue < 40, sat > 0.3) da peça nova contra as torres
que já estão em campo:

| | luz | laranja |
|---|---|---|
| torres do jogo (média de 5) | 73 | 50% |
| primeiro tonel do Slime | 96 | 71% |

Saturação batia (0.40 × 0.38) — o desvio era **claridade** e **excesso de
salmão**, e o olho lê isso como "não pertence".

**Causa:** `neutros_do_mundo()` (em `tools/palette/paleta_torre.py`) devolve as
cores mais FREQUENTES das torres do jogo, e junto vêm realces claros como
(197,113,85) luz 135 e (170,158,133) luz 159. O gerador se agarra neles.

**Correção:** cortar neutros com luz > 90 e guardar só UM realce claro. Os
neutros caem de luz média 84 pra 55.

## 11. BUG ABERTO: `paleta_torre.py` lê o verde errado do Slime

`paletas/slime.gpl` é a rampa da CRIATURA e ela é **teal**. O verde das torres
do Slime que estão em campo é (83,138,60)/(140,192,82). Rodar o script como
está entrega arte ciano. Hoje a paleta do Slime é montada à mão com esses
verdes + `neutros_do_mundo()` filtrado. **O script ainda não foi corrigido.**

## 12. O tapete de gosma — a exceção da regra "SEM CHÃO"

A seção 4 proíbe chão embutido. **Poça de gosma no pé da torre passa**, porque
não é terreno: é do próprio herói, e serve igual em Cursed, Forest e Cave.

Montagem que funciona (ver `docs/notas/torres__slime_base_n1.md`): o tapete é
um `Sprite2D` separado desenhado **DEPOIS** do corpo. Duas razões:

1. `TowerOutline._apply_material` só pega `TileMapLayer` e `AnimatedSprite2D`,
   então o `Sprite2D` não ganha contorno — e o time não vira um anel colorido
   em volta da poça.
2. Desenhado na FRENTE, ele cobre o pé do contorno do corpo. Com o tapete
   ATRÁS, a linha da cor do time corta reto por cima da gosma e fica feia (foi
   visto em campo).

## 13. Os PNG têm o tamanho da CAIXA, não da arte

Salvar o PNG recortado colado nos pixels obriga a calcular `position` peça por
peça. Salvar **32×64** (o tamanho reservado) com a arte encaixada no pé e
transparente em cima: todos os níveis usam a MESMA `position`, e o número do
arquivo bate com a caixa. A margem da seção 5 continua valendo — é a arte
dentro da caixa que não encosta na borda.

## 14. RECEITA ANTIGA — `create_image_pro` (2026-09-13) — SUPERADA, ver seção 15

**Não siga esta seção pra peça nova.** Ela custa 20-25 gerações por leva e foi
substituída em 2026-09-14 pela seção 15, que custa 1-2. Fica aqui porque as
medições dela continuam valendo (14.1 forma, 14.3 níveis, 14.5.2 ataque,
14.6 root das cenas) e porque o histórico explica por que a 15 é o caminho.

### 14.0. A RECEITA DE GERAR — vale pra torre de qualquer herói (2026-09-13)

Escrita depois da primeira torre feita inteira por este caminho. Seguir na
ordem; cada passo existe porque pular ele custou rodada.

### 14.1. Decidir o ATAQUE antes de desenhar

A silhueta sai do que a torre FAZ, nunca de um tema. Antes de gerar qualquer
coisa, ler o arquétipo em `tower_range_shape_tuning.tres` e
`tower_baseline_tuning.tres` e responder três perguntas:

- **até onde ela pega** (anel de entrada e de saída) e **onde é cega**;
- **quantos alvos** por golpe, e se ela escolhe alvo ou acerta todo mundo;
- **o que o golpe deixa** na tropa (status, lentidão, dano ao longo do tempo).

Isso manda na forma. Duas armadilhas já pisadas:

- **cano/bico apontando** só serve se a torre mirar UM alvo — a mesma cena é
  usada pela zona norte e pela sul, e cano de um lado só quebra metade do
  tabuleiro (ver seção 4.5);
- **anel/colar circular** desenha 360°, mas o alcance de verdade é frente e
  trás; os lados costumam não ter tropa. Anel circular mente sobre o alcance.

### 14.2. Gerar com `create_image_pro` + imagem de ESTILO

`create_image_pixflux` **não tem entrada de estilo** — só `init_image`, que
copia a FORMA (justamente o que não se quer entre dois arquétipos) e prompt,
que não segura o material. Peça gerada assim sai fora de tom, e isso é medível
(seção 10).

**Usar `create_image_pro` com `style_image_url` apontando pra uma peça JÁ
APROVADA do mesmo herói, mais `style_copy`.** A cor, a textura e o material vêm
de graça, sem descrever cor nenhuma, e a silhueta fica livre pra ser do
arquétipo.

Uma chamada devolve **16 candidatos** ao custo de ~20 gerações. Montar a folha
de contato e escolher sai mais barato que regerar de um em um.

### 14.2.1. DETALHE DE MENOS — o padrão é o CraftPix, não a torre anterior

Comparando as duas torres do Slime com as peças do pack (canhão, túmulo, caixão,
cultista) lado a lado, o erro não é cor nem forma: é **densidade de detalhe**.
As nossas saíram cheias de risco fino de 1px tentando desenhar tábua, entalhe e
junta; as do pack são **chapadas**, com detalhe só onde conta.

As quatro regras do pack, que valem pra toda peça nova:

- **superfície chapada**: 2 ou 3 tons por material, e ponto. Uma faixa clara em
  cima, o meio, uma faixa escura embaixo. **Sem degradê e sem dithering.**
- **traço de largura ÚNICA**: todo risco interno tem a mesma espessura do
  contorno. Não existe um risco fino e outro grosso na mesma peça.
- **contorno uniforme** de 1px escuro em volta da silhueta inteira, fechado.
- **detalhe é orçamento**: 3 ou 4 marcas na peça toda (uma junta, um prego, uma
  fresta). Risco que só existe pra "encher" some na tela do celular e vira
  sujeira.

Consequência direta na geração: **a `style_image` tem que vir do pack**, não de
uma torre nossa anterior. `style_copy` copia fielmente — e copiar uma peça já
detalhada demais propaga o defeito de nível em nível.

**Qual peça do pack:** a que tiver o MATERIAL e o PORTE mais parecidos com a
torre que se quer (madeira com madeira, pedra com pedra, peça alta com peça
alta). Canhão e túmulo foram só o exemplo que mostrou a diferença — não são a
referência oficial, e repetir sempre a mesma peça de estilo puxa a forma dela
junto. A FORMA continua vindo do arquétipo (seção 14.1) pelo prompt; do estilo
vem só o acabamento. A cor entra depois, pelo remapeamento da seção 14.4.

No prompt, descrever a peça em nível de FORMA e pedir o acabamento explicitamente
(chapado, poucos tons, sem degradê, contorno uniforme) — e escolher na folha de
contato o candidato mais **simples**, não o mais bonito. O candidato bonito de
perto é o que some no celular.

### 14.3. A TELA define o tamanho — ela cresce junto com o nível

O `pro` PREENCHE o quadro pedido. Gerar os três níveis na MESMA tela devolve os
três com a mesma altura, e o nível some. A tela tem que crescer de um nível pro
outro, e a descrição tem que mudar a **ESTRUTURA**, não a quantidade de efeito:

| nível | o que muda na descrição |
|---|---|
| 1 | a peça crua, simples |
| 2 | uma peça ACOPLADA nova (plataforma, bica, aba) |
| 3 | a estrutura em volta (andaime, escora) + a peça cedendo |

Alturas e margens continuam as da seção 5 — nem o nível 3 encosta na borda.

**E o que manda é a RAZÃO da tela, não o tamanho dela.** Crescer os dois lados
juntos devolve a mesma peça maior: o modelo mantém a proporção do objeto. Pra
peça ficar mais ALTA, a tela tem que ficar mais ESTREITA. (Medido: uma tela
62×56 devolveu os 16 candidatos na mesma altura do nível anterior; 54×58
devolveu de 49 a 58px.)

### 14.4. Paleta se acerta em Python, não gastando geração

Depois de escolher o candidato, **snapar as cores localmente** contra a paleta
da peça aprovada. É determinístico, é de graça, e é obrigatório quando o script
de montagem depende das cores EXATAS de uma rampa. Não gastar geração com
redução de cor.

### 14.5. Animar recolando o corpo

`animate_image` no sprite inteiro (1 geração por nível) e, na montagem, **recolar
o corpo original por cima de cada quadro**, aproveitando só os pixels da rampa
do efeito. O modelo **não é rig** — ele redesenha, e sem isso a peça encolhe ao
longo do loop (seção 9.3). Deixar os dois `assert`: silhueta idêntica em todos
os quadros, e pixel do corpo só pode virar cor da rampa.

### 14.5.1. Parte MÓVEL rígida não se gera — se desenha

A regra acima assume que só o EFEITO anima. Se a peça tem parte móvel de
verdade (um braço, uma tampa, um bico), o `animate_image` **não serve**: mandar
o sprite inteiro e congelar só a faixa parada faz o modelo **apagar a peça
móvel** no meio do ciclo. Foi medido duas vezes, com prompts diferentes.

Peça rígida se anima por **código**: a haste vira uma linha desenhada do pivô
até a ponta, a ponta é um recorte da própria arte aprovada transladado pelo
arco, e o resto do corpo é copiado intacto. Girar o bitmap inteiro também
descola a peça do corpo no fim do arco — a linha desenhada é o que garante que
ela fique presa.

### 14.5.2. Animação de ATAQUE toca no disparo, não em loop

Golpe que acontece de vez em quando não pode ser o loop de idle: a cadência do
tiro vem do código e a folha roda solta, então os dois nunca batem. São **duas
animações no mesmo `SpriteFrames`** — `default` em loop e `attack` **sem
loop** — e o módulo da torre toca `attack` no disparo, voltando pro `default`
no `animation_finished`.

Dois detalhes que custam rodada:

- `play()` com a animação já tocando **continua de onde estava** — sempre
  `sprite.frame = 0` depois, senão a segunda pancada da rajada pula a
  preparação;
- o motor já tem um caminho pronto pra isso (`TOWER_SHOOTER_PAIRS` +
  `_play_tower_shooter_attack`), mas ele casa marcador e corpo **por nome de
  nó, globalmente** — registrar um nome genérico ali pega junto toda torre que
  tenha um nó com esse nome. Pra torre de sprite único, um gancho local no
  módulo dela é mais seguro.

### 14.6. As cenas de nível 2 e 3 têm root DIFERENTE da cena base

`TowerLevelArt.ensure_level` instancia a subcena e **renomeia o root pra
`Nivel<N>`**, pendurando em `torre1`. E o marcador de origem de tiro é procurado
como filho DIRETO de `torre1/Nivel<N>`.

Então em `_Nivel2.tscn` / `_Nivel3.tscn` o **root é o próprio nó de nível**
(`[node name="Nivel2" type="Node2D"]`), com a arte e o marcador como filhos
diretos. Cena de nível que embrulha tudo num `torre1/Nivel2` de novo esconde o
marcador, e o tiro passa a nascer no centro da célula.

### 14.7. Conferir rodando, headless

Antes de entregar, um script que prove três coisas: a cena instancia, a
contagem de quadros e o tamanho batem, e depois de `TowerOutline.apply` só o
corpo tem `material`.


---

## 15. A RECEITA DE GERAR (2026-09-14) — `create_character` v3

### 15.0. O JOGO É 32px — REGRA DE RESOLUÇÃO (ordem dele, 2026-09-14)

**1 grid = 32px, e 1 pixel da arte = 1 pixel do jogo.** A arte entra na cena
SEM escala — nunca ampliar (pixel grosso destoa) e nunca reduzir (esfarela, 9.2).

O `size` do `create_character` é só a TELA: escolher a tela pra que a arte, em
1:1, ocupe o espaço da torre com folga (seção 5). Referência aprovada:
`Torre Slime Base v2` (tela 48, arte 46×37) — resolução certa.

Errado já feito em 2026-09-14: gerar em tela 32 e ampliar 2x. Não repetir.

**CORES: ~12, reduzidas DENTRO do PixelLab** (`reduce_colors`, idle + attack
na MESMA chamada pra dividirem a paleta). Ordem dele, 2026-09-14 — isto
SUBSTITUI a 14.4 ("quantizar em Python"). Nada de remendo local.

Torre larga (alcance 64×64, especial 96×64) precisa de algo que ocupe a
largura (braços, abas — ver 15.8 item 6).

**TORRE SE FAZ SÓ NO CHARACTER. NUNCA OBJECT.** Nenhuma chamada `*_object*`
(`create_1_direction_object`, `create_object_state`, `animate_object`) pra
torre — ordem dele, 2026-09-15. **OBJECT GASTA 20+ GERAÇÕES E SÓ FAZ LIXO**
(2026-09-15: pacote de 16 candidatos, 20 gerações jogadas fora; state de
objeto ~40 cada). Character v3 custa 2.

- ideia nova = `create_character` v3, só prompt, uma chamada por ideia;
- **níveis 2 e 3** = `create_character_state` da peça aprovada, com
  `override_width/height` pra crescer;
- depois `reduce_colors` com os quadros DOS TRÊS níveis numa chamada só e
  `tools/monta_torre_v3.py <tipo> <idle> <attack> <nivel>`.

Escrita depois de refazer as 4 torres do nível 1 do Slime duas vezes: uma pelo
`create_image_pro` (seção 14), que custou **~450 gerações**, e outra por este
caminho, que custou **13**. Ele foi quem apontou; eu afirmei "custa o mesmo"
sem checar e estava errado. As duas ficaram na tela lado a lado e a deste
caminho ganhou de longe — palavras dele: *"ficou melhor do que tudo q vc fez"*.

### 15.1. O preço, que é o que decide

| chamada | o que devolve | custo |
|---|---|---|
| `create_character` **standard** | humanoide, 4-8 direções | **1** |
| `create_character` **v3** | humanoide, 8 direções, melhor qualidade | **2** (a 48-64px) |
| `animate_character` **v3** | animação custom | **~1 por direção** |
| `create_1_direction_object` | objeto, 16 candidatos, 1 direção | 20-40 |
| `create_8_direction_object` | objeto, 8 direções | 20-40 |
| `create_image_pro` (seção 14) | 16 candidatos, 1 direção | 20-25 |

**Uma torre inteira: 2 (peça) + 1 (idle) + 1 (attack) = 4 gerações.**

O caminho de OBJETO custa o mesmo que o `pro` — não existe torre-objeto barata.
O barato é o de humanoide, com a ressalva da 15.3.

### 15.2. Gerar DO ZERO, por prompt — nunca com arte nossa de referência

`create_character` aceita `reference_image_base64` (modo v3 rotaciona o nosso
sprite nas 8 direções). **Não use pra torre.** Mandei as 4 peças já aprovadas
e ele herdou os defeitos delas — o resultado veio pior que o original. Gerando
do zero, só com a descrição, saiu melhor que tudo que o `pro` tinha feito.

A FORMA continua vindo do arquétipo (seção 2 e 14.1): altura = alcance, vão
embaixo = ponto cego, e o que a torre FAZ manda na silhueta. O que muda é só
por onde ela nasce.

### 15.3. É gerador de HUMANOIDE — diga que não é criatura

`body_type: humanoid` é o padrão e ele puxa pra criatura sozinho: o esqueleto
da torre de alcance ganhou **braços e pose de andar**, e o tonel da base ganhou
**bracinhos e perninhas**. Escrever explícito, e em caixa alta no que importa:

```
a defensive structure standing still on the ground, not a creature.
it is furniture, a container, a static prop.
NO arms, NO legs, NO hands, NO face, NO eyes.
```

Exceção: a **especial do Slime é a Rainha**, que é personagem de verdade — ali
o viés joga a favor e o prompt pede a criatura fofa.

### 15.4. As 8 direções vêm de graça — e resolvem a torre do norte

O v3 sempre devolve 8 direções pelo preço da peça. Torre só precisa da `south`,
mas as outras 7 resolvem sem custo um problema antigo da seção 4.5: **a torre da
zona norte e a da sul serem o mesmo sprite chapado**. O escorrido acompanha o
lado certo em cada direção.

### 15.5. `animate_character` v3 cresce a tela sozinho

O problema que mais custou na seção 14 (14.3.1: o quadro justo cortando a peça,
e o esguicho sem espaço pra existir) **não existe aqui**: pedindo o jato de
gosma numa peça de 64×64, ele devolveu os quadros em **84×84**, esticando a
tela por conta própria pra o jato caber.

Continua valendo a 14.5.2: são duas animações, `default` em loop e `attack` sem
loop, e o módulo toca `attack` no disparo — hoje por `SlimeTower._play_tower_attack`,
que vale pras quatro (ver `docs/notas/towers__slime_tower.md#play-tower-attack`).

### 15.6. O corpo MUDA entre os quadros — o preço de largar a recolagem

O `monta_anim.py` recolava o corpo aprovado por cima de todo quadro, o que
garantia silhueta idêntica (senão o contorno de time treme). O `animate_character`
redesenha, então pernas e aros se mexem um pouco de quadro a quadro. Medir antes
de assumir que é aceitável; se tremer, a recolagem ainda serve.

### 15.7. O chão de gosma FICA (decisão dele, 2026-09-14)

As peças do v3 nascem com uma poça de gosma embaixo. Isso passa na regra "SEM
CHÃO" (seção 4), porque poça de gosma é do HERÓI e não do terreno — serve igual
em Cursed, Forest e Cave. **Mas** `TowerOutline` pega `AnimatedSprite2D`: com a
poça dentro do corpo, o anel da cor do time contorna a poça junto, que é
exatamente o que o nó `tapete` (Sprite2D, sem contorno) existia pra evitar.
Separar a poça numa camada na montagem.

### 15.8. ERROS DE 2026-09-14 — ler antes de gerar a próxima torre

O dia custou ~520 gerações e terminou com as 4 peças fora de escala em campo.
Os cinco erros, na ordem em que doeram:

**1. Não conferi o preço da ferramenta antes de gastar.** Usei
`create_image_pro` (20-25 por leva, 18 levas, ~450 gerações) quando
`create_character` v3 custa 1-2. Ele apontou o caminho barato, eu respondi
"custa o mesmo" sem ir ler, e só fui checar quando ele mandou o print do site.
**Regra: antes da primeira geração de uma peça, listar as chamadas possíveis e
o custo de cada uma.** Os 16 candidatos do `pro` não são o caro — o caro é
quantas vezes se gera antes da forma estar decidida.

**2. Sobrescrevi as 4 cenas `.tscn` sem cópia.** As do Slime não estavam no
git; as originais da elite e da especial se perderam e tiveram que ser
reconstruídas de memória. **Regra: `cp` do `.tscn` antes de reescrever,
sempre — este projeto tem arquivo fora do git.**

**3. NÃO COMPAREI A ESCALA COM O QUE JÁ ESTÁ EM CAMPO.** O erro final e o pior.
Preservei o PÉ das peças novas e deixei o quadro crescer, então a base foi de
24×34 pra 43×51 — ~45% maior que as torres dos outros heróis, e em campo o
Slime ficou gigante ao lado do Infernal. **Regra: antes de escrever qualquer
arte nova numa cena, medir a altura dela contra a arte de outro herói que já
está no jogo, e mostrar as duas lado a lado.** Preservar o pé não é preservar
o tamanho.

**4. Mandei a nossa arte como `reference_image` pro v3.** Ele herdou os
defeitos dela e saiu pior que gerar do zero (ver 15.2).

**6. Gerei a alcance fina num quadro de 2 grids de largura.** Cabia, mas sobrava
um vazio dos lados. **Regra: torre mais LARGA que 1 grid (alcance 2×2, especial
3×2) precisa de algo que OCUPE a largura** — braços, abas, peças acopladas. Ele
escolheu o tonel com braços (`Torre Slime Base v2`, 46×37) como alcance, porque
os braços preenchem os dois lados (2026-09-14).

**7. Rejeitei geração sem mostrar.** Toda peça gerada vai pra tela dele antes
de ser descartada — a base com braços, que eu ia jogar fora, ele gostou.

**5. Declarei "resolvido" sem olhar o resultado.** Na Rainha, o conserto do
fantasma (recortar tudo fora da silhueta) matou o squash e ficou pior que o
defeito. **Regra: "resolvido" só depois de ver a peça, não depois de o número
fechar.**
