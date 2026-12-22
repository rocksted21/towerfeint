# Notas de `scripts/net/net_match_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
net_match_tuning.gd — ritmo do sync online (host -> cliente), editável pelo
Inspector sem mexer em código (regra do projeto: valor de tuning vira
Resource/.tres, não const espalhada pelo script). Instância padrão em
res://tuning/net_match_tuning.tres, carregada via preload em net_match.gd —
mesmo padrão de TroopVisualTuning/ComebackLaneTuning.

Nasce da migração pro delta de retrato (ver scripts/net/net_snapshot_delta.gd):
antes, net_match.gd mandava o TABULEIRO INTEIRO a cada envio (~460 linhas de
campos) e só o ritmo desse envio (SEND_INTERVAL) dava pra ajustar; agora
cada campo/tropa só viaja quando muda de verdade, e o valor abaixo que
importa pra segurança é keyframe_every_n_snapshots (ver o comentário lá).
```

<a id="snapshots-per-second"></a>
## `snapshots_per_second`

```
Quantos retratos por segundo o HOST manda pro cliente. Era
`const SEND_INTERVAL := 1.0 / 10.0` fixo em net_match.gd — ver o histórico
de valores testados (40 -> 20 -> 10/s) no comentário que ainda fica lá em
cima do host_stream. Com o delta, o payload de cada envio caiu bastante;
sobe este valor pelo Inspector se quiser testar animação mais suave sem
reintroduzir o engasgamento antigo.

