extends RefCounted
class_name DamageProbeReport
## damage_probe_report.gd — só a FORMATAÇÃO das linhas da sonda de dano (ver
## scripts/ui/debug/damage_probe.gd). Separado pra sonda ficar só com estado e
## freio, e o texto poder mudar sem encostar na medição.
## ver docs/notas/ui__debug__damage_probe.md#report


## "4:32" — o relógio da partida em mm:ss.
static func mmss(seconds: float) -> String:
	var total := int(maxf(seconds, 0.0))
	return "%d:%02d" % [total / 60, total % 60]


## Cabeçalho de toda linha: quanto já correu e quanto falta pro teto.
static func clock(elapsed: float, remaining: float) -> String:
	return "t=%s r=%s" % [mmss(elapsed), mmss(remaining)]


## "esqueleto vm x3 N2" — tipo, time, quantos ainda de pé, nível visual.
static func troop_label(troop: Dictionary, alive: int) -> String:
	return "%s %s x%d N%d" % [
		str(troop.get("type", "?")),
		"az" if str(troop.get("team", "")) == "blue" else "vm",
		alive,
		clampi(int(troop.get("visual_level", 1)), 1, 3),
	]


## "TORRE alcance N2 az(4,3)" — o carimbo que TowerDamage deixa no golpe.
static func tower_label(hero: String, slot: String, level: int, cell: Vector2i, team: String) -> String:
	var who := "az" if team == "blue" else "vm"
	var hero_text := hero if hero != "" else "neutra"
	return "TORRE %s N%d %s(%d,%d) [%s]" % [slot, level, who, cell.x, cell.y, hero_text]


## Uma pancada que entrou: quem bateu, quem apanhou, quanto pediu, quanto
## entrou de verdade (overkill não conta) e quantos corpos caíram.
static func hit_line(clock_text: String, source: String, troop: Dictionary,
		requested: int, applied: int, hp_before: int, hp_after: int,
		alive_before: int, alive_after: int, kind: String) -> String:
	var dead := alive_before - alive_after
	var extra := ""
	if dead > 0:
		extra = "  MORREU x%d" % dead if alive_after > 0 else "  GRUPO LIMPO x%d" % dead
	var over := ""
	if requested > applied:
		over = " (pediu %d)" % requested
	var kind_text := "" if kind == "hit" else " <%s>" % kind
	return "[DMG %s] %s > %s%s | -%d%s | hp %d->%d%s" % [
		clock_text, source, troop_label(troop, alive_before), kind_text,
		applied, over, hp_before, hp_after, extra,
	]


## Golpe que a defesa engoliu inteiro — o outro lado do "tudo morre": quando
## ninguém morre e a partida trava, é aqui que aparece.
static func absorbed_line(clock_text: String, source: String, troop: Dictionary, alive: int, requested: float) -> String:
	return "[DMG %s] %s > %s | ABSORVIDO (pediu %.1f)" % [
		clock_text, source, troop_label(troop, alive), requested,
	]


## Grupo encostou no núcleo.
static func core_line(clock_text: String, team: String, amount: int, left: int) -> String:
	return "[DMG %s] NÚCLEO %s -%d | resta %d" % [
		clock_text, "az" if team == "blue" else "vm", amount, left,
	]


## Resumo periódico: é ele que responde "por que nada avança".
static func summary_line(clock_text: String, totals: Dictionary, kills: Dictionary,
		alive: Dictionary, blue_core: int, red_core: int, dropped: int) -> String:
	var parts: Array[String] = []
	var keys := totals.keys()
	keys.sort_custom(func(a, b): return int(totals[a]) > int(totals[b]))
	for key in keys:
		parts.append("%s %d" % [key, int(totals[key])])
	var dropped_text := ""
	if dropped > 0:
		dropped_text = " | %d linhas engolidas" % dropped
	return "[DMG RESUMO %s] dano: %s | mortos: az %d vm %d | vivos: az %d grupos/%d corpos vm %d/%d | núcleo %d x %d%s" % [
		clock_text,
		" / ".join(parts) if not parts.is_empty() else "nenhum",
		int(kills.get("blue", 0)), int(kills.get("red", 0)),
		int(alive.get("blue_groups", 0)), int(alive.get("blue_bodies", 0)),
		int(alive.get("red_groups", 0)), int(alive.get("red_bodies", 0)),
		blue_core, red_core, dropped_text,
	]
