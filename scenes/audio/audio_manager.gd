extends Node

## Biblioteca global de efeitos. Cada evento aponta para um no da cena
## AudioManager, o que deixa som e volume ajustaveis pelo Inspector.

## Browsers Android antigos perdem o áudio antes de qualquer coisa quando há
## dezenas de decodificadores simultâneos. O limite vale só para SFX curtos;
## música, voz e loops continuam intactos. Sons novos são descartados, em vez
## de roubar/cortar um som que já está tocando (o que produz os "pipocos").
const MAX_SIMULTANEOUS_SFX := 20

## Hook de rede (ver scripts/net/net_match.gd). No HOST de uma partida online,
## net_match.setup() põe aqui um Callable(path, volume_db, bus); a partir daí
## TODO som de tiro único que passa por _play() é também registrado pro cliente
## recriar (ele não roda a simulação, ver net_match._replay_sfx). Callable()
## vazio = offline ou cliente — _play() nem chama. net_match.setup() e
## arcane_feint_match._exit_tree limpam isto ao trocar de cena.
var net_sfx_sink: Callable = Callable()

## CLIENTE online: recria um som que o host disparou (net_match._replay_sfx
## chama aqui). Carrega o mesmo arquivo e toca no MESMO volume/bus.
func play_networked(path: String, volume_db: float, bus: String = "SFX") -> void:
	if path.is_empty():
		return
	if bus == "Voices":
		path = _localized_voice_path(path)
	var sound := load(path) as AudioStream
	if sound != null:
		_play(sound, volume_db, bus, true, not _is_troop_audio(sound))

## Players em loop do som de "castando" (ver start_cast_loop/stop_cast_loop),
## um por time. Separado dos players de tiro único de _play() porque esses
## precisam ser encontrados de novo mais tarde pra serem cortados no meio —
## _play() se auto-destrói sozinho ao terminar, o que é o oposto do que um
## loop precisa.
const CAST_LOOP_PITCH_JITTER := 0.035

## Passo do herói: os dois heróis costumam andar no MESMO frame (ver
## _move_heroes em ritual_system.gd, que chama _advance_hero("blue") e
## _advance_hero("red") em sequência). Sem trava, os dois passos idênticos
## tocam no mesmo instante e somam volume — soa "dobrado". Um só passo por
## janela curta já dá o ritmo da caminhada; o 2º pedido no mesmo frame é
## ignorado. Pedido do usuário 2026-08-26.
const HERO_STEP_MERGE_MS := 90
var _last_hero_step_ms := -999999

## Toca no exato início de cada batida (ver _start_beat em
## arcane_feint_match.gd) — o "aviso que o turno começou" pedido pelo
## usuário, pra sentir o ritmo sem precisar ficar olhando o relógio.
## Precisa de um nó "UI/VirouBatida" nesta cena (mesmo formato dos irmãos
## Clique/Selecionar/Hover/Sucesso/Erro: um Node com o script de perfil,
## "som" apontando pro áudio e "volume_db" ajustado) — sem o nó, o
## get_node_or_null de dentro de play_ui() só devolve null e nada toca,
## sem crashar.
func play_beat_start() -> void:
	play_ui("VirouBatida")

## COMEMORAÇÃO DE CONQUISTA DE EVENTO (2026-09-05, pedido do usuário: "ao
## coletar o bônus do evento, quero que toque um som"). Toca uma vez, no frame
## em que o herói vencedor chega na célula e o congelamento dramático abre (ver
## EventGrab.begin). Precisa de um nó "UI/ConquistaEvento" nesta cena (mesmo
## formato dos irmãos Clique/Reliquia/TorreConcluida: um Node com o script de
## perfil, "som" apontando pro áudio e "volume_db" ajustado) — sem o nó, o
## get_node_or_null de dentro de play_ui() devolve null e nada toca, sem
## quebrar, então dá pra arrastar o arquivo depois.
func play_event_grab() -> void:
	play_ui("ConquistaEvento")

## DANO NO NÚCLEO, do ponto de vista do jogador local (2026-09-06, pedido do
## usuário: "quero que o player tenha sensação auditiva de quando ele está
## tomando"). Chamado de game._pulse_core, que roda nos DOIS lados por conta
## própria — no host via troop_movement, no cliente via a queda de
## blue_core/red_core no retrato. Por isso NÃO passa pelo net_sfx_sink
## (play_ui_local): se o host streamasse o "acerto" dele, o cliente tocaria
## "acerto" quando devia tocar "dano". `taken` = foi o MEU núcleo que levou.
## Precisa dos nós "UI/NucleoAcerto" e "UI/NucleoDano" em AudioManager.tscn —
## sem eles, play_ui_local só devolve null e nada toca.
func play_core_hit(taken: bool) -> void:
	play_ui_local("NucleoDano" if taken else "NucleoAcerto")

