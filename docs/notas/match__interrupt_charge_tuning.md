# Notas de `scripts/match/interrupt_charge_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
interrupt_charge_tuning.gd — os números das CARGAS DE INTERROMPER num
Resource próprio, editável pelo Inspector sem mexer em código (regra do
projeto: valor de tuning vira .tres, não const espalhada pelo script).
Instância padrão em res://tuning/interrupt_charge_tuning.tres.

─────────────────── POR QUE ISTO EXISTE (2026-09-06) ───────────────────
O usuário: "o CORE do nosso jogo é feint e interrupt, e eu não estou vendo
isso no jogo — a gana de montar e upar torre é maior. Eu sinto que se eu
ficar ocioso guardando ouro pra cancelar, meu exército fica defasado".

Ele está certo, e o problema NÃO era o preço do INTERROMPER — era a MOEDA.
Torre é JUROS: 20 de ouro que cospe tropa toda virada até o fim da partida.
INTERROMPER é CONSUMO: 50 de ouro que não deixa nada em pé. Enquanto os dois
saírem da mesma carteira, guardar ouro pra cancelar é matematicamente pior, e
nenhum preço conserta isso: a 50 ninguém usa, a 15 todo mundo cancela tudo.

E tem o dominó: se ninguém interrompe, O BLEFE NÃO VALE NADA. O feint só é
jogada quando cancelar é um reflexo barato do outro lado da mesa.

A correção é separar a moeda. Interromper passa a custar CARGA — um recurso
que não compra torre, não vira renda e não tem nada melhor pra fazer. Torre e
cancelamento param de disputar o mesmo ouro e passam a ser dois eixos.

─────────────────── O LOOP QUE FECHA O CORE ───────────────────
Blefe MORDIDO devolve carga pra quem blefou (feint_bite_reward). É a peça que
faltava: até hoje blefar bem só fazia o outro perder ouro — uma punição sem
recompensa, invisível dois turnos depois. Agora blefar bem te dá MUNIÇÃO pra
interromper a torre de verdade dele. O loop fecha:
    blefo -> ele morde -> ganho carga -> cancelo o upgrade real dele.
É esse ciclo, e não o preço, que faz o feint aparecer na partida.

─────────────────── NADA DISTO FOI JOGADO ───────────────────
São os números da conta (ver [[feedback_no_game_testing]]). O Inspector
existe justamente pra ajustar depois de sentir na mão.
```

<a id="starting-charges"></a>
## `starting_charges`

```
─────────────────────────── ESTOQUE ───────────────────────────
Com quantas cargas completas cada herói entra na partida. O padrão é ZERO,
com três PIPs já preenchidos na primeira recarga de cinco. A primeira carga
fica pronta depois de duas viradas; `max_charges` continua em 2.
```

<a id="recharge-beats"></a>
## `recharge_beats`

```
─────────────────────────── RECARGA ───────────────────────────
Quantas VIRADAS até a próxima carga voltar. O relógio só corre quando falta
carga (ver InterruptCharges.on_beat_start) — parado no teto, não adianta.

Era 3 e o usuário achou rápido demais jogando (2026-09-07: "o cooldown de 3
turnos tb está mto rápido"). Com 5 e a virada em ~17s (10 de decisão + 7 de
combate, ver TurnPhaseTuning), a carga volta a cada ~85s — perto de uma por
minuto e meio. É o número que faz a segunda carga ser um ESTOQUE de verdade
(gasta as duas e você fica desarmado um bom tempo) em vez de um respiro que
se repõe sozinho antes de fazer falta.
```

<a id="feint-bite-reward"></a>
## `feint_bite_reward`

```
────────────────── O BLEFE MORDIDO (o coração disto) ──────────────────
O prêmio do blefe mordido virou o ATORDOAMENTO logo abaixo, e estes dois
números de carga foram a ZERO em 2026-09-07 — de propósito, e não por
desistência.

Três prêmios pela mesma leitura (o blefador ganha carga, o mordido perde
carga E o mordido perde a virada) por um feint de 10 de ouro decidia a
partida sozinho. E o usuário jogando não conseguia LER nenhum dos dois de
carga: eles acontecem num selo de 14 pixels, e o efeito só aparece dois
turnos depois, quando ninguém mais liga a causa ao efeito.

