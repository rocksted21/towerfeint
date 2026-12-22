# Notas de `scripts/towers/vampire_blood_tub.gd`

A BANHEIRA DE SANGUE — especial do Vampiro, 2026-09-21.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
vampire_blood_tub.gd — a BANHEIRA DE SANGUE, especial do Vampiro.

A ideia saiu de uma arte: uma vampira gorda numa banheira de sangue
(PixelLab "Sanguessuga N1 C", 9669fcc4-c454-4039-81f4-01ce4a0ee070). A
pergunta era "qual e' o ataque dela?", e a resposta veio da propria peca —
a banheira E' o medidor. Nao tem barra, numero nem icone: o sangue sobe
ate a borda e transborda.

DOIS TEMPOS, um verbo so:

  BEBE       — a cada `drain_interval` (0,5s, a regra de varredura do
               projeto) todo inimigo dentro do anel do arquetipo perde um
               gole (`drain_share` da pancada da regua) e um fio de sangue
               sai dele voando pra banheira. Cada inimigo sugado ENCHE:
               mais gente no anel = enche mais rapido, entao a torre
               responde a LEVA e nao ao relogio.

  TRANSBORDA — cheia, ela se joga dentro. A faixa de marcha daquela torre
               inteira leva `overflow_share` pancadas da regua de uma vez,
               a banheira zera e fica `overflow_rest` segundos sem sugar.

O NIVEL NAO BATE MAIS FORTE NO GOLE. Ele ENCHE mais rapido
(`fill_per_level`), ou seja: transborda mais vezes. Quem sobe de nivel
compra frequencia, nao numero — e continua sendo a leva do adversario que
decide quando o estouro vem.

Por que "especial": e' a vaga de CONTROLE DE AREA (a mesma do Olho do
Beholder que ela substituiu, da Rainha do Slime e da Entrada da Caverna do
Orc), nao a de tiro. O anel e o ponto cego continuam sendo os do arquetipo
(TowerRangeShape), iguais aos dos outros 3 herois.

O Beholder NAO foi apagado: `enabled` no .tres volta a regra dele e a cena
dele. E' a chave de comparacao (ver #cena).
```

<a id="tick"></a>
## `tick`

```
Um passo de TODAS as banheiras em campo. Roda FORA do relogio generico de
tiro (tower_combat._update_tower_attacks ja desviava a especial do Vampiro
pro laco do Beholder; agora o desvio escolhe qual dos dois roda).

APAGAO e obra param de sugar mas NAO esvaziam: o que ela ja bebeu fica la.
Uma banheira quase cheia continua sendo a ameaca que ela era — apagar a
torre adia o estouro, nao cancela.
```

<a id="drink"></a>
## `drink`

```
O GOLE. Varre as tropas UMA vez a cada `drain_interval` e cobra de todo
inimigo dentro do anel; `drained` conta quantos entraram, e e' esse numero
que enche.

O filtro e' o mesmo da mira das torres: tropa do proprio time fora, tropa
morta fora, tropa saindo de cena (`outro`, a caverna do Orc) fora.
Diferente da poca de lava, aqui NAO tem excecao de `ground_immune`: o fio
puxa sangue, nao depende do chao — a cabeca-drone do Vampiro tambem sangra.
```

<a id="overflow"></a>
## `overflow`

```
O TRANSBORDO. Pega quem esta na METADE do campo que esta torre alimenta
(MarchBand.for_tower — construiu em cima, briga em cima) e, se
`overflow_length` > 0, so ate esse tanto de grids de distancia. Com 0 e' a
faixa inteira: e' o default porque o estouro precisa ser um evento visivel,
nao um segundo tiro.

Zera a banheira ANTES de bater: se a onda matar tudo, o medidor ja esta em
zero na hora que o jogador olha.
```

<a id="wave-position"></a>
## `wave-position`

```
A onda e' DESENHADA na faixa que ela machuca, na coluna da torre — nao em
cima da banheira.