## Começa (ou mantém) o som de "castando" em loop pro time, enquanto ele
## sustenta um ritual (construir/capturar/evoluir/profanar/feint) — ver
## ritual_system._sync_cast_loop_audio, que chama isto todo frame enquanto
## há um projeto ativo e stop_cast_loop() no frame em que ele some (concluído,
## interrompido, desistido, perdido em disputa). Chamar de novo com o loop já
## tocando é um no-op — não reinicia o som do zero a cada frame.
## Precisa de um nó "UI/CastarInicio" nesta cena (mesmo formato dos irmãos).
## UM único player de loop de "castando", compartilhado pelos dois times. Antes
## era um player por time e, quando os dois castavam junto, o mesmo clipe tocava
## em dobro (soava "duplicado" mesmo com o pitch jitter). Agora o loop é ligado
## enquanto QUALQUER time estiver castando e só corta quando NINGUÉM está — os
## times ativos ficam registrados em _cast_loop_teams. Pedido do usuário
## 2026-08-26.
var _cast_loop_teams: Dictionary = {}
var _cast_loop_shared: AudioStreamPlayer = null

func start_cast_loop(team: String) -> void:
	_cast_loop_teams[team] = true
	if _cast_loop_shared != null and is_instance_valid(_cast_loop_shared):
		return
	var profile := get_node_or_null("UI/CastarInicio")
	if profile == null:
		return
	var sound := profile.get("som") as AudioStream
	if sound == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = float(profile.get("volume_db")) + _group_volume_db(profile)
	player.bus = "SFX"
	player.pitch_scale = 1.0 + randf_range(-CAST_LOOP_PITCH_JITTER, CAST_LOOP_PITCH_JITTER)
	add_child(player)
	# AudioStreamPlayer toca o clipe uma vez só; religar no "finished" costura
	# o loop na mão, sem depender do ponto de loop do arquivo importado.
	player.finished.connect(func():
		if _cast_loop_shared == player:
			player.play()
	)
	var length := sound.get_length()
	player.play(randf_range(0.0, length) if length > 0.0 else 0.0)
	_cast_loop_shared = player

## Tira o time da lista de quem está castando. Só corta o som de fato quando o
## último time sai. Slot vazio/já parado é um no-op seguro.
func stop_cast_loop(team: String) -> void:
	_cast_loop_teams.erase(team)
	if not _cast_loop_teams.is_empty():
		return
	var player := _cast_loop_shared
	_cast_loop_shared = null
	if player != null and is_instance_valid(player):
		# stop() não emite "finished" (só o fim natural do clipe emite), então
		# não há risco do callback religar o player entre o stop e o free.
		player.stop()
		player.queue_free()


func play_tower_shot(tower_name: String, level: int) -> void:
	_play_tower_sound(tower_name, level, "disparo")

func play_tower_impact(tower_name: String, level: int) -> void:
	_play_tower_sound(tower_name, level, "impacto")

## Só o Bastião (melee_base) chama isto: o escudo já bufou o aliado (som
## "impacto" acima) e ricocheteou pra bater num inimigo — este é o som DESSE
## segundo impacto, ver "impacto_ricochete" em TowerLevelAudioProfile.
func play_tower_ricochet_impact(tower_name: String, level: int) -> void:
	_play_tower_sound(tower_name, level, "impacto_ricochete")

## Canhão do túmulo (Torre_Vampire_MeleeBase, ver VampireTower._vampire_cannon_
## fire) — som PRÓPRIO, à parte do "disparo" da torre (que é o Chamado dos
## Mortos, o zumbi saindo da lápide). São dois instantes diferentes, mesmo
## padrão do Míssil Arcano do Lich: "tiro" quando a bala sai da boca do cano,
## "dano" quando ela encosta numa tropa. Cada um lê os nós
## "Torres/VampireCannon/Nivel1..3" desta cena (mesmo formato das outras
## torres: propriedades "disparo"/"impacto" + *_volume_db). Sem os nós, nada
## toca e nada quebra. Pedido do usuário 2026-08-27.
func play_cannon_shot(level: int) -> void:
	_play_tower_sound("VampireCannon", level, "disparo")

func play_cannon_impact(level: int) -> void:
	_play_tower_sound("VampireCannon", level, "impacto")

## Caixão da Torre_Vampire_Alcance abrindo — 1s depois de pousar, quando ele
## troca de "caixa1" (fechado) pra "caixa2" (aberto, soltando a névoa de
## dano em área), ver projectile_caixao_vampire.gd/_open_coffin. Som PRÓPRIO,
## separado do "impacto" da queda (que já toca no pouso, ver
## core._fire_tower_projectile) — lê "Torres/VampireAlcance/NivelN.abertura"
## (mesmo formato "disparo"/"impacto" de sempre). Pedido do usuário
## 2026-08-27.
func play_vampire_coffin_open(level: int) -> void:
	_play_tower_sound("VampireAlcance", level, "abertura")

func play_death(actor: Node) -> void:
	play_profile("Herois/%s/Morte" % _hero_profile_name(actor))

func play_hurt(actor: Node) -> void:
	play_profile("Herois/%s/Dano" % _hero_profile_name(actor))

