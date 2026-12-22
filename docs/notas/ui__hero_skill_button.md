# Notas de `scripts/ui/hero_skill_button.gd`

<a id="cabecalho"></a>
## `cabecalho`

Pedido (2026-09-27): "botão de skill... vamos pôr 1 só, acima do ULTIMATE... só
o botão com cooldown por ora". Decidido com ele: UM botão (não dois), só o
botão + relógio + trava de clique; o EFEITO fica pra depois (gancho `fire()`).

- Fica acima do ULTIMATE do canto esquerdo, com `gap_above_ultimate` (22 px) de vão
  (o medo dele é clique errado). Mesma placa dos botões do anel (`board_ring_option.gd`).
- Cooldown `cooldown_seconds` (20 s) no relógio de jogo (`animation_clock`): véu
  escuro que desce e o número de segundos por cima. Apagado (alfa baixo) até
  recarregar, fora do combate e com o herói atordoado.
- Hoje o toque só esfria e diz na barra de status que o efeito não existe. Online: a
  recarga é local (quando houver efeito, host decide e o cliente pede, como o ESCUDO).
- Chave: `tuning/hero_skill_tuning.tres -> enabled`. Backup:
  `../backups/skill-e-interromper-na-obra-2026-09-27/`. Não conferido rodando.

<a id="cantos"></a>
## Cantos (2026-09-27, mesmo dia)

Ele previu o clique errado: skill colada em cima do ULTIMATE. Com o INTERROMPER
indo pra obra (`interrupt_on_site`), o canto direito ficou livre: o ULTIMATE vai
pra lá (`dockless_hud.gd::_place_ultimate`) e a SKILL toma o canto esquerdo. Um
polegar pra cada, sem vizinho. `interrupt_on_site = false` devolve o layout antigo
(ULTIMATE à esquerda, skill acima dele). Backup do dockless_hud no mesmo LEIA.

<a id="recarga-depois-do-efeito"></a>
## Recarga depois do efeito (2026-09-28)

Ele: o Gorlas buffava metade do turno (tambor 12 s, recarga 20 s contada do toque) e a Velara
executa rápido — muita variação entre heróis. Regra nova: a recarga só começa quando o EFEITO
acaba (`hero_skills.effect_active`: herói em campo fazendo skill, ou tropa ainda encantada).
Enquanto isso o véu fica cheio, sem número. Valor por herói no .tres
(`cooldown_drum/charm/call/fuse`, 30 s; `cooldown_seconds` = herói sem skill). Cliente: 2 s de
folga pro retrato trazer o efeito; nada veio (host recusou) = recarga começa assim mesmo.
Backup: `../backups/skill-recarga-2026-09-28/`. Não conferido rodando.

<a id="skill-pronta"></a>
## Abertura em recarga + "SKILL PRONTA" (2026-09-28)

- A partida começa com a skill TRANCADA (véu cheio) só durante o TURNO ZERO; acabou a
  preparação (1ª torre plantada), a recarga cheia começa a contar (`start_on_cooldown`).
  Corrigido no mesmo dia: antes esperava a virada 2.
- Quando a RECARGA fecha (não quando "dá pra usar", que piscaria a cada virada), sai a placa
  `hero_skill_ready_banner.gd` à direita do botão: herói animado (folha idle, já carregada),
  "SKILL PRONTA" + nome da skill, aura Kenney `light_01` na cor da skill, faixa de luz, brilho
  correndo 2x, borda respirando, 3 estrelas piscando, botão pulando com estouro de estrelas.
  Fica `ready_banner_seconds` (3 s) e some. Ele quer refazer no PixelLab depois.
- Conferido em clone (fotos). Textos em lang_en: SKILL READY / CHARM / SUMMON / MERGE.

## mao-de-cartas

2026-09-28: com a MÃO DE CARTAS o botão fica escondido mas o `tick` continua
contando a recarga — a carta SKILL lê `usable()`, `cooldown_left()`,
`is_locked()` e toca `press()`. A placa "SKILL PRONTA" mira na carta.

## cliente
2026-09-29 — antes o cliente acendia a SKILL só por mana/recarga (`return true`) e o host recusava com o
herói já na lane (depois do ULTIMATE), ocupado ou indo defender: carta acesa, toque, "SKILL indisponível".
Agora `_usable` chama `hero_skills.can_use` nos dois lados; `can_use` usa `CombatPhase.live()` (no cliente o
combate nunca é armado). Tudo que `can_use` lê vem no retrato (red_active/path/project, tower_assault,
guard, hero_lane_unit). Só `settling()` fica host-only — ali o host ainda recusa, com o motivo na tela.
