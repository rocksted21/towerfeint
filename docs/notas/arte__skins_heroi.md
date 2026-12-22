# Skins de HERÓI — receita (2026-09-19)

Como nasce uma skin de herói, do PixelLab até o cartão da janela SKINS.
Primeira feita: **Gorlas / CHEFE DE GUERRA**.

## Por que Create State e não Flash

`edit_image_pro_flash` edita **uma imagem por chamada** e não enxerga as
outras: cada uma das 8 direções sairia com tom e detalhe um pouco
diferentes, e a skin "pisca" quando o herói vira. Flash é ferramenta de peça
avulsa (torre, projétil).

`create_character_state` aplica a mesma alteração nas 8 rotações de uma vez,
segurando identidade e proporção — é o que serve pra skin. Custa 20-40
gerações. As animações são re-geradas por cima (v3, ~1 geração por direção).

## Os personagens na conta do PixelLab

Os 4 heróis continuam lá, com 8 direções e as animações originais:

| herói | id |
| --- | --- |
| ZARAK (infernal) | `6b432493-4f7c-4b89-bf21-79e36dbae7ef` |
| GORLAS (orc) | `0ffa71b3-bc86-4183-9676-f18d9c5005bc` |
| Velara (vampire) | `4168862b-2180-4507-aad5-88b0212feb25` |
| LUMALI (slime) | `92c4012b-2df1-4a42-8de4-bbf4edcacb76` |

## Receita

1. **`create_character_state`** no herói base. `use_color_palette_from_reference`
   fica **false** (a skin traz cores novas). Se a alteração cresce pra fora do
   corpo (crânio na cabeça, asa, chifre), dar teto com `override_width/height`
   — o Gorlas base enche os 48x48 inteiros e o crânio seria decepado; foi a 56.
2. **Conferir a escala antes de animar**: a LARGURA do corpo tem que bater com
   a do base. Gorlas 45px de largura em 48; a skin saiu 44px em 56 — mesmo
   corpo, os 6px extras foram só pro crânio. É isso que se quer.
3. **Re-animar as 6** repetindo a descrição e a contagem de quadros das
   originais, pra a skin cair quadro a quadro em cima da base (o
   `impact_frames`, que marca o quadro do golpe, continua valendo):

   **A contagem é POR HERÓI** — copiar do `HERO_AVATAR_ART`, não do vizinho:

   | | idle | walk | attack | death | victory | stun |
   | --- | --- | --- | --- | --- | --- | --- |
   | orc | 8 | 8 | 9 | 9 | 9 | 9 |
   | infernal | 8 | 8 | 9 | 9 | **8** | 9 |
   | vampire | 8 | **11** | 9 | 9 | 9 | 9 |
   | slime | 8 | 8 | 9 | (= attack) | 9 | — |

   O slime **não tem stun** e a morte dele aponta pro PNG de attack; a skin
   espelha isso, não inventa animação que a base não tem.
   Direções: idle/walk/attack em south+north+west; death/victory/stun só south.

   Em `v3`, `frame_count` é o que se GERA: 8 com `keep_first_frame=false` dá 8
   quadros; 8 com `true` dá 9 (o quadro de referência entra como o 0).
   Nomear a animação `idle`/`walk`/`attack`/`death`/`victory`/`stun` — o
   conversor classifica pelo nome (`_ANIM_RULES` em `gif_sheet_builder.py`).
4. **A conta tem 10 vagas de fila.** 6 animações × direções passa disso; mandar
   em duas levas.
5. **Baixar o export** (`https://api.pixellab.ai/mcp/characters/<id>/download`).
   Ele devolve JSON com "ainda gerando" enquanto não fecha, e o zip depois.
6. **Empacotar** — o export traz TODOS os estados do personagem: `states[0]` é
   o herói base e cada skin é um estado depois dele. Uma tentativa descartada
   continua ocupando índice (no Zarak a skin boa é a `states[2]`, a 1 é a
   primeira tentativa, que fica vazia por não ter animação). Conferir com
   `json.load(...)['states']` antes de escolher o `--state`:

   ```
   python3 tools/pixellab_seq_to_hero_sheet.py <export>/metadata.json \
       --state 1 --frame-size 68 \
       --out scenes/herois/Orc/skins/chefe_de_guerra --prefix orc
   ```

   `--frame-size` é o do herói no `HERO_AVATAR_ART` (68 no orc), NÃO o tamanho
   nativo do PixelLab. O aviso "menor que o frame nativo (80px)" é ruído: os
   80x80 da animação são canvas com borda transparente, o conteúdo cabe.
   Conferir depois que o pé cai no mesmo y do sheet base.
7. **Catálogo**: mais um item em `HeroSkinCatalog.HERO_SKINS[<herói>]`, com
   `art` no formato do `HERO_AVATAR_ART`. A janela já lê daí sozinha.
   `label` é curto — o cartão corta com reticência e ainda divide espaço com o
   selo EQUIPADA, então "CHEFE", não "CHEFE DE GUERRA".

## Animação PRÓPRIA da skin vale mais que cópia da base (2026-09-20)

