# Notas de `scripts/ui/gold_flow_fx.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-10-01. Ele, depois de jogar com um amigo: o brilho da mana a cada pip "é um
detalhe pequeno que muda bem o entendimento" — e o OURO não tinha nada disso.
Ganho de abate, renda da virada e o gasto da obra passavam sem ninguém ver.
Achado no código: o caça-níquel do número (`scripts/heroes/gold_reel.gd`, pedido
dele em 2026-09-07 — "anima o próprio número", nada de aviso flutuante) só vivia
na plaquinha do herói, que sumiu quando o painel lateral entrou (09-26). No
painel o número trocava seco.

O que entrou (só desenho, relógio de parede, nos dois painéis):

- **Ganho** (abate, renda, venda, reserva devolvida): a linha do ouro ganha um
  banho dourado + contorno que cresce e some (o clarão do pip de mana), a moeda
  dá um pulo e o número gira pra baixo. A força escala com o valor
  (`flash_full_amount`): +15 da renda brilha inteiro, +1 de abate brilha fraco
  (`flash_min`) — senão a briga vira pisca-pisca.
- **Gasto** (obra, evolução, captura...): mesmo brilho em VERMELHO e o número
  gira em vermelho (a perda do GoldReel).
- **Selo** do lado do painel (`gold_gain_chip.gd`): `+N` dourado, `-N` vermelho.
  Ver `#selo`.

Quem detecta é o próprio número do painel (`watch`, no `refresh` de 20 Hz do
SideResourcesHUD), não cada fonte de ouro: pega abate, renda, venda, leilão e
reserva sem tocar em nenhuma, e funciona igual no cliente online (o ouro chega
no retrato). O número já é o "gastável" (`PlateMetrics.spendable_gold`), então o
gasto aparece no TOQUE que sela a obra, não segundos depois.

Desenho: `gold_flow_overlay.gd`, nó filho do painel que redesenha a 20 Hz só
enquanto há brilho/giro (REGRA DE OURO 2). Com o efeito ligado, a moeda e o
número saíram do `_draw_gold` do painel e moram no overlay (um dono só, sem
número duplicado no fim do giro). `enabled = false` devolve o número seco no
painel; o "sem ouro" continua.

Ajuste: `tuning/gold_flow_fx_tuning.tres`. O giro do painel é mais curto e corre
menos que o da plaquinha (`reel_seconds` 0,5, `reel_travel` 0,6): com abate a
cada meio segundo, 0,9 s deixava o número sempre rodando, e o curso de 1,15
fonte saía da linha de 50 px do painel.

Backup: `../backups/ouro-painel-sem-agendar-2026-10-01/`. Não conferido rodando.

<a id="sem-ouro"></a>
## Sem ouro: apaga e treme (2026-10-01)

Relato: no Turno Zero o amigo tocou na especial (35) com 30 de ouro. O jogo
aceitou, a ordem virou AGENDADA (ampulheta + X, esperando o ouro) e ele achou
que tinha travado. Duas saídas que ele deu: tirar a agendada e apagar a opção,
ou mostrar que ela vai acontecer quando o ouro chegar. Foi a primeira, que é a
regra que ele já tinha aprovado em 09-30: "carta só acende se dá pra fazer AGORA".

- `economy_tuning.schedule_without_gold` (false): `MatchConfig.can_schedule_without_gold`
  passou a ler a chave. Ligada, tudo volta como era (agendada + ampulheta + X).
- Anel (`board_ring_options.gd`): CONSTRUIR e EVOLUIR apagam quando o ouro do
  PAINEL não paga, com o preço em VERMELHO (`refuse_missing_color`, o mesmo dos
  pips que faltam na mana) — apagado sem preço vermelho continua sendo "não cabe".
  O anel abre mesmo com tudo apagado por ouro (senão o toque no chão não fazia
  nada). Com o anel aberto, o ouro chegando acende a opção (a cada 5 quadros).
- Toque na opção apagada por ouro: `SideResourcesHUD.refuse_gold` — o painel
  treme com os MESMOS `refuse_*` da mana, o número fica vermelho, o selo diz
  `FALTAM N` e toca o "Erro".
- Os outros "Ouro insuficiente" (order_planning, beat_cycle, cliente online)
  chamam o mesmo `refuse_gold`.
- ENVIAR e CAPTURAR não mudaram (não pedido).

<a id="selo"></a>
## Selo (2026-10-01)

O selo do OURO DE ABATE virou o selo de todo movimento: `+N` (ganho, sobe ao
sair), `-N` (gasto) e `FALTAM N` (sem ouro), os dois vermelhos afundam ao sair.
Prioridade: FALTAM > gasto > ganho — um +1 de abate não apaga o -35 da obra
enquanto ele está no ar. Só o do jogador local (`chip_rival`). Tamanho e tempos
continuam no `kill_bounty_tuning.tres` (grupo "Selo +N"); quem liga cada tipo é
o `gold_flow_fx_tuning.tres`. O `KillBounty.show_coin` não manda mais selo com o
painel contando (sairia dobrado).

<a id="online"></a>
## Online: a prévia do cliente descontava duas vezes (2026-10-01)

No cliente, a ordem selada é uma prévia local (`queued_order` + `order_sealed`)
e `GoldLedger.reserved_display` desconta o preço dela do painel. O host debita
o ouro quando a ordem começa, mas a prévia só caía na virada seguinte — salvo
CONSTRUIR, que já tinha `_clear_client_tower_preview_if_resolved`. Com ouro
sobrando (2x o preço), o número ficava descontado duas vezes até a virada
virar (até 60 s no SÓ COMBATE). Seco ninguém via; com o brilho viraria
"-30, -30, +30". A limpeza agora vale pra EVOLUIR, CAPTURAR e ENVIAR também
(`_PREVIEW_CLEAR_TYPES`): o retrato que traz o ouro debitado é o mesmo que
traz `red_active`/`red_project` com a ordem, então a prévia cai no mesmo quadro.
Não testado em dois aparelhos.