─── 20/s DESDE 2026-09-06, E O NÚMERO QUE JUSTIFICA ───
Pedido do usuário ("sinto que está lagado; agora que o turno é longo e nada
depende de reação em tempo real, dá pra usar mais buffer"). O que o cliente
sente como travadinha na marcha é a IDADE do último retrato: a 10/s ele
desenha uma posição de até 100ms atrás, e a interpolação
(net_match._interpolate_troop_positions) tem que cobrir esse buraco
inteiro; a 20/s o buraco cai pra 50ms.

Medido nesta máquina, tabuleiro cheio (48 tropas, 3 torres):
  build_snapshot .... 1.15 ms   (o caro; monta o tabuleiro inteiro)
  build_packet ...... 0.24 ms
  pacote DELTA ...... 240 bytes | encode 0.02 ms | decode 0.01 ms
  pacote KEYFRAME ... 6.5 KB    | encode 0.99 ms | decode 0.82 ms
Dobrar o ritmo custa ~1,4% de CPU do host e ~5 KB/s de linha. O medo antigo
(o keyframe sendo um pico de CPU no cliente) não se sustenta nesses
números — 0,8 ms de decodificação não engasga quadro nenhum.

Se voltar a engasgar, o suspeito passa a ser a LINHA (a nuvem da Fusion, não
o payload): ligue debug_log_stream_stats e olhe o RTT, não os bytes.
─── DE VOLTA A 10/s EM 2026-09-06 (mesmo dia) ───
O 20 acima nunca chegou a ser testado em duas máquinas, e o playtest que
veio logo depois piorou ("até na hora do combate fica bem lagado"). Uma
variável de cada vez: volta pro valor que já tinha rodado, e o 20 fica
documentado aqui pra ser reexperimentado DEPOIS que a janela de decisão
estiver curada (ver freeze_snapshots_per_second) — misturar os dois é como
o número da idade do retrato ficou sem resposta na primeira tentativa.
─── 15/s DESDE 2026-09-06, FIM DO DIA ───
O medo de subir isto era o pacote: em 20/s, lá atrás, cada retrato pesava
KILOBYTES e a linha entupia. Depois de `attack_locked_enemy` sair do retrato
(ver _SKIP_KEYS em net_match.gd) o pacote medido em partida cheia é de
350-1300B, seis a dez vezes menor — e o HUD mostrou o cliente aplicando
7-11 retratos/s com voo=2/3, ou seja, sobrando janela.
15/s corta o intervalo entre retratos de 100ms pra 66ms, que é a metade do
atraso que a interpolação da marcha tem que cobrir
(_interpolate_troop_positions). É a compra direta da queixa que abriu tudo
isto ("a marcha travadinha").
Se voltar a engasgar, o HUD diz na hora: `retratos/s` bem abaixo de 15 ou
`voo` colado no teto = a linha não aguenta, volte pra 10.
```

<a id="keyframe-every-n-snapshots"></a>
## `keyframe_every_n_snapshots`

```
A cada quantos retratos o host manda o TABULEIRO INTEIRO (keyframe) em vez
de só a diferença desde o último envio (ver
scripts/net/net_snapshot_delta.gd/build_packet). O canal continua
unreliable_ordered — um delta sozinho nunca se autocorrige de um pacote
perdido, porque ele só descreve a MUDANÇA a partir do retrato anterior, não
o estado inteiro; um valor baixo aqui limita por quanto tempo um pacote
perdido consegue deixar o cliente com dado velho. Em troca, decodificar um
keyframe (gzip+base64+var_to_str do tabuleiro INTEIRO) é o mesmo trabalho
pesado que causava o atraso original — cada keyframe é um pico de CPU no
cliente. 60 a 10/s ≈ 1 keyframe a cada 6s (era 30 ≈ 3s, era 15 ≈ 1,5s;
subido de novo 2026-09-02 pra teste em 2 PCs físicos — se o engasgo sumir
nesse valor, confirma que o keyframe é o vilão; se não sumir, o próximo
suspeito é `snapshots_per_second`).

120 desde 2026-09-06, quando snapshots_per_second dobrou pra 20: dobrou
junto de propósito, pro keyframe continuar caindo a cada ~6s de RELÓGIO. É
o cuidado de mexer numa variável de cada vez — se o lag melhorar agora, foi
a IDADE do retrato, não a frequência do keyframe. Se aparecer dado velho no
cliente depois de um pacote perdido, é aqui que se desce (90 ≈ 4,5s,
60 ≈ 3s), sabendo que cada keyframe custa 0,8 ms de decodificação (medido,
ver snapshots_per_second).
─── 0 (DESLIGADO) DESDE 2026-09-06, 3ª RODADA ───
O keyframe periódico existia como REMENDO: o diferencial era montado contra
o último retrato ENVIADO, então um pacote perdido deixava o cliente errado
até o keyframe seguinte tapar o buraco. Agora a base é o último retrato
CONFIRMADO pelo cliente (ver scripts/net/net_stream_pacer.gd) e o cliente
RECUSA qualquer diferencial cuja base ele não tenha — divergência deixou de
ser possível, e o keyframe virou só o maior pacote da partida saindo de 6 em
6 segundos à toa. Ele continua saindo quando PRECISA: no primeiro envio e
sempre que o pacer perde a base confirmada (cliente mudo por
stream_ack_timeout_seconds).
> 0 volta a mandar um a cada N envios — só como rede de segurança se algum
dia aparecer um estado que o diferencial não cobre.
```

<a id="stream-window"></a>
## `stream_window`

```
─────────── CONTROLE DE FLUXO DO RETRATO (2026-09-06) ───────────
Quantos retratos o host pode ter NO AR sem confirmação do cliente. Ver
scripts/net/net_stream_pacer.gd pro caso inteiro; em uma frase: o canal da
Fusion REENVIA o que se perde, então mandar sem perguntar transformava
qualquer estreitamento de linha em atraso permanente e crescente ("no turno
4 tudo lagado, a torre demora 2 turnos pra aparecer") — o retrato de 40
segundos atrás, com o ouro daquela época.

É este número, e não snapshots_per_second, que decide o ritmo REAL quando a
linha é o gargalo: saem `stream_window` retratos por ida-e-volta. Com 120ms
de RTT, 3 dá ~25/s (aí quem manda é o teto de snapshots_per_second); com uma
linha ruim de 400ms cai sozinho pra ~7/s, e é assim que tem que ser.
1 = o mais conservador possível (um retrato por RTT, nunca acumula nada).
Subir demais reintroduz o bug: com 20, o host volta a poder ficar 2s à
frente do cliente.
```

<a id="stream-window-max"></a>
## `stream_window_max`

```
TETO da janela quando a linha é lenta. O valor usado a cada instante é
calculado pelo RTT medido (ver NetStreamPacer.effective_window): numa linha
de 40ms sobra a janela mínima; nos 400ms que o HUD mediu entre as duas
máquinas do playtest, ela abre pra 5 e o ritmo pedido volta a caber. Não
afrouxa o controle de fluxo — os pacotes em voo dividem a mesma base e o
cliente salta pro mais novo —, só evita que a distância vire teto de FPS de
rede.
```

**2026-09-23: .tres sobe o teto pra 20 (e o prazo do ACK pra 2,0s).** Log do
playtest Mac↔Mac pelo relay: `rtt=580..798ms`, `voo=8/8`, `pulo=465` em 16s.
Com RTT acima de 8 x 66ms = 533ms a janela vivia cheia: o host mandava 8,
esperava os ACKs, mandava mais 8 — e a cada engasgo soltava uma sonda por
prazo (1,2s). No cliente isso é exatamente "recebe informação a cada 1
segundo, fica parado, depois corre". O tráfego sai pelo Cloudflare de MIAMI
(`cf-ray ...-MIA`, 120ms só pra abrir o TCP), então 600-800ms de ida-e-volta
host→relay→cliente→relay→host é o normal desta linha, não exceção. A
história do cliente (`NetSnapshotDelta._history_depth`) acompanha:
`stream_window_max + 6`, senão a base do host cai da história e o cliente
recusa os pacotes.

<a id="stream-ack-timeout-seconds"></a>
## `stream_ack_timeout_seconds`

```
Sem NENHUMA confirmação por este tempo, o host destrava na marra e recomeça
por um keyframe. Cobre três casos: o ACK que se perdeu, o cliente que travou
por um instante, e o cliente rodando build ANTIGA (que não sabe confirmar) —
nesse último o online degrada pra ~1 retrato por timeout em vez de morrer,
que é o sinal pra reexportar os dois lados.
```

<a id="debug-hud-net"></a>
## `debug_hud_net`

```
Escreve uma linha de rede no HUD de depuração (ver
arcane_feint_match._update_debug_hud) nos DOIS lados: no host, quantos
retratos estão no ar / confirmações / envios pulados / RTT medido; no
cliente, a IDADE do retrato que está na tela e quantos pacotes foram
recusados. É o número que decide a próxima mexida — sobretudo a idade no
cliente, que é literalmente "quantos milissegundos atrás é o que eu estou
vendo".
```

<a id="max-vfx-per-snapshot"></a>
## `max_vfx_per_snapshot`

```
Mesmo teto, pros EFEITOS visuais (projétil, bote, cone...). Ver o comentário
em build_snapshot: "vfx" viaja inteiro em todo retrato porque é fila de
evento, não estado — sem teto, uma briga de horda põe dezenas de eventos
dentro de cada pacote. Descartar o excedente custa um efeito decorativo que
dura um piscar; não descarta estado nenhum.
```

<a id="debug-log-stream-stats"></a>
## `debug_log_stream_stats`

```
DIAGNÓSTICO (2026-09-03): liga um print periódico em host_stream() com
nº de tropas/torres, tamanho do pacote (bruto e pós gzip) e quanto tempo
build_snapshot()+build_packet()+encode levou, pra investigar o lag que
piora conforme a partida avança (ver memória do projeto). Um benchmark
sintético (tests/net_lag_diagnostic.gd) já descartou o pipeline de
delta+gzip como causa — ele não fica mais lento com o nº de envios. Isto
aqui é o próximo passo: medir o HOST DE VERDADE numa partida real (2
janelas ou 2 PCs) pra ver se o tempo de build cresce com o turno (aponta
pra memória/nó não liberado) ou fica parado (aponta pra Fusion/rede em
si). Print vai no console do host (o do cliente, exportado, não tem
console visível) a cada `debug_log_stream_every_n` envios. false por
padrão — liga pelo Inspector só quando for testar isto de propósito.
```

<a id="debug-log-pause"></a>
## `debug_log_pause`

```
DIAGNÓSTICO (2026-09-03): imprime uma linha em CADA ponta do canal de
pausa (quem manda e quem recebe — ver NetManager.send_pause_state /
_fusion_pause_state). Barato (a pausa é rara) e é o que fecha o caso "o
cliente pausa e o host não para" com prova, em vez de leitura de código:
no console do HOST, um "[net_pause] RECEBIDO pause=true" no instante em que
o cliente aperta ESC quer dizer que a mensagem chega e o problema é do
gate; um "true" e um "false" juntos só quando o cliente FECHA o menu quer
dizer que a Fusion do cliente estava congelada junto com a árvore (ver
scripts/net/net_pause_guard.gd). Também imprime o que o NetPauseGuard
promoveu ao conectar. Deixado LIGADO por padrão até a pausa ser dada como
resolvida numa partida de verdade.
```

<a id="float-quantum"></a>
## `float_quantum`

```
Quantiza (arredonda) todo float do retrato antes de mandar — ver
net_match._sanitize. `var_to_str` é TEXTO: uma posição de marcha vira
"9.032815" quando "9.033" já é mais precisão do que a tela mostra (0,001
de célula é menos de um pixel). Medido: 8,72 -> 5,37 caracteres por float,
~38% a menos de texto na parte do retrato que mais se repete (uma dúzia de
floats por tropa, dezenas de tropas). Além de encolher o pacote, isso
ENCOLHE O DELTA: campo que só treme na última casa decimal para de contar
como "mudou" e deixa de viajar. 0 desliga a quantização (manda o float
cru).
0,01 desde a 6ª rodada (era 0,001): uma célula tem ~64px, então 0,01 de
célula é meio pixel — invisível. Em troca, cada float encolhe no texto
(9.032815 -> 9.03) E, o que importa mais, um valor que só treme na terceira
casa PARA DE CONTAR COMO MUDANÇA e some do diferencial. Com 50 tropas em
marcha, isso é o corte mais barato que existe no retrato.
```

<a id="reveal-min-client-seconds"></a>
## `reveal_min_client_seconds`

```
JANELA DE REVELAÇÃO (os 3s de "o que cada herói vai fazer" no começo da
virada) — piso, em segundos, de quanto tempo o CLIENTE mostra a janela
quando o anúncio dela chega ATRASADO.

O cliente monta a janela a partir do "tempo que falta" que o host mandou
(ver net_match.build_snapshot/_apply_snapshot). Se o retrato que anuncia a
revelação demora 2,5s pra chegar, sobra meio segundo e o jogador vê um
flash inútil no lugar da pausa inteira — foi exatamente a queixa ("a
janela de revelação só pisca no finalzinho", e piorava conforme a partida
avançava, junto com o atraso). Com este piso, uma revelação que chegou
atrasada ainda é mostrada por um tempo legível, terminando um pouco depois
da do host — o que é inofensivo, porque no cliente essa janela é só
desenho (ele não simula virada nenhuma).

Não muda NADA quando a rede está saudável: com o anúncio chegando em ~100ms
sobram ~2,9s, que já é mais que o piso, e o valor usado continua sendo o do
host. 0 desliga o piso (volta a seguir o host cegamente).
```

<a id="debug-log-dual-confirm"></a>
## `debug_log_dual_confirm`

```
DIAGNÓSTICO (2026-09-03) — o caso do "aviso de LEILÃO não aparece pro
cliente". O print que o usuário mandou mostra o CLIENTE COM ESTADO VELHO
(ouro 050/025 contra 055/030 no host, relógio 1s atrás), não só um painel
faltando: ou o host parou de mandar retrato durante o aviso, ou o cliente
parou de aplicar. Lendo o código eu não consegui provar qual — o
`_process` do host passa reto até `host_stream()` mesmo com
Engine.time_scale em 0 (o aviso não usa freeze_until_ms), e o campo
`dual_confirm_kind` está no retrato desde 2026-09-02.

Com isto ligado, os DOIS lados imprimem uma linha quando o aviso abre/fecha
e o CLIENTE imprime quantos retratos chegaram no último segundo. A conta é:
  - cliente diz "kind=contest" na hora → o aviso chega, o bug é de PAINEL;
  - cliente não diz nada E os retratos/s caem pra 0 → o host parou de
    mandar (ou a Fusion parou de escoar) durante o aviso;
  - cliente não diz nada mas os retratos/s continuam → o campo está sendo
    perdido no caminho (delta/serialização).
Os dois lados rodam pelo editor na mesma máquina, então os dois consoles
aparecem no Output.
```

<a id="freeze-pulse-enabled"></a>
## `freeze_pulse_enabled`

```
─────────── PULSO DE REDE DENTRO DA JANELA PARADA (2026-09-06) ───────────
Ver scripts/net/net_freeze_pulse.gd pro caso inteiro. Em uma frase: com
`Engine.time_scale = 0` a Fusion do HOST não escoa nada, e a fase de decisão
de 20 segundos passou a matar a conexão TODA virada — o cliente congelava
pra sempre a partir da segunda.

Desligue (false) pra reproduzir o bug ou pra comparar builds. Não afeta o
solo nem o cliente: o pulso só existe no host online, e só na janela de
decisão (as outras pausas são cenas curtas de 1-2s).
```

<a id="freeze-pulse-seconds"></a>
## `freeze_pulse_seconds`

```
De quanto em quanto tempo a rede respira, em segundos de PAREDE. Tem que ser
confortavelmente menor que o prazo de keepalive do transporte — o sintoma
medido foi a conexão morrendo por volta dos 10s de silêncio, então 0,4s dá
uma ordem de grandeza de folga e ainda mantém o retrato do cliente andando
umas 2x por segundo durante a janela (o mundo está parado; não há mais o que
mostrar).
0,2 desde o segundo playtest do mesmo dia (era 0,4). O keepalive nunca foi o
problema: a FILA era. A 0,4s a rede respirava ~2,5x por segundo enquanto o
host produzia retrato 20x por segundo — a fila crescia 8x mais rápido do que
drenava e estourava tudo junto no fim da janela. Agora são ~5 respiros por
segundo contra freeze_snapshots_per_second produções, com folga de sobra pros
dois lados. Cada respiro ainda é 1 quadro em 60: a animação de cena anda a
~8% da velocidade dentro da janela, o que continua imperceptível.
─── 0 (TODO QUADRO) DESDE A 5ª RODADA DE PLAYTEST ───
O HUD mediu, na mesma partida: rtt=124ms no combate e rtt=2410ms na fase de
planejamento. O pulso espaçado era exatamente esse preço — cada respiro a
cada 0,2s põe até 0,4s de espera num ida-e-volta, e a fração de tempo que
sobrava pra Fusion esticava o resto. Com o desenho congelado por fora (ver
scripts/fx/world_animation_gate.gd), não existe mais motivo pra racionar
tempo: o motor corre normal dentro da janela e o RTT dela volta a ser o do
combate. > 0 volta ao pulso espaçado (o mundo fica mais imóvel ainda, ao
custo do online engasgar na janela) — é o botão pra desfazer isto sem
reverter código.
```

<a id="freeze-snapshots-per-second"></a>
## `freeze_snapshots_per_second`

```
Quantos retratos por segundo o host manda DENTRO da janela de decisão (fora
dela vale snapshots_per_second). Ver NetFreezePulse.window_active: o mundo
está parado ali, então o retrato não carrega movimento nenhum — só a ordem
que o outro acabou de escolher, a placa da torre e o relógio da fase. O que
este número precisa garantir é ficar ABAIXO do ritmo do pulso
(1/freeze_pulse_seconds), senão a fila volta a crescer mais rápido do que
drena, que é o bug inteiro.
6 desde a 5ª rodada (era 3): o 3 existia porque, com a rede respirando só
nos pulsos, produzir mais do que ela escoava criava fila. Agora o tempo corre
normal dentro da janela e a fila não existe mais — o que sobra é só o bom
senso de não montar 10 retratos por segundo de um tabuleiro PARADO. O que
ainda muda ali (a placa da torre que o outro acabou de plantar, o relógio da
fase) chega em no máximo ~170ms.
```

<a id="freeze-pulse-frames"></a>
## `freeze_pulse_frames`

```
Quantos QUADROS seguidos de tempo normal cada pulso entrega. 1 basta pra
Fusion rodar um tick e escoar a fila; 2 é a folga se algum dia a extensão
precisar de dois. Cada quadro extra é um pedacinho a mais de animação de
cena andando dentro da janela — nada de jogo anda (ver
MatchLoop.process, que segura o mundo por NetFreezePulse.pulsing()).
```

<a id="freeze-pulse-time-fraction"></a>
## `freeze_pulse_time_fraction`

```
Que FRAÇÃO do tempo de parede o pulso entrega ao motor (ver
NetFreezePulse._pulse_scale pro caso inteiro). O pulso antigo entregava "um
quadro de tempo normal", e um quadro não é uma quantidade fixa de tempo: num
host de 144fps ele vale 6,9ms — menos que os 16,7ms de UM tick da Fusion. A
rede da janela de decisão andava a menos de 3 ticks/s no PC rápido, e o
keyframe de recuperação nunca terminava de sair.

1,0 desde a 5ª rodada: a Fusion recebe o tempo REAL dentro da janela, ou
seja, o online na fase de decisão passa a valer o mesmo que no combate. O
que antes segurava esta fração em 0,25 era o medo da lane voltar a se mexer
— e isso agora é problema de outro arquivo (scripts/fx/
world_animation_gate.gd zera o speed_scale de sprite/partícula do tabuleiro
enquanto a janela dura). Abaixe só se aparecer alguma animação escapando do
gate; a resposta certa nesse caso, porém, é ensinar o gate a pegá-la.
```

## jitter-buffer

`interp_delay_ms` / `interp_margin_ms` / `interp_peak_decay_ms_per_second` /
`interp_delay_min_ms` / `interp_delay_max_ms` / `interp_delay_slew` /
`interp_resync_ms` / `interp_offset_window_ms` / `interp_buffer_enabled` — o
atraso de desenho do cliente. O que cada um faz e por que o buffer existe está
em docs/notas/net__net_troop_buffer.md#pico.

2026-09-23: `interp_delay_intervals` SAIU (o .tres estava em 1.0 = um retrato
de atraso, sem folga nenhuma pra rajada). O atraso agora vem do pior caso
MEDIDO (intervalo + atraso de chegada) + `interp_margin_ms`. Teto subiu de
260 pra 300 ms.

<a id="watch-delay-seconds"></a>
## `watch_delay_seconds`
PLATEIA (2026-09-25): quem assiste vê a partida atrás. Pedido do usuário: "com
atraso pra não sobrecarregar e deixar a partida com lag". O atraso é um
colchão no aparelho de quem assiste (net_spectators.gd), não segura nada dos
dois jogadores. Nasceu 3 s; no mesmo dia caiu pra **1 s** com a TORCIDA: com a
visão neutra o atraso não esconde cola nenhuma, e com 3 s a risada da plateia
chegava depois da cena do ERA FEINT! já ter acabado.

<a id="watch-snapshots-per-second"></a>
## `watch_snapshots_per_second`
5/s (o convidado recebe 15). Cada retrato da plateia é upload a mais do celular
de quem simula — o relay copia pra cada espectador, então o custo não cresce
com a plateia, só com este número. O buffer de tropa da plateia usa este ritmo
como o nominal (`NetTroopBuffer.nominal_rate`), senão tratava o intervalo de
200 ms como engasgo.

<a id="watch-keyframe-min-seconds"></a>
## `watch_keyframe_min_seconds`
Espera mínima entre dois tabuleiros inteiros pra plateia (espectador novo ou
que perdeu o fio). Protege o upload de quem simula de uma enxurrada de pedidos.

<a id="watch-reacts-per-beat"></a>
## `watch_reacts_per_beat`
TORCIDA (2026-09-25): "sem spam, no máx 2 por turno". Contado pelo dono da
sala (`NetSpectators.try_react`), por espectador, por virada.

<a id="watch-react-window-seconds"></a>
## `watch_react_window_seconds`
Quanto tempo os botões de reação ficam na tela de quem assiste depois de um
lance (ver `net__spectate_match.md#lances`).

<a id="watch-react-core-damage"></a>
## `watch_react_core_damage`
O que conta como "levou muito dano": o núcleo perdeu pelo menos isto (de 30)
dentro de `watch_react_core_window_seconds`. Uma vez por núcleo por virada.