Ficou UM prêmio, e é o que se enxerga: o herói dele para de pé com estrela
na cabeça e o dock apaga. Ver scripts/match/hero_stun.gd.

Cargas que o BLEFADOR ganha quando alguém cancela um feint dele. Voltar isto
a 1 recoloca o prêmio de carga POR CIMA do atordoamento — só faça junto de
baixar feint_bite_stun_beats a 0, nunca os dois ligados.
```

<a id="feint-bite-penalty"></a>
## `feint_bite_penalty`

```
Cargas EXTRAS que quem mordeu o blefe perde, além da que ele já gastou no
cancelamento. Nasce em 0: a punição de morder já é a carga gasta à toa MAIS a
carga que o outro ganhou — um swing de 2 numa economia cujo teto é 2. Subir
isto pra 1 faria uma mordida custar a partida inteira de cancelamento, o que
desencoraja interromper — que é o hábito que estamos tentando CRIAR. Segue
em 0, agora com um motivo a mais: quem morde já perde a virada inteira.
```

<a id="bloco-6"></a>
## `bloco-6`

```
─────────── O TROCO DO RITUAL CANCELADO (2026-09-07) ───────────
Quanto do OURO do ritual cancelado volta pro dono, de 0 a 1.

─── A CONTA QUE O USUÁRIO FEZ JOGANDO ───
"Eu tenho 40 de gold e construo uma torre de alcance que custa 40, então
zerei. O outro herói vem e dá interromper em mim: eu fico zerado de
dinheiro. Se ele morde um feint, ele fica atordoado UM turno e se recupera
rápido. Está muito mais fácil eu ficar spamando interromper do que ficar
pensando em quando dar feint."

Ele está certo, e dá pra escrever a assimetria em números. Com a renda em
20/virada (EconomyTuning.income_early):
  • INTERROMPER CERTO: a vítima perde 40 de ouro (DUAS viradas de renda)
    MAIS a virada que gastou canalizando. ~3 viradas de estrago.
  • INTERROMPER ERRADO: quem mordeu perde UMA virada (o atordoamento).
E, do jeito dele dizer: A PUNIÇÃO DE QUEM É CANCELADO É SEMPRE O PREÇO DA
TORRE QUE ELE ESTAVA FAZENDO — quanto mais ambicioso o lance, mais cara a
punição —, enquanto o risco de quem cancela é FIXO numa virada, custe o
alvo 20 ou 50. Quem cancela nunca escolhe o próprio risco; quem constrói
escolhe o risco dos dois.

Três contra um. Com esse placar, cancelar tudo o que se vê é a jogada
matematicamente certa, e o blefe — que é o CORE do jogo — vira decoração.
Todo o trabalho de 2026-09-06 (a carga) foi pra fazer o cancelamento
acontecer; o efeito colateral foi ele acontecer DEMAIS.

─── E POR QUE ELE FICA EM ZERO ───
O usuário RECUSOU o troco no mesmo dia, e a recusa é melhor que a proposta:
"se eu for receber o gold de volta toda vez que for cancelado, então perde a
emoção, perde a adrenalina de construir ou não — vira algo banal". Está
certo: o medo de perder a torre cara É o jogo. Uma apólice de seguro contra
o cancelamento apaga a decisão de arriscar o lance grande, que é a decisão
mais interessante da virada.

O caminho certo é o que ele apontou: fazer A MESMA CONTA AO CONTRÁRIO — quem
morde o blefe paga o preço da torre que o blefe fingia ser (podendo ficar
NEGATIVO no banco), em vez da vítima ser ressarcida. Ver o bloco APOSTA
ESPELHADA logo abaixo.

Fica em 0.0 e o parâmetro sobrevive só como alavanca: se um dia a aposta
espelhada não bastar, meio troco (0.5) é o freio de emergência, e o texto
acima é o registro de por que ele não é a primeira escolha.

─── POR QUE O TROCO NÃO VIROU UM STUN MAIOR ───
Dava pra igualar subindo o castigo pro lado errado (2 ou 3 viradas de
atordoamento), mas aí a partida inteira passa a ser decidida por uma leitura
só, e um erro de novato custa o jogo. Devolver o ouro iguala pelo outro
lado, e o que sobra é uma frase que se explica sozinha:

    VOCÊ APOSTA UMA VIRADA CONTRA UMA VIRADA.