func play_hero_step() -> void:
	var agora := Time.get_ticks_msec()
	if agora - _last_hero_step_ms < HERO_STEP_MERGE_MS:
		return
	_last_hero_step_ms = agora
	play_profile("Herois/Comum/Passo")

## Impacto metálico do golpe do herói contra uma torre. Chamado no mesmo
## instante do frame de contato em tower_assault.gd; play_profile registra o
## SFX no host para o cliente ouvir o mesmo impacto na partida online.
func play_hero_tower_impact() -> void:
	play_profile("Herois/Comum/ImpactoTorre")

## ATAQUE À TORRE (09-29): "ATAQUE TORRES/<Herói>/<Disparo|Hit|Defesa>"; sem perfil cai no impacto
## comum (Hit/Defesa) ou fica mudo (Disparo).
func play_tower_attack(hero_name: String, kind: String) -> void:
	if play_profile("ATAQUE TORRES/%s/%s" % [hero_name, kind]) == null and kind != "Disparo":
		play_hero_tower_impact()

func play_troop_attack(troop_type: String, _team: String = "") -> void:
	play_profile("Tropas/%s/Ataque" % _troop_profile_name(troop_type))

## SUCÇÃO do Slime Chefe (2026-09-05, ver slime_boss_suction.gd) — som dedicado
## de quando a boca abre e o ar começa a ser puxado. Separado do Ataque genérico
## pelo mesmo motivo das duas skills do Lich logo abaixo: o Ataque dele é a
## Ninhada (a slimezinha arremessada, que sai no ritmo normal), e a Sucção é o
## evento raro — os dois não podem soar igual.
func play_slime_boss_suction() -> void:
	play_profile("Tropas/Slime/Especial/Succao", true)

## O CUSPE que fecha a sucção — som de SAÍDA, separado da entrada acima, mesma
## convenção de play_lich_missile/play_lich_missile_impact. Toca uma vez por
## corpo cuspido.
func play_slime_boss_spit() -> void:
	play_profile("Tropas/Slime/Especial/Cuspe", true)

## Míssil Arcano do Lich — som dedicado (ver "MissilArcano" em
## Tropas/Vampire/Especial), separado do Ataque genérico porque as 2
## skills dele (a outra é o Grimório) precisam soar diferentes. Pedido do
## usuário 2026-08-22.
func play_lich_missile() -> void:
	play_profile("Tropas/Vampire/Especial/MissilArcano", true)

## Grimório do Lich (pentagrama/mesa/livros) — som dedicado, idem acima.
func play_lich_grimoire() -> void:
	play_profile("Tropas/Vampire/Especial/Grimorio", true)

## Impacto do Míssil Arcano — som dedicado de QUANDO O PROJÉTIL CHEGA no
## alvo, separado do som de saída acima (play_lich_missile) porque são dois
## instantes diferentes: um é a magia saindo, o outro é o estrondo do dano.
## Pedido do usuário 2026-08-22.
func play_lich_missile_impact() -> void:
	play_profile("Tropas/Vampire/Especial/MissilArcano_Impacto", true)

## Impacto do Grimório — som dedicado de quando o livro chega no alvo, idem
## acima.
func play_lich_grimoire_impact() -> void:
	play_profile("Tropas/Vampire/Especial/Grimorio_Impacto", true)

## Pilares de Fogo do Lich — 3ª skill que ele alterna (ver LICH_SKILL_ROTATION
## em troop_combat.gd), retema de fogo 2026-08-27. Slot novo, sem áudio
## gravado ainda (ver play_profile: nó/som vazio não toca e não quebra) —
## instancia o nó "FirePillar" em AudioManager.tscn, mesmo lugar de
## MissilArcano/Grimorio, quando tiver o som.
func play_lich_fire_pillar() -> void:
	play_profile("Tropas/Vampire/Especial/FirePillar", true)

## Onda Gama do Gnoll de Pedra (slam em área) — som dedicado, mesmo motivo do
## Lich acima: as 2 skills dele (a outra é o arremesso de pedregulho)
## precisam soar diferentes. Antes tocava só o Ataque genérico do Orc/
## Especial. Pedido do usuário 2026-08-22.
func play_gnoll_slam() -> void:
	play_profile("Tropas/Orc/Especial/SlamGama", true)

## Arremesso de pedregulho do Gnoll de Pedra — som dedicado, idem acima.
func play_gnoll_boulder_throw() -> void:
	play_profile("Tropas/Orc/Especial/PedregulhoArremesso", true)

## Pouso do pedregulho (impacto) — som dedicado, separado do arremesso
## acima: são dois instantes diferentes (saída x chegada), mesmo padrão do
## Míssil Arcano do Lich (play_lich_missile/play_lich_missile_impact).
## Pedido do usuário 2026-08-24.
func play_gnoll_boulder_impact() -> void:
	play_profile("Tropas/Orc/Especial/PedregulhoImpacto", true)

