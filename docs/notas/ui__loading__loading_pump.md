# Notas de `scripts/ui/loading/loading_pump.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O pulso compartilhado das DUAS telas de loading (abertura e partida): espera
um quadro, mede o tempo no relógio de PAREDE e adianta as barras do painel.

Relógio de parede, e não o delta do _process, por causa da tela da PARTIDA:
ela pode nascer com Engine.time_scale em 0, herdado de um congelamento
dramático da partida que acabou de morrer — com delta escalado a barra
ficaria parada e a espera nunca venceria.

`until()` carrega um teto de segurança de 90s. Cada tela tem os próprios
prazos (o portão do outro jogador, o mínimo da abertura); este teto só
garante que nenhum caminho prenda o jogador pra sempre numa tela sem botão.
```
