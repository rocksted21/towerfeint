# Notas de `scripts/towers/orc_cave_path.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
orc_cave_path.gd — a TRILHA que a tropa agarrada pela Entrada da Caverna
(ver _orc_cave_pull_one em orc_tower.gd) percorre até sumir na portinha.
Módulo próprio desde 2026-09-08: até aqui isto morava em orc_tower.gd, que
já passava de 700 linhas, e a trilha era uma fileira de Area2D
("caminho"/"caminho2"/"caminho3"/"entrada") que o usuário posicionava um a
um — dava pra ver a POSIÇÃO de cada marcador no editor, mas nunca a CURVA
entre eles, e por isso a tropa engolida andava tremida ali na frente da
caverna.

Agora a trilha é o que ela sempre foi de verdade: um nó **Path2D** dentro do
avental de chão ("terreno") em Torre_Orc_Especial.tscn. O usuário arrasta os
pontos e as alças de Bézier direto no editor e vê a linha inteira desenhada;
este arquivo só traduz aquela curva do espaço de MUNDO pro espaço de CÉLULA
(x=coluna, y=fileira) que a tropa usa, porque tropa não é nó de cena — é um
dicionário (ver troop_movement.gd).

Regras do desenho, pra quem for mexer na cena:
  - qualquer Path2D filho de "terreno" conta como trilha; o nome é livre.
  - o ÚLTIMO ponto da curva é a BOCA da caverna (é onde a tropa some, e é
    dele que sai o puff de poeira e a provocação). Todas as trilhas devem
    terminar no mesmo lugar.
  - o PRIMEIRO ponto é por onde a tropa entra na trilha. Tendo mais de uma
    trilha (hoje: uma vindo pela direita, outra pela esquerda), cada tropa
    agarrada pega a que começa mais perto dela — assim ninguém atravessa a
    frente da caverna só pra chegar no começo do caminho.
```

<a id="cave-paths"></a>
## `cave_paths`

```
Todas as trilhas desenhadas na cena desta torre, na ordem da árvore.
Procura primeiro dentro do avental (onde o usuário desenha), e só depois na
raiz da torre — assim continua funcionando se ele arrastar o Path2D pra fora
do "terreno" um dia. Vazio = cena sem trilha nenhuma; quem chama volta pro
puxão reto até a boca (ver orc_tower._orc_cave_pull_one).
```

<a id="mouth-position"></a>
## `mouth_position`

```
Posição de MUNDO da portinha: o último ponto da primeira trilha. Usada pro
puff de poeira, pra escolher o inimigo mais perto e pra ancorar a
provocação. Sem trilha na cena, devolve o `fallback` que quem chama passou
(hoje o centro da célula, ver core._tower_root_marker_position).
```

<a id="pull-curve"></a>
## `pull_curve`

```
A curva que a tropa vai percorrer, em espaço de CÉLULA: o ponto onde ela
está agora + a trilha inteira que o usuário desenhou. Devolve `null` quando
a cena não tem Path2D nenhum.

As alças de Bézier vêm junto (convertidas pela mesma escala), então a curva
que roda no jogo é exatamente a linha desenhada no editor — nada de
recalcular canto arredondado no braço, que era de onde vinha o overshoot
antigo. O trecho NOVO é só o primeiro: de onde a tropa está até a boca da
trilha, com uma alça curta de saída pra ela virar em vez de dar um bico.

_move_troops ("entering_cave") amostra isto com sample_baked, que anda em
velocidade CONSTANTE pela curva — igual a um PathFollow2D.
```
