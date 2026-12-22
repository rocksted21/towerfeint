extends Resource
## hero_skill_tuning.gd — números do BOTÃO DE SKILL, das skills de cada herói (TAMBOR,
## ENCANTO, CHAMADO, FUSÃO, MÁRTIR, CASCA, ESCUDO REAL) e do INTERROMPER que saiu do canto pra cima da obra.
## Instância em res://tuning/hero_skill_tuning.tres. ver docs/notas/ui__hero_skill_button.md#cabecalho

@export_group("Skill")
## Botão de skill acima do ULTIMATE (desligado = some).
@export var enabled: bool = true
## Recarga depois de usar (segundos de jogo, o mundo parado não conta).
## Desde 09-28 conta do FIM DO EFEITO (tambor parou, encanto acabou), não do toque.
## Uma por herói: o tambor é em área e pode pagar mais caro.
@export_range(1.0, 120.0, 1.0, "suffix:s") var cooldown_seconds: float = 30.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var cooldown_drum: float = 30.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var cooldown_charm: float = 30.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var cooldown_call: float = 30.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var cooldown_fuse: float = 30.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var cooldown_martyr: float = 30.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var cooldown_bark: float = 30.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var cooldown_royal: float = 30.0
## A partida começa com a skill em recarga; a conta começa quando o Turno Zero acaba (09-28).
@export var start_on_cooldown: bool = true
## Quanto tempo a placa "SKILL PRONTA" fica ao lado do botão.
@export_range(0.5, 8.0, 0.1, "suffix:s") var ready_banner_seconds: float = 3.0
## Ícone que acompanha a skill de cada herói no botão.
@export_file("*.svg") var icon_drum: String = "res://ui/icones/botoes_ui/orc/skill.svg"
@export_file("*.svg") var icon_charm: String = "res://ui/icones/botoes_ui/vampire/skill.svg"
@export_file("*.svg") var icon_call: String = "res://ui/icones/botoes_ui/infernal/skill.svg"
@export_file("*.svg") var icon_fuse: String = "res://ui/icones/botoes_ui/slime/skill.svg"
@export_file("*.svg") var icon_martyr: String = "res://ui/icones/botoes_ui/religiosos/skill.svg"
@export_file("*.svg") var icon_bark: String = "res://ui/icones/botoes_ui/natureza/skill.svg"
@export_file("*.svg") var icon_royal: String = "res://ui/icones/botoes_ui/reino_humano/skill.svg"
## TAMBOR (o efeito da skill): o herói desce pra lane SEM brigar e anda junto das tropas
## por esse tempo, buffando em área, depois volta. 0 = a skill só esfria, sem efeito.
@export_range(0.0, 60.0, 1.0, "suffix:s") var march_seconds: float = 12.0
## Raio do buff, em células do tabuleiro.
@export_range(0.5, 8.0, 0.1) var drum_radius_cells: float = 3.0
## Quanto as tropas aliadas dentro do raio ficam mais rápidas (andar e ritmo de ataque).
@export_range(1.0, 3.0, 0.05) var drum_speed_mult: float = 1.35
## Redução percentual do dano recebido enquanto o buff do Tambor está ativo.
## ver docs/notas/heroes__hero_skill_march.md#defesa
@export_range(0, 95, 1, "suffix:%") var drum_defense_pct: int = 20
## Velocidade do herói em campo nas skills (ele nunca passa do ponto onde a skill manda
## parar, então mais rápido só quer dizer "chega mais cedo").
@export_range(0.5, 4.0, 0.05) var skill_hero_speed_mult: float = 2.4
## Teto da descida do platô até o ponto da skill (longe = ele corre mais, nunca demora mais).
@export_range(0.25, 5.0, 0.05, "suffix:s") var skill_walk_in_max_seconds: float = 2.0
## TAMBOR: quanto atrás da tropa acompanhada o Gorlas marcha, em células.
@export_range(0.0, 3.0, 0.05) var follow_gap_cells: float = 0.9
## De quanto em quanto tempo o tambor confere quem está no raio (nunca por quadro).
@export_range(0.1, 1.0, 0.05, "suffix:s") var drum_scan_seconds: float = 0.5
## Círculo que marca a área (Kenney). Troque o PNG à vontade pra testar o visual.
@export_file("*.png") var aura_texture: String = "res://FX/kenney_particle_pack/circle_03.png"
## Cor e pulso do círculo.
@export var aura_color: Color = Color(1.0, 0.78, 0.25, 0.55)
@export_range(0.0, 4.0, 0.1, "suffix:Hz") var aura_pulse_hz: float = 1.2
## Notas musicais saindo do Gorlas enquanto toca (desenhadas na hora, sem PixelLab).
## 0 = desliga. ver docs/notas/heroes__hero_skill_march.md#notas
@export_range(0.0, 3.0, 0.05, "suffix:s") var note_interval_seconds: float = 0.35
@export_range(0.2, 4.0, 0.05, "suffix:s") var note_life_seconds: float = 1.1
@export_range(0.5, 4.0, 0.05) var note_rise_cells: float = 1.6
@export_range(0.02, 1.0, 0.01) var note_head_cells: float = 0.055
@export var note_color: Color = Color(1.0, 0.85, 0.35, 0.95)
## Vão entre o botão da skill e o ULTIMATE (contra clique errado).
@export_range(0.0, 80.0, 1.0) var gap_above_ultimate: float = 22.0

