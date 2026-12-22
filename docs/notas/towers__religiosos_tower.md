# Notas de `scripts/towers/religiosos_tower.gd`

<a id="efeito-de-cura"></a>
## EFEITO DE CURA (pedido dele em 2026-09-30: "quero usar isso depois")

Quando a pomba branca chega no aliado, o efeito inteiro é `_heal_ally`
(`religiosos_tower.gd`). São 4 peças independentes; dá pra pegar só as que
quiser em outra torre, tropa ou skill:

1. **A cura** — `game.troop_system._heal_group(alvo, quantidade)`
   (`troop_combat_damage.gd`). Enche sem passar do HP máximo e devolve `true`
   se curou algo. Quantidade já vem em escala de HP: `valor *
   TroopCombatDamage.DAMAGE_SCALE` (10). Religiosos: `absolve_heal_by_level`
   em `tuning/religiosos_tower_tuning.tres`.
2. **Número verde subindo** — `game.damage_numbers.push_troop(alvo, curado,
   DamageNumbers.KIND_CURA)`. `curado` = HP depois − HP antes (não a
   quantidade pedida). É o mesmo número da cura do morcego do Vampiro.
3. **Piscada verde no corpo** — `alvo["heal_flash_until"] =
   game.animation_clock + TroopCombatDamage.HEAL_FLASH_DURATION` (0,35 s,
   cor `HEAL_FLASH_COLOR` = (0,35; 1,0; 0,45), mistura 50% que decai).
   Quem desenha é `troop_visuals.gd` (bloco do `damage_flash_until`); basta
   escrever o campo, nada mais.
4. **Cruzinhas verdes subindo** — `ReligiososHealCross.tscn`: 7 partículas da
   `FX/cura/cruz_cura.png` (7×7 px), sobem 16–26 px/s por 0,6 s e somem em
   alpha 0; o script é o `lifesteal_heal_effect.gd` do Fantasma/Lich (vive
   0,5 s e se apaga sozinho). Nasce em cima do alvo:
   `game.troop_system.combat._spawn_lifesteal_heal_effect(posição, cena)`.
   Receita de cena nova: troque só a textura do `CPUParticles2D` ou a cor;
   o gradiente tem que terminar em alpha 0.

**Online:** a vida curada viaja no retrato, mas a FAÍSCA (peça 4) não — o
cliente não roda a cura. Por isso, logo depois de instanciar, o host grava o
evento: `game.net_match.record_ultimate_fx(HEAL_FX_PATH, posição,
HeroUltimateFx.Z_HIT, 1.0)` (canal genérico de efeito solto, o mesmo do anel
do sino). Efeito novo que só o host dispara precisa desse `record_*`
(padrão 2/4 do checklist do online). NÃO conferi se o `heal_flash_until`
(peça 3) chega ao cliente — o campo não está em nenhuma lista de retrato que
eu tenha encontrado; se a piscada não aparecer no cliente, é por aqui.

Receita mínima pra curar qualquer tropa com o mesmo visual (copiar de
`_heal_ally`, ~10 linhas): `_heal_group` → se `true`, `push_troop` →
`heal_flash_until` → `_spawn_lifesteal_heal_effect` → `record_ultimate_fx`.
Sem teste em jogo.

<a id="pomba"></a>
## Especial = padre no altar + pomba que cura OU ataca (2026-09-30, noite)

A sacerdotisa saiu (cabeça ~25 px, o dobro do monge CraftPix). Arte nova:
padre de mitra atrás do altar, torre INTEIRA numa imagem (pixen + edições),
mitra do N1 colada no N2/N3 à mão; fontes em
`work/especial-religiosos-n1-padre-2026-09-30/`. Backup da sacerdotisa em
`../backups/especial-religiosos-sacerdotisa-2026-09-30/`.

