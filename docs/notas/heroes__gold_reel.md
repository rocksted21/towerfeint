# Notas de `scripts/heroes/gold_reel.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
gold_reel.gd — o número de OURO da plaquinha do herói vira um CAÇA-NÍQUEL
quando muda (2026-09-07).

─────────────────── DE ONDE VEIO ───────────────────
A aposta espelhada (scripts/match/feint_stake.gd) criou quatro momentos em
que o ouro salta sozinho, sem ninguém clicar em nada: a caução saindo, a
caução voltando, a mordida sendo cobrada e o blefador sendo pago. Eu tinha
anunciado isso com avisos flutuantes ("+40" subindo da célula), e o usuário
cortou: "vamos remover esses ColorRects que você fez, vamos fazer um efeito
na PRÓPRIA PLACA do herói — não é melhor? O zoom já vai estar ali. Fazer o
número girar de cima pra baixo tipo máquina caça-níquel, igual ao que temos
no início do jogo. Quando ganhar gira normal, quando perder gira em
vermelho."

Ele está certo por um motivo que o aviso flutuante nunca resolveria: o
número que interessa É o da placa. Um "+40" subindo em outro canto da tela
obriga o jogador a somar duas informações que já estão brigando pela atenção
dele no meio da cena do blefe. Animar o próprio número junta as duas numa
coisa só — o valor novo chega DE DENTRO do lugar onde ele já ia olhar.

E a referência dele é a do jogo: o caça-níquel do Turno Zero
([[project_turno_zero_um_evento]]) já ensinou esse rolo na primeira tela da
partida. Reusar o mesmo gesto pro ouro é vocabulário, não enfeite.

─────────────────── COMO ELE GIRA ───────────────────
Sem clipping: Godot não recorta desenho solto dentro de um `_draw`, e um
ColorRect por cima pra mascarar seria justamente o tipo de peça que ele
mandou tirar. O rolo é feito com DOIS números deslizando na vertical, o
velho saindo e o novo entrando, os dois apagando conforme se afastam da
linha. Lido de longe é uma roleta; de perto é honesto sobre o que faz.

SENTIDO: ganhando, o número novo entra POR CIMA e empurra o velho pra baixo
(a leitura de "caiu dinheiro na conta", igual à roleta). Perdendo, o rolo
corre ao contrário e o novo entra por baixo — o gesto invertido já avisa
antes da cor.

COR: ganhando mantém o dourado da placa; perdendo, o rolo inteiro passa pelo
vermelho e volta ao dourado no fim. O vermelho é do MOMENTO, não do estado:
um saldo negativo permanente não fica vermelho pra sempre, senão a cor deixa
de significar "acabou de te custar caro".

─────────────────── TEMPO DE PAREDE ───────────────────
Como toda animação desta cena (ver scripts/match/hero_stun.gd), o rolo corre
no relógio de PAREDE: o dinheiro muda no meio de congelamentos (o
cancelamento congela o mundo) e um giro parado no ar seria pior do que
nenhum giro. [[feedback_frozen_block_wall_clock]].
```

<a id="sync"></a>
## `sync`

```
Confere o valor de verdade e dispara o giro quando ele mudou. Chamado todo
quadro pela placa — barato, e é o que dispensa qualquer sinal.

A PRIMEIRA leitura NÃO gira: a placa nasce com o ouro inicial da partida, e
girar ali seria anunciar uma mudança que não houve.
```

<a id="bloco-3"></a>
## `bloco-3`

```
O TILINTAR (UI/Moeda e UI/MoedaPerda no AudioManager) — SÓ no blefe.

O rolo gira em toda mudança de ouro, mas soar em toda mudança encheu a
partida de tilintar: renda de cada virada, cada torre comprada, cada
ação. O usuário cortou, e a regra que sobrou é a certa — o som marca o
momento em que o dinheiro muda de dono por causa de uma LEITURA, que é o
único em que ele conta uma história. Ver game.cue_gold_reel.

_play_ui_local e não o de rede: os dois lados já veem o próprio ouro
mudar por conta (o retrato traz o valor), então mandar pela rede tocaria
duas vezes na mesma máquina.
```

<a id="settle"></a>
## `settle`

```
Assenta o rolo num valor SEM girar e SEM som — pro caso em que o número muda
em rampa, quadro a quadro, e girar seria ruído: a CENA DE PAGAMENTO DO LEILÃO
(auction_payout_scene.gd), onde cada moeda que voa tira/põe ouro na placa.
Consome a deixa junto, senão ela fica pendurada e toca no próximo salto.
```

<a id="draw"></a>
## `draw`

```
Desenha o número (girando ou parado) e devolve a COR que o resto da linha do
ouro deve usar — a moedinha ao lado acompanha o vermelho da perda, senão a
dupla se contradiz no mesmo instante.

`draw_text` é o desenhador da placa (NameplateText.draw fechado num Callable
pelo chamador), pra este arquivo não precisar conhecer fonte, contorno nem
shader — ele só sabe ONDE e COM QUE COR.
```

<a id="spin-seconds"></a>
## `spin_seconds` / `travel_ratio` (2026-10-01)

Viraram var por rolo (padrão = as consts de sempre, a plaquinha não muda). O
painel de OURO lateral usa os do `gold_flow_fx_tuning.tres` (giro 0,5 s, curso
0,6 da fonte): abate a cada meio segundo deixava o giro de 0,9 s sempre rodando,
e 1,15 fonte de curso saía da linha de 50 px. Ver docs/notas/ui__gold_flow_fx.md.