@export_group("Alvos perto dos núcleos")
## Até esta distância, inclusive, não inicia nem aplica skill na tropa.
## Casca, Mártir e Escudo Real excluem apenas o núcleo inimigo.
@export_range(0.0, 6.0, 0.25) var target_core_exclusion_cells: float = 2.0

@export_group("Encanto (Velara)")
## Alvo só fica disponível depois de avançar estes grids desde seu lado de nascimento.
## Espelho pelo último centro do tabuleiro (COLS - 1), igual para os dois times.
@export_range(0, 6, 1) var charm_min_advance_cells: int = 3
## A que distância do alvo ela para e conjura, em células.
@export_range(0.3, 4.0, 0.05) var charm_reach_cells: float = 1.3
## Quanto tempo ela fica conjurando no lugar antes de voltar.
@export_range(0.1, 3.0, 0.05, "suffix:s") var charm_cast_seconds: float = 0.8
## Desiste se não alcançar o alvo nesse tempo.
@export_range(1.0, 15.0, 0.5, "suffix:s") var charm_approach_max_seconds: float = 6.0
## Arte provisória (Kenney): anel no chão da encantada, MIRA girando no alvo enquanto ela vai,
## CORAÇÃO na cabeça da encantada. Troque pela arte do PixelLab.
@export_file("*.png") var charm_ring_texture: String = "res://FX/kenney_particle_pack/circle_03.png"
@export_file("*.png") var charm_aim_texture: String = "res://FX/kenney_particle_pack/magic_03.png"
@export_file("*.png") var charm_symbol_texture: String = "res://FX/kenney_particle_pack/symbol_01.png"
@export var charm_color: Color = Color(0.95, 0.3, 0.85, 0.9)
@export_range(0.5, 4.0, 0.05) var charm_ring_cells: float = 1.6
@export_range(0.5, 4.0, 0.05) var charm_aim_cells: float = 1.4
@export_range(0.2, 3.0, 0.05) var charm_symbol_cells: float = 0.8

@export_group("Chamado (Zarak)")
## Quanto tempo ele conjura de frente pra torre antes de ela soltar a leva extra.
@export_range(0.2, 4.0, 0.05, "suffix:s") var call_cast_seconds: float = 1.2
## Legado de 09-29; a regra ativa de uma tropa/leva agora está em hero_skill_progression.tres.
## ver docs/notas/heroes__hero_skill_call.md#progressao
@export var call_single_troop: bool = true
## Arte provisória (Kenney): círculo de fogo no chão da torre e chamas em volta. Troque pela
## arte do PixelLab.
@export_file("*.png") var call_ring_texture: String = "res://FX/kenney_particle_pack/circle_03.png"
@export_file("*.png") var call_flame_texture: String = "res://FX/kenney_particle_pack/flame_03.png"
@export var call_color: Color = Color(1.0, 0.5, 0.15, 1.0)
@export_range(0.5, 5.0, 0.05) var call_ring_cells: float = 2.4
## A BOLA DE FOGO que sai da torre e voa até a borda da lane; a leva só nasce quando ela chega.
@export_range(0.2, 3.0, 0.05, "suffix:s") var call_bolt_seconds: float = 0.7
## Tamanho da cabeça da bola, em células.
@export_range(0.2, 3.0, 0.05) var call_bolt_cells: float = 0.9
## Quantas fileiras dentro da lane ele para, contadas a partir da PRÓPRIA torre — mesmo número
## pro norte e pro sul (2026-09-28: no norte ele estava chegando perto demais).
## ver docs/notas/heroes__hero_skill_call.md#distancia-simetrica
@export_range(0.5, 4.0, 0.05) var call_stand_rows_from_tower: float = 2.0
## RETA FINAL (10-01): quando toda tropa da leva normal está a até isto (células) da linha do
## núcleo, o CHAMADO fecha pros dois até a próxima virada. 0 = desligado.
## ver docs/notas/heroes__hero_skill_final_stretch.md#cabecalho
@export_range(0.0, 4.0, 0.25) var call_final_stretch_cells: float = 1.0