Regra do usuário (2ª versão, mesma noite — a alternância deixava a torre só
atacando com 1 inimigo e 1 aliado): as DUAS pombas por ciclo, nunca juntas.
A vermelha (`Projectile_Religiosos_PombaVermelha.tscn`, cena própria pra o
cliente online ver a cor) sai no tempo do ataque, no inimigo de mais vida; a
branca sai `dove_heal_cycle_fraction` (0.5) do cooldown depois, no aliado mais
ferido. Cada uma só sai se tiver alvo. Força: a régua da especial é 3/4/5 e o
painel global corta 50% — 1,5/2/2,5, "não escalona". A vermelha leva uma
fatia própria por nível (`dove_attack_share_by_level` 1/1.5/2 → 1,5/3/5).
Quem foi curado pisca verde (`heal_flash_until`, `HEAL_FLASH_*` em
TroopCombatDamage) e solta cruzinhas (`scenes/effects/ReligiososHealCross.tscn`).
Golpe no quadro 4 no N1 (`contact_frame_by_level`); a pomba sai do baú
(`dove_spawn_offset_by_level`).
Voo da pomba (2026-09-30, pedido dele): por cima da torre (z 1), em arco e com
metade da velocidade (0,8 s) — só metadata nas duas cenas, receita em
`towers__tower_projectile_flight.md#above-actors`.

### Versão anterior — sacerdotisa + pomba (2026-09-30)

Pedido do usuário: a cura em área "fica vaga e ruim de ler". Agora a
especial tem o ALCANCE DA BASE (`TowerStats.RANGE_SHAPE_BY_HERO`), escolhe o
aliado que mais perdeu vida, abre o baú no quadro de contato e dispara
`Projectile_Religiosos_Pomba.tscn`; a cura (`absolve_heal_by_level`, mesmo
número de antes, agora num aliado só) entra quando a pomba chega. A pomba
sai de `dove_spawn_height_by_level` px acima do pé (o baú). Só ataque de
frente: ela sempre abre o baú que está na mesa, não vira. A pomba é arte de
perfil: `metadata/upright` faz ela espelhar em vez de girar
(`scripts/towers/projectile_facing.gd`). Arte nova da especial (3 níveis,
chibi CraftPix, PixelLab) em `work/especial-religiosos-2026-09-30/`.

## N1 da base e da elite pelo criador de personagem (2026-09-30)

Primeiras torres no PADRÃO novo (GAMEDESIGN_torres.md §8.5): parada 9 quadros
a 6 fps, ataque 9 a 12 fps, golpe no quadro 4, `attack_up` + `attack_left`
gerados e `attack_right` espelhado. Montadas por
`tools/monta_torre_personagem.py` (configs em `work/campanario-ataque-n1-2026-09-30/`
e `work/elite-craftpix-pixen-2026-09-30/D_personagem/`); folhas em
`Torre_Religiosos_<slot>_Nivel1/personagem/`.

- ELITE N1 = confessionário "D" (pixen, estilo CraftPix, escolha dele). O
  ataque pra cima é na vista de FRENTE (de costas a cabine é fechada); o lado
  é a vista sudoeste, onde a janela aparece.
- BASE N1 = o mesmo campanário nativo; pra cima é o monge de COSTAS (vista
  norte); o lado é sudoeste (o lado puro vira um poste fino).
- `_play_facing` escolhe a direção pelo primeiro alvo; nível sem a direção
  (N2/N3 ainda antigos) cai no "attack". Contato: `(4, 3, 3)` nos dois
  `religiosos_bell/confessional_tuning.tres`.
- Backup do que havia antes: `../backups/elite-n1-e-campanario-n1-antes-2026-09-30/`.
  Nada testado em jogo.

## Elite N3 = N2 + acabamento (2026-09-30)

A N3 gerada à parte no pixen tinha 22% MENOS área que a N2 (vista em diagonal,
cultista menor) e ele reclamou que "ficou menor". A N3 de agora são os 14
quadros da N2 (idle 5 + ataque 9) com torrinha + cruz, contrafortes de pedra e
vitral pintados por código por cima: 46×64, quadro 52×68, `Torre` em (0, -32),
cabine no mesmo lugar da N2, contato do ataque continua no quadro 3. Fonte:
`work/elite-n3-religiosos-2026-09-30/desenhar_n3.py`. Backup da N3 antiga:
`../backups/elite-n3-religiosos-antes-2026-09-30/`. Ele ainda acha a arte
original do confessionário detalhada demais — refazer os 3 níveis no pixen,
estilo CraftPix, está em andamento.

## Arte vigente — campanários nativos (2026-09-25)

