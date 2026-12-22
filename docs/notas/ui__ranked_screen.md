# Notas de `scripts/ui/ranked/ranked_screen.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
A tela da fila. Diferente da sala de amigo, aqui NÃO existe lobby nem botão
COMEÇAR: achou rival, a partida monta sozinha. O herói já foi escolhido antes
(HeroSelect), então não há nada a perguntar nesta tela — ela é só estado,
relógio e CANCELAR.

É uma CENA, não um painel por cima do lobby. Foi de propósito: o lobby também
escuta hosting_started/peer_joined/match_starting, e com os dois vivos ao
mesmo tempo a partida seria montada duas vezes. Trocando de cena, as conexões
do lobby morrem junto com ele.

O host espera no máximo ESPERA_HEROI pelo herói do convidado e começa assim
mesmo se não chegar — o sorteio de sempre cobre, e ninguém fica olhando pra
uma tela parada por causa de um pacote perdido.
```