## Rojão do Diabrete — som dedicado de SAÍDA, separado do Ataque genérico
## (o Diabrete ainda cai em "Comum" por _troop_profile_name não mapear
## Infernal, ver o match ali embaixo) porque este golpe é bem diferente do
## resto: perfura no caminho e explode mais forte no alvo (ver
## TroopCombat._fire_ranged_shot_now). Serve tanto pro rojão comum
## (nível 1/2) quanto pro ataque voador (nível 3, projétil
## Projectile_Infernal_alcance_lvl3) — o instante lógico é o mesmo pros dois:
## quando o disparo sai. Pedido do usuário 2026-08-25.
func play_imp_rojao_shot() -> void:
	play_profile("Tropas/Infernal/Alcance/Rojao", true)

## Impacto/explosão do rojão — som dedicado de QUANDO O PROJÉTIL CHEGA,
## separado da saída acima pelo mesmo motivo do Míssil Arcano do Lich.
## Chamado de DENTRO do próprio projétil (ver play_impact() em
## projectile_imp_rojao.gd/projectile_infernal_especial.gd), não da
## resolução de dano — o dano já saiu na hora do disparo (convenção do
## jogo inteiro), mas o ESTOURO na tela só acontece quando o projétil
## termina de voar.
func play_imp_rojao_impact() -> void:
	play_profile("Tropas/Infernal/Alcance/Rojao_Impacto", true)

## Estouro da variante PÓLVORA ao morrer.
func play_polvora_explosion() -> void:
	play_profile("Tropas/PolvoraExplosao", true)

func play_troop_hurt(troop_type: String, _team: String = "") -> void:
	play_profile("Tropas/%s/Dano" % _troop_profile_name(troop_type))

## Morte fica fora da voz de combate: é raro (uma unidade morrendo) e deve
## sempre ser ouvido, não competir por vez com o resto da briga.
func play_troop_death(troop_type: String) -> void:
	play_profile("Tropas/%s/Morte" % _troop_profile_name(troop_type))

## ---------------------------------------------------------------------------
## FILTRO DO APAGÃO TOTAL (2026-08-30, ideia do usuário: "a Godot tem
## equalizador? pensei em cortar as frequências 3kHz pra cima quando o apagão
## ocorre"). Tem sim — e pra "cortar de X pra cima" o efeito certo não é o EQ
## de bandas (AudioEffectEQ), é um passa-baixa: AudioEffectLowPassFilter com
## cutoff em 3 kHz derruba tudo acima disso de uma vez, que é exatamente o
## "abafou" de quando a energia cai.
##
## Vai no bus MASTER de propósito: o apagão é do MUNDO inteiro (música, tiro,
## voz), não de uma camada só. O efeito é criado UMA vez e fica no bus
## desligado; ligar/desligar é só um bool, então não há custo de reconstruir
## efeito no meio da partida nem risco de empilhar dois filtros.
const BLACKOUT_FILTER_CUTOFF_HZ := 3000.0
## Inclinação do corte. 12 dB/oitava dá um "abafou" claro sem soar quebrado;
## com 6 dB quase não se ouve num tabuleiro cheio de sons curtos, e com 24 o
## som some demais e parece que o jogo travou.
const BLACKOUT_FILTER_DB := AudioEffectFilter.FILTER_12DB
var _blackout_filter_index := -1

func set_blackout_filter(enabled: bool) -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index == -1:
		return
	if _blackout_filter_index < 0:
		if not enabled:
			return
		var filter := AudioEffectLowPassFilter.new()
		filter.cutoff_hz = BLACKOUT_FILTER_CUTOFF_HZ
		filter.db = BLACKOUT_FILTER_DB
		AudioServer.add_bus_effect(bus_index, filter)
		_blackout_filter_index = AudioServer.get_bus_effect_count(bus_index) - 1
	AudioServer.set_bus_effect_enabled(bus_index, _blackout_filter_index, enabled)

## Devolve o player pra quem precisa CORTAR o som no meio (hoje só o zumbido
## do INTERROMPER, que é interrompido pouco antes do estalo — ver
## _update_freeze em arcane_feint_match.gd). Devolve null quando o nó não
## existe ou está sem som: um slot vazio simplesmente não toca, sem quebrar.
func play_ui(event_name: String) -> AudioStreamPlayer:
	return _play_ui(event_name, true)

## Igual play_ui, mas SEM registrar no net_sfx_sink — pro som que host e cliente
## disparam cada um por conta, com perspectivas opostas (ver play_core_hit).
func play_ui_local(event_name: String) -> AudioStreamPlayer:
	return _play_ui(event_name, false)

## SOM DE INTERFACE NUNCA ATRAVESSA A REDE (2026-09-09, relato do usuário:
## "no online eu ouço o som do adversário"). Hover/Clique/Erro são resposta ao
## DEDO de quem apertou — o outro lado não apertou nada e ouvia o botão da tela
## alheia. Regra central aqui em vez de trocar 20 chamadas de play_ui() pra
## play_ui_local() espalhadas pela UI.
const UI_ONLY_EVENTS := ["Hover", "Clique", "Erro"]

