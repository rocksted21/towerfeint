# Notas de `scripts/match/wave_hold.gd` e `wave_hold_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O JUNTAR — a virada em que as torres NÃO cospem, pra a leva sair dobrada na
virada seguinte. Criado em 2026-09-14.

DE ONDE VEIO
O usuário mostrou duas partidas travadas: "quando chega no late game a briga
fica no meio, eu só consigo pontuar bem no early game". Ele já tinha aberto a
FAIXA DE VIRADA (ver comeback_lane_system.gd) achando que dividir a atenção
das torres destravaria, e não destravou — a faixa é o MESMO fluxo simétrico e
contínuo, só que num segundo canal, então o empate se duplicou em vez de se
resolver.

A CAUSA
Toda torre despeja um pelotão TODA batida, dos dois lados, pra sempre (ver
TowerReinforcements.TOWER_PULSE_BATCH). No early game há poucas torres e os
pelotões são esparsos — alguém vaza e pontua. No late game a reposição empata
com a baixa e a frente CONGELA: cada lado repõe tão rápido quanto perde, e
nada mais atravessa. Construir mais torre só engrossa o engarrafamento.

A IDEIA
Um fluxo constante não rompe uma linha; um PICO rompe. Então o jogador ganha
o verbo de trocar fluxo por pico:

  JUNTAR   nada nasce nesta virada, e uma leva fica presa
  (auto)   na virada seguinte sai tudo junto, dobrado

O custo é o que faz a mecânica funcionar: você passa uma virada inteira sem
reposição e APANHA. Se guardar fosse de graça, ninguém mandaria nunca.

E vira blefe, que é a alma do jogo (ver [[project_cargas_de_interromper]]):
o oponente vê a leva não sair e tem que decidir se avança — arriscando levar a
onda dobrada na cara — ou se segura também.

POR QUE É TOGGLE E NÃO AÇÃO
Não entra em game.selected_action, não gasta a ação da virada e não tem alvo
no campo. Se segurar custasse a ação do turno, o preço somaria (você perde a
reposição E a construção) e ninguém usaria nunca. O botão fica fora de
game.buttons por isso — ver MatchUI._make_ui e MatchUIDock._on_wave_hold_
pressed.

O TETO É 1 (tuning.max_held)
Sem teto todo mundo acumula pra sempre e quem está ganhando junta até ter
exército pra atropelar sozinho. Com 1, o botão APAGA enquanto a leva está
presa — clique que não faz nada é bug (ver [[feedback_clique_extra_e_bug]]).
```

<a id="tuning"></a>
## `tuning`

```
release_multiplier é quanto vale CADA leva guardada na hora de sair, e o total
é `1 + presas * multiplicador` arredondado. Em 1.0 a troca é limpa: o que não
saiu numa virada sai na outra e a leva sai dobrada, nada se perde nem se cria.
Acima de 1 o jogo passa a PREMIAR o risco de ter passado uma virada sem
reposição — é o botão pra girar se o JUNTAR ficar pouco tentador no teste.

first_beat existe pra tirar o verbo da frente de quem ainda está aprendendo a
construir: a guia da primeira partida (ver first_match_coach.gd) não conhece
este botão, porque ele não está em game.buttons.
```

<a id="begin-beat"></a>
## `begin_beat`

```
Resolve os DOIS times antes do laço de torres, e não dentro dele, porque
_spawn_tower_reinforcements roda por CÉLULA: perguntar lá dentro faria a
segunda torre do mesmo dono ler um estado que a primeira já consumiu.

A ESPECIAL fica fora do JUNTAR (ver o teste de slot em
TowerReinforcements._spawn_tower_reinforcements). Ela nasce 1 corpo por virada
e tem teto de 1 vivo POR LANE; dobrar ela seria furar a regra do próprio
arquétipo, e fazê-la segurar sem dobrar faria o jogador PERDER aquela leva.
Fora é a única das três saídas que não mente.

A FAIXA DE VIRADA não tem produção própria: se estiver aberta, apenas as
torres da zona adjacente são roteadas para ela dentro do mesmo laço de
TowerReinforcements. Portanto o JUNTAR bloqueia ou dobra essa leva na própria
torre-fonte, sem um segundo caminho de spawn.
```

<a id="botao"></a>
## `botao`

```
3º slot do dock DIREITO (RightDock/Action_Hold em MatchHUD.tscn). Pra ele
caber, o INTERROMPER voltou a ocupar UM slot (386..448) em vez de dois — ele
tinha virado duplo por sobra de espaço, não por necessidade, e o dock esquerdo
já prova que três botões daquele tamanho são legíveis. Os dois docks ficaram
espelhados: três embaixo de cada lado.

O rótulo tem no máximo SEIS letras porque o nome é medido em LARGURA (ver
MatchUIDock._fitted_name_font_size, que corta a fonte até NAME_FONT_SIZE_MIN):
sete já cortam no botão de 100px, como "INTERROM" e "DISTANCI" cortam hoje.

