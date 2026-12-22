# Notas de `scripts/towers/feint_link_arrow.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
feint_link_arrow.gd — a SETINHA que liga cada botão MENTIR à torre logo
ACIMA dele, no menu de contexto de célula vazia (TowerBuildIconRow).

2026-09-09, pedido do usuário olhando o print do menu: "temos que pôr algo
que sinalize que é o mentir da torre de cima — setinha que já temos?".
Antes as duas fileiras (CONSTRUIR ×4 / MENTIR ×4) liam como oito botões
soltos: nada dizia que o MENTIR da coluna 2 é a mentira DAQUELA torre.

É desenho puro (_draw), não fonte: seta pra cima em unicode vira tofu na
fonte pixel no celular ([[feedback_no_unicode_symbols_in_pixel_font]]).
Mesma leitura da SETONA da guia (CoreArrowMarker): cabeça cheia + haste
curta, contorno preto por baixo porque o menu abre em cima da arte do
tabuleiro. Ciano da máscara do blefe (acao_feint.png), pra ler como "isto
é do MENTIR" e não como enfeite de menu.

`spawn()` põe uma por coluna no vão entre as fileiras (ROW_GAP subiu de 6
pra 20 pra caber). `dimmed` acompanha o botão que ela aponta: seta apagada
quando o MENTIR daquela coluna está apagado.
```