func _play_ui(event_name: String, networked: bool) -> AudioStreamPlayer:
	if event_name in UI_ONLY_EVENTS:
		networked = false
	var profile_path := "UI/%s" % event_name
	var profile := get_node_or_null(profile_path)
	if profile == null:
		return null
	var sound := profile.get("som") as AudioStream
	if sound == null:
		return null
	return _play_at(profile, sound, float(profile.get("volume_db")), "SFX", networked)

## Igual play_ui, mas quando o MESMO evento é chamado de novo cedo demais
## (2 torres concluindo na mesma batida, por exemplo), a segunda chamada não
## toca junto — ela é adiada pra tocar logo em seguida, então o jogador ouve
## "um, depois o outro" em vez dos dois se somando no mesmo instante. Uma
## 3ª chamada simultânea encadeia atrás da 2ª (reserva o próximo slot livre),
## então não há limite de quantas ficam na fila. Pedido do usuário 2026-08-26.
const STAGGER_WINDOW_MS := 180
const STAGGER_STEP_MS := 180
var _last_staggered_play_ms: Dictionary = {}

func play_ui_staggered(event_name: String) -> void:
	var now := Time.get_ticks_msec()
	var last: int = int(_last_staggered_play_ms.get(event_name, -999999))
	if now - last >= STAGGER_WINDOW_MS:
		_last_staggered_play_ms[event_name] = now
		play_ui(event_name)
		return
	var slot: int = last + STAGGER_STEP_MS
	_last_staggered_play_ms[event_name] = slot
	var delay := float(slot - now) / 1000.0
	get_tree().create_timer(maxf(delay, 0.02)).timeout.connect(func(): play_ui(event_name))

## Som de TORRE CONCLUÍDA. `ordinal` = a quantésima torre desta mesma batida
## (1 = a primeira, 2 = a segunda...). A 1ª toca na hora; cada torre seguinte
## da mesma batida toca 1s depois da anterior — o jogador ouve "uma... (1s)...
## outra", sinal claro de que foram duas (ou mais) torres neste turno. Quem
## conta o ordinal é ritual_system._complete_project (por game.beat). O 4º
## argumento true do create_timer = ignora time_scale, pra o eco continuar
## sendo 1s de relógio mesmo se o jogo estiver em câmera lenta.
func play_tower_complete(ordinal: int) -> void:
	if ordinal <= 1:
		play_ui("TorreConcluida")
		return
	var delay := 1.0 * float(ordinal - 1)
	get_tree().create_timer(delay, true, false, true).timeout.connect(func(): play_ui("TorreConcluida"))

## `jittered` é mantido na assinatura por compatibilidade com os perfis
## existentes; o volume configurado toca sempre no valor exato.
## `bus` (2026-08-28): quase tudo usa o padrão "SFX" — só as Falas de herói
## pedem "Voices", pra Options.tscn poder ter um slider próprio pra elas,
## separado de efeitos e música.
## `networked` false = som que o CLIENTE já toca por conta própria (abertura do
## Turno Zero, ver turn_zero_system) — sem isso ele tocaria duas vezes lá:
## a local e a cópia que o host stream.
func play_profile(profile_path: String, _jittered: bool = false, bus: String = "SFX", networked: bool = true) -> AudioStreamPlayer:
	var profile := get_node_or_null(profile_path)
	if profile == null:
		return null
	var sound := profile_sound(profile)
	if sound == null:
		return null
	var volume_db := float(profile.get("volume_db"))
	return _play_at(profile, sound, volume_db, bus, networked)

## Som do perfil no idioma do jogo: "som_en" quando está em ENGLISH e existe,
## senão "som". Hoje só as Falas de herói têm som_en.
func profile_sound(profile: Node) -> AudioStream:
	if Lang.is_english():
		var en := profile.get("som_en") as AudioStream
		if en != null:
			return en
	return profile.get("som") as AudioStream

## CLIENTE online: o host manda o arquivo da fala no idioma DELE — troca pelo
## par (som/som_en) no idioma deste aparelho. Só varre Falas, e só pra voz.
func _localized_voice_path(path: String) -> String:
	var falas := get_node_or_null("Falas")
	if falas == null:
		return path
	for hero in falas.get_children():
		for profile in hero.get_children():
			for key in ["som", "som_en"]:
				var stream := profile.get(key) as AudioStream
				if stream != null and stream.resource_path == path:
					var local := profile_sound(profile)
					return local.resource_path if local != null else path
	return path

