# Notas de `scripts/match/core_death_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
core_death_tuning.gd — números da MORTE DO NÚCLEO (ver
scripts/match/core_death_sequence.gd), num Resource editável pelo Inspector
como manda a regra do projeto. Instância padrão em
res://tuning/core_death_tuning.tres.

Pedido do usuário 2026-09-04: "quando bate zero no núcleo, instantaneamente
aparece a tela de gameover" — o pulso de dano que já existia (_pulse_core)
nunca era visto no golpe final porque o painel subia no MESMO frame.
```

<a id="panel-delay"></a>
## `panel_delay`

```
Quanto tempo o tabuleiro fica na tela depois do golpe final, antes do
painel subir. O mundo já está congelado aqui (game.game_over barra o
_process da partida, ver arcane_feint_match), então este é o tempo em que
o jogador VÊ o núcleo indo embora.
```

<a id="pulse-hits"></a>
## `pulse_hits`

```
Quantas vezes o pulso de dano do núcleo é reaplicado durante a sequência
(ver game._pulse_core): é ele que treme o número na HUD e acende a
CoreHitVignette na cor do impacto. Reaplicar mantém a vinheta acesa a
sequência inteira em vez de apagar em 0.3s.
```

<a id="death-sound"></a>
## `death_sound`

```
Som do momento da morte. "TimeStop" é o sting de "o tempo parou" que o
ultimate e o hino já usam (res://audio/Tempo_Stop.mp3) — serve porque é
exatamente essa a sensação. Pra trocar por um estouro próprio: crie o nó
UI/<nome> em scenes/audio/AudioManager.tscn, arraste o mp3 no Inspector e
troque esta string. Nome que não existe simplesmente não toca (play_ui
devolve null), não quebra nada.
```
