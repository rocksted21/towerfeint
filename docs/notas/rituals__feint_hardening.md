# Notas de `scripts/rituals/feint_hardening.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
feint_hardening.gd — A MENTIRA ENDURECE (2026-09-23).

O QUE MUDOU. Blefe mordido não desaba mais. O golpe do inimigo bate no andaime
e o andaime VIRA PEDRA: a obra fingida fecha na hora, cobrando o preço de
verdade. Quem mordeu não é mais atordoado — perde a carga e olha a torre
nascer na cara dele.

O PORQUÊ (ele, jogando): "do jeito que está, os dois perderam um turno". Era
verdade — o blefador queimava a virada canalizando uma mentira e o mordedor
perdia a virada seguinte no stun. Placar 1 a 1 em tempo: o blefe bem-sucedido
não gerava vantagem, só congelava a partida. Prêmio negativo (o outro perde
algo) não aparece no tabuleiro; prêmio positivo (uma torre cuspindo tropa pro
resto da partida) aparece.

O SEGUNDO GANHO, que não estava no pedido: sem stun, ERRAR o interromper fica
barato (só a carga). O jogador passa a ousar cancelar, mais mordidas
acontecem, e o blefe volta a valer. Os dois verbos aparecem mais na partida —
que era o objetivo original de 2026-09-06.

AS TRÊS CONDIÇÕES que seguraram o desenho:

  1) COBRA O OURO DA OBRA na mordida. O blefe não debita nada no commit
     (feint_charges_stake = false, ver GoldLedger.is_billed_now) — é só
     requisito de caixa. Se a torre nascesse de graça, blefar seria
     estritamente melhor que construir e ninguém construiria mais.
  2) MANTÉM O STUN DO BLEFE IGNORADO. Tirar os dois deixaria blefar sem risco
     nenhum, e o blefe viraria a construção padrão. O risco é assimétrico de
     propósito: mordido = torre; ignorado = virada perdida + herói parado.
  3) A OBRA SOBE NO INSTANTE DO GOLPE, não na virada seguinte. Causa e efeito
     no mesmo frame é o que ensina a regra sem texto. Em economia dá no mesmo
     (a mordida é no combate e a torre entraria no turno seguinte de
     qualquer jeito), em leitura é outro jogo.

SÓ ENDURECE O QUE CRIA ALGUMA COISA: torre, upgrade, captura. VENDER e ENVIAR
fingidos virariam prêmio negativo (o blefador perderia a torre de verdade) e
PROFANAR saiu do jogo — esses três seguem o caminho antigo, com a mentira
desabando e o mordedor atordoado.

QUANDO A MENTIRA NÃO TEM LASTRO. `can_harden` pergunta tudo o que impediria a
ação real de acontecer agora: chave `feint_bite_hardens` desligada, footprint
ocupado, torre já no nível 3, torre marchando, alvo que não é mais capturável,
e CAIXA. Qualquer não devolve o fluxo pro caminho antigo (cacos, andaime
desabando, stun no mordedor) e o status ganha "A mentira não tinha lastro."

O BURACO CONHECIDO DO CAIXA: `GoldLedger.can_pay` não desconta o ouro
comprometido num blefe em pé (a placa já esconde esse ouro, ver
`reserved_display`, mas a regra de compra não). Dá pra prometer o mesmo ouro
duas vezes e chegar na mordida sem lastro. Na prática é caso de borda — a
mordida resolve no combate da mesma virada, antes da ordem seguinte ser
cobrada — mas se aparecer em partida, o conserto é o `can_pay` descontar a
reserva.

A AULA. A primeira partida detectava a mordida pelo ATORDOAMENTO do oponente
(`_foe_stunned`); sem stun ela ficaria parada em "wait_bite" pra sempre. O
registro virou `InterruptCharges.feint_bitten_now(team)`, e o coach pergunta
pelos dois (`_foe_bit_my_feint`), porque o stun ainda acontece quando a
mentira não tem lastro.

A DANÇA DE VITÓRIA saiu junto: `HeroStun.celebrating` exige o inimigo
atordoado. Sem stun não há dança — e nem faz falta, porque o prêmio virou a
torre subindo, e o herói do blefador fica LIVRE na mesma hora (era esse o
pedido: não perder o turno seguinte construindo de novo).
```

<a id="leva-do-golpe"></a>
## `leva-do-golpe`

```
A LEVA DO GOLPE (2026-09-23). A obra que endureceu sobe no meio do COMBATE e
perde a leva daquela virada — uma torre normal fecha na decisão e despeja na
virada seguinte. Ela fica DEVENDO uma leva e cobra na primeira virada dela,
dobrada, junto com todas as outras.

A primeira versão despejava na hora, e ele cortou: "o player pode interromper de
último segundo, sem tropas no campo quase, aí ele pode lidar melhor com as
tropas que nascem". Leva solta no fim do combate nasce sozinha e morre sozinha;
junto com a massa, ela pesa. O timing mudou, o prêmio não.

COMO: a marca vive em InterruptCharges (_bonus_wave_cells, com o snapshot
online junto) e é consumida UMA vez pelo laço de TowerReinforcements, que dobra
`reinforcement_levels` — o mesmo truque do JUNTAR e dos GÊMEOS, então o
desencosto dos irmãos sai de graça pelo sibling_index. Torre segurada pelo
JUNTAR não perde a dívida: o laço nem chega a perguntar. Torre vendida, enviada
ou destruída perde: on_beat_start varre as marcas órfãs, senão uma torre futura
na mesma célula herdaria a leva.
```

<a id="online"></a>
## `online`

```
ONLINE (2026-09-23). A regra inteira roda no HOST e não tem caminho paralelo: o
clique do cliente vira ordem em NetMatch._translate_intent, que já pergunta
`interrupt_charges.can_spend("red")` — e can_spend consulta o FeintLock, então a
trava "ou blefa, ou interrompe" vale pro cliente sem código novo. A resolução é
o mesmo _try_resolve_interrupt dos dois lados, e torre, ouro, tropas, projetos e
status já viajavam no retrato.

O QUE FALTAVA MESMO (dois buracos antigos que a mudança tornou visíveis):

  1) gold_reel_cue não era replicado. O caça-níquel do ouro e o tilintar só
     aconteciam no host. Como a obra endurecida é PAGA no golpe, o blefador que
     jogasse de cliente pagaria em silêncio. Foram dois contadores no retrato
     (gold_cue_blue / gold_cue_red) — o GoldReel já dispara sozinho quando a
     deixa anda.
  2) freeze_bluff / freeze_bluff_hero / freeze_interrupter_hero não viajavam: o
     cliente via um cancelamento MUDO, sem o "ERA FEINT!", sem a risada e sem o
     retrato dos dois heróis. É a cena principal do blefe mordido, e é ela que
     conta ao mordedor por que a torre subiu. Agora vão no mesmo bloco do
     freeze e são limpos nos dois ramos que encerram a janela.

E o estado novo do InterruptCharges viaja junto: `ic_blue_bit`/`ic_red_bit` (a
virada da mordida, que a aula lê) e `ic_bonus_wave` (a dívida de leva, plana em
[x1, y1, x2, y2, ...] porque Vector2i não atravessa o pacote).

A VARREDURA DE MARCAS ÓRFÃS mora em on_beat_start, que o cliente não roda — de
propósito: ele recebe a lista pronta do host.
```
