# Notas de `scripts/ui/action_button_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
action_button_tuning.gd — as CORES dos quatro botões de ação do dock direito
(FEINT / CAPTURAR / PROFANAR / INTERROMPER) num Resource editável pelo
Inspector, sem mexer em código (regra do projeto: valor de tuning vira .tres
— ver [[feedback_tunable_via_inspector]]). Instância padrão em
res://tuning/action_button_tuning.tres, carregada por preload em
scripts/ui/action_button_accent.gd.

─── POR QUE COR VIROU TUNING ───
2026-09-05, pedido do usuário: "os ícones não dão a entender o que eles
realmente são". O diagnóstico não foi o desenho de cada ícone e sim o
conjunto: quatro pinturas na MESMA moldura roxa, mesma saturação, mesma
densidade. A 70px de largura, num celular em movimento, o olho lê nessa
ordem — cor dominante, silhueta, detalhe — e os quatro empatavam nas duas
primeiras. Trocar o desenho (ver TowerStats.ACTION_ICONS) resolve a
silhueta; a COR é o que resolve a primeira leitura, e por isso ela é a
primeira coisa que vai querer ajuste no olho. Daí morar aqui.

O ciano do FEINT não é escolha nova: é o mesmo ciano que já divide as torres
no tabuleiro e que a marca usa (ver scripts/ui/kit/game_logo.gd).
```

<a id="charge-pip-size"></a>
## `charge_pip_size`

```
────────── SELOS DE CARGA DENTRO DO BOTÃO INTERROMPER (2026-09-06) ──────────
O botão mostrava o custo em ouro; interromper deixou de custar ouro e passou
a custar CARGA (ver scripts/match/interrupt_charges.gd). Por umas horas ele
mostrou o NÚMERO de cargas, e o usuário pegou o problema jogando: "na dock
marca 2 e na barra é ícone" — dois idiomas pro mesmo recurso, e o jogador
novo não liga um no outro. Agora o botão desenha os MESMOS selos que a placa
do herói desenha (ver scripts/ui/interrupt_charge_pips.gd), na mesma cor
daqui, com o mesmo medidor de recarga embaixo.

Estes são os tamanhos do lado do DOCK, maiores que os da placa: aqui há
espaço sobrando (a linha do custo tem 20px de altura) e é pra cá que o
jogador olha durante o combate.
16 -> 13 em 2026-09-07: com os selos finalmente aparecendo no canto (ver
InterruptChargeDockPips, a correção da âncora), a fileira de 36px encostava
no ícone de espadas do meio do botão. Em 13 ela ocupa exatamente os 30px que
o chip de preço ocupava, que é o vão que o botão tem de sobra.
```

<a id="charge-meter-height"></a>
## `charge_meter_height`

```
Altura dos bloquinhos de recarga (um por virada que falta) e o respiro entre
eles e o selo. Ver InterruptChargePips._draw_meter.

Subiu de 4 pra 5 em 2026-09-07, junto com charge_meter_spans_row: com a
recarga em 5 viradas (InterruptChargeTuning.recharge_beats) os bloquinhos
ficaram com 2px de largura e o usuário não conseguia contá-los na tela.
8, e não mais alto: a régua mora no topo do botão e cada pixel que ela ganha
sai da caixa em que o ícone se centra (ver InterruptChargeDockPips) — em 11
o cruzamento das espadas encolhia um terço.
```

<a id="charge-meter-spans-row"></a>
## `charge_meter_spans_row`

```
O medidor ocupa a FILEIRA INTEIRA de selos, ou só a largura do selo que está
carregando? (2026-09-07, pedido do usuário olhando a HUD: "os marcadores de
cooldown estão muito pequenos, pode colocar o primeiro começando ali no
primeiro ícone de interromper... esses 5 marcadores podem ficar mais
espaçados".)

O desenho antigo colava o medidor embaixo do primeiro selo VAZIO — dizia
"esta é a carga que está voltando", mas espremia N bloquinhos em 16px. Com a
recarga em 3 viradas dava pra ler; em 5, não dá. Espalhado pela fileira
inteira (36px) cada bloco mais que dobra, e a leitura não se perde: o
medidor começa embaixo do PRIMEIRO ícone e, quando o último bloco acende, o
selo acima acende junto — que é exatamente como o usuário descreveu.

Vale só no DOCK. Na placa acima da cabeça do herói o medidor continua no
selo, porque lá a fileira é minúscula e a leitura é de relance.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Espessura do anel colorido desenhado por dentro da borda do botão. Abaixo de
2 ele some no tema escuro; acima de 5 come a arte do ícone.
(Botão indisponível não precisa de knob próprio: o anel é FILHO do botão, e
o esmaecimento de "sem ouro / sem alvo" já vem pelo `modulate` do pai — ver
MatchUI._update_ui.)
```

<a id="badge-enabled"></a>
## `badge_enabled`

```
DESLIGADO desde 2026-09-05, pedido do usuário ("tem muita informação em cada
botão, acho que podemos tirar o ícone que você criou ali"). Ele estava certo:
o selo era SEGURO enquanto os ícones eram arte de pack, escolhida a dedo mas
ainda assim genérica — se o desenho não convencesse, o glifo no canto
salvava. Com os quatro ícones feitos sob medida no PixelLab (máscara,
bandeira, selo, espadas), a silhueta já carrega sozinha, e aí o glifo virou
um terceiro elemento disputando 42px com o ícone e o preço.

O código fica: se um ícone futuro nascer fraco, é um clique pra ter a rede de
segurança de volta.
```
