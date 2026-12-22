# rendering/night_glow/night_glow_tuning.gd

## cabecalho

Os números da LUZ DE MENTIRA (2026-09-25). `enabled = false` devolve a Noite de
antes (só lane escurecida + chão sem cor do convite).

- `texture`: padrão `FX/light_falloff_alpha.png` (degradê liso). Alternativa
  testada: `FX/night_glow_bands.png` (5 anéis duros) com `pixel_filter = true` —
  cara mais retrô, mas no herói lê como ALVO e briga com a onda do convite. Ficou
  como opção.
- `veil_color` (0,55 / 0,6 / 0,8): o quanto o chão escurece. Branco = sem véu.
  O véu soma com o `lane_tint` do BuildFocus e o `ground_brightness` do convite —
  se a lane ficar preta demais, clarear aqui antes de mexer nos outros dois.
- `towers_mode`: 0 nenhuma, 1 só as suas que o ouro paga, 2 todas (PADRÃO desde a
  3ª rodada: "por que o P2 não tem luz?" e "a Forja no turno 1 também não tem luz" —
  o modo 1 depende do convite, que não roda no Turno Zero). A dica do que o ouro paga
  continua no brilho dourado do convite.
- Presets por fonte em `tuning/night_glow/*.tres` (ver night_glow_preset).

**2026-09-28:** `in_turn_zero`, `fade_in_seconds` e `fade_out_seconds` saíram —
não tinham mais efeito com o ciclo por tempo (ver night_glow_layer). Entrou
`cycle_seconds` (padrão 60): duração de um ciclo dia+noite completo. Ajustável
no Inspector, sem precisar abrir o editor no clone (só o número no `.tres`).