Certo, o adversário perde a virada. Errado, você perde a sua. Espelhado, e é
exatamente o duelo de leitura que o jogo quer vender.

Isto NÃO desfaz o "CANCELAR É APAGAR" de 2026-09-05: o ritual continua
morrendo (some da vaga ativa e da de pausa, o herói recomeça do zero). O que
muda é só que a vítima não sai FALIDA além de atrasada — ela tem o ouro pra
tentar de novo na virada seguinte, que é o que faz o castigo ser uma virada
e não três.

1.0 devolve tudo (o desenho descrito acima). 0.5 devolve metade, se a
simetria total deixar o INTERROMPER fraco demais na mão. 0.0 é o
comportamento de antes.

O BLEFE MORDIDO não entra aqui: quem blefou pagou o feint de propósito, e
esse ouro é a aposta dele — devolver seria dar o prêmio E o troco.
```

<a id="feint-bite-stun-beats"></a>
## `feint_bite_stun_beats`

```
─────────── O ATORDOAMENTO (o prêmio do blefe, 2026-09-07) ───────────
VIRADAS que o herói de quem MORDEU o blefe passa atordoado: dock travado,
sem construir, sem upar, sem interromper e sem ultimate, com a animação de
stun rodando em cima dele. Mecânica em scripts/match/hero_stun.gd.

1 é o número certo, e é preciso: quem foi atordoado na virada N perde a
janela de decisão da N+1 inteira e volta na N+2 (o relógio desconta no
COMEÇO da virada, ver HeroStun.on_beat_start). O usuário desenhou a conta
sozinho: "se eu tenho 40G, uso feint 10G e consigo fazer ele cair no feint,
no próximo turno é garantido eu upar uma torre ou criar uma, ou profanar".
Uma virada livre com 30 de ouro na mão é exatamente isso — grande o
bastante pra valer o blefe, curta o bastante pra não ser a partida.

─── POR QUE CAIU PRA 0 (2026-09-07, jogando) ───
O usuário: "o stun de 1 turno não está sendo efetivamente bom na gameplay. O
que acontece é que eu queria gerar uma vantagem pra quem fez o feint, ele
poder construir — mas quando se faz o feint, a construção para de evoluir.
Ou seja, dá na mesma que ser interrompido."

Ele está certo, e o motivo é estrutural: o BLEFE É A AÇÃO DA VIRADA do
blefador. O herói só faz uma coisa por vez, então blefar já custa a ele a
mesma virada que o atordoamento custava ao outro. Um turno contra um turno:
o castigo se anulava sozinho e sobrava só a encenação.

...MAS O DIAGNÓSTICO PARTIA DE UMA PREMISSA QUE ELE MESMO DERRUBOU minutos
depois: "ah não, eu confundi! Realmente o blefe não pode continuar a
construção, pois é um blefe. Isso foi erro meu."

Sem essa premissa a conta se inverte, e a inversão é o que decide o número:

  • STUN 0 (só a virada da mordida): na fase de combate o dock já está
    travado, então sobram INTERROMPER e ULTIMATE — e quem mordeu ACABOU de
    gastar a carga do interromper. Na prática o castigo só impede o
    ultimate. Palavras dele: "então o stun no turno apenas vai servir só pra
    ele não usar o ultimate né". Quase nada.
  • STUN 1: o blefador gasta a virada N blefando, o mordedor perde o resto
    da N e a N+1 inteira. É a virada em que a torre finalmente sai.

E o prêmio precisa desse tamanho porque BLEFAR JÁ É CARO: o blefador não
constrói naquela virada E perde a aposta inteira se ninguém morder (um blefe
de especial ignorado custa 50 mais a virada, ver
scripts/match/feint_stake.gd). Risco desse tamanho pede prêmio desse
tamanho, senão ninguém blefa e o core do jogo volta a não aparecer — que é
exatamente o problema que esta pasta inteira existe pra resolver.

0 continua sendo um valor válido ("só a virada atual") pra comparar na mão.
2 seria fatal: com a recarga em 5, dois turnos parados é quase toda a janela
entre uma carga e outra.
```

<a id="feint-miss-stun-enabled"></a>
## `feint_miss_stun_enabled`

```
─────────── O OUTRO LADO DO CASTIGO: BLEFE IGNORADO (2026-09-07) ───────────
Pergunta do usuário, ao tirar as punições de ouro dos dois lados: "se eu dou
feint e não sou interrompido, eu tomaria stun também? Deixando equilibrado
tanto pra feint quanto pra interromper? Acho que sim."

