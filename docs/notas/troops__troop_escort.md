# Notas de `scripts/troops/troop_escort.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
troop_escort.gd — A ESCOLTA (2026-09-14).
```

─── A IDEIA (do usuário) ───
"Eu pensei em algo diferente... uma tropa de alcance ser a guarda-costas de uma
tropa melee. Se aquela melee conseguiu avançar, ela avança junto pra não deixar
ela morrer sozinha lá."

Ela nasceu como resposta ao ENTUPIMENTO do alcance: com a faixa virando trilho
(ver [[troops__troop_band_lock]]), vários atiradores da mesma faixa paravam no
MESMO ponto — todos na linha de tiro, um em cima do outro, atirando do mesmo
pixel enquanto a porrada brigava uma casa à frente.

─── POR QUE ESTA RESOLVE E A FILA NÃO ───
As três alternativas descartadas (linha escalonada por posto, teto de
atiradores por faixa, vaga de tiro por alvo) eram regra de FILA: arrumavam o
desenho sem dar motivo pro atirador andar. A escolta dá um DONO a cada
atirador, e como cada melee está num x diferente, os atiradores se espalham
pela coluna sozinhos — o desentupimento é consequência, não regra.

E ela conserta o outro lado do mesmo problema: a porrada que vencia a briga e
ganhava terreno (a investida pós-vitória, ver `TroopPathing.POST_WIN_*`) ia
sozinha pra frente enquanto o tiro ficava parado lá atrás, fora de alcance.

─── O PAR, SEM ESTADO ───
Duas colunas da mesma faixa, ordenadas do mais avançado pro mais atrasado, e
contando **só quem está à frente de quem pergunta** (ver o bloco final): os
atiradores e os melees. O atirador de posto N guarda o melee de posto N.
Ninguém guarda "meu dono" no dicionário — e é de propósito: `game.troops` é
trocado INTEIRO pela rede (`net_match`), e qualquer referência guardada de um
quadro pro outro vira ponteiro pra um corpo que não existe mais. Recalcular é
mais barato que validar.

Consequências de graça: melee morreu → o posto some e todo mundo re-adota no
quadro seguinte; se sobrar atirador, ele não recebe um segundo posto atrás do
mesmo melee e segue marchando para o núcleo; faixa sem melee nenhum →
`plan_for` devolve vazio e todos os alcances seguem livres.

─── UM GANCHO SÓ ───
`TroopPathing._movement_is_blocked`, no topo. `FOLLOW` devolve "não está
bloqueado" (anda mesmo com inimigo dentro do alcance — é este o ponto: não
deixar o melee sozinho), `HOLD` devolve "bloqueado" (espera), e `FREE` cai na
regra de sempre. Nada de mexer na mira: o atirador continua atirando em quem
entrar no alcance dele, andando ou parado.

─── KNOBS ───
`res://tuning/troop_escort_tuning.tres`. `gap_cols` é a distância de escolta;
`follow_slack_cols` é a folga que impede a correção quadro a quadro (sem ela o
atirador treme no lugar); `hold_when_ahead = false` deixa ele só correr atrás
do melee, sem nunca esperar; `enabled = false` devolve o empoçamento de antes.

<a id="nunca-espera-por-quem-esta-atras"></a>
## NUNCA ESPERA POR QUEM ESTÁ ATRÁS (mesmo dia, 1º bug em campo)

─── A RECLAMAÇÃO ───
"Que merda é essa, os de alcance quando não tem tropa base ou elite ficam
parados... É PRA ELES ANDAREM!!! Tão morrendo pra torre inimiga à toa."

─── O QUE ACONTECIA ───
O par é por ordem de marcha, e a faixa sempre tem um melee "mais avançado" —
inclusive quando o único melee vivo acabou de NASCER lá na base. O atirador que
já estava lá na frente adotava esse recém-nascido, via o ponto de escolta atrás
de si e dava `HOLD`: congelava no meio do campo esperando um melee que nunca
chegava (ele nasce longe e ainda para pra brigar no caminho). Da cadeira do
jogador é exatamente "não tem melee aqui e o atirador tá parado apanhando".

Piora o quadro que a torre MIRA QUEM ANDA (`target_marching_first`) só enquanto
existe alguém marchando no alcance: com a faixa inteira parada, ela volta a
fuzilar quem está parado.

