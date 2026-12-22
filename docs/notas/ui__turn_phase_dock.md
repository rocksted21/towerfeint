# Notas de `scripts/ui/turn_phase_dock.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_phase_dock.gd — a FASE DO TURNO contada pelos próprios docks
(2026-09-06, 2ª passada). Substitui a placa TurnPhaseBanner, que morava no
meio do topo do tabuleiro.

─── POR QUE A PLACA SAIU ───
Ela e as placas de revelação (CONSTRUIR TORRE / EVOLUIR TORRE / o verbo do
rival) disputavam a mesma faixa do topo, e o resultado apareceu na
screenshot do playtest: "SUA VEZ 2.6s" desenhado POR CIMA de "EVOLUIR
TORRE". É o mesmo erro que o usuário já apontou em outro canto — quando dois
rótulos colidem, a saída não é empurrar offset, é dar um DONO ÚNICO ao
espaço (ver [[feedback_rotulos_viram_icone]]). O topo do tabuleiro é das
placas de revelação; a fase muda de lugar.

─── O QUE ENTRA NO LUGAR ───
A fase deixa de ser LEGENDA e vira ESTADO DO QUE VOCÊ TOCA. Os botões
apagados no combate já dizem sozinhos que não é hora de agir — palavras do
usuário: "se apagar os botões na fase do fight vai dar pra saber que não é
pra usar skills lá" (esse apagar mora em MatchUI._update_ui, phase_dim, e
continua lá). Falta o que o texto ainda carregava e não pode se perder:

  1. O CRONÔMETRO. A queixa original do playtest era de APERTO, e relógio
     escondido aperta mais que relógio curto — o jogador precisa bater o
     olho e pensar "dá tempo". Aqui ele é a própria MOLDURA dos dois docks,
     esvaziando no sentido horário a partir do topo. Sem número: o que se
     lê num relance é "quanto sobrou", não "2.6".
  2. A ÚNICA JOGADA DA BATALHA. No combate a moldura dos docks apaga quase
     toda e só o INTERROMPER ganha uma moldura vermelha pulsando. O dock
     inteiro escuro com um botão vivo ensina a mecânica sem tutorial.

Nada de texto novo em lugar nenhum, e o topo do tabuleiro fica livre.

─── COMO SE DESENHA ───
Um nó só, cobrindo a tela inteira, por cima da HUD e sem receber clique
(MOUSE_FILTER_IGNORE). Ele LÊ as molduras dos docks (ver DockFrames) e o
botão de INTERROMPER da cena e desenha em volta deles — não reposiciona nem
reestiliza nada, então mexer no layout de MatchHUD.tscn não quebra isto.

Nasce em MatchUI._make_ui e se redesenha sozinho por _process/queue_redraw.
```

<a id="fraction"></a>
## `fraction`

```
A moldura mede a JANELA INTEIRA, não só a parte em que o dock está solto:
durante a leitura ela aparece cheia e apagada, e a queda começa no mesmo
instante em que os botões acendem. Assim o jogador vê o relógio nascer
antes de precisar dele.
```

<a id="bloco-3"></a>
## `bloco-3`

```
QUATRO molduras desde que a dock quebrou em duas (ver DockFrames): o
relógio corre em todas ao mesmo tempo, com a MESMA fração. Poderia
parecer repetição — não é: cada bloco é uma caixa fechada, e um relógio
que só andasse num deles leria como "este bloco está diferente".
```

<a id="bloco-4"></a>
## `bloco-4`

```
HALO PRIMEIRO, de fora pra dentro: os anéis externos são a parte fraca e
têm que ficar POR BAIXO da moldura sólida, senão eles lavam a linha
principal em vez de empurrá-la pra frente. Cada anel é mais largo, mais
afastado e mais apagado que o anterior — mesma receita do halo do nome do
herói quando o hino toca (ver hero_nameplate_layer._draw).
```

<a id="perimeter"></a>
## `_perimeter`

```
Contorno do retângulo como lista de pontos, COMEÇANDO no meio da aresta de
cima e seguindo no sentido horário — como qualquer cronômetro circular anda.
Começar no topo põe o início do movimento onde o olho já está; esvaziar pros
dois lados ao mesmo tempo leria como DUAS barras, e isto é uma só.
```
