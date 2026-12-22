# Notas de `scripts/rendering/duel_line_layer.gd`

<a id="cabecalho"></a>
## `cabecalho` — A LINHA DE DUELO (2026-09-17)

─── O PEDIDO ───
*"Mostrar visivelmente através de alguma ligação entre elas por uma linha
indicando que uma vai brigar com a outra"* e, na aprovação: *"na aproximação
some esmaecendo... nada brusco"*.

─── O QUE ELA CONTA ───
Quem vai brigar com quem ([[troops__troop_pairing]]) — e, pelo avesso, quem
NÃO tem linha vai passar e pontuar. Tracejado (a mesma língua da marcha
tracejada do ritual: tracejado = intenção), cada metade na cor do time do corpo
daquela ponta.

─── NADA DE ESTALO ───
- **nasce** subindo em `fade_in_seconds`;
- **esmaece com a distância**: cheia até `fade_start_cols` (2,0), zero em
  `fade_end_cols` (0,9) — some ANTES do contato (0,78), nunca desenhada em
  cima da briga;
- usa a MENOR distância já vista: empurrão do ARÍETE separando os dois depois
  do encontro não reacende a linha;
- **par desfeito antes do encontro** (morte, troca de par): a linha congela na
  última posição e some em `fade_out_seconds`;
- a transparência anda com teto de velocidade nos dois sentidos, então nem uma
  troca de par pisca.

─── CUSTO ───
QUAIS pares existem: uma passada na lista a `line_rescan_seconds` (0,1s).
Por quadro: só posição + transparência de cada linha viva e o `_draw` (duas
linhas tracejadas por par). Sem linha viva, não redesenha.

─── ONLINE ───
Host/solo lê `duel_ref`. Cliente lê `duel_id` casando com `net_id` (mapa
montado na mesma passada de 10 Hz) e só aceita par mútuo. Visual puro: não
decide nada.

─── ONDE ───
Criada em `MatchBootstrap` com `z_index` 1: acima do rastro da marcha (-1) e
do tracejado de ritual (0), debaixo dos corpos (2).

─── DESLIGAR ───
`tuning/troop_pairing_tuning.tres` → `show_lines`; ou Opções → DEBUG →
**LINHA DE DUELO** (vale em qualquer modo, é só visual).
