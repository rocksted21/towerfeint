# Notas de `scripts/heroes/hero_skill_bark.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-10-02. Skill da Natureza (Guardiã-Cogumelo), escolhida por ele entre
MUSGO / CASCA / ROÇA / ENXERTO. Molde do MÁRTIR do Vossan:

1. A Guardiã desce até a ALIADA MAIS AVANÇADA, priorizando quem está em combate
   (combate → avanço → vida atual como desempate) que a skill alcança no nível do herói (nv1..3 = tropa até aquele
   nível; nv4 inclui a especial — `hero_skill_progression.allows`).
2. Para `bark_reach_cells` atrás dela, veste a casca (`bark_cast_seconds`) e volta
   andando (`hero_skills.finish`).
3. A tropa fica com a CASCA por `bark_seconds` (12 s): ganha escudo de 20% da vida máxima; todo ataque
   que ela LEVA devolve `bark_reflect` (3) de dano a quem bateu.

Números no grupo "Casca (Natureza)" de `tuning/hero_skill_tuning.tres`.

A passiva ESPINHOS (quem bate leva 1) continua só no texto do card — o "triplo"
da CASCA é o número 3 fixo, não multiplica nada que roda.

<a id="espinho"></a>
## `espinho`

`scripts/troops/bark_thorns.gd`. Chaves escalares na tropa (`bark_team`,
`bark_until`, `bark_reflect`) — viajam sozinhas no retrato (o retrato só tem
lista de exclusão, `_SKIP_KEYS`). O reflexo roda no HOST no funil de ataque de `troop_combat.gd`, com autoria
explícita do atacante: corpo a corpo, tiros, ricochetes e impactos em área.
Ataque absorvido por escudo também reflete. Reflexo não carrega autoria, evitando
recursão entre duas tropas encascadas. Armadura conta; Chefe Slime não divide.
O escudo independente (`bark_hp`, `bark_max`, em escala interna) é consumido no
núcleo de dano depois do Escudo Real. Espinhos permanecem após esgotar o escudo.
Alvo é revisto a cada 0,5 s durante aproximação, mantendo a faixa escolhida.

A casca vencida é tirada no host pela varredura de 0,5 s do módulo
(`_sync_marks`), nunca por quadro.

<a id="visual"></a>
## `visual`

`scripts/heroes/hero_bark_marks.gd`: fio verde da Guardiã até a aliada enquanto
desce; anel de 8 placas de casca com espinho em volta da encascada, piscando nos
últimos 2 s, com barra verde da reserva do escudo. Desenho provisório, sem textura. O nó só existe enquanto há casca
ou fio no campo (mesma regra da camada do MÁRTIR). Ícone da carta:
`ui/icones/botoes_ui/natureza/skill.svg`.

Sem pose própria de skill (`hero_skill_frames.gd` não tem a Natureza): ela usa
o golpe no lugar, igual o Vossan.

2026-10-04: regressão headless `tests/mykora_bark_test.tscn` e Escudo Real aprovadas.
Online não testado em 2 máquinas.