Campanários aprovados e ligados às três cenas `Torre_Religiosos_MeleeBase*`:
N1 **32×48**, N2 **32×60**, N3 **32×68** pixels totais. A largura permanece
32; só a altura aumenta. Estas medidas substituem as medidas históricas abaixo.
Texturas `campanario_nativo_32x<altura>.png` em cada pasta de nível.

Os sprites são desenhados diretamente na grade final, sem redução. O monge
Craftpix mantém silhueta de 15×26 pixels nos três níveis; o N2 ganha faixa
azul/dourada e o N3 capuz e vestes cerimoniais. Escala dos sprites 1:1,
filtro nearest, base do canvas em y=-16: posições y=-40/-46/-50.
Foram preservados os quadros repetidos e tempos existentes de `default` e
`attack`; a troca é de arte estática, sem animação nova ou alteração de combate.

Fonte editável: `work/campanarios-craftpix-nativos/desenhar.cjs`.
Backup das cenas anteriores: `../backups/campanarios-antes-integracao-2026-09-25/`.
Proposta da especial N1: `work/relicario-n1-nativo/relicario_n1_32x48.png`,
relicário com monge e velas, ainda fora da cena de jogo.

<a id="cabecalho"></a>
## `cabecalho`

```
CAMPANÁRIO (PORRADA dos Religiosos, 2026-09-22). Arte por create_image_pixen
32x56 — receita nova que o usuário achou ("adorei"): 1 geração, largura
cravada em 32 (1 célula), altura livre, contorno já suave. Torre NÃO passa pelo
amacia_contorno (as torres do jogo têm contorno; só as tropas não).
Idle/ataque por animate_image (1 geração cada). Montagem:
tools/monta_torre_religiosos_base.py.

Golpe: o monge puxa a corda, no quadro 3 do "attack" (religiosos_bell_tuning)
a onda do toque acerta todo inimigo no alcance, sem projétil — o sino é parte
da arte. Dano = régua do arquétipo (TowerBaselineTuning, "religiosos" foi
incluído em applies()). Cadência = a genérica de melee_base.

Pendente: efeito visual da onda (hoje só a animação + os números de dano);
níveis 2/3 (as ideias D "estátua de santo" e E "monge gordo com censer" do
pixen ficaram grandes demais pra N1 e foram apontadas como candidatas a N3).
```

<a id="elite-e-especial"></a>
## `elite e especial` (2026-09-22, mesma noite)

```
CONFESSIONÁRIO (elite, pixen 32x48): o cultista sai da cabine e joga uma vela;
quadro de contato 3 (religiosos_confessional_tuning). Alvos = janela da elite
(core._elite_targets) em leque (EliteFanCadence), igual ao Ferreiro. PENDENTE:
o projétil ainda é o padrão da cena (ArcoIniciante) — recortar a vela do quadro
2 do ataque e fazer Projectile_Religiosos_Vela.tscn.

RELICÁRIO (especial, pixen 56x48): ABSOLVIÇÃO — no quadro 3 o relicário abre e
cada aliado no alcance cura absolve_heal_by_level (2/3/5, em
religiosos_tower_tuning.tres), com o mesmo efeito de cura do Vampiro. É cura,
então NÃO cala no apagão (buffs_only passa). Cadência = a genérica da
especial (cooldown_multiplier 3). O usuário pediu que no N2 ela cresça pra 3
grids de largura.

PÚLPITO (alcance): a 1ª tentativa larga tapou o rosto do Padre com o livro e
foi reprovada ("tampando o rosto não dá"). A que entrou tem o livro apoiado na
BORDA do púlpito e a mão erguida abençoando (64x48).
```

<a id="tuning"></a>
## `tuning`

```
religiosos_bell/confessional/reliquary_tuning.tres = OrcBruteSwingTuning
(nó "Torre", sem arma, contato 3). religiosos_tower_tuning.tres = o resto
(absolve_heal_by_level).
```

<a id="niveis"></a>
## `níveis 2 e 3` (2026-09-22)

