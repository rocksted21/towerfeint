# Notas de `scripts/rendering/core_status_pip.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
core_status_pip.gd — o OURO e as CARGAS DE INTERROMPER de um time,
desenhados no VÃO DA DOCK, logo abaixo da barra de vida do núcleo.

─────────────────────── POR QUE ELE SAIU DA CABEÇA DO HERÓI ───────────────
A plaquinha nasceu acima do herói (ver hero_status_pip.gd) porque é ali que
o olho já está: "bater o olho no herói e saber quanto de ouro e carga o
adversário tem" é o mindgame do jogo, e caçar isso no dock do outro não é
leitura, é busca. A informação continua sendo essa — o que quebrou foi o
LUGAR.

Relato do usuário (2026-09-08, com print): "não dá pra ter essa barra, ela
tapa tudo!! tropas e torres, projéteis". Ele está certo, e não é questão de
alfa nem de z_index: a faixa ACIMA do herói é lane. Tropa anda por ali, torre
sobe por ali, projétil cruza por ali. Uma caixa opaca de ~70px de mundo
parada nesse corredor tapa o combate — e o combate é a hora em que ela mais
precisaria ser lida.

A escolha dele: "jogar essa placa pro vão do núcleo mesmo, mas abaixo da
barra de life do núcleo (tendo que subir a barra pra ela ficar mais grudada
ao núcleo)". É o único pedaço de tela do time que NÃO é tabuleiro — o vão
entre Frame_Top e Frame_Bottom da dock, onde o núcleo mora desde 2026-09-06
(ver CORE_POS_BLUE em arcane_feint_match.gd). Nada passa por cima dele, e a
coluna já é "as coisas deste time".

─────────────────────── O VÃO É PEQUENO (a conta) ─────────────────────────
O vão tem 61px de MUNDO (y 60→121, ver o comentário de CORE_POS_BLUE). A
arte do núcleo ocupa uns 24 deles e a barra de vida 9. Com a barra no
offset antigo (+26, quase encostando na moldura de baixo) sobravam 5px — não
cabia plaquinha nenhuma. Por isso o pedido vem em DUAS partes: a barra sobe e
COLA no núcleo (bar_offset.y 26 → 10) e a plaquinha ocupa o espaço que ela
liberou. Quem mexer num tem que olhar o outro.

─────────────────────── SIMETRIA COM A BARRA ──────────────────────────────
"deixe a barra de life e a plaquinha simétricas uma a outra". Então a
plaquinha NÃO tem largura própria: ela usa `bar_width`, o mesmo número da
barra, e o conteúdo se ajusta pra caber dentro (ver _charge_size). Duas
caixas da mesma largura empilhadas sob o núcleo leem como UMA peça — a mesma
ideia que fez a barra casar com a largura da dock em 2026-09-06.

─────────────────────── SEM MOEDINHA, NÚMERO MAIOR ────────────────────────
"pode tirar esse símbolo de ouro que antecede o número de gold e aumentar
mais a fonte do número". O círculo dourado fazia sentido em cima do sprite,
onde a plaquinha pousava em qualquer chão e precisava dizer de quem era o
número. Aqui embaixo o contexto já está dado — é a coluna do time, colada no
núcleo dele —, então o ícone virava só imposto de largura, justamente o que
faltava pro número crescer.

Não desenha nada de regra: lê game.*_gold, GoldLedger e InterruptCharges,
exatamente como a plaquinha do herói lia.
```

<a id="reels"></a>
## `_reels`

```
O caça-níquel do ouro (scripts/heroes/gold_reel.gd) precisa de estado entre
quadros e este arquivo é todo estático — então os dois rolos moram aqui,
chaveados por time. `_owner` é o id da partida viva: quando ela troca (nova
partida, revanche) os rolos são jogados fora, senão o primeiro quadro da
partida nova giraria do ouro final da anterior pro ouro inicial.
```

<a id="gold"></a>
## `_gold`

```
O OURO já com a RESERVA da ordem selada descontada — a mesma conta da
plaquinha do herói (ver hero_nameplate_layer._draw_status_pip e o cabeçalho
de gold_ledger.gd): o cofre só é debitado na virada, mas quem olha a tela
precisa ver o que sobrou de verdade, e o blefe precisa continuar escondido.
```

<a id="charge-size"></a>
## `_charge_size`

```
O selo de carga ENCOLHE pra fileira caber na largura da barra. O tuning é o
TETO, não a promessa: com 2 cargas o selo sai no tamanho cheio, e é só num
teto de cargas maior (ou num ouro de muitos dígitos) que ele aperta. Sem
isto, mudar InterruptChargeTuning.max_charges de 2 pra 4 empurraria a
plaquinha pra fora do vão da dock — e o vão não perdoa (61px de mundo).
```