Sem chip de custo (show_cost false): segurar não cobra ouro. O preço é a
virada sem reposição, e ele se paga no campo, não na plaquinha.

ONLINE: o clique do cliente vai por NetMatch.client_send_hold_wave — canal
próprio, tratado ACIMA do _client_commit_beat em _on_order_received, porque
segurar a leva não pode marcar o cliente como "já jogou esta virada". O
cliente acende o botão na hora (otimista) e o retrato seguinte confirma.
```

<a id="ia"></a>
## `ia`

```
A IA decide em RitualAI._ai_consider_wave_hold, no topo de choose_enemy_order
— antes de todas as guardas, porque o JUNTAR não usa o herói, não gasta a
virada e vale até com o herói atordoado.

O gatilho é a contagem de CORPOS vivos dela em campo (tuning.ai_min_bodies):
é a leitura de "minha frente está saturada", que é exatamente quando o pico
vale mais que o fluxo. ai_should_decide carimba a virada porque
choose_enemy_order roda várias vezes dentro da mesma — sem o carimbo o botão
dela piscaria.
```

<a id="baque"></a>
## `baque`

```
Os pips no pé da torre (ver TowerBaseBadges._hold_pips) dizem que VEM. O baque
diz que CHEGOU: a mesma onda de choque do upgrade de torre, na torre que está
despejando o dobro. Sem ele o oponente leva a onda na cara sem ligar uma coisa
na outra.

conclude_beat só roda no host, então o efeito é registrado pro cliente como
kind "hwv" (ver NetMatch.record_wave_release e NetVfxReplay).
```


<a id="verbo"></a>
<a id="sem-trava-de-fase"></a>
## `verb` e a SEGUNDA PASSADA (2026-09-14)

```
O usuário testou a primeira versão e o veredito foi "clica e nada acontece,
as tropas continuam saindo... e o SOLTAR não aparece, então não tá
funcionando mesmo".

O QUE ERA
A regra estava certa — a bancada mediu 2 → 0 → 4 → 2 corpos por virada — mas
duas escolhas minhas escondiam isso:

1. TRAVA DE FASE. Eu tinha travado o botão em `phase_locked`, igual ao resto
   do dock. Só que o combate é a maior parte do turno, e é JUSTAMENTE quando
   se vê a linha travar — a hora em que dá vontade de segurar a leva. O
   jogador clicava ali, o botão estava `disabled`, e o Godot não emite
   `pressed` num botão desabilitado: o toque sumia calado.

   O JUNTAR é o único verbo do dock que não precisa da janela: não gasta a
   ação do turno, não mira nada e só surte efeito na virada. Hoje ele aceita
   clique nas duas fases, e é o único botão que continua ACESO durante o
   combate.

2. RÓTULO FIXO. "JUNTAR" escrito o tempo todo não diz em que estado se está.
   Agora o rótulo É o aviso (ver WaveHold.verb):

     JUNTAR  nada preso — clicar segura a leva desta virada
     PRESO   já segurou; nada nasce nesta virada (clicar de novo desfaz)
     SOLTA   a leva sai DOBRADA nesta virada; botão apagado, não há decisão

   O botão só fica `disabled` no estado SOLTA, que é o único em que não
   sobrou decisão nenhuma pra tomar.

LIÇÃO PRA PRÓXIMA PEÇA DE DOCK
Botão travado por fase tem que DIZER que está travado. Se o único sinal é o
cinza do dock inteiro, quem clica conclui que a mecânica está quebrada — e
está certo em concluir, porque do lado de cá nada respondeu.
```

<a id="a-leva-do-momento"></a>
## A LEVA DO MOMENTO (2026-09-14, terceira passada)

```
Terceiro relato do usuário no mesmo dia: "quando eu clico em JUNTAR a wave
spawna normal, só junta na próxima... deveria ser a wave do momento né?".

Ele estava certo, e a causa não era do JUNTAR: a leva nascia ANTES da janela
de decisão abrir, então nenhuma decisão daquela janela podia alcançá-la. O
conserto foi mover o spawn pra depois da janela — ver
docs/notas/match__beat_cycle.md#spawn-beat-wave, que conta a mudança inteira.

Com isso o JUNTAR passou a valer pra leva do turno em que se clica, que é o
que o botão sempre pareceu prometer.
```

<a id="aviso-de-tela"></a>
## O AVISO DE TELA (2026-09-14, quarta passada)

```
O rótulo do botão não bastou: "ta ruim esse aviso ficar somente no botão".
Agora o estado também aparece em placa no meio do campo — ver
docs/notas/ui__wave_hold_plaque.md, que conta o desenho inteiro.

Os TEXTOS moram no WaveHoldTuning (notice_hold_head/body,
notice_release_head/body), não no código: são a primeira coisa que se quer
reescrever depois de um playtest.
```
