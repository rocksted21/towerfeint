# Notas de `scripts/match/hero_stun.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_stun.gd — o ATORDOAMENTO por morder blefe (2026-09-07).

─── O PORQUÊ (palavras do usuário) ───
"ficou mto forte duas cargas de interromper e o cooldown de 3 turnos tb está
mto rápido... eu pensei em colocar um stun no herói q fez interromper e caiu
no feint, por 1 turno, pq aí ele não vai spammar."

É a punição que faltava, e ela é MELHOR do que os prêmios de carga que
existiam antes (feint_bite_reward/penalty, agora em 0 — ver
interrupt_charge_tuning.gd). Carga trocando de lado era invisível: o jogador
descobria dois turnos depois, olhando um selo. Um herói atordoado na tela,
com estrelinha na cabeça e o dock apagado, é a MESMA punição que se ENTENDE
sem ler nada. Uma coisa só acontece quando você morde o blefe, e ela é
grande: você perde a virada inteira.

E é isto que fecha o buraco que ele apontou — "não quero player dando
interromper em cima de interromper": atordoado não interrompe.

─── O CONTRATO ───
    stunned(team)      -> o herói está atordoado AGORA?
    beats_left(team)   -> quantas viradas ainda faltam (0 = nenhuma)
    apply(team, beats) -> atordoa

Não há verbo de "andar o relógio": o castigo guarda a VIRADA em que vence e
se compara com game.beat. Ver _until_beat.

─── ONLINE ───
Mesmo desenho do InterruptCharges: o estado é do HOST e o cliente só lê o
retrato (dois ints soltos, não um sub-dicionário — o delta compara por
valor). O jogador não pode ver o herói livre e o host recusar a ação.

A POSE do herói atordoado NÃO viaja por aqui: ela sai de
`game.hero_animation[team].mode == "stun"`, que já viaja inteiro no
snapshot (net_match.gd) e já é o canal de walk/attack/idle. Ver
arcane_feint_match._update_hero_animation_modes.
```

<a id="until-beat"></a>
## `_until_beat`

```
time -> ÚLTIMA virada em que este herói ainda está atordoado. -1 = livre.

Guardar o ALVO (a virada em que vence) e não um contador que anda foi a
correção de 2026-09-07, encontrada jogando: "o boneco está ficando atordoado
durante o turno em que ele tentou interromper — mas isso não é castigo, ele
tinha que ficar o turno SEGUINTE atordoado".

Com `feint_bite_stun_beats = 0` (o padrão desde 2026-09-07) o alvo é a
PRÓPRIA virada da mordida: o herói fica caído o resto daquele combate e
acorda na virada seguinte. Ver o tuning pro porquê de o castigo ter
encolhido.

O contador que descia em on_beat_start tinha um erro de um: a mordida
acontece no COMBATE da virada N, e o primeiro on_beat_start a rodar depois
disso é o da N+1 — que zerava o castigo justamente antes da janela de
decisão que ele deveria custar. O herói ficava paralisado só no resto de uma
virada que ele já tinha jogado, e chegava inteiro na seguinte.

Com o alvo (`beat + beats`) não há relógio pra errar de fase: mordeu na N,
fica atordoado até o fim da N+1 e volta a jogar na N+2. Nenhuma virada
depende de QUANDO o tique foi processado.
```

<a id="started-ms"></a>
## `_started_ms`

```
time -> instante (Time.get_ticks_msec) em que este atordoamento começou.

RELÓGIO DE PAREDE, e não game.animation_clock, de propósito: a fase de
decisão congela o mundo (Engine.time_scale = 0) e o animation_clock PARA
junto — ver o portão em match_loop.gd, e [[feedback_frozen_block_wall_clock]].
Como o atordoamento existe justamente pra ser assistido durante a virada
parada do castigado, animá-lo pelo relógio do jogo deixaria o herói como uma
FOTO: estrelas travadas no ar. Pelo relógio de parede ele continua girando
com o mundo congelado, igual aos cacos do cancelamento e às deixas de som da
revelação, que são os outros dois movimentos permitidos ali.
```

<a id="celebrating"></a>
## `celebrating`

```
─────────── O OUTRO LADO DA CENA: QUEM BLEFOU COMEMORA ───────────
2026-09-07, ideia do usuário: "o que acha do herói que deu feint bem
sucedido ficar ali fazendo pose de vitória — na frente do outro que tá
stunado".

