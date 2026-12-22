# Notas de `scripts/heroes/hero_charge_rule.gd`

Arquivo NOVO em 2026-09-21: saiu de dentro de `hero_status_strip.gd` quando a
barra de cargas deixou de ficar AO LADO do ouro e virou SUBLINHADO dele.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_charge_rule.gd — a RÉGUA DE CARGAS: o sublinhado vermelho debaixo do
número de ouro, um segmento por carga de INTERROMPER.

──────────────────── POR QUE ELA ENCOLHEU (2026-09-21) ────────────────────
Relato do usuário, com dois prints: "a plaquinha de gold e contador de
interromper... tá achando muito grande. veja quando vou construir fica uma
coisa atropelando outra".

Ele está certo e a conta explica: a faixa antiga era o número (~22px de
mundo) + 4 de respiro + DOIS blocos de 16 com 2 de folga = ~56px, quase a
largura inteira da caixa do herói (64), deitada na MESMA altura em que moram
as barras de vida das torres e o andaime da construção. Duas peças
horizontais compridas na mesma faixa de pixels se atropelam sempre — não é
questão de empurrar offset.

A regra que resolve é a de sempre neste jogo: quando dois rótulos brigam,
TIRE UM E DÊ UM DONO ÚNICO AO ESPAÇO. Aqui o dono é o NÚMERO. A barra parou
de ser uma peça ao lado dele e virou o sublinhado dele: mesma altura de
linha, largura do próprio número. ~56px viram ~22 e a faixa passa a caber
embaixo do herói sem invadir nada.

O que NÃO mudou, de propósito:
  • o corpo do número (strip_gold_size continua 11) — o jogo é de celular, e
    encolher letra pra resolver colisão é o erro que a REGRA ZERO proíbe.
    Quem encolheu foi a barra, não a fonte;
  • o vocabulário: mesmo vermelho do botão INTERROMPER (ChargePips.
    mark_color), mesmo pisca pra "tenho", mesmo enchimento pra "estou
    voltando", mesmo apagado pra "nem começou". Três estados, um por
    segmento — ver o cabeçalho de hero_status_strip.gd, que continua valendo
    inteiro. Só o formato do recipiente mudou.
```

<a id="width"></a>
## `width`

```
A largura da régua é a do PRÓPRIO NÚMERO — é isso que faz as duas leituras
virarem uma peça só em vez de duas peças coladas. Mas o número não pode
MANDAR sozinho, e por dois motivos:

1. PISO ABSOLUTO (strip_rule_min_width). Com UM dígito na tela (ouro 0 a 9, e
   o 0 acontece toda virada em que se gasta tudo) o sublinhado teria ~11px de
   mundo pra caber dois segmentos e uma folga.

2. PISO POR VIRADA (_segment_floor). Este é o que faltou na primeira versão
   (2026-09-21, print do usuário com ouro 5): a régua encolheu pra largura do
   número, o segmento que estava recarregando ficou com ~10px e as CINCO
   viradas da recarga (InterruptChargeTuning.recharge_beats) couberam em 2px
   cada — "não tá dando pra entender direito se tem 3 ou 4". Agora a conta é
   ao contrário: cada virada tem um mínimo de pixels, o segmento é a soma
   delas, e a régua é a soma dos segmentos. Com 2 cargas de 5 viradas dá 30px
   — ainda pouco mais da METADE dos 56 da barra lateral antiga.

A régua para de encolher no maior dos três (número, piso absoluto, piso por
virada) e fica CENTRADA no número quando é maior que ele.
```

<a id="flash-edge"></a>
## `flash-edge`

```
O CONTORNO DO FLASH. A barra antiga tinha 7px de altura e podia receber um
halo arredondado de 2,5px em volta (ver o `_backup` do hero_status_strip) sem
virar borrão. Numa régua de 4px esse halo seria MAIOR que a peça que ele
anuncia — o aviso comeria o dado.

