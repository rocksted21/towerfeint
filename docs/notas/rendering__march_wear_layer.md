# Notas de `scripts/rendering/march_wear_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
march_wear_layer.gd — A LANE GUARDA O QUE ACONTECEU NELA (2026-09-08).

─── POR QUE ISTO EXISTE ───
Com a arena unificada (ver terrain_arena.gd) o mapa ficou coeso, e sobrou um
problema só: o MIOLO. As bordas têm cemitério, ossos, tumbas — e a faixa do
meio, que é onde o jogo inteiro acontece, é chão liso.

A saída não é encher o meio de enfeite parado: ali passam tropas, herói,
coluna de ritual, alvo, e mais um objeto estático só disputaria leitura com
eles. Então em vez de DECORAR, a lane MEMORIZA:
  • onde se marchou fica pisado (marca fraca, que some sozinha em ~1 min);
  • onde alguém caiu fica manchado na cor do time (marca forte, que dura).

O resultado é que o campo conta a partida: dá pra olhar e ver por onde a
pressão passou e onde a linha quebrou. E é de graça em arte — funciona
igual em qualquer arena, porque é só sujeira escura por cima do chão.

─── COMO ───
O mundo é quantizado em "pixels" de `bucket_pixels` (4 por padrão) e cada um
guarda um número de 0 a 1. Tropa viva deposita por segundo em cima de si;
tropa que morre deposita um borrão maior de uma vez (ver stain(), chamada
por troop_movement._queue_troop_death). Todo quadro o valor cai um tiquinho
e o que zera é apagado.

Quantizar é o que segura o custo: mil tropas passando pelo mesmo corredor
escrevem nos MESMOS pontos em vez de criar mil marcas. O `max_pontos` é o
freio de emergência pra partida longa.

─── DESENHO ───
Retângulos chapados de `bucket_pixels` de lado, não círculos com gradiente:
a arte é pixel art de tile 16, e borrão suave por cima lê como sujeira de
renderização. z_index -1 = mesmo plano do tabuleiro, acima do chão (-2) e do
adorno, e bem abaixo de tropa (2).

Congelamento: usa o delta normal do _process de propósito. Com o mundo
parado (pausa dramática, time_scale 0) o rastro também para de sumir — o que
está certo, ninguém marchou naquele intervalo. Ver
[[feedback_frozen_block_wall_clock]] pro caso em que isso NÃO serve.
```

<a id="grid-e-textura"></a>
## GRID DENSO + UMA TEXTURA (2026-09-16, auditoria de FPS)

Medido na bancada de campo cheio (12 torres, ~85 tropas, Mac M4), com
`bucket_pixels = 2` e `max_pontos = 4000` do `.tres`:
- a camada gastava ~13 ms de `_process` por quadro, fora do cronômetro do laço
  da partida (por isso ninguém tinha visto);
- desenhava um `draw_rect` por ponto: os ~6.900 "draws" do relato dele eram
  ~2.700 do jogo + ~4.000 quadradinhos do rastro;
- desligar o rastro levava de 23 para 49 FPS.

Por quê: um Dictionary por ponto (e um Dictionary NOVO alocado a cada pisada,
pelo `get(key, {...})`), `_decay` passando por todos os pontos TODO quadro e
recriando o array de chaves, `_enforce_budget` ordenando 4.000 chaves todo
quadro quando estourava, e 4.000 retângulos redesenhados.

Agora:
- intensidade e cor moram num grid denso (`PackedFloat32Array` /
  `PackedColorArray`) do tamanho do tabuleiro + `MARGIN_CELLS`; só os índices
  vivos (`_live`) envelhecem, entram no freio e vão pra textura;
- o desenho é UMA `ImageTexture` (1 pixel = 1 ponto, filtro nearest), então o
  retângulo chapado é o mesmo de antes;
- sumiço + freio rodam a cada 0,1 s (o ritmo em que a tela já atualizava),
  com o tempo acumulado. A mancha nova ainda aparece no mesmo quadro.

Conferido: com o sumiço rodando todo quadro, a versão nova guarda os MESMOS
pontos, valores e cores da antiga (1 ponto de diferença por empate no freio).
Com sumiço a 0,1 s muda só QUAIS grãos fracos de poeira sobrevivem ao freio —
o mesmo que já acontecia na antiga quando o FPS variava; pixels marcados
37,4 mil x 37,5 mil na mesma sequência. Microbancada: 12,8 ms -> 2,0 ms por
quadro; na partida, 23 -> 35 FPS e draws ~7.200 -> ~3.700.
