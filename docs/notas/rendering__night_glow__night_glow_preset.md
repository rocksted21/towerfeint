# rendering/night_glow/night_glow_preset.gd

## cabecalho

A cara de UMA luz: cor, `team_tint` (puxa pro azul/vermelho), força, raio no chão,
achatamento (elipse deitada, visão de cima), deslocamento, respiração e tremida de
chama (3 senos fora de compasso, com semente pela posição — as duas panelas não
tremem juntas). Um arquivo por fonte em `tuning/night_glow/`.

Ideia combinada (2026-09-25): skin de LOJA pra luz = outro arquivo destes (cor da
chama do caldeirão, aura do herói, luz do núcleo). A troca por jogador ainda não
existe.

### A luz tem que SAIR da peça (2026-09-25, 2ª rodada)

Ele reprovou a 1ª versão com print: "não parece que tem luz no herói, nem no núcleo,
nem no caldeirão; parece que tem luz no MEIO deles". Na base o herói fica a ~24 px
do caldeirão e o núcleo logo acima — poças de raio 38-50 se fundiam numa mancha só,
com o centro entre as três peças, e a peça em si seguia apagada.

Conserto: poça PEQUENA e achatada no pé de cada uma (raio 20-26, squash 0,5) + o
brilho `over_*` (camada `NightGlowOver`, z 0 absoluto): em cima do caldeirão e do
núcleo ele acende a própria peça (a boca da panela, o centro do núcleo); no herói,
que mora em +2, o mesmo brilho fica ATRÁS do corpo e vira auréola. O pé do herói
fica escondido pela placa do ouro — por isso a auréola, e não uma poça maior.

Valores de partida (fotografados na NightShot, orc × vampiro): caldeirão laranja
0,9 (poça 22) + 0,55 na boca, tremida 0,6; herói 0,6 (poça 20) + auréola 0,65
(raio 24, no meio do corpo), 45% cor do time; núcleo 0,85 (poça 26 no pé) + 0,3 em
cima, 75% cor do time; torre dourada 0,45 (raio 30), sem brilho em cima.

### Núcleo EMITE (3ª rodada)

"O núcleo tá estranho com a luz embaixo dele... ele deveria emitir luz... a luz dele
tem que ser maior". A poça no PÉ lia como luz vindo de baixo. Agora a luz do núcleo
é centrada nele (offset +6, raio 46, squash 0,8, força 0,7) e o brilho de cima
subiu (raio 24, 0,5). Caldeirão e herói seguem pequenos: é deles que a mancha do
meio nascia.

### Primeira rodada (substituída)

Valores de partida (fotografados na NightShot, orc × vampiro e infernal × slime):
caldeirão laranja 0,7 com tremida 0,6; herói branco-quente puxando 45% pro time,
0,4; núcleo 75% cor do time, 0,8 (no escuro do vão ele quase sumia com 0,45);
torre dourada (a mesma do convite) 0,45.