─── A REGRA QUE FICOU ───
`HOLD` exige que o melee guardado esteja **à frente** do atirador. Sem melee na
frente não existe escolta: ele marcha pela regra de sempre, que só o segura
quando há inimigo no alcance — ou seja, ele só para pra atirar.

Esperar por quem está atrás não tem substituto "andar pra trás": recuar até o
ponto de escolta seria a outra saída e foi descartada — tropa andando de ré no
meio do campo não se lê como escolta, se lê como bug.

<a id="ignora-quem-ja-passou"></a>
## IGNORA QUEM ELE JÁ PASSOU (mesmo dia, 2º ajuste em campo)

─── A RECLAMAÇÃO ───
"Tá meio estranho ainda o comportamento dos alcance... ele tá pegando a
informação das tropas por quem ele já passou? Faça ele ignorar por quem já
passou por ele."

─── ESTAVA, SIM ───
As duas colunas varriam a faixa INTEIRA. Isso entrava na conta pelas duas
pontas:

- **o posto** do atirador subia por causa de atiradores que ele já tinha
  ultrapassado, e posto alto = `stack_gap_cols` empurrando o ponto de escolta
  pra trás sem motivo;
- **a lista de melees** oferecia como dono alguém que estava atrás. O de trás
  ainda era o "mais avançado" da lista sempre que os da frente morriam, então o
  par trocava sozinho a cada morte e nascimento e o atirador ficava indeciso.

─── A RÉGUA QUE FICOU ───
`ahead_column` só enxerga aliado à frente (com `AHEAD_EPSILON` de folga, senão
dois corpos na mesma coluna ficam cada um "à frente do outro" e trocam de posto
a cada quadro). `guard_rank` virou consequência disso: é o TAMANHO da coluna de
atiradores à frente. Quem já ficou pra trás não conta pra nada — nem como
concorrente, nem como dono.

Efeito colateral bom: somente o primeiro atirador que enxerga um melee à frente
recebe o posto de guarda; os demais não ficam disputando o mesmo ponto e
seguem para pontuar.

<a id="tabela-por-quadro"></a>
## A TABELA POR QUADRO (2026-09-16, auditoria de FPS)

Medido na bancada de campo cheio (12 torres, ~80 tropas, Mac M4):
`plan_for` era a função mais cara do jogo — 13-22 ms por quadro. Cada chamada
fazia DUAS `ahead_column` (varre todas as tropas, chama `same_grid` em cada
uma e ordena) e ela era chamada por tropa de alcance em todo quadro: pela mira
(`TroopTargeting._attack_target_index`, antes do cache de alvo), pela marcha
(`TroopPathing._movement_is_blocked`) e dentro da vaga 1x1
(`TroopBandDodge._slot_taken`). Desligar a escolta levava de 10,6 pra 19,1 FPS.

Agora a primeira pergunta do quadro monta a tabela INTEIRA de uma vez:
agrupa as tropas por coluna (time + lane + grid), ordena melees e atiradores
por avanço, e pra cada tropa conta com busca binária quantos atiradores estão
à frente (o posto) e pega o melee daquele posto. 239 µs -> 0,6 µs por
pergunta; com a tabela, o jogo foi de 10,6 pra 21 FPS na mesma bancada.

**É a MESMA conta**, conferida tropa a tropa contra `_plan_for_scan` (a
original, que ficou no arquivo): 240 de 240 iguais com 40/80/120 tropas.

Diferença única: a tabela usa as posições do COMEÇO do quadro. Antes, uma
tropa que andou no meio do laço da marcha já era vista na posição nova pelas
de trás. Um quadro de atraso numa decisão de marcha.

Invalidação: `TroopTargeting.begin_frame()` chama `TroopEscort.begin_frame()`
— no topo do combate, quando a lista de tropas muda de tamanho e nos testes
que chamam `begin_frame` na mão. Tropa que nasce depois da tabela do quadro
cai na conta antiga (`_plan_for_scan`) até o quadro seguinte.

Os carimbos `_escort_gen`/`_escort_plan` moram no dicionário da tropa e estão
em `NetMatch._SKIP_KEYS` — `_escort_plan` guarda OUTRA tropa (ver
net__net_match.md#skip-keys).
