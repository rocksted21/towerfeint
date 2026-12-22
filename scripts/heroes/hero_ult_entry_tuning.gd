extends Resource
class_name HeroUltEntryTuning
## hero_ult_entry_tuning.gd — os números da ENTRADA TRIUNFAL do ULT (ver hero_ult_entry.gd),
## editáveis no Inspector. Instância padrão em res://tuning/hero_ult_entry_tuning.tres.
## ver docs/notas/heroes__hero_ult_entry.md#cabecalho

## Desliga tudo em 1 clique: o herói volta a descer andando, sem golpe de entrada.
@export var enabled: bool = true

@export_group("Salto")
## Agachado no lugar antes de decolar (os quadros de preparo do salto).
@export_range(0.0, 1.0, 0.05, "suffix:s") var crouch_seconds: float = 0.25
## Tempo no ar, da casa até o ponto de pouso na lane.
@export_range(0.2, 2.0, 0.05, "suffix:s") var air_seconds: float = 0.7
## Altura do arco no meio do voo.
@export_range(0.0, 200.0, 2.0, "suffix:px") var jump_height_px: float = 64.0
## Velocidade dos quadros do salto (o último fica parado no ar).
@export_range(4.0, 30.0, 1.0, "suffix:fps") var jump_fps: float = 20.0

@export_group("Sombra")
@export var shadow_enabled: bool = true
## Do centro do corpo até o pé (o corpo é desenhado pelo meio).
@export_range(-10.0, 40.0, 1.0, "suffix:px") var shadow_offset_px: float = 15.0
@export_range(4.0, 40.0, 1.0, "suffix:px") var shadow_radius_px: float = 13.0
@export var shadow_color: Color = Color(0, 0, 0, 0.35)
## No ponto mais alto ela encolhe até isto (1 = não encolhe).
@export_range(0.2, 1.0, 0.05) var shadow_min_scale: float = 0.55

@export_group("Pouso")
## Quanto dura o pouso de super-herói (joelho no chão e levanta).
@export_range(0.2, 2.0, 0.05, "suffix:s") var land_seconds: float = 0.65
## Tremor da tela no impacto (0 desliga).
@export_range(0.0, 20.0, 0.5, "suffix:px") var land_shake_px: float = 6.0
@export_range(0.05, 1.0, 0.05, "suffix:s") var land_shake_seconds: float = 0.35
## Poeira/anéis de chão no impacto.
@export var land_dust: bool = true

@export_group("Golpe de entrada")
## Quanto dura a pose do golpe (o BERRO do Gorlas) antes de ele ir brigar.
@export_range(0.3, 3.0, 0.05, "suffix:s") var cast_seconds: float = 1.1
## Em que ponto da pose o golpe sai (0 = começo, 1 = fim).
@export_range(0.0, 1.0, 0.05) var cast_hit_at: float = 0.4
## Anel do golpe no instante em que ele sai.
@export var cast_ring: bool = true
@export var cast_ring_color: Color = Color(1.0, 0.45, 0.2, 1.0)

@export_group("BERRO (Gorlas)")
## Quanto dura a ARRANCADA que as aliadas da lane ganham no berro.
@export_range(0.5, 10.0, 0.25, "suffix:s") var berro_rush_seconds: float = 4.0
## Atirador também corre? (na ARRANCADA normal ele fica de fora: escolta o melee).
@export var berro_includes_ranged: bool = false

# Golpes de entrada dos outros heróis (2026-10-05), ver scripts/heroes/ult_strikes/.
# Dano sempre em % da vida MÁXIMA de quem é atingido (escala sozinho com o nível).

@export_group("METEORO (Zarak)")
## Raio da explosão em volta do pouso.
@export_range(0.5, 4.0, 0.1, "suffix:células") var meteoro_radius_cells: float = 1.6
## Quanto da vida máxima de cada inimigo no raio a explosão tira.
@export_range(0.0, 1.0, 0.05) var meteoro_damage_pct: float = 0.45
## Tremor da tela no impacto dele (no lugar do tremor normal do pouso).
@export_range(0.0, 20.0, 0.5, "suffix:px") var meteoro_shake_px: float = 11.0
## Tamanho do estouro de fogo no chão.
@export_range(0.5, 5.0, 0.1) var meteoro_burst_size: float = 2.6
## Uma labareda do rastro a cada tanto, enquanto ele voa (0 = sem rastro).
@export_range(0.0, 0.3, 0.01, "suffix:s") var meteoro_trail_every: float = 0.05
@export var meteoro_ring_color: Color = Color(1.0, 0.45, 0.15, 1.0)

