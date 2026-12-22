# Notas de `scripts/heroes/hero_anthem_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_anthem_tuning.gd — números do EMOTE DO HINO num Resource editável pelo
Inspector (regra do projeto: valor de tuning vira .tres, não const espalhada
pelo script — ver [[feedback_tunable_via_inspector]]). Instância padrão em
res://tuning/hero_anthem_tuning.tres, carregada via preload em
scripts/heroes/hero_anthem_system.gd. Mesmo padrão de EventGrabTuning /
HeroMovementTuning.

─── O QUE O HINO VIROU (pedido do usuário: "eu só queria tunar o hino que nós
já temos") ───
Até aqui o hino RESOLVIA NA HORA, com o herói parado onde estava. Agora:
  1. O botão do HINO (leque de EMOTE) fica APAGADO enquanto há evento no
     centro do mapa — marcador de relíquia/célula, leilão de captura ou
     qualquer congelamento dramático (ver EmoteSystem._anthem_available).
  2. Sem evento, castar o hino manda o herói ANDAR até a célula do evento e
     DANÇAR a pose de vitória junto com a dupla de res://scenes/NPCs/
     tocando.tscn (violonista + dançarino). Eles ficam ali `hold_beats`
     turno(s) e somem no início do turno seguinte; o herói volta pro
     cantinho sozinho (ver RitualSystem._send_idle_hero_home).
```

<a id="dance-anim-speed"></a>
## `dance_anim_speed`

```
─────────────────── POSE DE DANÇA DO HERÓI ───────────────────
Multiplicador de SPRITE_FPS no ciclo de "attack" usado como pose de dança
(o mundo está rodando aqui, diferente da comemoração de evento — ver
MatchRenderer._draw_hero, ramo `dancing`). Baixo = dança mais lenta.
```

<a id="guitarrista-offset"></a>
## `guitarrista_offset`

```
─────────────────── DUPLA DE tocando.tscn ───────────────────
Posição do violonista (nó "guitarrista") e do dançarino (nó "jacare") em
relação ao CENTRO da célula do evento, em pixels de mundo. A dupla é
instanciada de res://scenes/NPCs/tocando.tscn (sem os TileMapLayer de chão
de taverna — ver HeroAnthemSystem._spawn_band). Os dois foram aproximados do
centro em 8 px: guitarrista em X=-22 e jacaré em X=20.
```
