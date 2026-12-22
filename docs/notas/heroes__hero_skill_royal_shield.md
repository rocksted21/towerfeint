# Notas de `scripts/heroes/hero_skill_royal_shield.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-10-02. Skill do Reino Humano (herói provisório = Espadachim nv1). Sugerida
no handoff das torres de CraftPix e aprovada por ele ("pode usar o escudo real").
Molde da CASCA da Natureza:

1. O herói desce até a ALIADA MAIS FORTE (maior nível → mais vida → mais
   avançada) que a skill alcança no nível do herói (nv1..3 = tropa até aquele
   nível; apenas tropas comuns).
2. Para `royal_reach_cells` atrás dela, ergue o escudo (`royal_cast_seconds`) e
   volta andando (`hero_skills.finish`).
3. Na chegada, protege a aliada principal e completa as cotas na mesma lane:
   nv1 = uma nv1; nv2 = uma nv2 + uma nv1; nv3 = uma nv3 + uma nv2 + uma nv1;
   nv4 = uma nv3 + uma nv2 + duas nv1. Não repete alvos, não inclui especiais
   e não substitui níveis ausentes. Empates usam vida e avanço, como o alvo principal.
4. Cada tropa ganha um ESCUDO com `royal_shield_pct` (50%) da vida máxima por
   `royal_seconds` (12 s). O escudo bebe o dano antes da vida; esvaziou, quebra.

Números no grupo "Escudo Real (Reino Humano)" de `tuning/hero_skill_tuning.tres`.
50% foi escolhido pra empatar com o MÁRTIR (levanta com 50%). Não dá dano em
tropa nenhuma — cabe na regra das skills de 09-27 ("dano em tropa só no ULT").

Parecido com a BOLHA do Totem do Orc (`orc_bastion_guard.gd`, `guard_hp`), mas
é outra chave: os dois podem estar na mesma tropa e a bolha bebe primeiro.

<a id="escudo"></a>
## `escudo`

`scripts/troops/royal_shield.gd`. Chaves escalares na tropa (`royal_team`,
`royal_until`, `royal_hp`, `royal_max`), vida em escala interna (x
`DAMAGE_SCALE`, igual ao `hp`). A absorção roda no HOST, no funil
`troop_combat_damage._damage_group`, logo depois da bolha do Orc: O(1) por golpe.
Vale pra golpe corpo a corpo, tiro e dano de torre (é o funil de todo dano).

**Quebrado fica com 0, não some na hora.** O retrato diferencial
(`net_snapshot_delta.gd`) só manda campo que MUDOU na tropa; campo APAGADO não
viaja. Se `absorb` apagasse as chaves, o cliente continuaria desenhando o
escudo até o prazo. Por isso a quebra zera `royal_hp` e as chaves só saem
quando o prazo vence (varredura de 0,5 s em `_sync_marks`) — aí o cliente já
julga pelo mesmo prazo.

<a id="visual"></a>
## `visual`

`scripts/heroes/hero_royal_shield_marks.gd`: fio dourado do herói até a aliada
enquanto desce; bolha dourada achatada em volta da protegida (o contorno afina
e apaga conforme o escudo apanha) e um brasão azul com cruz em cima da cabeça,
piscando nos últimos 2 s. Desenho provisório, sem textura. O nó só existe
enquanto há escudo ou fio no campo (mesma regra da CASCA). Ícone do botão e da
carta: `ui/icones/botoes_ui/reino_humano/skill.svg`.

Sem pose própria de skill (`hero_skill_frames.gd` não tem o Reino Humano): ele
usa o golpe no lugar, igual a Guardiã.

Nada rodado no Godot; online não testado em 2 máquinas.