É o que fecha a leitura. O atordoado sozinho conta metade da história ("algo
de ruim aconteceu com ele"); os dois juntos contam a história inteira, e
contam DE GRAÇA: um caído com estrelas na cabeça, o outro comemorando
virado pra ele. Ninguém precisa explicar quem enganou quem.

E eles já estão frente a frente sem ninguém andar: o blefador está
canalizando o feint ao lado da célula, e quem cancela vai justamente ATÉ
essa célula pra desferir o golpe (ver o windup do INTERROMPER em
CancelStrike). A cena se monta sozinha — só falta virar a pose.

Comemora enquanto estiver OCIOSO: no instante em que ele aceita a virada
livre que acabou de ganhar e sai pra construir, a comemoração acaba sozinha
(o modo vira "walk"). É o fim certo — a piada dura o tempo da piada.
```

<a id="bloco-5"></a>
## `bloco-5`

```
A DANÇA ACABA COM A VIRADA em que o blefe foi mordido — não com um
cronômetro. Ele comemora o resto do combate que acabou de vencer e, na
virada seguinte, volta pra base e joga normalmente com a vantagem que
conquistou. Sem este corte ele ficava plantado a virada livre inteira e
lia como se estivesse atordoado também.
```

<a id="apply-feint-bite"></a>
## `apply_feint_bite`

```
MORDEU O BLEFE. Chamado de RitualSystem._try_resolve_interrupt, no mesmo
ponto em que a carga é cobrada — nunca no clique, pelo mesmo motivo que a
carga (a intenção pode ficar pendurada viradas até o ritual existir).

O valor é ATRIBUÍDO, não somado: morder dois blefes seguidos não empilha
dois turnos parado. Para o Feint ignorado, o turno em que o Feint foi feito e
resolvido permanece normal; o efeito começa apenas na virada seguinte.
Empilhamento aqui viraria bola de neve — o atordoado já não consegue reagir,
e uma segunda mordida em cima de um herói travado nem deveria ser possível.
```

<a id="apply-feint-missed"></a>
## `apply_feint_missed`

```
BLEFOU E NINGUÉM MORDEU (2026-09-07). O espelho exato do de cima, e é ele
que fecha a simetria depois que as punições de OURO saíram dos dois lados
(ver EconomyTuning.feint_charges_stake e o bloco novo em
interrupt_charge_tuning.gd): errar a leitura custa a virada seguinte,
blefando ou mordendo.

Chamado de RitualSystem._complete_project, no ramo do blefe sobrevivido —
o mesmo instante em que a provocação do cético sai. E de propósito no mesmo
par de campos do de cima: `_bite_beat` faz o OUTRO time comemorar
(ver celebrating), e aqui o outro time é justamente quem não caiu na
mentira. A cena se monta igual, com os papéis trocados.
```

<a id="bloco-8"></a>
## `bloco-8`

```
A ÂNCORA da animação é LOCAL, nunca copiada do host: o relógio de
parede das duas máquinas não tem a menor relação, e mandar o instante
do host faria o cliente começar a pose no meio (ou no futuro). O que
viaja é só o fato "está atordoado"; o quadro cada lado conta do seu
próprio zero, a partir do primeiro retrato em que o stun aparece.
```

<a id="pose"></a>
## `pose`

```
─────────────────── A POSE (queda + laço) ───────────────────
O usuário desenhou a animação em DUAS partes (2026-09-07): "esse stun é uma
continuação do último quadro da animação death_down — então roda a animação
de death e coloca pra loopar a de stun, deixando a de death apenas de
início".

É a leitura certa da arte: o sheet de stun começa exatamente na pose em que
o de death termina, então emendar os dois dá uma queda de verdade (o herói
LEVA o golpe) seguida do laço de estrelinhas girando. Tocar só o laço faria
o herói aparecer já caído, de um quadro pro outro, e ninguém entenderia o
que aconteceu.

Devolve {"animation": String, "frame": int, "loop": bool} pronto pro
desenho — a conta mora aqui, e não no renderer, porque quem sabe QUANDO o
atordoamento começou é este arquivo (ver _started_ms). Mesmo desenho do
CancelStrike.pose_frame, que resolve o golpe do INTERROMPER do mesmo jeito.
```

<a id="has-death"></a>
## `has_death`

```
A QUEDA só toca se o herói tiver um sheet de death DE VERDADE. Vários
ainda apontam "death" pro sheet de "attack" como tapa-buraco (ver
hero_avatar_art.gd) — emendar aquilo daria um soco no ar antes das
estrelas. Nesse caso o laço entra direto.
```

<a id="victory-pose"></a>
## `victory_pose`

```
A POSE DE QUEM BLEFOU (ver celebrating). Mesma emenda de relógio de parede da
pose do atordoado — a fase de decisão congela o mundo, e uma comemoração
travada num quadro só seria pior do que não ter comemoração.

Cai em "attack" pra quem ainda não tem sheet de vitória: é o mesmo
tapa-buraco que a comemoração de relíquia usa (ver EventGrab), e um herói
repetindo o golpe encarando o outro caído ainda lê como deboche.
```

<a id="stun-loop-from"></a>
## `stun_loop_from`

```
PONTO DE LAÇO DO STUN (2026-09-20, pedido do usuário). Chave OPCIONAL na
tabela de arte: `"stun_loop_from": 4` diz "os 4 primeiros quadros são a
ENTRADA, tocam uma vez; o laço é do 5º ao último".

Nasceu com as skins de herói (ver docs/notas/arte__skins_heroi.md): o stun
que o PixelLab gera pra elas traz a queda DENTRO do próprio sheet — os
primeiros quadros são o herói cedendo o joelho, e só do quinto em diante ele
está caído tremendo com as estrelinhas. Sem isto o laço voltava pro quadro 0
e o herói ficava levantando e caindo pra sempre.

A arte SEM a chave se comporta como sempre (laço do sheet inteiro, do quadro
0) — que é o certo pros heróis base, onde a queda mora no sheet de death e o
stun já começa caído (ver #pose).

Vale junto com a queda do death: quem tem os dois toca death (queda) ->
entrada do stun -> laço. Fica uma queda a mais; nas skins isso é de
propósito, porque a entrada delas é curta e continua a pose.
```
