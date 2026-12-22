# Notas de `scripts/events/ult_chest.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
ult_chest.gd — O BAÚ DA ULTIMATE (2026-09-23).

DE ONDE VEIO. Ele achou a primeira LEITURA CONCRETA do jogo: com a trava
"ou blefa, ou interrompe" (FeintLock), o inimigo com obra de pé que te
INTERROMPE prova que a obra dele é real. "Era isso que faltava no meio de
jogo, estava 100% chute." Pedido: mais leituras desse tipo, usando brechas
que o jogo já tem.

O PRINCÍPIO: a mentira PRENDE o herói. Todo motivo pra largar a obra no meio
vira detector. Daí saíram duas regras no mesmo dia:
  1) OU BLEFA, OU ULTIMATE (FeintLock.blocks_ultimate, em
     TurnPhase.can_use_ultimate).
  2) este baú: um motivo GANANCIOSO pra sair da obra ("usando da ganância").

A REGRA, nas palavras dele, peça por peça:
  • aparece ~4s depois do começo do combate ("uns 4 segundos após o início
    do turno") — delay_seconds, relógio do jogo (acompanha o 3x);
  • na CÉLULA DE EVENTO ("temos um local de eventos, podemos usar esse
    local") — MapEventSystem.event_cell/stand_cell, a mesma da relíquia;
  • tocar no baú manda o herói buscar; com blefe de pé o toque é recusado
    ("OU BLEFA, OU BAÚ!", o baú treme) — é essa recusa que faz a leitura;
  • a obra de quem foi CONTINUA SUBINDO ("pode deixar rolando lá a construção
    subindo") — keeps_casting em RitualProgress._advance_projects;
  • quem chega primeiro ESPERA o outro "até o outro decidir o que fazer da
    vida" = até o fim do combate. Só um foi: leva. Os dois: LEILÃO;
  • leilão com o combate PARADO por trás e sem cronômetro ("não quero que a
    pessoa fique apavorada e faça um lance qualquer correndo... não quero
    que meu jogo seja jogado correndo");
  • prêmio: começou como +1 uso de ULTIMATE ("esse sim seria tentador pro
    player soltar a construção") e no mesmo dia virou SURPRESA (ver
    #revelacao). Arte: outro baú da mesma folha do SAQUE (coluna 1).

AGENDA (2ª passada, mesmo dia): "não pode ser número estático — jogador
experiente não vai construir nada nesses turnos". Sorteia 2 ou 3 baús
(count_min/max) e cada um nasce numa virada sorteada da sua janela: 3-6,
7-12, 13-16 (windows). Com 2 baús, a janela vazia também é sorteada.

INTERROMPER continua livre pra quem está no baú ("quem tiver o interromper
com carga e construção real, pode usar à vontade") — depois da investida o
herói volta sozinho pro baú (varredura de 0,5s, _keep_claimers_at_chest).

IA: depois do tempo de reação, tenta pegar o baú mesmo se estiver canalizando
um ritual real — assim o projeto visível também pode ser lido e interrompido.
Sem ritual ativo para sacrificar, ela sempre pega; com ritual real, a chance
parte de 100% e cai até ai_greed conforme a barra avança. Ordem em trânsito,
atordoamento e janela de decisão adiam a escolha em vez de gastar a tentativa.
Blefe de pé continua impedido por FeintLock.blocks_chest.

QUEM DECIDE O QUÊ:
  • host: agenda, nascimento, IA, fim do combate, leilão, prêmio;
  • cliente: toca e manda a intenção ("ult_chest" / "chest_bid"), desenha
    pelo retrato (net_state: uc_*, ult_bonus_*).
Desligado na partida simplificada (guia da primeira partida / ensino), igual
aos eventos de mapa. Se a célula estiver ocupada (evento de sala online,
torre no mapa clássico) ele tenta de novo na virada seguinte.
```

<a id="leilao"></a>
## `leilao`

```
Confirmação dupla de sempre, kind "ult_chest", SEM prazo (timeout 0): só o OK
fecha. A confirmação dupla já congela o mundo (Engine.time_scale / carência de
rede) e já segura a revelação da janela quando abre no começo da virada — os
dois casos em que o leilão abre:
  • meio do combate: os dois heróis chegaram (varredura de 0,5s);
  • fim do combate: os dois mandaram buscar e pelo menos um não chegou.

Lance: ±5/±10 na janela (UltChestAuction), secreto, limitado ao ouro. Os
números moram em blue_contest_bid/red_contest_bid, que já viajam no retrato —
o leilão da torre neutra nunca está aberto ao mesmo tempo (capture_contest
vazio é condição pro baú nascer e pra ir buscar).

Mesma conta do leilão da relíquia (MapEventSystem.resolve_contest): os dois
pagam o próprio lance e o lance vencedor vai pro perdedor, com o rio de moedas
(AuctionPayoutScene). Diferença: EMPATE, inclusive 0 x 0, ninguém leva — na
relíquia o 0 x 0 dava pro vermelho.

IA: lance sorteado em ai_bid_min..ai_bid_max, arredondado pro passo (5).
```

<a id="desenho"></a>
## `desenho`

```
UltChestNode: a folha chests.png (10 colunas x 4 linhas: linha 0 fechado,
1-3 abrindo com ouro aparecendo). Balança devagar, anel no chão na cor de quem
mandou buscar (dois lado a lado quando são dois), treme no toque recusado, e
quando alguém leva a tampa abre (linhas 1 -> 3) e some. O brilho embaixo é o
mesmo EventCellSpotlight da célula de evento. Nó com prazo de morte (regra 9).
A tampa abre no começo da revelação e fica aberta enquanto o sorteio roda; o cliente toca a revelação uma vez por baú (uc_rv_seq).
```

<a id="ultimate-estoque"></a>
## `ultimate-estoque`

```
HeroUltimateSystem.bonus_uses: o baú primeiro DEVOLVE o uso gasto; se o uso
ainda está na mão, EMPILHA (o selo mostra "2/2"). No _begin o bônus sai antes
do uso natural, então com bônus o natural nunca fica gasto. is_ready/is_used
não mudaram de significado.
```

<a id="revelacao"></a>
## `revelacao`

```
BAÚ SURPRESA (2026-09-23, 2ª passada). Ele notou no primeiro teste: "nada
está indicando que é uma carga de ultimate, nem quando recebe". Ideia dele:
o conteúdo é surpresa, "anunciado no fim do turno, mas BEM ANUNCIADO". Eu
concordei por três motivos: a leitura não depende do prêmio (depende de quem
SAIU da obra); prêmio conhecido às vezes não tenta ninguém; e o jogo já ensinou
que baú = sorteio (Turno Zero: "o baú é a MÁQUINA do sorteio").

Prêmios (pesos no Inspector): +1 ULT, +30 OURO, WAVE GRÁTIS, CÉLULA DE FORÇA ("Tropas 30% + Dano"), CÉLULA DE VELOCIDADE ("Tropas 50% + Velocidade", marcha x1.5).
O apagão ficou fora (depende de outro sistema — foi o "ninguém entendeu nada"
dos eventos). FORÇA/VELOCIDADE saem do sorteio pra quem já tem.

A cena: TIME STOP de ~4s (RitualFreeze kind "chest", com o véu P&B/zoom do
evento), e quem levou DANÇA (a mesma dança de vitória do EventGrab, relógio de
parede, "a pose de vitória sem time stop"). UltChestReveal, na HUD:
  1) caça-níquel acima do baú aberto (reel_seconds);
  2) o prêmio crava, cresce e mostra a palavra (land_seconds, "tlim" local);
  3) voa em arco até ONDE ELE MORA: ULT no botão (meu) ou no herói (rival),
     OURO na placa, WAVE no núcleo, FORÇA/VELOCIDADE na fileira de buffs da dock;
  4) estouro dourado no destino.
O prêmio é SORTEADO e ENTREGUE pelo host: sorteio na abertura da cena, entrega
no thaw do congelamento (UltChest.on_thaw, chamado do fim de RitualFreeze.thaw)
— é por isso que o número/selo muda no mesmo instante em que o ícone chega.
O prêmio só entra no retrato depois de sorteado.

QUANDO: sempre no fim do combate. Leilão no MEIO do combate só decide o dono
(`winner`, o perdedor é liberado); a surpresa abre no fim. Leilão no FIM do
combate: moedas primeiro, e o thaw delas abre a revelação (_pending_reveal).
```

<a id="resultado"></a>
## `resultado` (2026-09-23, 3ª passada — primeiro teste online)

```
O que ele relatou, e o que era:
  1) "cadê o modal que explicava que o perdedor recebe o dinheiro?" — o
     leilão do baú não mostrava a regra. Agora ela mora DENTRO da janela, sempre:
     "PERDEU? LEVA O LANCE DELE!" (auction_rule_text).
  2) "impossível ver quanto gold eu tenho e quanto o oponente tem" — a placa
     some atrás da janela. A janela mostra "VOCÊ: N" e "RIVAL: N" nas cores dos
     times (atualiza só quando o número muda).
  3) "só fiquei sabendo que perdi pelas moedas caindo pra mim" — e no print os
     dois lances estavam em 15: era EMPATE (as moedas caindo eram a queima). O
     aviso "EMPATE" pequeno no tabuleiro passou batido. Agora: FAIXA DE
     RESULTADO no alto da tela (UltChestBanner), nos dois aparelhos, na
     perspectiva de quem olha — VOCÊ LEVOU O BAÚ! / RIVAL LEVOU O BAÚ /
     EMPATE: NINGUÉM LEVA + "VOCÊ X x Y RIVAL" + o que o perdedor recebe.
  4) "fim do turno: não foi anunciado o que tinha no baú" — consequência do 3:
     no empate o baú some sem dono, então não há revelação. Com a faixa isso
     fica dito na hora.

