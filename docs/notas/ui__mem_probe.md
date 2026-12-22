# Notas de `scripts/ui/debug/mem_probe.gd`

<a id="os-tres-numeros"></a>
## `os-tres-numeros` — a linha que diz DE QUEM é a culpa (2026-09-17)

─── POR QUE ───
*"o problema ocorre no celular... no windows... em tudo. bom eh aqui no meu
macbook"*. No M4 o quadro está vazio (laço da partida 1,8 ms, `rcpu` 0,3 ms,
`rgpu` 0,0 ms) e no celular o jogo dá 10-17 FPS. A placa mostrava `draw` e
`fps`, que não separam a causa — e no build web não dá pra ler o console.

Linha nova:

    quadro 16.7   rcpu 0.5   rgpu 0.0 ms

Como ler:

| leitura | culpado |
|---|---|
| `quadro` alto, `rcpu` e `rgpu` baixos | CPU de **script** (GDScript) |
| `rcpu` alto | **entrega** de desenho: item demais por quadro |
| `rgpu` alto | **pintura**: overdraw, camada em cima de camada |

─── ARMADILHA (não desfazer) ───
`quadro` é a MEDIANA do tempo de PAREDE entre dois `_process`. Ele só diz a
verdade quando o FPS está **abaixo do teto** — que é exatamente o caso que
interessa. Com folga de CPU ele mostra o período do vsync/`max_fps`, não o
trabalho: no Mac ele marca 16,7 ms num quadro cujo laço custa 1,8 ms.

**`Performance.TIME_PROCESS` não serve e não deve voltar.** Duas medições de
2026-09-17:
1. lido dentro de `_snapshot()`, ele devolve o custo do quadro em que a
   PRÓPRIA sonda auditou textura e fonte — acusou 23-35 ms num quadro que
   levava 2,5 ms de parede (fps 318);
2. lido no topo de todo quadro, com mediana, ele acusou 17,3 ms num quadro de
   16,7 ms — ou seja, **ele inclui a espera do vsync**.

Quem mede trabalho de script de verdade é o `MatchLoopProfiler` (ligado pela
PerfProbe com `prof=1`, ou pelo HUD de depuração), não um monitor do
`Performance`.

─── O QUE FAZER COM A LEITURA ───
Ler a placa no celular NA HORA DA QUEDA e anotar os três números. É o que
decide se a próxima otimização é de script, de item desenhado ou de overdraw —
ver [[project_fps_60_alvo]] e HANDOFF_2026-09-16_FPS.md §1.

<a id="blocos-na-placa"></a>
## `blocos-na-placa` — os 5 blocos mais caros do laço (2026-09-17)

─── POR QUE ───
Os três prints do celular dele fecharam a pergunta "de quem é a culpa":

| virada | draw | fps | quadro | rcpu | rgpu |
|---|---|---|---|---|---|
| 00 (campo vazio) | 3102 | 7 | 33 ms | 3,0 | **0,0** |
| 13 | 3292 | 16 | 34 ms | 4,0 | **0,0** |
| 15 (briga cheia) | 3362 | 18 | 41 ms | 5,0 | **0,0** |

GPU **zero**, `draw` praticamente PARADO do começo ao fim, e só 4-5 dos 34-41 ms
são entrega de desenho. **O resto é CPU de script** — e o campo VAZIO já trava
(o 7 FPS da virada 00 tem `tex=+44,9MB` no Δ, então ali ainda é carregamento de
arte; mas 33 ms com o campo vazio não é carregamento).

Ou seja: **não é a briga e não é render.** Por isso a placa passou a mostrar
QUEM, e não só QUANTO.

─── COMO LER ───
`MatchLoopProfiler` já mede bloco por bloco e já liga junto com a sonda (ver
`_activate`); só ia pro `print`, que no build web do celular não se lê. Agora as
5 maiores linhas vão pra placa.

**Os blocos se SOBREPÕEM** (`fight:targeting` acontece dentro de `troops:move`),
então NÃO some a lista. O que importa é comparar o MAIOR bloco com `quadro`:
- maior bloco ≈ `quadro` → é ele, vá direto nele;
- maior bloco muito menor que `quadro` → o custo está FORA do laço da partida,
  e aí a próxima pergunta é outra (nó com `_process` próprio, processamento
  interno de AnimatedSprite2D/CPUParticles2D, ou o próprio WASM).

─── ARMADILHA DE BANCADA ───
Na bancada do Mac esta lista sai só com `layer:*` e `troops:move` = 0,00 ms: lá
o turno não vira e o laço não simula tropa. **Não tire conclusão de tropa da
bancada atual** — ver a nota de bancada em [[project_fps_60_alvo]].

<a id="varredura-cara"></a>
## `varredura-cara` — a sonda era a travada (2026-09-17, perfilador no LG G6)

─── O QUE O PERFILADOR MOSTROU ───
Analisador do Godot ligado no LG pelo cabo (Depuração → Implantar com
Depuração Remota), 178 quadros no campo vazio:

    _refresh_scene_texture_audit   2878 ms   2 chamadas
    mark                           1448 ms   1 chamada
    _walk_node / _walk_value       11643 ms / 67.353 chamadas

`TextureAudit.snapshot` anda por todo nó e todo recurso da cena; no LG isso
custa **1,4 s por foto**. Rodava a cada 5 s e em todo `mark()` (LazyArt,
herói entrando em attack...). Eram as "travadas" de 1-3 s que ele sentia — não
o lazy_art.

─── O QUE MUDOU ───
`SCENE_AUDIT_INTERVAL` 5 → 30 s, e `mark()` não varre mais (reusa a última
varredura pro `cena tex`). A linha `cena tex / páginas` continua, só atualiza
mais devagar.

─── REGRA ───
Pra medir FPS no aparelho, **desligue a sonda** e use o Analisador do editor
pelo cabo. A sonda serve pra memória e pra ler `laço/resto` de relance, não
pra cronometrar.