```
Os 3 níveis das 4 torres existem, todos por create_image_pixen + animate_image
(idle 4 / ataque 8), montados por tools/monta_torre_religiosos_base.py — nível
2 e 3 saem como cena SÓ do nó de nível (Torre_Religiosos_<slot>_Nivel<N>.tscn),
que TowerLevelArt.ensure_level pendura em torre1. Telas usadas:

| slot | N1 | N2 | N3 |
|---|---|---|---|
| base (campanário) | 32x48 | 44x60 | 52x64 |
| elite (confessionário) | 32x48 | 44x56 | 52x60 |
| alcance (púlpito) | 64x48 | 72x56 | 80x64 |
| especial (relicário) | 56x48 | 96x56 | 96x64 |

O especial já nasce com 3 grids de largura no N2 (pedido do usuário: "ele serve
até 3 grids"). Sabor por nível: 1/2/3 sinos no campanário, telhado e cruz no
confessionário, dossel e estandartes no púlpito, trono no relicário.

O quadro de contato continua 3 nos três níveis (religiosos_*_tuning.tres);
se o ataque de um nível acertar em outro quadro, é lá que se corrige.
```

<a id="projeteis"></a>
## `projéteis e a onda` (2026-09-22)

```
tools/monta_projeteis_religiosos.py DESENHA os dois sprites em PIL (0 crédito),
com as cores lidas da própria arte da torre, e escreve as cenas:

- Projectile_Religiosos_Vela — a vela acesa do confessionário (ELITE).
- Projectile_Religiosos_Luz — a fagulha do livro do púlpito (ALCANCE).

Os dois usam projectile_slime.gd (só precisa de um AnimatedSprite2D "voo" e
dos @export impact_tint/impact_scale). Os 3 níveis compartilham a mesma cena.

O CAMPANÁRIO não tem projétil: a onda do sino é área. O anel dourado é
scenes/effects/ReligiososBellWave.tscn (mesmo script do TowerUpgradeShockwave,
que já se autodestrói e sobrevive ao time_scale 0), disparado em
_bell_release. É enfeite LOCAL — no online o cliente já recebe a animação da
torre por record_tower_anim, como as outras partículas de impacto.

O RELICÁRIO também não tem: a Absolvição é cura em área, com o efeito de cura
do Vampiro em cada aliado.
```

<a id="bug-idle"></a>
## `torres paradas no idle` (corrigido 2026-09-22)

```
Sintoma: "não tá fazendo animação de attack as torres, tão sempre em idle".

Duas causas, as duas no DESPACHO (tower_combat.gd), não na arte:

1. O hook do ESPECIAL estava dentro de _tower_support_fire, que só recebe
   melee_base/melee_especial (ver _tower_fire_once). Nunca rodava — o
   relicário não animava E não curava. Foi movido pro _tower_fire_once.
2. O ALCANCE não tinha hook nenhum: caía no caminho genérico, que dispara o
   projétil mas não toca "attack" (as torres genéricas não têm sprite
   animado). Ganhou _pulpit_fire, com a mesma mira do arquétipo
   (target_mode "highest_hp") e o tiro saindo no quadro de contato.

Base e elite já estavam certos (entram pelo _tower_support_fire).
```

<a id="online"></a>
## `online (cliente)` — 2026-09-22

```
Passa pelo checklist do CLAUDE.md:

- animação de ataque das 4 torres: vai no retrato por record_tower_anim (dentro
  de OrcBruteSwing.play_attack) — as quatro passam `game` e `cell`, sem isso o
  cliente veria a torre parada no idle.
- projéteis (sino/vela/luz): _fire_tower_projectile já chama record_projectile.
- cura da Absolvição: o HP viaja no retrato; a FAÍSCA não vinha (o cliente não
  roda _reliquary_release) — agora vai como "ufx".
- anel do sino: era nó instanciado direto (padrão 4 do checklist, host-only) —
  agora também vai como "ufx", em Z_HIT pra cair na mesma camada do host.
- Penitência do Monge: penance_stacks/need/big_swing são int/bool no dicionário
  da tropa, então entram no retrato inteiros; o cliente escolhe attack_big e
  aplica a tinta dourada sozinho em _sync_troop_visuals.

Continua host-only, igual a TODAS as outras tropas do jogo: a faísca por golpe
(troop_hit_vfx). Não é regressão desta feature.

NADA disso foi testado ao vivo em 2 máquinas.
```
