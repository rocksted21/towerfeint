# Bigorna da tropa abençoada pela Forja (2026-09-26)

## DORMENTE (2026-09-26, mesmo dia)
Pedido: "deixe dormente o código de subir 1 nível de unidade aliada". O +1 NÍVEL
da Forja está DESLIGADO: `TowerPulseTuning.forge_level_bonus_enabled = false`
(tuning/tower_pulse_tuning.tres, Inspector). Com ele desligado
`_spawn_tower_reinforcements` nem escolhe `forge_bonus_cell`, então nenhuma tropa
sobe de nível, nada é carimbado e a bigorna nunca aparece. Nada foi apagado
(forge_bonus_cell, ForgeBlessing, ForgeBlessingIcon, tuning da bigorna seguem no
lugar). Religar = marcar a caixa. A martelada da Forja e a leva da própria Forja
capturada não mudaram. O aviso da torre neutra (first_match_coach_tuning,
neutral_tower_hint_text) ainda cita "+1 NÍVEL NUMA TROPA SUA".

Pedido: a tropa que ganhou o +1 NÍVEL da Forja leva um ícone na cabeça, igual
à coroa do herói de guerra (ver match__war_hero.md).

## Quem é abençoada
Só a leva da torre do dono MAIS PERTO da Forja nível 2+ (forge_bonus_cell em
TowerReinforcements), e só quando o nível subiu de verdade — torre já no teto
3 não sobe e não ganha bigorna. As tropas da própria Forja capturada
(forge_troop sem bônus) também não. Vale pro eco de virada e pra segunda tropa
do alcance, que saem da mesma batida.

## Como viaja
TowerReinforcements marca as entradas da fila (ForgeBlessing.tag_pending) →
TroopSpawn passa a marca pra tropa (ForgeBlessing.stamp) → campo
"forge_blessed" na tropa, que viaja no retrato (não está no _SKIP_KEYS).

## Desenho
ForgeBlessingIcon, na camada das barras de vida (troop_hp_bar_layer, z 8),
logo depois da coroa. PNG `ui/icones/bigorna_forja.png` (19×12, ferro em
brasa, contorno 3a2410 igual ao da coroa) — pixel desenhado à mão, dá pra
trocar pelo Inspector. Se a tropa também é herói de guerra, a bigorna sai pro
lado da coroa (beside_crown_offset_x). Knobs em tuning/forge_blessing_tuning.tres.
