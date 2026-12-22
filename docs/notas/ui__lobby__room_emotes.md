# lobby/room_emotes.gd

## cabecalho
Pedido de 2026-09-25 (comunicação sem digitar, opção A). Botão EMOTE na linha
do MODIFICADORES abre uma fileira com os 4 emotes EQUIPADOS no loadout (os
mesmos da partida, `Progression.equipped_emotes`). O escolhido estoura NO MEIO
da sala (2026-09-25, pedido dele depois do print: em cima do retrato vazava
da tela): o bloco nome/código/estado vai a alpha 0 enquanto o emote está no
ar e volta quando ele sai. Palavra até 72px de altura, no mesmo estilo do popup da partida
(`PixelWordFont`). Rede: o `MSG_EMOTE` que já existia. Espera de 2s entre dois
emotes (`COOLDOWN_MS`; a partida usa 6s do EmoteTuning).