@export_group("Fusão (Lumali)")
## Distância do núcleo inimigo que protege as duas células finais contra a busca da Fusão.
@export_range(0.0, 6.0, 0.25) var fuse_core_exclusion_cells: float = 2.0
## Tempo máximo para atravessar o campo e completar a busca; ao vencer, a slime engolida volta.
@export_range(10.0, 90.0, 1.0, "suffix:s") var fuse_travel_timeout_seconds: float = 45.0
## Quanto tempo ela fica com a gosma dentro antes de cuspir a slime promovida.
@export_range(0.2, 4.0, 0.05, "suffix:s") var fuse_cast_seconds: float = 1.2
## Quanto a que fica cresce por tropa engolida, e o teto configurável da skill.
@export_range(0.0, 0.6, 0.01) var fuse_scale_per_troop: float = 0.2
@export_range(1.0, 2.5, 0.05, "suffix:x") var fuse_max_scale: float = 1.8
## Anel verde sob o grupo enquanto ela vai (Kenney provisório). Troque pela arte do PixelLab.
@export_file("*.png") var fuse_ring_texture: String = "res://FX/kenney_particle_pack/circle_03.png"
@export var fuse_color: Color = Color(0.45, 1.0, 0.35, 0.85)
@export_range(0.5, 4.0, 0.05) var fuse_ring_cells: float = 1.3

@export_group("Mártir (Vossan)")
## A que distância ATRÁS da aliada ele para e unge, em células.
@export_range(0.3, 4.0, 0.05) var martyr_reach_cells: float = 1.2
## Quanto tempo ele fica ungindo no lugar antes de voltar.
@export_range(0.1, 3.0, 0.05, "suffix:s") var martyr_cast_seconds: float = 0.8
## Desiste se não alcançar a aliada nesse tempo.
@export_range(1.0, 15.0, 0.5, "suffix:s") var martyr_approach_max_seconds: float = 6.0
## Vida com que a ungida levanta (fração da vida cheia).
@export_range(0.05, 1.0, 0.05) var martyr_rise_hp_ratio: float = 0.5
## Quanto tempo o corpo fica no chão antes de levantar (a coluna de luz desce nesse meio).
@export_range(0.0, 3.0, 0.05, "suffix:s") var martyr_rise_delay: float = 0.6
## Arte provisória (Kenney): auréola na cabeça da ungida e coluna de luz na volta.
## Auréola vazia = anel desenhado na hora. Troque pela arte do PixelLab.
@export_file("*.png") var martyr_halo_texture: String = ""
@export_file("*.png") var martyr_pillar_texture: String = "res://FX/kenney_particle_pack/light_01.png"
@export var martyr_color: Color = Color(1.0, 0.88, 0.45, 0.95)
@export_range(0.3, 3.0, 0.05) var martyr_halo_cells: float = 0.7
## Altura da auréola acima do centro da tropa, em células.
@export_range(0.3, 3.0, 0.05) var martyr_halo_lift_cells: float = 1.15
@export_range(1.0, 8.0, 0.1) var martyr_pillar_cells: float = 4.0
@export_range(0.3, 3.0, 0.05, "suffix:s") var martyr_pillar_seconds: float = 1.4

@export_group("Casca (Natureza)")
## A que distância ATRÁS da aliada ela para e veste a casca, em células.
@export_range(0.3, 4.0, 0.05) var bark_reach_cells: float = 1.2
## Quanto tempo ela fica vestindo no lugar antes de voltar.
@export_range(0.1, 3.0, 0.05, "suffix:s") var bark_cast_seconds: float = 0.8
## Desiste se não alcançar a aliada nesse tempo.
@export_range(1.0, 15.0, 0.5, "suffix:s") var bark_approach_max_seconds: float = 6.0
## Quanto tempo a casca dura na tropa.
@export_range(1.0, 60.0, 0.5, "suffix:s") var bark_seconds: float = 12.0
## Dano devolvido a quem acerta a encascada com qualquer ataque.
@export_range(0, 10, 1) var bark_reflect: int = 3
## Fio da Guardiã até a aliada e tamanho do anel de casca (em células).
@export_range(0, 100, 1, "suffix:%") var bark_shield_pct: int = 20
@export var bark_color: Color = Color(0.55, 0.85, 0.35, 0.95)
@export_range(0.3, 3.0, 0.05) var bark_ring_cells: float = 0.9

