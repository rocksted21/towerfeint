# season_screen.gd — a tela TEMPORADA

<a id="cabecalho"></a>
## `cabecalho`

```
Feita em 2026-09-21. A linha "TEMPORADA 1   13 DIAS" existia debaixo do botão
RANQUEADA e ele reprovou: "tá sem graça, tem que criar um botão de temporada".
A linha virou BOTÃO e abre esta tela.

Arquivos: scripts/ui/season/season_screen.gd (a cena, os dados),
scripts/ui/season/season_layout.gd (o desenho), scenes/ui/Season.tscn.
Os números vêm do autoload Ranking e de RankedSeason
(ver docs/notas/ranking__season.md).

Ordem da tela, de cima pra baixo: relógio, você, prêmios, top 3. É a ordem
da urgência — não da explicação.
```

<a id="relogio"></a>
## `relogio`

```
O prazo é a primeira coisa, em corpo 34: temporada É prazo, e prazo é o que
faz voltar amanhã. Nos últimos 5 dias ele troca pra "ACABA EM 3 DIAS" e fica
dourado sozinho (RankedSeason.urgent).

Embaixo, uma linha só explicando a virada: "DEPOIS TODO MUNDO CAI 600". Não
tem parágrafo nenhum nesta tela de propósito — ninguém lê (REGRA DE OURO).
```

<a id="quase-la"></a>
## `quase-la`

```
Faixa + pontos, uma barra até o próximo degrau e "+75 PTS PRA OURO". É o
"quase lá" que paga mais uma partida. Na última faixa a linha vira
"NO TOPO DA ESCADA" — barra cheia parada é pior que barra nenhuma.

Embaixo, PICO e o V/D DA TEMPORADA (`season_wins`; as derrotas são
`season_matches - season_wins`). O V/D de sempre, da vida toda, continua na
tela RANKING — são dois números diferentes e não podem aparecer juntos.
```

<a id="garantido"></a>
## `garantido`

```
A tabela de prêmios é o coração da tela, e o motivo é o PICO: como o prêmio
sai do maior ponto que você alcançou, tudo abaixo dele JÁ É SEU e não tem
como perder. As faixas até o pico saem acesas com o selo "SEU"; as de cima,
apagadas.

Isso não é enfeite — é exatamente o que tira o medo de jogar no fim da
temporada, que é o problema que o prêmio-pelo-pico existe pra resolver
(ver ranking__season.md#pico). Dizer "você já garantiu" faz o jogador
arriscar; deixar ele achar que pode perder faz ele parar.

O selo é "SEU" e não "GARANTIDO" porque cabe na linha em corpo 17 (REGRA
ZERO: não cabe grande = encurta o texto, nunca a fonte).
```