Então o flash virou um fio de 1px clareado em volta do segmento, e só ele:
quando a carga FICA PRONTA (ready_flash) no segmento que acabou de acender, e
quando a recarga ANDA UMA VIRADA (pip_flash) no segmento que está enchendo.
O pisca contínuo da carga na mão continua onde sempre esteve — no alfa do
próprio segmento, não num enfeite em volta.
```

<a id="cuts"></a>
## `cuts`

```
OS ENTALHES: `beats_total - 1` fios escuros ATRAVESSANDO o segmento que está
recarregando, pra a recarga ser CONTÁVEL em vez de só "está enchendo".

Pedido do usuário (2026-09-21): "coloque alguma linha particionando as 5
cargas, não tá dando pra entender direito se tem 3 ou 4 por exemplo — tem
alguma ideia melhor do que linhas particionando?"

A resposta honesta é que a linha É a ideia certa; o que estava errado era o
tamanho. Contar por corte já é o vocabulário desta tela desde 2026-09-06
(ver interrupt_charge_pips.gd, "COMO ELE MOSTRA 3 TURNOS": bloquinhos
separados, um por virada, porque "uma barra lisa diria que está carregando
mas nunca diria em três"). A régua tinha perdido isso ao virar sublinhado —
o enchimento voltou a ser liso. Agora ele volta em degraus.

Duas decisões de desenho:

• CORTE, NÃO FOLGA. Separar por espaço vazio gastaria 4px de régua em nada
  justamente na peça que acabamos de encolher, e deixaria cinco ilhinhas
  soltas em vez de uma barra. O corte é tinta escura POR CIMA: a massa
  vermelha continua inteira e grande (que é o que se lê de longe), e os fios
  só aparecem quando se olha pra contar.

• DE FORA A FORA (strip_rule_cut_overshoot). O corte sobra 1px acima e abaixo
  do corpo da régua. Um fio de 1px que morre dentro de uma massa vermelha lê
  como sujeira de pixel; um que atravessa e encosta no preto da plaquinha lê
  como corte.

HIERARQUIA: entre CARGAS há folga (strip_rule_gap, espaço vazio); entre
VIRADAS há corte (fio escuro). Duas divisões diferentes pra duas contagens
diferentes — sem isso o olho veria dez coisas iguais e não saberia o que
está contando. O segmento vazio e o cheio NÃO levam entalhe: só o que está
voltando tem virada pra contar.
```

<a id="opaca"></a>
## `opaca`

```
NADA AQUI É TRANSLÚCIDO.

Relato do usuário (2026-09-21): "as cargas de interromper tão transparentes,
tá dando pra ver chão... não deixe transparente!"

Duas fontes de transparência, as duas apagadas:

1. A CARGA VAZIA era o vermelho do INTERROMPER com alfa 0,26 (herdado de
   status_pip_charge_empty_alpha, que nasceu pra uma plaquinha pousada em
   cima do SPRITE do herói, onde o fundo é escuro e previsível). Embaixo dos
   pés o fundo é CHÃO — grama clara, terra, pedra — e 26% de vermelho em cima
   de grama não é "carga apagada", é grama avermelhada. Agora é uma COR
   sólida: strip_rule_empty_color, um trilho vermelho-escuro opaco.

2. O PISCA DA CARGA PRONTA andava no ALFA (0,42 a 1,0), então metade do ciclo
   a carga CHEIA também deixava ver o chão — e justo a carga cheia é a que
   precisa gritar. Agora o pisca anda no BRILHO: a cor vai e volta entre o
   vermelho cheio e uma versão escurecida dele (strip_rule_dim_mix mede o
   quanto), sempre com alfa 1. O movimento continua igual; o que sumiu foi o
   buraco.

O entalhe das viradas também ficou sólido: um corte que deixa ver o chão não
está cortando nada.

O que CONTINUA com alfa, de propósito: o fio do flash (_flash_edge). Ele é um
aviso que nasce e morre em fração de segundo — o fade É o efeito, e ele mora
POR FORA do corpo da régua, não por dentro.
```
