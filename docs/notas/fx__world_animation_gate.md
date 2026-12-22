# Notas de `scripts/fx/world_animation_gate.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
(sem class_name de propósito, mesma regra de net_pause_guard.gd/
net_stream_pacer.gd: quem usa faz preload — arquivo novo com class_name só
resolve depois que o editor varre, e uma EXPORTAÇÃO feita antes disso sai
quebrada.)
world_animation_gate.gd — CONGELA A ANIMAÇÃO DO TABULEIRO SEM CONGELAR O
TEMPO DO MOTOR.

─── POR QUE ISTO EXISTE (2026-09-06, 5ª rodada de playtest) ───
O HUD de rede mediu, na mesma partida: `rtt=124ms` no COMBATE e
`rtt=2410ms` na fase de PLANEJAMENTO. A diferença é uma só: na janela de
decisão o jogo congela com `Engine.time_scale = 0`, e o tempo do motor é
também o tempo da FUSION (ver scripts/net/net_freeze_pulse.gd). Toda a
sincronia online é janela÷RTT, então multiplicar o RTT por 20 dentro da
janela é o mesmo que desligar o online justo na parte do jogo em que os
dois jogadores estão DECIDINDO.

O pulso comprava tempo de rede pagando com animação: a fração que a Fusion
recebe é a mesma fração em que a lane volta a se mexer. Não dá pra ganhar
nos dois lados enquanto quem congela o desenho for o time_scale.

─── A SAÍDA ───
Separar as duas coisas. O tempo do motor volta a correr normalmente na
janela (a rede fica saudável, o RTT volta aos ~130ms), e quem segura o
DESENHO passa a ser este arquivo: `speed_scale = 0` em cada
AnimatedSprite2D/AnimationPlayer/partícula do tabuleiro. A SIMULAÇÃO já era
segurada por outro caminho — MatchLoop.process sai cedo enquanto
`freeze_until_ms > 0` (virada, tropa, barra e ouro não andam) —, então o que
faltava mesmo era só isto.

Na janela de decisão (`freeze_kind == "reveal"`), o gate fica desligado:
as animações de efeitos visuais continuam enquanto a simulação do mapa está
parada. Isso deixa o jogador ver mudanças como torres desativando no blackout
e efeitos de construção antes do combate recomeçar. A pausa curta de introdução
do combate (`combat_intro`) ainda congela o desenho.

Bônus: isto conserta uma assimetria antiga. O CLIENTE nunca usou
`Engine.time_scale` (mataria a Fusion dele), então as tropas dele já
animavam durante a janela enquanto as do host ficavam paradas. Agora os dois
lados param igual, porque o gate roda nos dois (ver MatchLoop.process).

Barato: só faz a varredura quando o estado MUDA (2 vezes por virada), e
guarda o valor anterior de cada nó pra devolver exatamente o que estava lá
(a fúria acelera o speed_scale de tropa, ver troop_visuals).
```