## PROVOCAÇÃO do herói que blefou (ver _draw_bluff_laugh em
## arcane_feint_match.gd): cada herói tem a própria voz e a própria gracinha.
## Quem ri é QUEM BLEFOU, nunca quem cancelou — a provocação tem dono, senão
## parece o jogo rindo do jogador.
## Cai em cascata: voz do herói -> Herois/Comum. 2026-08-26 (pedido do
## usuário): tirado o 3º degrau (UI/CancelarZoeira) — dois nós pro mesmo
## evento (herói e UI) confundia, e Herois/Comum já é a rede de segurança que
## cobre qualquer herói sem voz própria. Slot vazio não toca e não quebra,
## então dá pra ir gravando um herói por vez.
## GRITO DO ULT — migrado pra MusicManager.play_ultimate_stinger em
## 2026-09-02 (pedido do usuário: "cadê o ultimate ali nos nodes do music
## manager" — virou nó "Ultimate" dentro do HeroMusicGroup de cada herói, ver
## MusicManager.tscn e HeroAnthems.ultimate_track_of). HeroUltimateSystem._begin
## chama MusicManager direto agora; esta função não existe mais aqui.

func play_hero_taunt(hero_id: String) -> AudioStreamPlayer:
	var player := play_profile("Herois/%s/CancelarZoeira" % hero_profile_name(hero_id))
	if player == null:
		player = play_profile("Herois/Comum/CancelarZoeira")
	return player

## FALAS DE HERÓI (2026-08-28, pedido do usuário) — cada herói narra as
## próprias ações: construção, upgrade, captura, cancelar (interromper),
## feint, leilão vencido, relíquia e célula de energia. Lê
## "Falas/<Heroi>/<Evento>" em AudioManager.tscn (mesmo formato dos outros
## perfis: um Node com o script de perfil, "som" + "volume_db"). `hero_id` é
## o ID de seleção ("orc", "vampire"...), traduzido pra nome de nó igual
## hero_profile_name() já faz pros nós de Herois/Comum.
## Quando os dois times pedem uma fala no MESMO frame — mesma ou DIFERENTE
## (um constrói, o outro evolui, no mesmo instante) — os dois pedidos entram
## na fila. O primeiro toca imediatamente e o próximo só começa quando o
## AudioStreamPlayer anterior emitir "finished"; assim as vozes nunca se
## sobrepõem e nenhuma fala é descartada. call_deferred ainda junta os pedidos
## do mesmo frame antes de escolher quem abre a fila.
var _fala_queue: Array = []
var _fala_pending_batch: Array = []
var _fala_flush_scheduled := false
var _fala_player: AudioStreamPlayer = null
## Herói que falou da ÚLTIMA vez que um empate foi resolvido (ver
## _flush_fala_queue) — pedido do usuário 2026-08-28: se P1 falou no último
## empate, o PRÓXIMO empate favorece P2, pra não deixar sempre o mesmo herói
## "vencendo" o sorteio. Só entra em jogo quando há empate de verdade (2+
## heróis DIFERENTES na fila); um pedido sozinho sempre toca normalmente e
## não mexe nesta memória.
var _ultimo_fala_hero_no_empate := ""

func play_fala(hero_id: String, event_name: String) -> void:
	_fala_pending_batch.append({"hero": hero_id, "event": event_name})
	if _fala_flush_scheduled:
		return
	_fala_flush_scheduled = true
	call_deferred("_flush_fala_queue")

func _flush_fala_queue() -> void:
	_fala_flush_scheduled = false
	if _fala_pending_batch.is_empty():
		return
	var queue: Array = _fala_pending_batch.duplicate()
	_fala_pending_batch.clear()
	var choice_index := 0
	var herois_distintos := queue.filter(func(item): return str(item.hero) != str(queue[0].hero)).size() > 0
	if herois_distintos:
		# Empate de verdade (heróis diferentes pedindo junto): tira da roda
		# quem ganhou o empate anterior, se ele estiver nesta rodada — o resto
		# ainda começa em ordem de fila, sem virar um rodízio fixo previsível.
		var candidatos: Array = []
		if _ultimo_fala_hero_no_empate != "":
			for index in queue.size():
				if str(queue[index].hero) != _ultimo_fala_hero_no_empate:
					candidatos.append(index)
		if candidatos.is_empty():
			for index in queue.size():
				candidatos.append(index)
		choice_index = candidatos[randi() % candidatos.size()]
		_ultimo_fala_hero_no_empate = str(queue[choice_index].hero)
	# Coloca a fala escolhida primeiro e preserva todas as outras logo atrás.
	# Se forem do mesmo herói, a ordem de chegada é mantida.
	_fala_queue.append(queue[choice_index])
	for index in queue.size():
		if index != choice_index:
			_fala_queue.append(queue[index])
	_play_next_fala()

func _play_next_fala() -> void:
	if _fala_player != null and is_instance_valid(_fala_player) and _fala_player.playing:
		return
	_fala_player = null
	while not _fala_queue.is_empty():
		var fala: Dictionary = _fala_queue.pop_front()
		var player := play_profile(
			"Falas/%s/%s" % [hero_profile_name(str(fala.hero)), str(fala.event)],
			false,
			"Voices"
		)
		# Slot sem gravação: ignora e tenta a próxima fala, sem travar a fila.
		if player == null:
			continue
		_fala_player = player
		player.finished.connect(_on_fala_finished.bind(player), CONNECT_ONE_SHOT)
		return

