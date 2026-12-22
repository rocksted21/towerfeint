# Notas de `scripts/heroes/hero_skill_march.gd`

<a id="defesa"></a>
## Defesa do Tambor (2026-10-01)

Pedido do usuário: dar **20% de DEF** à skill do Gorlas, após a remoção do buff
defensivo das torres. A defesa do Tambor ainda não existia no runtime; os 15%
da conversa eram uma proposta. Implementado `drum_defense_pct = 20` no tuning.

Aliadas com `drum_until > animation_clock` recebem 20% menos dano no funil
`TroopCombatDamage._apply_armor_defense`, de qualquer fonte que passe por ele.
A defesa acompanha o mesmo carimbo da velocidade: a varredura de 0,5 s renova
o prazo por 1 s, sem somar defesa a cada atualização. Fora da aura ou quando
o Tambor acaba, o buff expira naturalmente. Execuções diretas continuam com
sua regra própria, pois não são dano que passe pela defesa.

Combina com as outras defesas multiplicando o dano restante, como já acontece
entre armadura e atributo do herói: 20% de outra defesa + 20% do Tambor deixam
64% do dano original. O círculo existente marca a área e o tooltip mostra o
percentual configurado em português e inglês. `drum_until` já viaja no retrato;
nenhum campo ou evento de rede novo. Nenhuma varredura nova por quadro.

Backup anterior: `../backups/gorlas-defesa-20-2026-10-01/`.
Conferência isolada no Godot 4.7.2: `work/gorlas-defesa-20-2026-10-01/DamageCheck.tscn`,
12 verificações, 0 falhas (ativo, expirado, renovação, ambos os times, combinação
de defesas, escudo consumível e tooltip). Não inicia uma partida.
Playtest e validação online em dois aparelhos dependem do usuário.

<a id="cabecalho"></a>
## `cabecalho`

Efeito da SKILL (botão acima do ULTIMATE, ver `ui__hero_skill_button.md`). Foi a
marcha que briga (2026-09-27 cedo, "algo próximo?") e virou o **TAMBOR** depois que
ele apontou a ideia do handoff (Gorlas batuca o TAMBOR e as tropas aceleram): "ir perto
das unidades e andar junto buffando em área, sem ele atacar... use um circle do Kenney".

