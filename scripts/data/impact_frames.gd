extends RefCounted
## impact_frames.gd — sétimo pedaço tirado do arcane_feint_match.gd
## (2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
## Só DADO puro aqui — em qual frame do sprite de ataque o golpe (herói ou
## tropa) acerta de verdade — nenhuma lógica de sincronização mora aqui,
## isso continua todo em arcane_feint_match.gd. O arquivo grande
## ver docs/notas/data__impact_frames.md#cabecalho

## Frame do sprite de ataque em que o herói acerta o golpe — mesma convenção do…
## ver docs/notas/data__impact_frames.md#hero-attack-impact-frames
const HERO_ATTACK_IMPACT_FRAMES := {
	# CONFERIDOS NA FOLHA (2026-09-05, olhando a linha do LADO quadro a quadro):
	# Gorlas — o machado vem de cima e por trás nos quadros 4/5, borra no 6 e
	# chega ESTICADO na frente do corpo no 7; 8 e 9 são a volta.
	"orc": 7,
	# Zarak — o arco de fogo cresce do 4 ao 6 e abre INTEIRO na frente no 7,
	# descendo no 8/9.
	"infernal": 7,
	# Lumali — CONFERIDO PELO USUÁRIO na folha nova (2026-09-07): 7.
	# ver docs/notas/data__impact_frames.md#bloco-3
	"slime": 7,
	# Velara — FOLHA NOVA DE COMBATE (2026-09-18, o golpe de capa + garra):
	# o arco vermelho nasce no 6, abre INTEIRO na frente no 7 e some no 8/9.
	# O 4 de antes era da folha velha, em que ela mal se mexia.
	# ver docs/notas/data__impact_frames.md#bloco-4
	"vampire": 7,
	# Vossan B (2026-10-04) — a maça desce e o sol de luz estoura no 6º quadro.
	"religiosos": 6,
	# Guardiã-Cogumelo — o cajado bate na frente e estoura no 6º quadro (de frente).
	"natureza": 6,
	# ALDRAN (2026-10-04) — o corte de espada estoura em luz no 5º quadro.
	"reino_humano": 5,
}
## Onde o golpe acerta, em fração da folha, pra quem não está na tabela acima.
## ver docs/notas/data__impact_frames.md#hero-attack-impact-ratio
const HERO_ATTACK_IMPACT_RATIO := 0.75
## Frame de impacto contado como o jogador vê no sprite sheet (começa em 1).
## ver docs/notas/data__impact_frames.md#troop-attack-impact-frames
const TROOP_ATTACK_IMPACT_FRAMES := {
	"skeleton": 7,
	"swordsman": 5,
	"orc_grunt": 5,
	"orc_berserker": 6,
	# Zumbi vomita — o golpe (o vômito saindo) acontece no 7º frame, não no 6º
	# (correção do usuário 2026-08-22).
	"zombie": 7,
	# Fantasma morde o chão — acontece no 6º frame, não no 7º (idem).
	"ghost": 6,
	# Gnoll de Pedra: pula, e bate as mãos no chão no 4º frame — o slam em
	# área (ver "splash" em troop_registry.gd) só acontece nesse instante,
	# não no começo do salto.
	"stone_gnoll": 4,
	# Lich: o míssil/nova só sai no 5º frame do attack_*_lvl* (ver
	# _resolve_pending_lich_fires em troop_system.gd), não no começo do
	# swing. Pedido do usuário 2026-08-22.
	"lich": 5,
	# Demônio: a estocada do tridente acerta no 6º frame do attack_*_lvl* —
	# é onde a bola de fogo aparece na ponta da arma (ver "demon_fire" em
	# troop_registry.gd). Pedido do usuário 2026-08-24.
	"demon": 6,
	# Diabrete (níveis 1/2 — o 3 tem ataque próprio, ver "imp_flying" em…
	# ver docs/notas/data__impact_frames.md#bloco-7
	"imp": 4,
	# Slimes (2026-08-26): o bote é o mesmo gesto nos quatro — a gosma só encosta no…
	# ver docs/notas/data__impact_frames.md#bloco-8
	"slime_padrao": 6,
	"slime_melee_elite": 5,
	# 2026-08-30: os 3 níveis do Slime à Distância NÃO têm mais o mesmo gesto — o usuário…
	# ver docs/notas/data__impact_frames.md#bloco-9
	"slime_ranged": {1: 5, 2: 6, 3: 6},
	# Era 6 — corrigido 2026-08-30 conferindo o sprite sheet real do Chefe:
	# a mordida acontece no 7º quadro nos 3 níveis (simples/terra/ar).
	"slime_boss": 7,
	# Caçador Orc (2026-09-03): virou arremesso com recuo+investida (run_attack_*_lvl*…
	# ver docs/notas/data__impact_frames.md#bloco-10
	"orc_hunter": 6,
	# Religiosos (2026-09-22, provisório): Monge/Cultista batem com a REZA do
	# pack (mãos juntas no 3º quadro); Padre solta a luz no 4º; Líder ergue os
	# braços no 8º do summon.
	# Monge: os 3 níveis são personagens do PixelLab (32/40/48 px) e esticam o
	# punho no 5º quadro, tanto no soco comum quanto no gigante da Penitência.
	"monge": 5,
	"cultista": 3,
	"padre": 4,
	# Líder = Jesus (2026-10-01): bate o cajado/cruz/estandarte no chão no 5º quadro.
	"lider_religioso": 5,
}