@export_group("Escudo Real (Reino Humano)")
## A que distância ATRÁS da aliada ele para e ergue o escudo, em células.
@export_range(0.3, 4.0, 0.05) var royal_reach_cells: float = 1.2
## Quanto tempo ele fica erguendo no lugar antes de voltar.
@export_range(0.1, 3.0, 0.05, "suffix:s") var royal_cast_seconds: float = 0.8
## Desiste se não alcançar a aliada nesse tempo.
@export_range(1.0, 15.0, 0.5, "suffix:s") var royal_approach_max_seconds: float = 6.0
## Quanto tempo o escudo dura na tropa (quebra antes se esvaziar).
@export_range(1.0, 60.0, 0.5, "suffix:s") var royal_seconds: float = 12.0
## Vida do escudo em % da vida máxima da aliada (50 = o mesmo que o MÁRTIR devolve).
@export_range(5, 200, 5, "suffix:%") var royal_shield_pct: int = 50
## Fio do herói até a aliada, bolha e brasão (tamanho da bolha em células).
@export var royal_color: Color = Color(1.0, 0.82, 0.3, 0.95)
@export_range(0.3, 3.0, 0.05) var royal_ring_cells: float = 1.0

@export_group("Balão da fala")
## A skill saiu: o herói "fala" num balão de quadrinho, pros dois verem. Desligado = sem balão.
## ver docs/notas/ui__skill_callout_bubble.md#cabecalho
@export var callout_enabled: bool = true
## Frase por skill (curta: a fonte pixel é larga). Inglês em lang_en.gd.
@export var callout_lines: Dictionary = {
	"drum": "BATAM FORTE!",
	"charm": "VEM COMIGO!",
	"call": "SURJAM DO FOGO!",
	"fuse": "JUNTEM-SE!",
	"martyr": "LEVANTA-TE!",
	"bark": "CASCA!",
	"royal": "EM GUARDA!",
}
@export_range(0.5, 6.0, 0.1, "suffix:s") var callout_seconds: float = 2.2
@export_range(16, 32, 1) var callout_font_size: int = 18
## Onde a ponta do rabinho encosta, a partir do centro do herói desenhado (negativo = acima).
@export var callout_lift: Vector2 = Vector2(0.0, -44.0)

@export_group("IA")
## A IA usa a skill do herói dela (mesma recarga do botão). ver docs/notas/rituals__ai_hero_skill.md
@export var ai_uses_skill: bool = true
## Chance de soltar a cada pensada (2,5 s) quando está recarregada e o herói livre.
@export_range(0.0, 1.0, 0.05) var ai_skill_chance: float = 0.4
## CHAMADO da IA (10-01): cada uso solta 1 tropa lá na borda dela, que segura a virada até
## cruzar o campo. Com mana sobrando no fim ela encadeava e o turno não fechava.
## Só chama se ainda há tropa inimiga viva em campo (briga pra reforçar).
@export var ai_call_needs_enemy_troops: bool = true
## Quantos CHAMADOS a IA solta por virada (0 = sem teto).
@export_range(0, 5, 1) var ai_call_max_per_turn: int = 0


@export_group("Interromper na obra")
## O INTERROMPER sai do canto e aparece em cima da torre que o inimigo CONSTRÓI
## (evolução não). Desligado = o botão do canto de sempre.
@export var interrupt_on_site: bool = true
## Quanto o botão sobe acima do topo da obra, em células.
@export_range(0.0, 3.0, 0.1) var interrupt_lift_cells: float = 0.9


func icon_for(skill: String) -> String:
	match skill:
		"drum":
			return icon_drum
		"charm":
			return icon_charm
		"call":
			return icon_call
		"fuse":
			return icon_fuse
		"martyr":
			return icon_martyr
		"bark":
			return icon_bark
		"royal":
			return icon_royal
	return ""


func tooltip_for(skill: String) -> String:
	var text := ""
	match skill:
		"drum":
			return Lang.t("Tambor: acelera aliadas próximas. +%d%% DEF.") % drum_defense_pct
		"charm":
			return Lang.t("Encanto: converte uma inimiga até morrer ou chegar ao núcleo.") \
				+ "\n" + (Lang.t("Só após avançar %d grids desde o spawn.") % charm_min_advance_cells) \
				+ "\n" + (Lang.t("Alvo a mais de %s grids dos dois núcleos.") % str(target_core_exclusion_cells))
		"call":
			text = "Chamado: a torre escolhida solta reforços."
		"martyr":
			text = "Mártir: a aliada mais forte levanta uma vez ao morrer."
		"bark":
			text = "Casca: quem bate na aliada mais forte leva dano de volta."
		"royal":
			text = "Escudo Real: protege mais aliadas conforme o nível."
		"fuse":
			text = "Fusão: promove uma slime ou cura nv3. Escala com o nível do herói."
	return Lang.t(text)
