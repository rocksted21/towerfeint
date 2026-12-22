# ui/board_ring/invite/invite_wave.gd — O CONVITE DA JANELA (2026-09-25)

## cabecalho

Sem a dock, o jogador perdia onde dava pra mexer — "eu mesmo esqueço que dá pra
tomar a Forja". Ele propôs tudo que é interagível pulsando e o resto com menos cor.
O contraponto que ele aprovou (mockup "Onda do herói", "é isso mesmo que quero"):
**o que pisca sempre vira cenário** — o selo da Forja piscava a partida inteira,
desse pra tomar ou não, e era exatamente por isso que ele esquecia dela. Pulso tem
que dizer "dá AGORA e o ouro paga".

O convite tem três tempos:

1. **A onda.** A janela abre (`TurnPhase.planning_open`, borda falso→verdadeiro) e
   uma onda sai do SEU herói (`HeroMotion.draw_pos` no instante da saída) acendendo,
   por distância, tudo que dá pra tocar: o grid azul, suas torres, a Forja (se o
   anel abre nela) e o caldeirão (o PASSAR). Um anel na cor do time sai do herói e
   some conforme se afasta.
2. **O que fica.** Depois da onda só continua brilhando o que o ouro PAGA: torre
   sua com EVOLUIR coberto (setinhas pulando + brilho dourado no chão) e a Forja que
   dá pra tomar com o ouro que há (selo pulando/pulsando + brilho). O resto para.
3. **O ocioso.** Parado `idle_seconds` (3 s) sem tocar em nada, a onda sai de novo
   (no mínimo a cada `repeat_seconds`). Qualquer toque/clique/tecla zera o relógio
   (`InviteLayer._input`, antes do HUD engolir). Quem já sabe jogar nunca vê.

A onda NÃO repete com a mão ocupada (`_free_hand`): anel ou leque de EMOTE aberto,
mira armada (fantasma ou verbo), ação selecionada, jogada selada/comprometida,
aula travando o input, leilão.

### Por que um relógio próprio

As curvas são as do religamento (`RelightWave.lit/burst`, uma instância só do
convite em `clock`). Se o ocioso reiniciasse o `game.relight_wave`, o INTERROMPER e
o ULTIMATE (que sobraram da dock) religariam a cada onda. Com o anel ligado o chão
lê o `clock` do convite (ver `build_zone_relight_layer._invite`); a dock segue no
relógio dela, disparado no mesmo instante.

### Quem é quem

- `invite_affordable.gd` — só regra: quem dá pra EVOLUIR (`is_valid_target
  ("upgrade")` + nível efetivo < 3 + `spendable_gold` ≥ custo) e CAPTURAR
  (`_is_capturable_tower` + ouro ≥ `CAPTURE_COST`), e os retângulos que a onda
  acende. Rechecado a cada `scan_seconds` (0,25 s), nunca por quadro.
- `invite_layer.gd` — desenho no chão (z 1, o degrau do grid azul, embaixo das
  torres): anel do herói, clarão da onda (halo + cantinhos + anel fechando, o MESMO
  desenho do tile, em dourado) e o brilho que fica, a 20 Hz.
- `ground_desaturate.gd` — o chão sem cor.
- `tower_hint_chips.gd` — os selos: setinhas em TODA torre que o ouro evolui (antes
  só na 1ª torre nv1, piscando sempre) e o selo da Forja PARADO, que só pula quando
  dá pra tomar. O selo continua na COR DO DONO (cinza/vermelho): pintar de azul
  quando dá pra tomar leria como "já é sua".

### Chaves

`tuning/invite_tuning.tres`: `enabled` (desliga tudo e volta o de antes),
`in_lessons` (desligado: na aula a guia tem setona própria), `ground_enabled`.
Só existe com o anel ligado (`BoardRing.build` cria o convite).

Online: tudo local, só lê estado que o retrato já traz (ouro, torres, janela). Nada
vai pra rede.

Nada testado ao vivo.
