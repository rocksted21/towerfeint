# Notas de `scripts/towers/tower_level_art.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
tower_level_art.gd — otimização de memória das torres (2026-09-11, pedido do
usuário: as 3 cenas de nível de cada torre vinham todas instanciadas desde a
criação, só alternando .visible — atlas/TileSet/SpriteFrames dos níveis 2/3
ficavam presos na GPU mesmo sem a torre ter evoluído).

Cada torre real (Orc/Vampire/Infernal/Slime) que TEM arte distinta por nível
virou 3 arquivos: `Torre_X.tscn` (base, com Nivel1 embutido) +
`Torre_X_Nivel2.tscn` + `Torre_X_Nivel3.tscn`. Este módulo carrega a subcena
do nível sob demanda só quando a torre evolui pra ele, e libera o nó do
nível anterior com queue_free() — a torre nunca fica com mais de um nível
instanciado ao mesmo tempo.

Só entra em ação quando `is_split()` acha a subcena de nível 2 no disco. Pra
torres que não passaram pelo split (forge neutro, Natureza/ReinoHumano
placeholder, Torre1/Torre2 legadas, e as 3 torres reais que só têm Nivel1 —
Orc_MeleeBase, Infernal_MeleeBase, Infernal_Alcance) o `_sync_tower_node`
cai no caminho ANTIGO, intocado: todos os níveis pré-instanciados, só
alternando `.visible`. As duas famílias de torre convivem no mesmo projeto.

Não libera o recurso (atlas/TileSet) globalmente — só o NÓ da instância.
`LazyArt` (que faz o load() de fato) mantém o cache por caminho até
`LazyArt.release()` (fim de partida); um atlas usado por 3 torres Slime
diferentes continua vivo enquanto qualquer uma delas o usar. Contagem de
referência manual por recurso foi avaliada e descartada — não existe padrão
assim em nenhum outro lugar do projeto e o ganho seria só dentro da mesma
partida, não vale o risco.

Assume que nível de torre só SOBE, nunca desce — não existe downgrade no
jogo. Se isso mudar um dia, `ensure_level` precisa de um caminho pra
"voltar" que hoje não existe (level != loaded só cobre o sentido pra cima).
```

<a id="is-split"></a>
## `is_split`

```
Cacheado por caminho (`_split_cache`) porque isto é chamado toda vez que
`_sync_tower_node` roda — e no cliente do online (`net_match.gd::
_apply_snapshot`) isso acontece a CADA retrato recebido, não só quando o
nível de alguma torre mudou de verdade (achado do levantamento de
2026-09-11). Sem o cache seria um `ResourceLoader.exists()` por torre por
retrato.
```

<a id="ensure-level"></a>
## `ensure_level`

```
Idempotente por design: se `level == loaded_level` (meta guardada no
`tower_node`), devolve o nó já carregado sem tocar em nada. Isso é
obrigatório pro cliente do online não ficar instanciando/liberando o mesmo
nível a cada retrato — só o HOST muda `game.tower_levels` de fato (ver
ritual_progress.gd/tower_arcane_events.gd/map_event_system.gd), mas os dois
lados rodam `_sync_tower_node` o tempo todo a partir do mesmo dicionário
sincronizado.

`TowerOutline.apply` é reaplicado no nó novo a cada nível carregado — antes
só rodava uma vez na criação da torre (quando os 3 níveis já existiam todos
como filhos); com o split, o nível 2/3 nasce DEPOIS da torre já ter
contorno, então precisa do próprio.
```