Sim, e é o que torna a mesa simétrica de verdade agora que o ouro saiu da
conta. A regra fica de uma frase só:

    QUEM ERRA A LEITURA PERDE A VIRADA SEGUINTE. OS DOIS ERRAM IGUAL.

  • MORDEU um blefe → atordoado (era o único castigo que existia).
  • BLEFOU e ninguém mordeu → atordoado também.

Sem isto, tirar o ouro da conta deixaria o blefe GRÁTIS: o pior caso de
blefar seria "não aconteceu nada", e a jogada certa passaria a ser blefar
toda virada em que não se constrói — o oposto do que o blefe deveria ser,
que é uma aposta.

O mesmo número dos dois lados (feint_bite_stun_beats), de propósito: duas
variáveis convidariam a desbalancear sem querer justamente a coisa que este
bloco existe pra manter igual. Se um dia um lado precisar pesar mais que o
outro, a variável nova entra aqui, com o relato do playtest que a pediu.
```

<a id="bloco-9"></a>
## `bloco-9`

```
A COMEMORAÇÃO não tem número: quem blefou dança até o FIM DA VIRADA em que
mordeu, e na seguinte volta pra base normalmente (pedido do usuário,
2026-09-07). Ela nasceu sem fim nenhum — e aí o vencedor ficava plantado a
virada livre inteira e parecia atordoado junto. Depois teve um prazo em
segundos, que era arbitrário e cortava a dança no meio de uma fase.

Amarrar na VIRADA acerta as duas pontas de graça: a dança dura exatamente o
que sobra do combate em que ele venceu o blefe, e a virada livre que ele
ganhou começa com o herói livre pra sair. Ver HeroStun.celebrating.
```

<a id="ai-charge-value-gold"></a>
## `ai_charge_value_gold`

```
─────────────────── QUANTO A IA ACHA QUE UMA CARGA VALE ───────────────────
Em OURO, e só pra a conta da IA fechar (ver ai_brain._add_interrupt_options /
_add_feint_options). A IA compara opções numa escala de ouro; se a carga
valesse 0 ali, cancelar viraria lucro garantido e ela cancelaria tudo o que
visse — que é o extremo oposto do problema que estamos consertando.

