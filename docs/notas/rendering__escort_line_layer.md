# Notas de `scripts/rendering/escort_line_layer.gd`

<a id="cabecalho"></a>
## `cabecalho` — A LINHA DE ESCOLTA (2026-09-17)

─── O PEDIDO ───
*"colocar linha de pareamento quando uma unidade de alcance der suporte a um
aliado, faltou essa parte de fazer"* — o complemento da linha de duelo
([[rendering__duel_line_layer]]): aquela diz quem vai brigar com quem, esta
diz quem está guardando quem.

─── O QUE ELA CONTA ───
O plano da ESCOLTA ([[troops__troop_escort]]): cada tropa de alcance adota um
melee da própria faixa e marcha `gap_cols` atrás dele. A linha vai do atirador
ao guardado, INTEIRA na cor do time (apoio, não briga — a de duelo é meio a
meio). Mais fina e mais apagada que a de duelo (`line_width_pixels`,
`line_max_alpha` em `troop_escort_tuning.tres`): apoio é pano de fundo.

─── NADA DE ESTALO ───
Mesmo ritmo da linha de duelo (`fade_in/out_seconds`, traço, altura vêm de
`troop_pairing_tuning.tres`). Esmaece com a distância entre os dois
(`line_fade_start_cols` → `line_fade_end_cols`), com o piso ABAIXO de
`gap_cols`: no posto a linha vive; encostados, some. Escolta desfeita (melee
morreu, atirador passou pra outro) congela e some em `fade_out_seconds`.

─── CUSTO ───
Quem guarda quem: uma passada em `line_rescan_seconds` (0,1s) lendo
`TroopEscort.plan_for` — que é a tabela por quadro que a marcha já monta, sem
varredura nova. Por quadro: posição + transparência das linhas vivas.

─── ONLINE ───
Host/solo lê o plano. O cliente não tem tabela (a mira não roda nele): o
guardado viaja como `escort_id` no retrato (ver `NetMatch.build_snapshot`,
ao lado de `duel_id`) e casa com `net_id`.

─── ONDE / DESLIGAR ───
Criada em `MatchBootstrap` logo depois da linha de duelo, mesmo `z_index` 1.
`troop_escort_tuning.tres` → `show_lines`; e a mesma chave de obra da linha
de duelo (Opções → DEBUG → LINHA DE DUELO) apaga as duas.
