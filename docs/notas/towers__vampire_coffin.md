# Notas de `scripts/towers/vampire_coffin.gd`

<a id="cabecalho"></a>
## `cabecalho`

O Caixão do Vampiro (2026-09-16) — a base melee do Vampiro virou PERSONAGEM,
seguindo a padronização "toda torre tem bracinhos que fazem algo no ataque"
(Orc = totem que arremessa o escudo, Infernal = torre com chicotes). Ideia
escolhida entre 5 (gárgula, estátua com cálice, relicário com estaca,
morcegão pendurado): **caixão em pé com bracinhos; no ataque a tampa abre e
sai um morcego**.

Arte: PixelLab character v3, família "Vamp Base C" (sarcófago de pedra com
rosto). N1 = `8639170a…` (tela 36), N2 = "C N2 c" `b56d3acd…` (tela 44, olhos
vermelhos + morcegos de ouro), N3 = "C N3 c" `98219639…` (tela 52, tampa
rachada com luz vermelha). Ele viu B (caixão de madeira) e C na grade de 32 e
fechou o C; B N1 ficou guardado em `arte_ideias/vamp_caixao_n1/`.

Animações v3, `south`, 8 quadros: `idle` ("mãos abrem e fecham") e
`attack_open` (N1/N3) / `attack_open2` (N2, "tampa INTEIRA em duas bandas") —
o primeiro ataque ("mãos arremessando") saiu fraco e ele pediu "abrir o
caixão e de dentro saem os morcegos". No N3 há um SEGUNDO golpe,
`attack_open_hands` ("mãos pra frente, VAI!"), que vira `attack_b` na cena e
se INTERCALA com o `attack` a cada tiro (pedido dele: "intercalar"; custo de
memória é ~200 KB, irrelevante).

Redução a 16 cores feita LOCALMENTE (PIL, MAXCOVERAGE) com idle + ataque(s)
juntos por nível — mesma regra do `reduce_colors`, sem gastar crédito.
Montagem: `tools/monta_torre_vamp_base.py <pasta> <nivel>` (pé em -16, caixa
par, nó "Caixao", marcador "Tiro1" na boca). Quadros prontos em
`arte_ideias/vamp_caixao_n1/pronto_N{1,2,3}/`.

O morcego: `Projectile_Torre_Vampire_Morcego.tscn` — pixflux 32×32 +
animate_image (5 quadros), girado pra cabeça apontar pra DIREITA, 16 cores,
`flight_style = "straight"` (teleguiado reto). Nasce em "Tiro1" no quadro de
contato (`tuning/vampire_coffin_tuning.tres`, 4 nos três níveis) e aplica
`_apply_tower_hit` com o dano da régua da torre. A ideia "morde e VOLTA pra torre"
saiu do "pra depois" em 2026-09-21 — ver `#morcego-volta` no fim deste arquivo.

O que saiu: Lápide (Chamado dos Mortos 1x/virada, `_vampire_grave_beat_fire`
atrás de `LAPIDE_POR_VIRADA = false`) e o canhão (`_update_vampire_cannons`
não é mais chamado). As funções ficam em `vampire_tower.gd`/`tower_combat.gd`
como histórico. Cena e arte antigas em `../backup_torres_2026-09-16_vamp/`.

`OrcBruteSwing.play_attack` ganhou o parâmetro `anim` (padrão "attack") pra
este intercalar, e `_on_animation_finished` volta pro "default" a partir de
QUALQUER animação que não seja o default. Online: `record_tower_anim` já
levava o nome da animação, então o cliente toca `attack_b` sem mudança.

Não testado rodando (editor dele aberto). `class_name VampireCoffin` é novo —
entra no cache na próxima varredura do editor.

<a id="direcoes"></a>
## `direcoes` — sentido (2026-09-16, GAMEDESIGN_torres §9)

Padrão e skin `caixao_b` têm `attack_up` (take north), `attack_left` (west:
a abertura fica pra ESQUERDA e os morcegos voam pra esquerda — lido na arte
antes de mapear) e `attack_right` (west espelhado no montador). `fire()` chama
`swing.anim_for_target`; alvo ao sul cai no `attack`/`attack_b` intercalado do
N3, os outros lados usam a direção (sem o segundo golpe). Nível sem a direção
cai no `attack`. Contato: 4 em tudo, menos `attack_left/right@2 = 3` (a poda
tirou o quadro 1 do west do N2). Direções custaram 2 créditos por nível por
família (12 no total).

<a id="marcha"></a>
## `marcha` — ENVIAR TORRE (2026-09-17)

Animações da torre virando tropa, nos 3 níveis, no mesmo `Caixao`:
`transform` (7 q., sem loop, 8 fps: nasce a perna), `walk` (9 q., loop,
10 fps), `death` (9 q., sem loop: desaba em entulho), e `walk_attack`,
`walk_attack_b` (N3), `walk_attack_up/left/right` — o ataque de sempre com as
pernas paradas embaixo, MESMO quadro de contato (feito por composição, sem
gerar: `arte_ideias/vamp_caixao_n1/perna/prepara_marcha.py`).

