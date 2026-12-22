# Notas de `scripts/troops/troop_runner_route.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
troop_runner_route.gd — a rota dos CORREDORES da faixa de virada (2026-09-13,
pedido do usuário).

O QUE MUDOU: a faixa de virada tinha PORTAL próprio de cada lado — a tropa
nascia lá em cima e pontuava no portal do outro. Na prática isso era um
SEGUNDO NÚCLEO, e com o zoom out da revelação a tela ficava com dois pares
deles. O usuário desfez: "o núcleo é um só".

Então a faixa deixou de ser um lugar e virou um CAMINHO. Quando ela abre,
somente a torre construída na zona adjacente produz o reforço que faz a volta
por cima:

    subida ┌──────────── faixa (correndo) ────────────┐ descida
           │                                          │
        núcleo azul                           núcleo vermelho

São cinco pernas: sai de lado do núcleo, sobe pelo flanco, atravessa a faixa,
desce pelo flanco inimigo, entra no núcleo. O golpe é no núcleo DE VERDADE —
não existe mais alvo alternativo.

POR QUE POR FORA DO TABULEIRO: as pernas verticais passariam por cima da zona
de construção (fileiras 0/1 e 6/7 no mapa de lane larga). O usuário pediu que
não atropelassem a zona; andando na margem (climb_margin/dive_margin) o
corredor passa RENTE às torres em vez de por cima — que é o ponto da
mecânica: a torre da borda tem que escolher entre o campo e a faixa, e o meio
para de travar.

VELOCIDADE: 2x a marcha normal (speed_mult), no clipe "run". A faixa abre aos
4 minutos, quando a partida já está empatada — o corredor é o que fecha o
jogo, então ele não pode andar no mesmo passo de quem está preso no meio.

ALTURA: `route_row` é fileira ABSOLUTA e passa por cima de lane+wide_offset
(ver MatchGeometry._troop_visual_row). Tinha que ser assim: metade da rota
acontece FORA de qualquer lane, e wide_offset é 0..1 dentro de uma.
```

<a id="points"></a>
## `_points`

```
Recalculado todo quadro em vez de guardado no nascimento, e por dois motivos:

  • o núcleo é uma CENA do usuário (NucleoP1/NucleoP2) e o HitBox dela pode
    mudar de lugar no editor — a rota tem que seguir, não decorar;
  • a faixa pode abrir no NORTE ou no SUL (sorteio), e o corredor que já
    estava andando quando ela abriu precisa achar o rumo novo sozinho.

Custo: duas consultas ao CoreHitbox por corpo por quadro, e as duas saem do
cache estático dele.
```

<a id="cells-to-finish"></a>
## `cells_to_finish` (2026-09-23)

```
Quanto falta, em CÉLULAS, pelo resto da rota até o núcleo (perna atual + as
seguintes). Existe pra RETA FINAL do INTERROMPER (InterruptFinalStretch): o x
do corredor sozinho não serve de régua, porque ele desce pelo flanco POR FORA
do tabuleiro e encosta pelas costas do núcleo — no meio da descida o x dele
já está "além" da linha de chegada da marcha normal. Recalcula os cantos na
hora (_points), pelo mesmo motivo de advance(): o HitBox do núcleo pode mudar.
```
