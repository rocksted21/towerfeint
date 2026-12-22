# Notas de `scripts/test/test_lane_preview_config.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
test_lane_preview_config.gd — script de apoio só da cena de teste visual
scenes/cena_test_4lanes.tscn.

2026-09-01: a ideia original desta cena (forçar MatchConfig.map_lanes = 3,
os dois flancos abertos JUNTOS) foi descartada depois do teste visual do
usuário — câmera longe demais, sprite pequeno demais. O que existe hoje é
a mecânica de verdade, "FAIXA DE VIRADA" (ver
scripts/match/comeback_lane_system.gd): 2 fileiras novas de um lado só,
sorteado, abertas no MEIO da partida.

Esta cena continua sendo só o atalho VISUAL: ela não espera os 8 minutos
(comeback_lane_system.TUNING.trigger_seconds), chama o _open() da mecânica
direto. Pra testar a faixa DENTRO de uma partida de verdade (com ouro,
torres e a IA jogando), o caminho é o outro: o botão DEBUG da tela de herói
(ver MatchConfig.debug_start_beat), que começa cena2 na virada 60.

`wide_central_lane = true` forçado aqui: a faixa é geometria do CAMPO ÚNICO
(ver o bloco no topo de comeback_lane_system.gd), e a cena nasceu no mapa
clássico, de quando a mecânica ainda era um flanco clássico. Sem isto o
_open() abaixo cai na guarda de mapa e a cena não mostra nada. Ligado por
código, não editando a .tscn, pelo mesmo motivo do toggle abaixo — a cena é
do usuário.

call_deferred: preciso que arcane_feint_match._ready() já tenha rodado
(constrói comeback_lane_system e a câmera) antes de chamar _open() — como
este node é FILHO da partida, o _ready() dele roda ANTES do _ready() do
pai (Godot resolve de baixo pra cima). call_deferred empurra a chamada
pro fim do frame atual, depois que toda a árvore já terminou de nascer.
_enter_tree (não _ready): precisa rodar ANTES do _ready da partida (nó
pai), que é quem lê wide_central_lane pra montar o layout do tabuleiro
(ver arcane_feint_match.gd).
```