- Toque = o herói escolhe UMA TROPA ALIADA, desce direto até ela e marcha colado atrás dela
  por `march_seconds` (12 s), depois sai de campo e volta pra base (ver #segue-tropa).
- **Não briga**: entra em `HeroMaestro.passes_by` (o teste único dos 3 pontos de combate:
  não bate, não disputa vaga, ninguém para nele). Também não pontua no núcleo nem segura a
  virada (`HeroLaneUnit.scores_on_core` / `holds_turn`). Inimigo ainda pode bater nele.
- **Buff em área**: a cada `drum_scan_seconds` (0,5 s, nunca por quadro) as tropas
  ALIADAS num raio de `drum_radius_cells` (3 células) ganham `drum_until` (relógio de jogo
  +1 s, renova enquanto ficam perto). Efeito: velocidade x`drum_speed_mult` (1,35) na
  marcha (`troop_movement.gd`) e no ritmo do golpe (`troop_status._troop_attack_anim_speed`).
  Saiu do raio, o buff acaba sozinho. O herói corre x`skill_hero_speed_mult` (2,4; era 1,6 e
  levava ~4 s pra alcançar a tropa) — mas nunca passa dela, então só gruda mais cedo.
- Desde 09-27 (tarde) é a skill do GORLAS só; a descida/pose/limite são de `hero_skills.gd`
  (ver heroes__hero_skills.md).
- Só com o herói livre em casa (sem obra, ordem, stun ou ultimate). Marchando, ordens novas
  ficam GUARDADAS (`beat_cycle`) e o INTERROMPER dorme.
- Online: cliente manda `hero_skill`, o host decide. `hero_drummer` (bool) viaja na tropa-herói;
  o círculo nasce no host e no cliente pelo mesmo teste. Recarga (20 s) é local.
- IA ainda não usa. Sem tropa aliada em campo o toque falha com "Sem tropa aliada em campo
  pro tambor." (`fail_text()`, lido pelo botão). Números todos em `tuning/hero_skill_tuning.tres`. `march_seconds = 0` volta
  ao "só esfria".

<a id="circulo"></a>
## O círculo

`hero_drum_aura.gd`: um nó só que segue o herói, com o PNG Kenney de
`aura_texture` (padrão `FX/kenney_particle_pack/circle_03.png`, tente 01–05), cor
`aura_color` e pulso `aura_pulse_hz`, no tamanho do raio. Z do chão (1). É provisório:
ele avisou que faz os testes visuais dele — tudo se troca no Inspector.

Backups: `../backups/skill-marcha-e-rotulo-2026-09-27/` e `../backups/skill-tambor-2026-09-27/`.
Não conferido rodando.

<a id="notas"></a>
## As notas musicais (2026-09-28)

Ele perguntou se dava pra sair nota musical do Gorlas batucando, sem PixelLab. Em vez de
símbolo `♪`/`♫` de fonte (a fonte pixel do jogo não tem esses glyphs — mesmo problema do
ícone de engrenagem em `settings_button.gd`, que teve que ser desenhado à mão), a nota é
desenhada direto: `hero_drum_note.gd`, um `Node2D` com `_draw()` (círculo + haste), mesmo
padrão do círculo acima — sem textura, sem partícula.

`hero_drum_aura.gd` spawna uma a cada `note_interval_seconds` (0,35 s) enquanto o tambor
toca. Cada nota sobe `note_rise_cells` (1,6 céls), balança e some via `Tween` sozinha
(nasce com prazo de morte: `tw.chain().tween_callback(queue_free)`), sem `_process` próprio
depois de criada — a animação é só transform/modulate, não precisa redesenhar. Cor
`note_color`, tamanho `note_head_cells`; `note_interval_seconds = 0` desliga as notas sem
tocar no círculo. Todos os números em `tuning/hero_skill_tuning.tres`.

Não conferido rodando (pede o Godot aberto — ver `feedback_no_game_testing` na memória).

<a id="segue-tropa"></a>
## Segue a tropa (conserto de 2026-09-27)

Relato dele no 1º teste: "ta indo pra uma lane totalmente errada... não tá buscando tropa
aliada nenhuma... tá correndo pro núcleo". Duas causas:

1. `use()` descia na `HeroUltimateBand.threat_band` — a faixa com MAIS INIMIGOS (regra do
   ULTIMATE). Pro tambor é justamente a faixa errada: quase sempre sem aliado.
2. Descido, ele era uma tropa comum que `passes_by` (ninguém para nele), então marchava
   reto até a borda do núcleo inimigo.

Agora:
- **Quem ele segue** (`_pick_anchor`, só no toque): escolhe a concentração aliada que renda
  buff sem mandar Gorlas atravessar até uma tropa distante. A distância até o ponto de
  acompanhamento conta no alvo; aliadas extras compensam só um desvio curto. Empate = a mais
  adiantada. A faixa é a `home_band` dela.
- **A descida** (`_aim_walk_in`) vai direto até `follow_gap_cells` (0,9) atrás dela, com
  duração pela distância e teto `drum_walk_in_max_seconds` (2 s).
- **Seguir**: `TroopMovement` troca o limite de avanço dele por `follow_limit()` (x da tropa
  menos o vão) e prende o passo nesse limite — anda quando ela anda, para quando ela para.
  A pose sai do x real (`walking()`), com 0,15 s de folga contra piscar.
- **Tropa morreu/pontuou** (varredura de 0,5 s): pega a aliada mais perto NA MESMA FAIXA.
  Nenhuma, ou a mais perto está mais de `drum_radius_cells` atrás dele: acaba o tambor e
  ele volta pra base (antes ficava parado sozinho na frente).
- **Online**: o host grava `drum_anchor_id` (net_id da tropa) na tropa-herói; o cliente acha
  a mesma tropa por `_client_troops_by_id` (O(1)) e segue igual entre dois retratos.

### Alvo inicial sem marcha longa até o núcleo (2026-09-29)

No teste, Gorlas escolhia sempre a concentração mais numerosa, mesmo se estivesse bem atrás da
posição de saída; depois de chegar lá, precisava inverter a marcha para alcançar a tropa. O
alvo agora equilibra a quantidade de aliadas com a distância até o ponto de acompanhamento:
cada aliada extra compensa 0,2 célula de desvio.

Conferido em clone isolado (bancada DrumShot, aliadas no sul e inimigas no norte): desce no
sul, gruda em ~2 s, vão estável de 0,90, buff em 3-4 aliadas, volta quando a tropa pontua.
Online não testado. Backup: `../backups/skill-tambor-segue-tropa-2026-09-27/`.

<a id="encontro"></a>
### Desce onde a tropa VAI estar (2026-09-30)

Relato dele: "o Gorlas está indo sempre pro próprio núcleo e só depois começa a procurar as
tropas e ir até elas". A leva nasce na coluna 0 (azul) / COLS-1 (vermelho), colada no núcleo
(`TowerReinforcements._reinforcement_landing_spots`). O ponto de descida era `_follow_x` da
tropa NO CLIQUE — com leva recém-nascida, a porta do núcleo. Ele levava até 2 s descendo, a
tropa já tinha saído, e ele virava pra correr atrás dela.

Agora `_meet_x` faz a conta do `_lead_x` da Velara: soma o quanto a tropa anda durante a descida
(`hub.walk_seconds`, duas passadas) e desce `follow_gap_cells` atrás de ONDE ELA VAI ESTAR. Tropa
brigando/atacando conta como parada. `_pick_anchor` mede a distância até esse mesmo ponto. O
seguir depois da descida não mudou (`follow_limit`). Se a única aliada é a leva que acabou de
nascer, ele ainda desce pro lado de casa — mas encontra ela no caminho, sem ida e volta.
Não conferido rodando.

## `progressao` — 2026-10-01

Nv1/2/3: acompanha e buffa comuns até o nível do herói. Nv4 inclui especiais
e amplia o raio em 1 célula (3 → 4); círculo desenha o mesmo raio da regra.
Aceleração 1,35 e DEF 20% continuam em todos os degraus. Lane restringe a
tropa seguida; o buff continua valendo para elegíveis no raio.
