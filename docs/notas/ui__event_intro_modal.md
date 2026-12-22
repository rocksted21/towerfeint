# Notas de `scripts/ui/event_intro_modal.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
event_intro_modal.gd — A JANELA DE CHEGADA DE EVENTO (2026-09-07).

UMA janela pros três eventos de mapa (gerador do apagão, wave/baú da
relíquia e as células de atributo), em vez dos três painéis separados que
existiam em MatchHUD.tscn e que só apareciam UMA vez por partida — ver
scripts/events/event_stage.gd pro desenho inteiro e pro texto de cada um.

Ela é a MESMA janela do leilão em mecânica: confirmação dupla (os dois
precisam dar OK) com prazo, reusando _begin_dual_confirm/_confirm_dual_ok/
_update_dual_confirm_timer sem uma linha nova de encanamento. A diferença é
o prazo — 20s em vez dos 7s dos outros avisos (EventStageTuning.
modal_seconds), porque este é o aviso que os dois precisam LER.

TRÊS LINHAS, e é regra: TÍTULO (que evento é), UMA linha do que ele vale, e
a chamada pra ação (ver EventStage.CALL_TO_ACTION). Nada de explicar quem
leva o prêmio ou o que acontece se ninguém for — pedido explícito do
usuário: "sim está certo isso que acontece mas não é pra pôr esse texto na
janela, não precisa explicar isso!".

Nasce em CÓDIGO, como o aviso da faixa de virada, porque MatchHUD.tscn é
cena do usuário (regra do projeto). Copia StyleBox e Theme do
ContestIntroModal: se ele repintar os avisos no editor, este acompanha.
```

<a id="panel-rect"></a>
## `PANEL_RECT`

```
JOGO DE CELULAR: texto grande (2026-09-07, 2ª passada — "aumente o tamanho
desse texto!!! jogo pra celular!!"). A janela cresceu junto com a fonte em
vez de a fonte ser espremida na caixa antiga: 500x268 numa tela de 960x540 é
metade da largura, que é o tamanho de um aviso que PARA o jogo.

3ª passada (2026-09-09): a janela passou a usar a FONTE DO JOGO (Press Start
2P) em vez da fonte padrão do Godot, e como ela é monoespaçada de uma "em"
por letra o texto ficou muito mais largo. A janela cresceu ~50% junto —
750x400, centrada em (105, 70) — a pedido do usuário ("mude a fonte pra fonte
do nosso jogo... vamos ter q aumentar a janela... aumente uns 50%").
Corpos: título 30, linha 24, chamada 22, botão 26.

ARMADILHA: a Press Start 2P NÃO tem VOGAL ACENTUADA MAIÚSCULA. "GRÁTIS" sai
"GRATIS" e "HERÓI" sai "HERóI". Por isso os títulos de EventStage.TEXTS e o
CALL_TO_ACTION foram reescritos sem acento em caixa alta.
```
