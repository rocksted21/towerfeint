# Notas de `scripts/match/turn_zero/turn_zero_pool.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
turn_zero_pool.gd — os DOIS rolos do caça-níquel do TURNO ZERO, 2026-09-03.
Instância padrão em res://tuning/turn_zero_pool.tres.

Dois rolos, e eles não são a mesma coisa:
  - `neutral_towers` decide qual TORRE NEUTRA fica no centro-norte do mapa.
    Hoje tem uma entrada só (FORJA), e mesmo assim o rolo GIRA — é isso que
    ensina que aquele slot existe pra quando entrar a segunda. Enquanto a
    lista tiver 1 item, o sorteio é decorativo: dá sempre nela.
  - `events` decide O CLIMA DA RUN. Sai um, e só um, por partida (decisão do
    usuário 2026-09-03: "tem MUITA INFORMAÇÃO pra um jogo de celular de até
    10 minutos"). Antes os três rodavam juntos a partida inteira.

Os tipos são Array[Resource] (e não Array[TurnZeroEntry]) de propósito: um
array tipado por class_name só serializa se o cache de classes globais do
editor já tiver varrido o arquivo, e um .tres escrito à mão antes dessa
varredura falha em carregar. Resource cru sempre carrega; quem lê filtra
com `is TurnZeroEntry` (ver TurnZeroSystem._usable).
```