A primeira leva copiou a descrição das animações originais pra a skin cair
quadro a quadro em cima da base. Funciona, mas sai morno — e pra `victory` e
`stun`, que não têm quadro de contato pra respeitar, o usuário preferiu
**coreografia nova, escrita pra aquela skin**:

| skin | vitória |
| --- | --- |
| CHEFE | finca o machado no chão e bate no peito rugindo |
| GELO | crava o cajado e abre os braços num estouro de gelo |
| CONDESSA | reverência: abre a saia, curva fundo e brinda com a taça |
| MEL | achata e salta girando, mel voando, a abelha girando DENTRO |

Custa o mesmo (1 geração por direção em v3) e a skin ganha personalidade.
Só `attack` continua amarrada à descrição original, por causa do
`impact_frames`.

O que o modelo erra sozinho, e por isso vai escrito no prompt:
- **exagera pouco.** "Big exaggerated movement", "sweeps it out WIDE",
  "launches straight up high" — sem isso ele faz um aceno e devolve à pose.
- **deixa a peça-assinatura escapar.** A abelha do MEL saiu voando pra fora
  da cabeça na primeira tentativa; teve que ir "STAYS TRAPPED INSIDE ... it
  never leaves the body".

## O que ainda falta

A **partida** não lê a skin equipada: `HeroAvatarArt.sheet()` é chamado sem
saber o time, então a skin só aparece na janela SKINS. Ver o cabeçalho de
`scripts/data/hero_skin_catalog.gd`.

## Segunda leva: as 8 restantes (2026-09-20)

CINZAS + OBSIDIANA (Zarak), FERREIRO + PÂNTANO (Gorlas), MORCEGO + CAÇADORA
(Velara), LAVA + CRISTAL (Lumali). As skins também trocam a ARMA: o Ferreiro
larga o machado e pega um martelo de forja, a Caçadora troca a adaga por uma
besta. O que a leva ensinou:

### Monocromático é reprovado na hora

Três skins voltaram pra refazer por isso: CINZAS ("apagado" virou cinza em
cima de cinza), FERREIRO (marrom em cima de marrom) e CAÇADORA (preta, e **a
besta sumia dentro do sobretudo**). O prompt de skin tem que trazer **3-4
cores brigando** e dizer que a arma é de cor diferente da roupa — "cinza com
brasa LARANJA nas fendas e filete AZUL-GELO", "avental marrom mas cabelo
LARANJA e túnica AZUL". E PÂNTANO só passou quando ganhou **detalhe** junto:
caveiras, cogumelo roxo, lanterna ciano, cobra no braço.

### A contagem de quadros é a do HERÓI BASE

`troop_visuals.gd` lê `HERO_AVATAR_ART[tipo]["frames"]`, e `hero_stun.gd` lê
`game.HERO_AVATAR_ART` — os dois pegam do **base**, nunca da skin. Folha de
skin com menos quadros = a partida pede um quadro que não existe e desenha
vazio (a CHEFE já tinha esse furo: vitória 8 contra 9 do base). Então:

- pose que TERMINA parada (vitória, morte, atordoado): repetir o último
  quadro com `tools/pad_hero_sheet.py <folha> <n>`;
- animação em LAÇO (andar): gerar de verdade. O andar da Velara é de 11
  quadros, então as skins dela saem com `frame_count=10 keep_first_frame=true`.

O `frames` do catálogo é só pra janela SKINS (`hero_sprite_preview.gd`) — mas
deixar igual ao base evita confundir quem ler depois.

### A escala se mede ANTES de animar

`_character_frame_size` (em `render_primitives.gd`) fatia o herói num
**frame_size fixo por herói do `MatchConfig`** — 68 orc/infernal, 64 vampira,
56 slime — e ignora o tamanho da skin. A primeira MORCEGO saiu com **80px de
asa aberta contra 44 da Velara**: dobro do herói e com as pontas decepadas no
recorte. Refeita com "asa meio dobrada, colada no corpo, mesmo tamanho da
original" ela caiu pra 38px. Conferir com o bbox do PNG do estado antes de
gastar animação.

### O golpe precisa do arco escrito quadro a quadro

O ataque dos 4 heróis termina com um **arco grande** (risco branco/laranja,
X vermelho, anel branco) nos últimos quadros. Pedir "a big slash arc" não
basta — sai um risquinho. O que funciona é escrever o roteiro:

> Frames 1-5: winds up... Frames 6-9: ... a HUGE crescent slash effect sweeps
> across the frame — ... **as wide as the whole frame, bigger than the
> character himself**, drawn in front of the body ... the strike CONNECTS at
> the very end

O impacto é no quadro 7 dos 9 nos quatro heróis (`impact_frames.gd`).

### O índice do estado no export MUDA

`--state N` é a ordem do `metadata.json`, e ela se reordena quando um estado
é apagado e recriado (a CAÇADORA era 2, virou 3 quando a MORCEGO foi refeita).
Conferir a lista de `folder` a cada export, nunca reaproveitar o número.
