# Notas de `scripts/ui/lang/lang_en.gd`

<a id="cabecalho"></a>
## `cabecalho`

Glossário usado (manter igual ao acrescentar texto novo):
OURO=GOLD, TORRE=TOWER, TROPA=TROOP, NÚCLEO=CORE, HERÓI=HERO, VIRADA/TURNO=TURN,
CONSTRUIR=BUILD, EVOLUIR=UPGRADE, CAPTURAR=CAPTURE, SABOTAR=RAZE,
PROFANAR=DEFILE, INTERROMPER=INTERRUPT, MENTIR/BLEFE=BLUFF, ENVIAR=SEND,
VENDER=SELL, JUNTAR=HOLD, PORRADA=MELEE, ALCANCE/DISTÂNCIA=RANGED,
ESPECIAL=SPECIAL, GERADOR=DYNAMO, APAGÃO=OUTAGE, FORJA=FORGE, BAÚ=CHEST
(ou BOX quando só cabem 3 letras), LEILÃO=AUCTION/BID, HINO=HYMN, NV=LV,
VIDA=HP, DANO=DMG, FORÇA=POWER, DEFESA=ARMOR, VELOCIDADE=SPEED,
OPÇÕES=CONFIG, SOM=VOL, IDIOMA=LANG, SENHA=PASS/PASSWORD, CONTA=LOGIN/ACCOUNT.

Onde a palavra natural não cabia, ficou a mais curta que cabe (OPÇÕES tem 6
letras, OPTIONS tem 7 -> CONFIG). Não "resolver" aumentando: a regra do
usuário é que o inglês nunca passa do português.

A fonte de palavras em glifo (PixelWordFont: emotes, HINO, título de
ultimate) só tem A-Z, 0-9 e ! : , - . — nada de apóstrofo nem "?" nas
traduções que passam por ela.

Frases de `game.status` (rodapé antigo, não aparece mais na tela), logs,
MemProbe, @export_group e telas de DEBUG ficaram de fora de propósito.