Como foi feito: quadro "com perna" = `edit_image_pro_flash` (5 créditos ×3)
no idle com 16 px de tela extra EMBAIXO; o corpo é colado de volta pixel a
pixel (o pro flash redesenha tudo), só a faixa abaixo do corpo é nova. Ele
rejeitou UMA perna ("só tem um pé") — refeito com duas. `transform`/`walk`/
`death` = `animate_image` (1 crédito cada) com primeiro/último quadro; um
re-roll do walk "perna curta" saiu pior e foi apagado, ficou o primeiro.

Montagem: as telas da marcha são as do idle + 16 px embaixo, então
`iguala_tela` ancora no TOPO (não centra mais na vertical) e o pé do nó é o
chão do IDLE (`pe_row`), não o fundo da caixa — a perna desce ABAIXO do chão
da torre e o corpo não pula na troca. `walk_attack_left/right@2 = 3` no
tuning (mesma poda do attack_left). Skin `caixao_b` ainda SEM marcha.

<a id="bat-swarm"></a>
## `bat-swarm` — rajada de morcegos por nível (2026-09-18)

Sabor de nível pedido pelo usuário no estilo dos chicotes da Torre Infernal
(`scripts/towers/infernal_altar_whips.gd` / `DemonTailLeashTuning.whips_by_level`):
antes, `_release()` sempre soltava 1 morcego fixo por tiro, e só o dano da
régua diferenciava os níveis. Agora nível 1 solta 1, nível 2 solta 2, nível 3
solta 3, todos saindo do mesmo marcador "Tiro1", espaçados por
`VampireBatSwarmTuning.bat_stagger` (tuning/vampire_bat_swarm.tres).

Diferente do Infernal, o Vampiro não tinha nó "AtaqueProprio" permanente — o
morcego já era um projétil solto (`Projectile_Torre_Vampire_Morcego.tscn`),
então não foi preciso criar um nó novo: só um `Resource` de contagem
(`scripts/towers/vampire_bat_swarm_tuning.gd`) e o loop de disparo ficou
dentro do próprio `vampire_coffin.gd` (`_release` -> `_fire_bat` /
`_fire_next_bat`). Cada morcego além do primeiro escolhe o alvo de novo
(`_pick_target`) — se o primeiro matou, o segundo já mira o próximo — e o
dano da tabela reparte entre eles quando `split_damage_between_bats` está
ligado (`_apply_tower_hit(..., share)`, mesmo mecanismo do `share` do
Infernal em `tower_damage.gd`). Não testado rodando (editor dele aberto).

<a id="morcego-volta"></a>
## `morcego-volta` — o morcego volta com sangue (2026-09-21)

Pedido do usuário: das quatro torres de PORRADA, a do Vampiro era a única que
**só batia**. O Totem do Orc veste o aliado com a bolha, o Altar do Infernal
amaldiçoa (+50% de dano recebido), o Pote do Slime engoma — e o Caixão
entregava só o número. Das três ideias apresentadas (caixão come o morto e
cospe um zumbi / morcego volta com sangue / morcego gruda e drena) ele
escolheu a **segunda**; a primeira ele achou complicada.

Código: `scripts/towers/vampire_bat_return.gd` (módulo próprio, `RefCounted`,
instanciado por `VampireCoffin._init` em `bat_return`). Knobs em
`tuning/vampire_bat_return.tres` (`VampireBatReturnTuning`).

- **Quando:** no acerto de CADA morcego. `VampireCoffin._fire_bat` não passa
  mais `core._apply_tower_hit` direto como `on_hit` — passa `_bat_hit`, que
  aplica o dano de sempre e só então chama `bat_return.try_return`. A posição
  da mordida é lida ANTES do golpe: se o morcego matar, a tropa já saiu de
  `game.troops` no `_purge_dead_troops` e o retorno partiria do lugar errado.
- **Quem recebe:** o aliado com mais vida FALTANDO dentro do alcance da torre.
  Ninguém machucado = nenhum morcego volta (custo zero, e nada de cura
  invisível). A varredura é por EVENTO, nunca por quadro — regra do usuário.
- **Quanto:** `heal_by_level` = 1 / 1 / 1 de vida POR MORCEGO. Como o nível já
  manda 1/2/3 morcegos (`VampireBatSwarmTuning`), a rajada cura 1/2/3 sem
  precisar de uma segunda tabela crescente. Contra dano de tabela 2/3/4, é
  cura na mesma ordem de grandeza do golpe — é o primeiro chute, dá pra
  apertar no Inspector se pesar no playtest.
- **O voo:** a MESMA cena de morcego que a torre atira
  (`get_projectile_scene`), teleguiada no aliado (ele marcha) com arco leve
  (`arc_height` 12) e **sem som** — o tiro de ida já tocou o som da torre.
- **No pouso:** `_heal_group`, número de CURA (`DamageNumbers.KIND_CURA`) e o
  pulso vermelho `VAMPIRE_DRAIN_HEAL_EFFECT_SCENE`, o mesmo do suga-vida das
  tropas dos Mortos-Vivos — marca da casa.
- **Online:** o voo de volta passa por `record_projectile` com o `net_id` do
  aliado, então o cliente refaz a mira. A cura mexe em `hp`, que já vai no
  retrato. `try_return` confere `game.towers[cell] == owner` antes de tudo: a
  torre pode ter sido vendida ou capturada entre o tiro e o impacto.

Não testado rodando (editor dele aberto). `class_name VampireBatReturn` e
`VampireBatReturnTuning` são novos — entram no cache na próxima varredura do
editor.