Log de eventos ligado pra teste (debug_log no .tres): "[bau] virada=N ..." no
godot.log — agenda, nascimento, quem foi, leilão, fim do combate, revelação.
```

<a id="quarta-passada"></a>
## `quarta-passada` (2026-09-23, segundo teste online)

```
Leilão: fontes maiores (título 34, regra 24, ouro 28, lance 56, botões 28,
OK 32), janela 700x500, o CIFRÃO do dock (acao_vender.png) ao lado de "VOCÊ"
e "RIVAL", e barra regressiva de auction_seconds (10s) embaixo do OK — quando
zera, valem os lances da tela (prazo da confirmação dupla).

Revelação: "tá muito corrido" -> rolo 2,6s, prêmio parado 2,8s, voo ~1,2s
(time stop de 6,6s). Placa de texto ACIMA do ícone: "VOCÊ GANHOU"/"RIVAL
GANHOU" + o prêmio ("+1 ULTIMATE", "+30 OURO"...), e ela continua sumindo
durante o voo. O véu P&B com zoom saiu da revelação: ele empurrava o baú pro
centro e o texto caía em cima do herói (e ele pediu pra tirar o zoom da torre
neutra pelo mesmo motivo, "bagunçado").

Bug do baú: tocar no baú com o herói no meio de OUTRA ordem trocava o caminho
e deixava a ordem pendurada. Agora é "HERÓI OCUPADO" (claim_block "busy").
O bug grande da mesma sessão (janela pulada depois do leilão) era o
INTERROMPER virando ordem da próxima virada — ver
docs/notas/rituals__order_planning.md#bloco-39.
```

<a id="reta-final"></a>
## `reta-final`

```
RETA FINAL (2026-09-25). Bug do playtest online: o amigo tocou no baú quando o
turno estava acabando, o herói foi parar na célula do baú e ficou preso, sem
pegar nada. Agora vale a MESMA trava do INTERROMPER (InterruptFinalStretch):
  • claim_block devolve "gone" com a reta final fechada (clique novo não vale);
  • _try_spawn não nasce baú novo com ela fechada;
  • quando ela fecha (InterruptFinalStretch.tick → on_final_stretch) o baú
    sem dono se PERDE em fumaça (BurnExplosion.tscn, _puff), no host e no
    cliente. Leilão, revelação e baú já ganho no leilão seguem até o fim.
Sem testar ao vivo em 2 máquinas.
```

AJUSTES 2026-09-26
  • "OU BLEFA, OU BAÚ" saía DUAS vezes: o clique chega como mouse E como toque
    (emulate_touch_from_mouse). on_board_press ignora o eco em PRESS_ECHO_MS.
  • A frase agora sai com letra 2x (tuning.lock_font_scale; chave "scale" do
    floating alert, lida em WorldAlertOverlay._draw_alerts).
  • A IA pegou o baú sozinha e não ganhou NADA: a reta final fechava e
    on_final_stretch soltava a fumaça mesmo com ida marcada. Agora só some baú
    SEM NINGUÉM indo; com ida, o fim do combate revela normalmente.