func _on_fala_finished(player: AudioStreamPlayer) -> void:
	if _fala_player != player:
		return
	_fala_player = null
	_play_next_fala()

## O NOME DO HERÓI falado, na abertura da partida (2026-09-03, pedido do
## usuário: "assim que a tela de herói vs herói é apresentada, quero pôr o som
## do nome do herói — eu já tenho ele"). Mesmo formato das outras falas, num nó
## novo "Nome" dentro de Falas/<Herói> em AudioManager.tscn: arraste o mp3 lá e
## ele passa a tocar; enquanto o nó não existir, a entrada do herói acontece
## muda e sem quebrar nada (é o mesmo "slot vazio não toca" do resto do
## arquivo), então dá pra ir gravando um herói por vez.
##
## NÃO passa pela fila de play_fala: aquela fila é para falas de eventos que
## chegam juntas durante a partida. Aqui os dois heróis TÊM que falar, um
## depois do outro (ver
## TurnZeroTuning.hero_cue_blue_seconds/hero_cue_red_seconds, que é quem
## garante o intervalo). Bus "Voices" como toda fala, pra respeitar o slider de
## vozes de Options.
func play_hero_name(hero_id: String, networked: bool = true) -> AudioStreamPlayer:
	return play_profile("Falas/%s/Nome" % hero_profile_name(hero_id), false, "Voices", networked)

## Existe fala GRAVADA pro herói/evento? Usado por quem precisa decidir na
## hora entre tocar a fala nova ou cair num fallback antigo (ver "Feint" em
## ritual_system._update_freeze_audio) — play_fala agora não devolve mais o
## player na hora (a fila acima decide depois), então essa checagem
## síncrona separada é quem resolve esse "e se não tiver gravação".
func has_fala(hero_id: String, event_name: String) -> bool:
	var profile := get_node_or_null("Falas/%s/%s" % [hero_profile_name(hero_id), event_name])
	return profile != null and profile_sound(profile) != null

## Nome do nó de perfil a partir do ID de herói da seleção
## (MatchConfig.player_hero/ai_hero). Existe separado do _hero_profile_name()
## logo abaixo porque a partida DESENHA os heróis em vez de instanciar um nó
## por herói — não há Node pra ler o class_name_label.
func hero_profile_name(hero_id: String) -> String:
	match hero_id:
		"orc": return "Orc"
		"vampire": return "Vampiro"
		"beholder", "arcane_beholder": return "Beholder"
		"swordsman", "reino_humano": return "Espadachim"
		"infernal": return "Infernal"
		"slime": return "Slime"
		"religiosos": return "Vossan"
		_: return "Comum"

func _play_tower_sound(tower_name: String, level: int, sound_property: String) -> void:
	var tower_path := "Torres/%s" % tower_name
	var tower := get_node_or_null(tower_path)
	if tower == null:
		return
	var level_node := tower.get_node_or_null("Nivel%d" % clampi(level, 1, 3))
	if level_node == null:
		return
	var sound := level_node.get(sound_property) as AudioStream
	if sound == null:
		return
	_play_at(level_node, sound, float(level_node.get("%s_volume_db" % sound_property)))

## VOLUME MASTER POR GRUPO (2026-09-02, pedido do usuário: clicar num nó como
## "Torres" na árvore de AudioManager.tscn e ver, no PRÓPRIO Inspector desse
## nó, um campo de dB que abaixa/sobe tudo que está dentro dele, sem mexer no
## volume_db afinado de cada som. Ver audio_group.gd — qualquer nó da árvore
## pode receber esse script; aqui é onde o efeito é aplicado de verdade: soma
## o volume_db de TODOS os AudioGroup entre `from` (o nó do som que tocou,
## ex. "Torres/Torre1/Nivel2") e a raiz do AudioManager. Um grupo dentro de
## outro grupo acumula os dois ajustes.
func _group_volume_db(from: Node) -> float:
	var total := 0.0
	var node := from
	while node != null and node != self:
		if node is AudioGroup:
			total += node.volume_db
		node = node.get_parent()
	return total

## Toca já somando o ajuste de grupo do nó `from` (ver _group_volume_db).
## `networked` false = não registra no net_sfx_sink (ver _play) — pro som cuja
## PERSPECTIVA difere entre host e cliente, que cada lado toca por conta (ver
## play_core_hit).
func _play_at(from: Node, sound: AudioStream, volume_db: float, bus: String = "SFX", networked: bool = true) -> AudioStreamPlayer:
	# Sons de tropa têm prioridade de leitura: o limite global protege a
	# plataforma contra dezenas de SFX de torre/projétil, mas não pode silenciar
	# justamente o feedback do combate quando a arena está cheia.
	return _play(sound, volume_db + _group_volume_db(from), bus, networked, not _is_troop_audio_node(from))

