# Notas de `scripts/heroes/hero_nameplate_fold.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_nameplate_fold.gd — o NOME DO HERÓI SE RECOLHENDO enquanto ele age.

Pedido do usuário 2026-09-04: "quando o herói estiver fazendo uma ação —
construir, feint, upgrade, seja lá o que for — tirar o nome dele de lá,
deixar apenas a caixa com dinheiro e vida; e fazer o nome se recolhendo de
forma bonita, daí quando ele estiver se movendo pra base o nome volta,
bonito também".

─── POR QUE UM ARQUIVO SÓ PRA ISSO ───
Mesma regra do resto da placa (ver hero_status_pip.gd): o
hero_nameplate_layer.gd é dono do ESTADO (que herói é, que time, qual o
calor do hino) e da montagem; a letrinha e a matemática de cada efeito
moram fora. Aqui mora só uma pergunta: "com este tanto de recolhimento,
onde e com que opacidade cai cada letra?".

─── COMO A ANIMAÇÃO É ───
As letras somem de FORA PRA DENTRO, cada uma um pouco depois da anterior
(ver `stagger`): as pontas da palavra puxam pro meio, afundam de leve na
direção do floreio e apagam, até sobrar só a plaquinha de ouro/vida — que
nunca se move, porque é informação de jogo e informação de jogo não pode
dançar. Voltar é a MESMA conta em marcha à ré (o valor de recolhimento é
perseguido, não é tween disparado por evento), então o nome renasce do
meio pras pontas sem uma linha a mais.

─── POR QUE NÃO MEXE NA REDE ───
O "está agindo" é `hero_animation[team].mode == "attack"`, que já viaja no
retrato (ver net_match.gd) e que o cliente ainda recalcula sozinho a cada
frame (game._update_animation_state, chamado também no client_process). O
recolhimento é desenho puro em cima de estado que já existia dos dois
lados: online funciona sem campo novo de protocolo.
```

<a id="letter-progress"></a>
## `letter_progress`

```
O quanto ESTA letra já se recolheu, 0 a 1. `d` é a distância dela ao centro
da palavra normalizada (1 nas pontas, 0 no meio): quem está na ponta começa
no instante 0, quem está no meio só começa depois de `stagger` do caminho —
é isso que dá o "enrolando pra dentro" em vez de a palavra toda sumir de
uma vez.
```

<a id="draw-word"></a>
## `draw_word`

```
Desenha a palavra levando o recolhimento em conta. Com `fold` zerado é
EXATAMENTE a chamada que o layer fazia antes (palavra inteira de uma vez,
ondulação e halo por conta do NameplateText) — o caminho caro só existe
enquanto a placa está se recolhendo de fato.
```

<a id="middle"></a>
## `middle`

```
Meio da palavra em ÍNDICE (e não em pixel) porque a distância que
escalona o atraso é contada em letras: a Press Start 2P é monoespaçada,
as duas medidas batem, e em índice a conta não depende do tamanho de
fonte do momento (a placa cresce no auge do hino).
```
