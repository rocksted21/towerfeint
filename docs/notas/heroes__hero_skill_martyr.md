# Notas de `scripts/heroes/hero_skill_martyr.gd`

<a id="cabecalho"></a>
## `cabecalho`

MÁRTIR do Vossan (2026-09-30). Ofereci 3 (MÁRTIR / JUÍZO / EXCOMUNHÃO); ele: "MARTIR mto boa pode fazer".

- Toque: alvo = a ALIADA mais forte (maior nível; empate = mais vida; depois a mais avançada).
  Fora: herói, torre marchando, encantada (`charm_from`), já ungida, já levantada, tropa
  entrando/saindo.
- Ele desce na faixa dela mirando onde ela VAI estar (mesma conta do `_meet_x` do tambor) e para
  `martyr_reach_cells` ATRÁS dela (do lado de casa). Chegou: carimba `martyr_team` = time dele,
  conjura `martyr_cast_seconds` (pose de golpe; sem folha própria) e volta andando.
- Alvo morreu/ficou inválido no caminho: troca pela mais forte da mesma faixa; nenhuma ou passou
  de `martyr_approach_max_seconds`: volta.
- A bênção dura até ela morrer (sem prazo). A volta em si é `scripts/troops/martyr_rise.gd`.
- Regra das skills respeitada: sem dano em tropa, sem crowd control; não repete a cura da pomba
  (especial) nem a Penitência do monge.
- Rede: `martyr_team` (string) e `martyr_risen` (bool) viajam na tropa; o alvo vai como
  `martyr_target_id` na tropa-herói. Nada secreto (sem redact). Não testado em 2 máquinas.

<a id="visual"></a>
## Visual (`hero_martyr_marks.gd`, provisório)

Indo: FIO dourado do Vossan até a aliada. Ungida: AURÉOLA girando/pulsando acima da cabeça
(anel achatado desenhado na hora; `martyr_halo_texture` vazio = desenho, preencha com PNG do
PixelLab pra trocar). Morrendo: COLUNA DE LUZ (`light_01` Kenney + miolo branco) desce no corpo
e some até alpha 0 em `martyr_pillar_seconds`. Host dispara a coluna na hora da morte
(`announce_rise`); cliente dispara quando a tropa levantada (`martyr_risen` + intro `reanim`)
aparece na varredura de 0,5 s — pode chegar até meio segundo depois.
Ícone do botão: `ui/icones/botoes_ui/religiosos/skill.svg` (auréola + figura no raio, provisório).
Falta arte: pose de conjurar do Vossan.

## `progressao` — 2026-10-01

Bênção limitada a comuns nv1/2/3 pelo nível do herói; nv4 inclui especial.
Nv1/2/3 revivem com 50%, nv4 com 75%. `martyr_hp_ratio` é carimbado na
bênção e transportado para o revive, uma vez por corpo. Escolha de lane
vale na busca inicial e retarget.