@export_group("REVOADA (Velara)")
## A pose dela é mais longa: some em morcegos e volta lá na frente.
@export_range(0.5, 4.0, 0.05, "suffix:s") var revoada_cast_seconds: float = 2.1
## Em que ponto da pose ela vira morcegos (0 = começo, 1 = fim).
@export_range(0.0, 1.0, 0.05) var revoada_hit_at: float = 0.35
## Quanto tempo ela fica virada em morcegos (fora do campo, sem barra).
@export_range(0.3, 2.5, 0.05, "suffix:s") var revoada_away_seconds: float = 1.05
## Quantas células ela avança enquanto é morcego (volta a ser ela lá na frente).
@export_range(0.0, 5.0, 0.25, "suffix:células") var revoada_advance_cells: float = 2.0
## Quanto da vida máxima cada mordida tira.
@export_range(0.0, 1.0, 0.05) var revoada_damage_pct: float = 0.25
## No máximo quantos inimigos da lane levam mordida.
@export_range(1, 12, 1) var revoada_max_bites: int = 8
## Ida do morcego até o inimigo.
@export_range(0.1, 1.0, 0.05, "suffix:s") var revoada_fly_seconds: float = 0.35
@export var revoada_ring_color: Color = Color(0.62, 0.2, 0.75, 1.0)

@export_group("DIVISÃO (Lumali)")
## Quantas slimes pequenas saem dela.
@export_range(1, 6, 1) var divisao_count: int = 4
## Nível das pequenas (1 = não se dividem de novo ao morrer; 2+ = a cascata do exército).
@export_range(1, 4, 1) var divisao_level: int = 1
## Vida das pequenas em relação à slime normal do mesmo nível.
@export_range(0.1, 1.0, 0.05) var divisao_hp_ratio: float = 0.5
## Até onde elas saltam em volta dela.
@export_range(0.2, 2.0, 0.05, "suffix:células") var divisao_spread_cells: float = 0.8
## Amassa e estica no salto/pouso/golpe (a arte do PixelLab quase não deforma).
@export_range(0.0, 0.6, 0.05) var divisao_squash: float = 0.3
## Em que ponto da pose ela estoura (0 = começo, 1 = fim).
@export_range(0.0, 1.0, 0.05) var divisao_hit_at: float = 0.55
@export var divisao_ring_color: Color = Color(0.5, 0.9, 0.35, 1.0)

@export_group("JULGAMENTO (Vossan)")
## Quanto da vida máxima cada coluna de luz tira.
@export_range(0.0, 1.0, 0.05) var julgamento_damage_pct: float = 0.35
## No máximo quantos inimigos da lane levam coluna.
@export_range(1, 16, 1) var julgamento_max_targets: int = 10
## Intervalo entre uma coluna e a próxima (do mais perto pro mais longe).
@export_range(0.0, 0.5, 0.01, "suffix:s") var julgamento_stagger_seconds: float = 0.12
## Em que ponto da pose ele aponta e as colunas começam a cair.
@export_range(0.0, 1.0, 0.05) var julgamento_hit_at: float = 0.62
@export var julgamento_ring_color: Color = Color(1.0, 0.85, 0.35, 1.0)

@export_group("ESPINHAL (Mykora)")
## Quanto da vida máxima os espinhos tiram de quem estiver no caminho.
@export_range(0.0, 1.0, 0.05) var espinhal_damage_pct: float = 0.35
## Até onde a onda de espinhos corre pela lane.
@export_range(1.0, 13.0, 0.5, "suffix:células") var espinhal_range_cells: float = 6.0
## Velocidade da onda.
@export_range(2.0, 30.0, 0.5, "suffix:células/s") var espinhal_speed_cells: float = 10.0
## Distância entre um tufo de espinhos e o próximo.
@export_range(0.25, 2.0, 0.05, "suffix:células") var espinhal_step_cells: float = 0.5
## Em que ponto da pose o cajado bate no chão.
@export_range(0.0, 1.0, 0.05) var espinhal_hit_at: float = 0.5
@export var espinhal_ring_color: Color = Color(0.45, 0.75, 0.3, 1.0)

@export_group("ARQUEIROS (Aldran)")
## Quanto da vida máxima a saraivada tira de cada alvo (dividido entre as flechas dele).
@export_range(0.0, 1.0, 0.05) var arqueiros_damage_pct: float = 0.3
## No máximo quantos inimigos da lane levam flecha.
@export_range(1, 16, 1) var arqueiros_max_targets: int = 8
## Flechas por alvo.
@export_range(1, 5, 1) var arqueiros_arrows_per_target: int = 2
## Intervalo entre um alvo e o próximo.
@export_range(0.0, 0.5, 0.01, "suffix:s") var arqueiros_stagger_seconds: float = 0.08
## Tempo de queda de cada flecha.
@export_range(0.1, 1.0, 0.05, "suffix:s") var arqueiros_fall_seconds: float = 0.32
## Em que ponto da pose ele ergue a espada e as flechas saem.
@export_range(0.0, 1.0, 0.05) var arqueiros_hit_at: float = 0.55
@export var arqueiros_ring_color: Color = Color(0.55, 0.75, 1.0, 1.0)