func _play(sound: AudioStream, volume_db: float, bus: String = "SFX", networked: bool = true, limited: bool = true) -> AudioStreamPlayer:
	if limited and bus == "SFX" and _active_sfx_count() >= MAX_SIMULTANEOUS_SFX:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = volume_db
	# Bus "SFX"/"Voices"/"Music" (ver default_bus_layout.tres) — separa cada
	# volume pra Options.tscn poder controlar os sliders de forma
	# independente. Pedido do usuário 2026-08-24 (SFX/Music), estendido pra
	# "Voices" em 2026-08-28 (falas de herói).
	player.bus = bus
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	# HOST online: registra este som pro cliente recriar (ver net_sfx_sink).
	# play_networked NÃO cai aqui de volta no cliente — lá o sink é Callable()
	# vazio, então não há laço. `networked` false pula isto de propósito (som
	# cuja perspectiva difere entre os lados, ver play_core_hit).
	if networked and net_sfx_sink.is_valid() and sound != null and not sound.resource_path.is_empty():
		net_sfx_sink.call(sound.resource_path, volume_db, bus)
	return player


func _active_sfx_count() -> int:
	var active := 0
	for child in get_children():
		var player := child as AudioStreamPlayer
		if player != null and player.bus == "SFX" and player.playing:
			active += 1
	return active

func _is_troop_audio_node(from: Node) -> bool:
	var node := from
	while node != null and node != self:
		if node.name == "Tropas":
			return true
		node = node.get_parent()
	return false

func _is_troop_audio(sound: AudioStream) -> bool:
	var troop_root := get_node_or_null("Tropas")
	if troop_root == null:
		return false
	return _find_audio_stream(troop_root, sound)

func _find_audio_stream(node: Node, sound: AudioStream) -> bool:
	if node.get("som") == sound:
		return true
	for child in node.get_children():
		if _find_audio_stream(child, sound):
			return true
	return false

func _hero_profile_name(actor: Node) -> String:
	var profile_name := str(actor.get("class_name_label"))
	return profile_name if not profile_name.is_empty() else "Comum"

func _troop_profile_name(troop_type: String) -> String:
	match troop_type:
		"skeleton": return "Esqueleto"
		"swordsman": return "Espadachim"
		"beholder", "arcane_beholder": return "Beholder"
		# Variantes do Reino Humano e tropas neutras usam os mesmos perfis
		# básicos por função. Sem estes aliases elas caíam em Tropas/Comum,
		# que é apenas o fallback e pode estar sem identidade própria.
		"swordsman_1_3", "swordsman_4_6", "swordsman_7_9": return "Espadachim"
		"rat": return "Beholder"
		# Exército do Orc (time azul, ver HERO_TROOP_ROSTER.blue em
		# arcane_feint_match.gd): mesmos 4 papéis das torres
		# (MeleeBase/MeleeEspecial/Alcance/Especial).
		"orc_grunt": return "Orc/MeleeBase"
		"orc_berserker": return "Orc/MeleeEspecial"
		"orc_hunter": return "Orc/Alcance"
		"stone_gnoll": return "Orc/Especial"
		# Exército do Vampiro/Mortos-Vivos (time vermelho, ver
		# HERO_TROOP_ROSTER.red) — mesma ideia.
		"zombie": return "Vampire/MeleeBase"
		"ghost": return "Vampire/MeleeEspecial"
		"vampire", "vampire_head": return "Vampire/Alcance"
		"vampire_body": return "Vampire/MeleeBase"
		"lich": return "Vampire/Especial"
		"beholder_vampire": return "Vampire/Especial"
		# Exército Infernal: os slots genéricos ainda não têm uma pasta
		# própria na cena, então reaproveitamos os perfis neutros por função.
		"skeleton_cursed": return "Esqueleto"
		"demon": return "Espadachim"
		"imp": return "Beholder"
		# Natureza ainda não tem perfis próprios; manter o som por função
		# evita que a tropa fique muda quando esse herói entrar em partida.
		"ent", "lizardman": return "Espadachim"
		"plant", "mushroom": return "Beholder"
		# Exército do Slime — mesmos 4 papéis. Ganhou pasta própria em
		# 2026-08-30 (queixa do usuário: "os ataques de todas as tropas soam
		# como só alguma coisinha verde cuspida"). Uma parte da queixa era
		# literalmente áudio: os quatro slimes caíam no "Comum" abaixo e
		# batiam com o MESMO som genérico de metade do jogo, e as quatro
		# TORRES de gosma nem nó tinham em Torres/ (ver _play_tower_sound,
		# que sai calado quando não acha o nó) — o exército inteiro era mudo
		# ou genérico. Os sons vieram de audio/RPG Sound Pack/NPC/slime, que
		# estava no projeto sem nunca ter sido usado.
		"slime_padrao", "slime_cria": return "Slime/MeleeBase"
		"slime_melee_elite": return "Slime/MeleeEspecial"
		"slime_ranged": return "Slime/Alcance"
		"slime_boss": return "Slime/Especial"
		# Qualquer tipo sem pasta própria ainda (heróis do Rascunho A que não
		# entram em partida sozinhos: Natureza etc.) cai aqui em "Comum" até
		# ganhar perfil de áudio.
		_: return "Comum"
