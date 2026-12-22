# Notas de `scripts/data/hero_avatar_art.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_avatar_art.gd — oitavo pedaço tirado do arcane_feint_match.gd
(2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
Só DADO puro aqui — quais heróis usam a arte espelhada do Espadachim, e
a tabela de avatar (textura + contagem de frame) dos 4 heróis novos do
Rascunho A. Nenhuma lógica de desenho mora aqui, isso continua todo em
arcane_feint_match.gd (_character_texture, _animation_frame_count,
_character_frame_size, _should_flip_side_sprite). O arquivo grande
referencia isto com o MESMO nome de sempre.
```

<a id="swordsman-art-types"></a>
## `SWORDSMAN_ART_TYPES`

```
A arte lateral do Espadachim (usada no fallback "swordsman" e nas 3
tropas do Reino Humano — swordsman_1_3/4_6/7_9 — e no avatar
"reino_humano") usa a linha 1 para o lado esquerdo e a linha 3 para norte.
Esta lista seleciona as linhas do pack, não uma direção de espelhamento
inversa. Como nos demais packs, azul espelha o lado esquerdo para avançar
à direita; vermelho mantém a orientação original em walk/attack/death.
```

<a id="hero-avatar-art"></a>
## `HERO_AVATAR_ART`

```
POSE DE VITÓRIA (2026-09-04): "victory" é uma animação de UMA direção só
(sul) — ela toca de frente pro jogador na tela de fim de partida (ver
scripts/ui/victory_hero_stage.gd) e em lugar nenhum do tabuleiro, então norte e
lado ficam vazios no sheet de propósito. Quem não tem a pose simplesmente
não traz a chave "victory" e a tela cai no "idle" (ver VictoryHeroStage).

POSE DE ATORDOADO (2026-09-07): "stun" é a pose de quem mordeu o blefe e
perdeu a virada (ver scripts/match/hero_stun.gd) — parada, encarando o
jogador, com estrelinhas girando na cabeça. Segue a mesma regra do
"victory": UMA direção (sul), porque ela só toca de frente, e quem ainda não
tem a arte simplesmente não traz a chave — o desenho cai em "idle" sozinho
(ver MatchRenderer._stun_animation). Pra ligar um herói novo, é só somar
`"stun": preload(...)` aqui e `"stun": <nº de quadros>` dentro de "frames".

Heróis novos (Rascunho A) que ainda não tinham avatar de código — arte de
nível 1, mesma convenção do Orc/Vampiro acima. "frame_size" é 128 pra Ent
e Demon (packs "top-down" vêm em frame maior; ver _character_frame_size).
```

<a id="bloco-4"></a>
## `bloco-4`

```
Zarak — herói infernal, arte própria (PixelLab, 8 direções). Spritesheets
gerados de GIF por scenes/herois/Infernal/sprites/*.gif via
tools/gif_to_hero_sheet.py (linha 0 = sul, 1 = norte, 2 = lado; lado NÃO
espelhado — mesma convenção do Gorlas, ver match_renderer._draw_hero).
TODO: death ainda não foi gerada no PixelLab — aponta pro sheet de
"attack" como tapa-buraco. Ao gerar os GIFs (death_*_down/side/up),
rodar de novo
  python3 tools/gif_to_hero_sheet.py Infernal --src scenes/herois/Infernal/sprites --out scenes/herois/Infernal/sprites --prefix infernal
e trocar o caminho + a contagem de frame de "death" aqui.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Slime — arte própria (PixelLab, 8 direções), gerada de GIF por
scenes/herois/slime/sprites/*.gif via tools/gif_to_hero_sheet.py, mesma
convenção dos outros (linha 0=sul, 1=norte, 2=lado, lado sem espelhar).
Renomeado attack_nup.gif -> attack_up.gif nessa pasta (typo no export do
PixelLab impedia o conversor de reconhecer a direção norte do attack).
TODO: death ainda não foi gerada no PixelLab — aponta pro sheet de
"attack" como tapa-buraco. Ao gerar os GIFs de death, rodar de novo
  python3 tools/gif_to_hero_sheet.py slime --src scenes/herois/slime/sprites --out scenes/herois/slime/sprites --prefix slime
e trocar o caminho + a contagem de frame de "death" aqui.
```

<a id="bloco-6"></a>
## `bloco-6`

```
Gorlas — herói orc, arte própria (PixelLab, 8 direções). REFEITO do zero
em 2026-09-04 (o usuário trocou o design inteiro — visual bem mais
brutal, juba vermelha, machado) — a pasta antiga Sprites/ (Idle_v3_*)
ficou pra trás, agora a fonte é scenes/herois/Orc/spritesnovos/*.gif via
tools/gif_to_hero_sheet.py (linha 0 = sul, 1 = norte, 2 = lado; lado NÃO
espelhado — mesma convenção dos outros, ver match_renderer._draw_hero).
Esse lote já veio completo (idle+walk+attack, ao contrário do primeiro).
TODO: só "death" falta — aponta pro sheet de "attack" como tapa-buraco.
Ao gerar os GIFs de death, rodar de novo
  python3 tools/gif_to_hero_sheet.py Orc --src scenes/herois/Orc/spritesnovos --out scenes/herois/Orc/spritesnovos --prefix orc
e trocar o caminho + a contagem de frame de "death" aqui.
```

<a id="bloco-7"></a>
## `bloco-7`

```
Velara — heroína vampira, arte própria (PixelLab, 8 direções). Essa veio
num formato de export diferente do Gorlas/Zarak (pasta de PNG por frame +
metadata.json, em vez de um GIF por direção) — convertida por
tools/pixellab_seq_to_hero_sheet.py, que lê o metadata.json direto (mesma
saída dos outros: linha 0=sul, 1=norte, 2=lado, lado sem espelhar).
TODO: death ainda não foi gerada no PixelLab — aponta pro sheet de
"attack" como tapa-buraco. Ao gerar os frames de death, rodar de novo
  python3 tools/pixellab_seq_to_hero_sheet.py "scenes/herois/Vampire/sprites/chibi_pixel_character_two_heads/metadata.json" --out scenes/herois/Vampire/sprites --prefix vampire
e trocar o caminho + a contagem de frame de "death" aqui.

(2026-09-04: chegou a apontar pra uma versão "_rico" recolorida por
tools/palette/recolor_with_ramp.py — revertido a pedido do usuário,
"tem coisa estourando aí". Os arquivos _rico continuam no disco, ver
[[project_palette_pipeline]], caso valha revisitar depois.)
```

<a id="sheet"></a>
## `sheet`

```
As chaves "idle"/"walk"/"attack"/"death"/"stun"/"victory" de HERO_AVATAR_ART
guardam CAMINHO desde 2026-09-10, não mais Texture2D (ver
docs/notas/data__lazy_art.md). `frame_size` e `frames` não mudaram, então
todo mundo que só lia contagem de quadro (hero_stun, troop_visuals,
hero_sprite_preview._frame_count) continua igual.

Um detalhe que ficou MELHOR: `hero_stun.pose` decide se toca a queda com
`art.get("death") != art.get("attack")`. Com Texture2D isso comparava
identidade de objeto; com caminho compara String, que é o que a intenção
sempre foi (Slime e Vampiro apontam o mesmo arquivo nos dois).
```

<a id="religiosos-frame-size"></a>
## `religiosos` — por que frame_size 60 (2026-09-22)

```
As folhas do Vossan foram montadas primeiro em células de 48 (o tamanho do
`create_character`), mas o `animate_character` v3 AUMENTA a tela: o ataque
voltou em 60x60. Colar 60 numa célula de 48 cortava o herói e deixava vazar
um pedaço do quadro vizinho em cima da cabeça — foi o que ele viu ("fez o
herói mal feito, cortado errado").

Agora TODA folha dele é montada em célula de 60, com cada quadro CENTRADO
(o PixelLab mantém o personagem no centro da tela, então centrar preserva o
alinhamento entre telas de tamanhos diferentes). `frame_size` em
HERO_AVATAR_ART e em tools/build_hero_anim_scenes.py acompanham: 60.

Regra pra qualquer herói novo: conferir o tamanho REAL dos PNGs baixados
antes de montar — o ataque costuma vir maior que o idle.
```

### Vossan refeito (2026-10-04) — frame_size agora 68

```
O texto acima é histórico. Vossan virou o "VOSSAN B imponente" (PixelLab
e3a8d459, v3 48 high top-down), animações v3 (idle/walk 8, attack/death/victory
9), célula 68 igual ao Gorlas, impacto no 6º. Skin ELIORA (freira do sino,
PixelLab 298cf54f) em scenes/herois/Religiosos/skins/eliora. Animações do Vossan
velho (49bfd560) apagadas no PixelLab; folhas antigas em
../backups/herois-padrao-gorlas-2026-10-04/.
```

<a id="build"></a>
## `build` — pose de OBRA (2026-09-28)

Pedido: "as animações de ataque em torres devem ser diferentes das de
construir". Até aqui a obra (ritual) e o ATACAR torre tocavam o mesmo
"attack". Agora `render_heroes` pede "build" quando o herói está no RITUAL (não
no ataque à torre, no escudo nem no hino) e cai no "attack" se a arte ativa não
tiver (`has_anim` — as SKINS ainda não têm "build").

Arte: PixelLab v3, 1 direção só (west/lado, 8 quadros + referência), 1 geração
por herói, nos personagens BASE (Idle) — GORLAS 0ffa71b3, Velara 4168862b,
ZARAK 6b432493, LUMALI 92c4012b, grupo de animação "build_ritual". Canalizando
parado, sem golpe e sem efeito (o ataque tem o rastro de fogo/garra): Gorlas
estica a mão com brilho, Velara agacha com as mãos juntas, Zarak ergue o cajado,
Lumali quica. A folha repete a linha LATERAL nas 3 linhas (sul/norte/lado) —
não tinha crédito pra 3 direções; se o herói construir virado pra cima/baixo,
aparece de lado. Gerar north/south depois no mesmo grupo e refazer a folha.
Alinhamento: quadro 0 casado pelo pé com o quadro 0 do attack lateral (script
de conversão ficou na sessão; o `tools/pixellab_seq_to_hero_sheet.py` também
serve, com o export completo).

### Gorlas refeito com MARTELO (mesmo dia)

As 4 primeiras saíram "sutis demais, parece idle" (o prompt dizia calmo/balançando).
O Gorlas foi refeito em DUAS gerações encadeadas, ideia dele:
1. `build_kneel` (4 quadros + referência): puxa um martelinho do cinto — o PixelLab
   CRIOU o martelo (não ajoelhou, ficou de pé).
2. `build_hammer` (8 quadros, `keep_first_frame=false`): começa do ÚLTIMO quadro do 1
   e termina nele (start = end frame), então fecha o laço: ergue atrás da cabeça,
   agacha e bate no chão.
Folha `orc_build.png` = 5 + 8 = 13 quadros; `"build_intro": 5` no HERO_AVATAR_ART diz
quantos tocam UMA vez (render_heroes._build_frame), o resto repete. Na obra ele sempre
usa a linha LATERAL (facing forçado "side") e o flip_h vira pra torre.
Aprovado ("ficou perfeito"). Velara (martelinho de prata), Zarak (martelo de ferro) e
Lumali (malho de madeira) refeitos no MESMO esquema: 5 + 8 = 13 quadros, `build_intro` 5.
A Lumali ficou a mais fraca (o malho sai pequeno e verde).

<a id="natureza"></a>
## `natureza` (2026-09-30)

```
Guardiã-Cogumelo, escolhida entre 3 candidatos (cogumelo/cervo/toco, folhas em
arte_ideias/natureza_heroi/). Antes a entrada apontava pro Ent do pack CraftPix.
PixelLab 5da78385-2586-408c-8ef5-510a19bd623d, v3 48px. Pedido dele: SEM bordas e
na paleta-mestra — o v3 ignorou outline="lineless", então a limpeza é do
conversor: tools/pixellab_seq_to_hero_sheet.py --limpa (hero_sheets/paleta_mestra.py).
idle = breathing-idle e walk = walking-8-frames (moldes, 1 geração por direção);
attack = v3 custom (cajado de raiz erguido e batido à frente); death =
falling-back-death; victory = v3 só de frente. O ataque volta em tela 64, por
isso a célula é 64 (em 60 cortaria). No walk o cajado some na maioria dos
quadros (o molde tira o objeto) — refazer em v3 se incomodar.
Refazer as folhas: baixar o zip do personagem (api.pixellab.ai/mcp/characters/<id>/download)
e rodar
  python3 tools/pixellab_seq_to_hero_sheet.py <zip>/metadata.json --out scenes/herois/Natureza/sprites --prefix natureza --frame-size 64 --limpa
```

### Refeita no padrão do Gorlas (2026-10-04)

```
Ele reprovou o traço ("serrilhado") ao lado do Gorlas. Causa: idle/walk eram
MOLDES (breathing-idle 4 quadros / walking-8-frames), que redesenham o boneco
menor (43 -> 35 px) e borram o rosto, e o --limpa tirava a borda escura.
Agora: idle_v3 e walk_v3 (animate_character v3, 8 quadros, keep_first_frame
false, sul/norte/oeste), moldes velhos APAGADOS no PixelLab, célula 68 igual ao
Gorlas e SEM --limpa (borda original do PixelLab):
  python3 tools/pixellab_seq_to_hero_sheet.py <zip>/metadata.json --out scenes/herois/Natureza/sprites --prefix natureza --frame-size 68
Backup das folhas antigas: ../backups/herois-padrao-gorlas-2026-10-04/.
Regra pra herói novo: idle e walk SEMPRE em v3, nunca molde.
```

<a id="aldran"></a>
## `reino_humano` = ALDRAN (2026-10-04)

```
2026-10-05: trocado pelo "ALDRAN D2 espada no ombro" (PixelLab 3f529a2c). O A
tinha a espada flutuando (prompt "resting on his shoulder" sem mão). Folhas:
idle/walk v3 (sul/norte/oeste), attack = "attack_C_combo" (norte/oeste gerados
com start+end = rotação da direção), death/victory só sul. Export filtrado
(metadata só com essas 5) antes do pixellab_seq_to_hero_sheet.py.
Backup do A: ../backups/aldran-A-antes-D2-2026-10-05/.
```

```
Saiu o Espadachim do pack. ALDRAN = "ALDRAN A rei-cavaleiro" (PixelLab 82dcd1fe),
v3 48 high top-down, animações v3, célula 68, ordem PADRÃO de linha (por isso
"reino_humano" saiu de SWORDSMAN_ART_TYPES). Folhas:
  python3 tools/pixellab_seq_to_hero_sheet.py <zip>/metadata.json --out scenes/herois/ReinoHumano/sprites --prefix reino_humano --frame-size 68
  python3 tools/build_hero_anim_scenes.py reino_humano
tools/monta_heroi_reino_humano.py está APOSENTADO (sobrescreveria o Aldran).
Skin VELHO REI (PixelLab aeb1e5e1) em scenes/herois/ReinoHumano/skins/velho_rei.
O bloco abaixo é histórico.
```

<a id="reino-humano"></a>
## `reino_humano` (2026-10-02)

```
Herói PROVISÓRIO = Espadachim nv1 do pack (tilesets/enemys/swordsman-1-3-...).
No TABULEIRO ele continua desenhado direto da folha do pack (entrada desta
tabela + SWORDSMAN_ART_TYPES, que lê a ordem de linha do pack: 0 sul, 1
esquerda, 2 direita, 3 norte). O CORPO NA LANE (HeroLaneBody, skill/ULT) é
outra coisa: scenes/herois/ReinoHumano/reino_humano_hero.tscn, montada de
cópias reordenadas no padrão dos heróis (0 sul, 1 norte, 2 lado-esquerdo) por
  python3 tools/monta_heroi_reino_humano.py
  python3 tools/build_hero_anim_scenes.py reino_humano
Não tirar "reino_humano" de SWORDSMAN_ART_TYPES sem trocar esta entrada pras
folhas reordenadas (e o troop_art.gd junto). Impacto no 6º quadro.
```
