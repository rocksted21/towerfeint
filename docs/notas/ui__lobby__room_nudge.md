# lobby/room_nudge.gd

## cabecalho
Pedido de 2026-09-25 (comunicação sem digitar, opção B): tocar no retrato do
HERÓI DO OUTRO na sala de amigo = CUTUCAR. O herói cutucado balança nas duas telas;
do lado de quem levou o cutucão o botão PRONTO balança junto e toca `UI/Cutucar` (AudioManager.tscn; por ora o
mesmo arquivo do Selecionar). Tocar no PRÓPRIO herói continua trocando de herói.
Espera de 1,5s entre cutucões (`COOLDOWN_MS`). Rede: `MSG_NUDGE` [] no NetManager.
O retrato do outro só vira botão quando já tem herói nele (alguém na sala).
