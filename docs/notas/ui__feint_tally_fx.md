# Notas de `scripts/ui/feint_tally_fx.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
feint_tally_fx.gd — o EFEITO da FICHA DO RIVAL (2026-09-23).

PEDIDO (ele, jogando a 2ª versão): "tá muito pequeno, ele precisa ter um
efeito forte quando acontecer... o número pisca, pulsa... talvez até algo na
tela". E o relato junto: "quando eu cancelo um feint do inimigo, ele não tá
sendo contabilizado" — no código a mordida SOMA (RitualProgress.
_try_resolve_interrupt, no número de QUEM MENTIU, o da direita); a suspeita é
que o número mudou pequeno demais, do outro lado, sem ninguém ver. Este efeito
responde as duas coisas: a máscara sai do blefe e entra NO número que subiu.

A SEQUÊNCIA (tudo em RELÓGIO DE PAREDE — o mundo está parado nessas horas:
cena do golpe, janela de decisão):
  1. ESTOURO no lugar do blefe: máscara de 96px com passada do ponto
     (ease-out-back) + anel ciano abrindo. Espera a cena do golpe
     (freeze "dash"/"cancel", o "ERA FEINT!") terminar: causa, depois efeito.
  2. PARADA ~0,55s: ela respira no lugar (cabe o olho achar).
  3. VOO em arco até a máscara daquele time na caixa do relógio, encolhendo
     até o tamanho do ícone (18px).
  4. POUSO: o número SÓ SOBE AGORA (a dock segura o valor antigo enquanto ela
     voa — `shown`), anel pequeno no pouso e o PULSO na dock
     (feint_tally_row.gd): 4 batidas de 2,6x, piscando pro branco com fundo
     ciano, cada uma menor.

QUANDO DISPARA: sempre que o contador de um time sobe — blefe ignorado,
abandonado ou mordido. Não precisa de evento: observa o número (mudou? anima).
Por isso vale igual no host e no cliente online (o número e a célula chegam
no retrato, br_bl/br_rl + br_bc/br_rc).

CUSTO (regra de ouro de FPS): nenhum _process próprio — o tick vem do
_process que a caixa do relógio já tinha. Parado, o tick lê dois inteiros e
sai; só pede redesenho enquanto há máscara, anel ou pulso no ar (e um quadro
de limpeza). Máximo de 4 máscaras no ar; passou disso o número sobe seco.

TUDO NO INSPECTOR: tuning/feint_tally_tuning.tres (tamanhos, tempos, arco,
anel, zoom e batidas do pulso, esperar a cena do golpe).

SEM SOM de propósito: ele já cortou tilintar que tocava demais. Se quiser,
o gancho é o pouso (`_land_arrived`).
```

<a id="tick"></a>
## `tick`

```
`_seen` é o que a dock MOSTRA. real > mostrado + voando = mentira nova, vira
máscara na fila. real < mostrado (retrato voltando atrás no cliente) =
acompanha sem efeito. Duas do mesmo time: a 2ª só estoura quando a 1ª já
partiu (espaço de estouro + parada).
```

<a id="draw-flight"></a>
## `_draw_flight`

```
A origem é recalculada todo quadro (célula -> tela pela transformada da
câmera): se a câmera andar durante o estouro, a máscara continua em cima do
lugar do blefe. O destino também (feint_icon_global), porque a posição do
ícone depende de quantos dígitos o número tem.
```
