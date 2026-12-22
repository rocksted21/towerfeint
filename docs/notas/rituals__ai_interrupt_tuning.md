# Notas de `scripts/rituals/ai_interrupt_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ai_interrupt_tuning.gd — números do INTERROMPER REATIVO DA IA
(ver scripts/rituals/ai_interrupt_watch.gd) num Resource próprio, editável
pelo Inspector sem mexer em código. Instância padrão em
res://tuning/ai_interrupt_tuning.tres.

Nada aqui foi jogado por mim (ver [[feedback_no_game_testing]]) — são chutes
de partida, e é justamente pra isso que moram num .tres.
```

<a id="think-seconds-min"></a>
## `think_seconds_min`

```
TEMPO DE REAÇÃO, sorteado a cada virada entre os dois. Conta a partir do
instante em que o ritual do jogador APARECE no tabuleiro, não do começo do
combate — antes disso não há o que ler.

Existe por dois motivos e o segundo é o que importa: (1) uma IA que cancela
no primeiro quadro parece leitura de arquivo, não de jogo; (2) o jogador
precisa VER o próprio ritual começar antes de ele ser cortado, senão o
cancelamento não conta história nenhuma — vira só uma ação que falhou.
```

<a id="min-expected-value"></a>
## `min_expected_value`

```
Piso de ESPERANÇA DE GANHO pra valer a corrida (ver o campo "expected" em
AIBrain._add_interrupt_options): já descontados os 30 do INTERROMPER e a
chance de aquilo ser um blefe. 0.0 = "cancela sempre que a conta não dá
prejuízo". Suba pra deixá-la mais seletiva; um valor alto a devolve ao
silêncio de antes, então prefira desligar por `enabled`.
```

<a id="retry-seconds"></a>
## `retry_seconds`

```
Quando a decisão foi SIM mas o corpo não pôde sair agora (herói dela ainda
andando pra cumprir a ordem da virada, sem espaço pra encostar), espera isto
e tenta de novo — dentro da MESMA virada. Sem o intervalo ela tentaria a
cada quadro; sem a retentativa, um herói a caminho custaria o cancelamento
inteiro por um segundo de atraso.
```