Bug do primeiro teste (2026-09-22, ele: "nao esta aparecendo na lane... ta
aparecendo bem ao norte quase fora do jogo"): a especial mora na fileira 6,
que e' a zona de CONSTRUCAO, longe da lane. Nascer no marcador "Sangue"
funcionava pro fio (que sai da tropa e VAI pra banheira), mas punha o
estouro fora do campo.

y = ORIGIN.y + (FIELD_LANE + band * FIELD_SPAN) * CELL — a mesma conta que
_troop_visual_row faz pra tropa. Sem campo unico, cai na lane mais perto da
torre (_nearest_lane).
```

<a id="medidor"></a>
## `medidor`

```
O nó "Medidor" (scripts/towers/vampire_blood_tub_meter.gd) NAO desenha uma
barra: a arte ja nasce com a banheira quase cheia, entao "sangue subindo"
tinha 4 pixels de curso — nao se le num celular. O medidor e' a BARRIGA: o
sangue faz uma cupula acima da borda, cada vez mais alta e mais viva, ate
ela se jogar dentro. Cheia = quase escorrendo.

A superficie de sangue da arte vem MEDIDA do proprio PNG por
tools/monta_torre_vamp_banheira.py (a maior mancha ligada de pixels
vermelhos escuros do primeiro quadro), entao a cupula nasce em cima do
sangue desenhado e nao num numero chutado.

SO NO HOST. O cliente nao simula combate (ver net_vfx_replay.gd): ele ve
os fios e o transbordo, que chegam pelo retrato via HeroUltimateFx, mas a
banheira dele nao enche. Falta um campo de "quanto cheio" no retrato —
esta na fila de bugs do online.
```

<a id="cena"></a>
## `cena`

```
A especial do Vampiro tem DUAS pecas desde 2026-09-21: a Banheira de
Sangue e o Olho do Beholder, que ela substituiu. Quem escolhe e' a chave
`enabled` de tuning/vampire_blood_tub_tuning.tres — a MESMA que a regra le,
de proposito: nao existe estado em que a regra da banheira roda com o olho
na tela. TowerScenes._path_for faz o desvio da cena.

A arte e' montada por tools/monta_torre_vamp_banheira.py, mesma receita do
monta_torre_v3.py (caixa comum, pe preservado, regiao por quadro), sem
projetil e sem tapete, mais os nos "Sangue" (onde os fios chegam) e
"Medidor".

TAMANHO CONFERIDO: 50x54, contra os 56x56 da especial N1 do Slime (a
Rainha) na mesma grade de 32 — ver arte_ideias/vamp_banheira/grade_32_medidor.png.

NIVEIS 2 e 3 (2026-09-22): split como a Rainha do Slime —
Torre_Vampire_Banheira_Nivel2.tscn / _Nivel3.tscn com root = no de nivel
(TowerLevelArt pendura direto em torre1) e Medidor/Sangue/Tiro1 como filhos
DIRETOS, porque _tower_marker_node so olha um nivel abaixo. O mesmo script
escreve os tres: `monta_torre_vamp_banheira.py <idle> <attack> [2|3]`.
  N2 = PixelLab "Banheira N2 A" (1cf6c800): a mesma vampira, o sangue
       jorrando pra dentro (= enche mais rapido). 61x64, cabe na vaga.
  N3 = "Banheira N3 C" (62b2db8b): mesma banheira num estrado de pedra com
       dois candelabros. 88x79 — passa ~15px da vaga em altura, sobe por
       cima da fileira de cima (aceito por enquanto; A e B eram mais altas).
  Quadros em arte_ideias/vamp_banheira/n2a e n3c; grade dos tres em
  grade_32_final.png. O transbordo dos dois usa os 9 quadros do v3 inteiros
  (ela afunda no 4 e volta), sem o vai-e-volta do N1.
  A bacia do N3 e' vinho quase preto ((52,5,32)): o filtro de vermelho foi
  afrouxado e as linhas finas (fios escorrendo) saem do retangulo.

SKIN (2026-09-22): "champanhe" em scenes/torres/skins/vampire/especial/
(ver o skin.md de la). O montador aceita um 4o argumento <skin> e mede a
bacia pela cor do liquido da skin (SKINS no script); o Medidor ganha
blood_color/crest_color na cena. A vitrine usa o kind "tub" do
TowerSkinArenaRig.

O "attack" saiu do v3 com 9 quadros, mas do 6 em diante ela virava um borrao
claro — a cena usa 0..4 e volta 3,2,1, entao o mergulho e' subir e afundar.
```