35 = quase o preço antigo do INTERROMPER (50) descontado por não sair da
carteira de construção. Subir isto deixa a IA mais avarenta com carga
(guarda pro alvo grande); baixar deixa ela mais gatilho-leve.
```

<a id="overcharge-enabled"></a>
## `overcharge_enabled`

```
──────────────── A VÁLVULA DE OURO (desligada por ora) ────────────────
A ideia original do usuário incluía atropelar a recarga pagando ouro ("caso
eu queira usar de novo e o cooldown estiver 2/3, eu pago 10 de ouro"). Ele
mesmo pediu pra deixar de fora nesta primeira passada: "acho melhor começar
com o mais básico".

O caminho está pronto e desligado. Com `overcharge_enabled` em true, quem
está sem carga ainda pode interromper pagando
`overcharge_gold_per_beat × viradas que faltam pra recarga` — 3 viradas
restantes custam o triplo de 1, então furar a fila logo depois de gastar é
caro e furar quase no fim é troco. Com false (o padrão de hoje), sem carga é
sem interromper, ponto.
```

<a id="feint-bite-hardens"></a>
## `feint-bite-hardens`

```
A MENTIRA ENDURECE (2026-09-23). Blefe mordido não desaba: a obra fingida FECHA
no golpe, cobrando o preço de verdade, e o mordedor não é mais atordoado (perde
só a carga). Desligar esta chave devolve o comportamento antigo — mentira vira
cacos e quem mordeu perde a virada seguinte. O desenho inteiro, com as três
condições que o seguram, está em docs/notas/rituals__feint_hardening.md.
```

<a id="feint-bite-bonus-wave"></a>
## `feint-bite-bonus-wave`

```
A LEVA DO GOLPE (2026-09-23). A obra que endureceu nasce no MEIO do combate e
perde a leva daquela virada; ela fica devendo, e despeja DOBRADO na primeira
virada dela, junto com todas as outras. Mesmo truque do JUNTAR e dos GÊMEOS
(duplicar reinforcement_levels), então o desencosto dos irmãos já vem de graça
pelo sibling_index.

POR QUE NÃO NA HORA: a primeira versão despejava no instante do golpe, e ele
cortou com o motivo certo — "o player pode interromper de último segundo, sem
tropas no campo quase, aí ele pode lidar melhor com as tropas que nascem". Leva
solta no fim do combate é leva morta: nasce sozinha e o inimigo limpa. Junto com
a massa, ela pesa.

Desligar devolve a torre a uma leva simples, como qualquer torre nova.
```

<a id="final-stretch-enabled"></a>
## `final_stretch_enabled` — A RETA FINAL (2026-09-23)

```
INTERROMPER FECHA NA RETA FINAL (ver InterruptFinalStretch e
docs/notas/match__interrupt_final_stretch.md). Três números:

  final_stretch_enabled       liga/desliga a regra inteira (pra comparar num
                              playtest sem trocar de build).
  final_stretch_cells  2.0    células antes da linha de chegada
                              (CoreHitbox.near_edge_column) em que a reta
                              final começa. 2 = até dois grids da chegada.
                              Medido em CÉLULA, não em pixel.
  final_stretch_scan_seconds  0.5 de JOGO entre uma olhada e outra no campo
                              (2x por segundo). Baixar só se a tropa estiver
                              atravessando a célula entre duas olhadas.

Mora aqui e não num .tres novo porque é regra do INTERROMPER — quem mexe em
carga/stun/endurecer já abre este arquivo.
```

<a id="feint-enabled"></a>
## `feint_enabled`

2026-09-26, fim de uma noite inteira de playtest e vai-e-volta: *"esse mentir
eu quero que tira... tá complicando o jogo!!"*. Desligado no .tres; o código
fica dormente. Quem pergunta é `game.feint_off()` (fachada), que junta esta
chave com o HERÓI EM CAMPO. Com ela desligada:

- barra VERDADE/MENTIRA sem o lado MENTIRA, frase sem "OU MENTIR", menus sem
  cartão ciano (tudo via `game.feint_coached_out()`);
- `FeintAffordability.can_bluff` sempre falso;
- IA não blefa e não desconfia (`AiBrain._add_feint_options`, `bluff_belief`);
- host recusa intenção `feint*` do cliente (`NetMatch._translate_intent`);
- relógio perde a FICHA DO RIVAL (máscaras);
- aula fecha no FINALE logo depois do INTERROMPER.

O INTERROMPER continua (1 carga, 3 viradas). Backup em
`../backups/mentir-fora-2026-09-26/`.

<a id="interrupt-enabled"></a>
## `interrupt_enabled` — ROMPER adormecido (2026-09-29)

Pedido dele depois de jogar contra a IA: o jogo "tá frenético, dá pra fazer tudo mas
tem que ter bastante atenção"; o ROMPER (5 de mana, janela de 5 s em cada obra do
rival, barra cinza sempre à vista) era "mais uma coisa pra ficar pensando". Fica
dormente, não apagado: "quem sabe vira skill de um herói futuro".

Default `false` no SCRIPT (o .tres ficou intocado); ligar = marcar no Inspector do
`tuning/interrupt_charge_tuning.tres`. Quem pergunta é `InterruptCharges.dormant()`:
- `can_spend` falso e `charges` 0 → IA não rompe nem teme ser rompida (AiBrain;
  CAPATAZ era uma exceção removida em 2026-10-01), host recusa pedido do cliente
  (NetMatch usa `can_spend`);
- `CardRules.ids` sem "interrupt" → a barra ROMPER na obra não nasce;
- ícone do ROMPER sai do 5º pip (`mana_cost_row.gd`); botão velho do canto escondido
  (`match_ui_hud.gd`); `OrderPlanning._interrupt_now` sai calado.
Sobra de propósito: o brilho dos pips na barra CHEIA (lia "dá pra pagar o ROMPER",
agora lê só "cheia"). Exceção conhecida: o boneco da partida de ensino ainda ganha
carga pra fechar a lição (guia dormente desde 09-28).

Backup: `../backups/romper-adormecido-2026-09-29/`. Não conferido rodando.
