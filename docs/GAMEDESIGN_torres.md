# Game design — TORRES

Como se faz uma torre nova, do zero até rodar. Reescrito em 2026-09-16 depois
da elite do Orc (o Ferreiro), que foi feita três vezes no mesmo dia até
acertar. Versão anterior (2026-09-11) com todas as medições:
`docs/notas/torres__gamedesign_historico_2026-09-11.md`.

Referência viva: `Torre_Orc_MeleeEspecial*.tscn` + `tools/monta_torre_orc_elite.py`
+ `docs/notas/towers__orc_brute_swing.md`. Terceira torre feita por esta
receita: o Caixão do Vampiro (`docs/notas/towers__vampire_coffin.md`, com dois
golpes intercalados no N3 e 16 cores feitas em PIL sem gastar crédito).

---

## 1. O que uma torre É

**Uma torre é um personagem.** Humanoide chibi, igual ao Cultista da Infernal
e a todo herói/tropa do CraftPix — não uma caixa, um balde, uma estrutura.
Decisão dele (2026-09-16) com um motivo de jogo: no futuro uma ação
"tudo ou nada" faz as torres **virarem tropa e caminharem até o núcleo**
(existe desde 2026-09-17 pra PORRADA: ENVIAR TORRE, ver
`docs/notas/towers__tower_march.md`). Por
isso o character v3 do PixelLab (8 direções de graça) é o formato certo.

Cada torre nasce com:

- o **corpo** — um `AnimatedSprite2D` com `default` (loop) e `attack` (sem loop);
- o **que ela dispara, visível nela** — a arma deitada na bigorna do Ferreiro é
  a instância do próprio projétil (`Arma`). No ataque ela some da torre e nasce
  como projétil; volta quando o golpe acaba. *"O projétil sai literalmente da
  torre"* — regra pra toda torre nova.

O que continua vindo do ARQUÉTIPO, não do herói: alcance, dano, cadência
(`tower_range_shape.gd`, `tower_baseline_tuning.gd`). O herói dá cor, verbo e
personagem.

---

## 2. Regras de forma que não mudaram

- **1 grid = 32 px e 1 pixel da arte = 1 pixel do jogo.** Nunca ampliar (pixel
  grosso) nem reduzir (esfarela). O tamanho se escolhe na TELA do gerador.
- **Low top-down** (`view="low top-down"`), como o resto do campo.
- **Vertical.** Torre é mais alta que larga; nada deitado.
- **Sem chão.** Nada de disco de terra, sombra, grama. Poça/adorno do herói
  passa (é do herói, não do terreno).
- **Sem cano fixo.** A mesma cena serve a torre do norte e a do sul.
- **Sem contorno de time.** `tuning/tower_outline_tuning.tres` está desligado
  desde 2026-09-16 ("atrapalha mais que ajuda").

---

## 3. Tamanho — pela célula, não pelo "fica bonito"

O `size` do `create_character` é a TELA; o v3 enche ~85-90% dela e trabalha em
tela QUADRADA — pedir "tall" no prompt não espicha. Medido no Ferreiro:

| nível | tela | arte que sai | cabe em |
|---|---|---|---|
| 1 | **36** | 30-34 | 1 célula de largura |
| 2 | **44** | 34-40 | passa meia célula pra cada lado |
| 3 | **52** | 42-49 | ~1,5 célula |

O erro que custou o dia: gerar N1 em 48 e N2 em 56 "porque ficava bonito" —
em campo as duas invadiam a célula vizinha e ele mandou refazer tudo.
**Antes de aprovar, mostrar a peça numa grade de 32 com o pé no chão da célula
e o eixo no centro dela, ao lado de uma torre que já está em campo.** Grade
"centralizada em coluna de 64" não mede nada (também aconteceu).

Torre larga (alcance 2×2, especial 3×2): telas maiores, mas a mesma conta.

---

## 4. O prompt

Modelo, direto do que aprovou (Ferreiro N1c):

```
CHIBI proportions: oversized head about 1/3 of the total height, short stubby
body and arms, big expressive face. <quem é: fat old orc blacksmith with a
gray beard and a red bandana, both hands gripping a two-handed forge hammer
held upright, a small anvil on a wooden block in front of him>. TALL and
NARROW: stands upright using the FULL height of the frame, nothing sticking
out to the sides. The anvil top is EMPTY and flat. COLORS: olive-green skin,
dark-brown leather apron and wooden block, steel-gray iron anvil and hammer
head, bone-white tusks. simple flat pixel art, no gradients
```

Quatro coisas obrigatórias:

1. **CHIBI no texto.** O v3 IGNORA o parâmetro `proportions`; só a descrição
   manda. Sem isso sai realista e destoa de tudo.
2. **2-3 CORES nomeadas, iguais em todo prompt da família** (níveis, idle,
   ataque). É o que faz nível 1, 2 e 3 parecerem a mesma torre.
3. **O lugar do projétil VAZIO** ("the anvil top is EMPTY and flat") — a arma
   é nó de cena, não pixel da arte.
4. **Nível 2 e 3 = o MESMO prompt + upgrade escrito** ("Level 2 upgrade: a
   spiked iron pauldron and an iron chain across the apron"). O nível 3 leva
   `detail="medium detail"`; 1 e 2 `"low detail"`. Outline: `selective outline`.

Sempre `mode="v3"`, sem `reference_image` (herda defeito), do zero.

---

## 5. A receita, passo a passo

| passo | chamada | custo |
|---|---|---|
| 1. **3 variantes por nível** (A/B/C), mesmo prompt com variação leve | `create_character` v3 ×9 | 2 cada = 18 |
| 2. mostrar as 9 na grade de 32 (seção 3); ele escolhe | — | 0 |
| 3. idle + ataque da escolhida, só `south`, 8 quadros | `animate_character` v3 ×2 por nível | 1 cada = 6 |
| 4. 16 cores, **idle e ataque juntos** numa chamada | `reduce_colors` | 0,1 |
| 5. montar | `tools/monta_torre_orc_elite.py <pasta> <nivel>` | 0 |

**~25 gerações pros 3 níveis com escolha.** Limite da conta: 10 jobs
simultâneos (ele gera em outra conversa ao mesmo tempo) — esperar slot, não
cancelar o dele.

Prompts de animação que funcionaram (cores repetidas no fim, "chibi
proportions kept"):

- **idle**: *calm idle loop, standing still behind the anvil, feet planted and
  never moving: breathing slowly, chest and shoulders rise and fall, the hammer
  held upright sways very slightly. minimal motion.*
- **ataque**: *fast forge hammer strike, feet planted and never moving: quickly
  raises the hammer high overhead, then slams it down hard onto the anvil with
  a burst of sparks, then immediately lifts it back to the resting pose.
  Continuous motion, no held poses.*

"Continuous motion, no held poses" existe porque a primeira martelada veio com
o martelo PARADO na bigorna por 3 quadros — 12 fps que "parecem 6". O script
de montagem ainda poda quadro que muda menos de `ATK_MIN_DIFF_PX` pixels.

**Não passar despixellab.** Foi tentado a pedido e "perdeu a definição": em
aço escuro o recolor do contorno vira lama. As 16 cores do `reduce_colors`
bastam.

---

## 6. A montagem (`monta_torre_orc_elite.py`)

- **Recorte comum**: um retângulo só (união das caixas dos 18 quadros) pra
  todos, não corte por quadro — senão o corpo pula de lado quando o martelo
  sai da caixa.
- **Pé em y = −16** de `torre1/NivelN`, igual nos três níveis. Com 16 (o pé
  da caixa antiga) nascia 1 grid abaixo do lugar — ele mandou subir 32px. O nó
  é centrado: `y = -16 - H/2`.
- **Caixa PAR e posição INTEIRA.** Caixa ímpar põe o nó centrado em meio pixel
  e o filtro Linear do projeto BORRA o sprite em campo ("pq eles tão
  borrados?", 2026-09-16). O script arredonda a caixa pra par.
- `AtlasTexture` + `SpriteFrames`: `default` 6 fps loop, `attack` 12 fps sem loop.
- Nível 1: cena completa (root com `tower.gd`, projéteis por nível). Nível 2/3:
  **root É o nó `NivelN`**, filhos diretos — `TowerLevelArt.ensure_level`
  pendura em `torre1` e renomeia.
- **`Arma`** = instância do `WeaponBuffEffect<N>` na bigorna. Posição = eixo +
  `bigorna` (medido na grade da tela do PixelLab a partir do centro) − offset
  visual do tile (o de 16px fica em (−1, 5) do root). Ajuste fino no Inspector.
- **Backup antes de sobrescrever** (`../backup_torres_<data>/`). Projeto tem
  arquivo fora do git.

---

## 7. O golpe no código (`scripts/towers/orc_brute_swing.gd`)

Módulo próprio, `RefCounted`, com tuning em `tuning/orc_brute_swing_tuning.tres`:

1. `play_attack(level_node, game, cell, level)` toca `attack`, `frame = 0`
   (play() com a animação já rodando continua de onde estava).
2. `await_contact(sprite, release, tree, level)` segura o disparo até
   `contact_frame_by_level[nível]` (o quadro da faísca — 4 nos três), com
   timeout de segurança; mesmo desenho do pedregulho do Golem.
3. No contato: `hide_weapon` some com a `Arma`, `weapon_origin` dá a posição
   dela pro projétil nascer, quem morreu enquanto o martelo subia não leva.
4. `animation_finished` → `default` e a `Arma` volta.
5. **Online**: o cliente não roda combate. O golpe vai no retrato como evento
   `tanim` (`NetMatch.record_tower_anim` → `net_vfx_replay._replay_tower_anim`)
   com nó + animação + arma + quadro de contato. Genérico: serve pra toda torre
   de sprite único. Não testado ao vivo em 2 máquinas.

Sem o nó `Orc` na cena (nível sem arte nova), o soco sai na hora como antes —
o módulo cai fora sozinho.

---

## 8. Os erros do dia, pra não repetir

1. **Tamanho "bonito" em vez de medido** — 48/56 invadiram a célula. Seção 3.
2. **Proporção realista** — "tem que ser chibi cabeçudo, o CraftPix inteiro
   é". Seção 4.
3. **Despixellab na arte nova** — lavou a definição. Seção 5.
4. **Grade de comparação errada** (peça centrada em coluna de 64 em cima de
   grade de 32). A grade só vale com o pé no chão da célula.
5. **Quadro parado na animação** — poda automática + "no held poses".
6. **Contorno de time** em cima de personagem — desligado.
7. Gerar animação antes de ele aprovar a peça (cutelo animado e jogado fora).
   Ordem: peça → grade → escolha → animação.
8. **Sprite em meio pixel = borrado.** Caixa ímpar + nó centrado. Seção 6.
9. `zsh` não faz word-split de `$var` — o loop de download com `set -- $pair`
   travou pra sempre. Baixar com Python.

---

## 8.5 PADRÃO DE ANIMAÇÃO — vale pra toda torre nova (2026-09-30)

Levantado nas cenas de todos os heróis e fechado com o usuário:

- **Ataque: 9 quadros a 12 fps (0,75 s), toca 1 vez** e volta pro `default`.
  Golpe (quadro de contato) no **4**. Já era assim em quase tudo; exceções
  antigas: base do Infernal (20 fps), Coveiro (11-13 quadros a 16 fps),
  elites-cultista do Vampiro/Infernal (reza CraftPix, 12 a 15 fps).
- **Parada (`default`): 9 quadros a 6 fps (1,5 s), em laço.** Antes havia
  dois grupos (9 nas feitas como personagem, 5 nas do `animate_image`).
- **Direções: `attack` (sul) + `attack_up` (norte) + UM lado gerado
  (`attack_left`)**; o outro lado é o mesmo espelhado no Godot/montador.
- No PixelLab: imagem pronta vira personagem (`create_character_pro_flash`
  com `first_frame`) e anima por `animate_character` v3, 8 quadros + o de
  referência = 9, com `end_frame` = a própria pose parada.
- Montagem: `tools/monta_torre_personagem.py <config.json> --cena` (baixa,
  alinha pelo pé, espelha o lado, troca só o SpriteFrames da cena).
- Torre-PRÉDIO (cabine, pórtico): a vista de costas/lado pode esconder o
  personagem — aí o `attack_up` é gerado na vista de frente e o lado na
  diagonal (sudoeste). Exemplo: confessionário e campanário do Vossan.

## 9. SENTIDO — toda torre nova ataca virada pro alvo (2026-09-16)

Regra nova, nascida no Totem do Orc: **a torre olha pra onde atira**. Quatro
animações de ataque, uma por lado, e o jogo escolhe pela posição do inimigo
mais perto no alcance no momento do disparo (vertical ganha da horizontal,
como as tropas):

| alvo | animação na cena | de onde vem no PixelLab |
|---|---|---|
| abaixo (padrão) | `attack` | take escolhido, direção **south** |
| acima | `attack_up` | o mesmo take (ou um "north" próprio) gerado na direção **south** olhando pra cima, ou direção **north** |
| esquerda | `attack_left` | direção **west** (ou south-west) |
| direita | `attack_right` | direção **south-west/south-east ESPELHADA** (`FLIP_LEFT_RIGHT`) |

Como se faz, na prática:

1. **Gerar as direções no próprio character** (`animate_character` v3 com
   `directions=[...]`, ou pelo site em "add more directions" do mesmo grupo).
   Não precisa das 8: south + north + west bastam; a 4ª é o west/south-west
   espelhado no montador. Custa 1 crédito por direção.
2. **Ler a arte antes de mapear.** "west" = personagem virado pra esquerda
   = escudo sai pra ESQUERDA. Ele escreveu o inverso duas vezes (N1 e N2);
   a arte manda, e a tabela fica no `.tres` pra trocar sem código.
3. **Quadro de contato por animação.** Cada take solta o projétil num quadro
   diferente: `contact_frame_by_anim` no tuning da torre, chave
   `"<anim>@<nível>"` (ex.: `"attack_up@2": 4`) ou `"<anim>"` pra todos os
   níveis. O `contact_frame_by_level` continua sendo o do `attack` sul.
4. **Montagem**: subpastas `up/`, `left/`, `right/` (0..8.png, 16 cores) ao
   lado dos 18 quadros normais; `tools/monta_torre_orc_base.py` gera
   `attack_<dir>` com a MESMA caixa comum do idle (o corpo não pula de lado
   ao trocar de animação) e iguala telas diferentes (60 vs 64) centrando.
5. **Código**: `OrcBruteSwing.play_attack(..., anim)` cai em `attack` se a
   cena não tem a direção (nível sem arte direcional continua funcionando);
   `anim_for_target(origin, alvo)` decide o lado; tuning
   `attack_anim_up/left/right` (vazio = sem direção). O alvo é escolhido no
   disparo (`_orc_bastion_first_target`) e de novo no contato.
6. **Online**: o nome da animação já vai no evento `tanim`
   (`record_tower_anim`) — o cliente toca a mesma direção. Não testado em
   2 máquinas.

Pra outra torre/herói: copiar o desenho — tuning próprio
(`tuning/<torre>_throw_tuning.tres` com o script `orc_brute_swing_tuning.gd`),
instância própria de `OrcBruteSwing.new(tuning)` no módulo do herói, e as
subpastas de direção no montador daquela torre.


---

## 9. Atalho barato: `create_image_pixen` 32×N (2026-09-22, Campanário)

**Regra (2026-09-30):** o pixen é o PADRÃO pra arte nova. O `create_image_pro`
(16 opções, 20-40 gerações) só entra se o usuário pedir exatamente ele —
nunca propor por conta própria. "Faz umas 3" = 3 chamadas de pixen.

Pra torre de 1 célula, o pixen resolve em **1 geração** o que o character v3
fazia em 2: `width=32` cravado (a peça já nasce na largura da célula),
`height` livre (56 no Campanário), `no_background`, `low top-down`,
`selective outline`, `direction="south"`. O contorno sai suave de fábrica e a
peça vem lendo como TORRE (pedestal, arco, sino), não como tropa parada —
as 3 tentativas por character v3 antes disso saíram "monge em pé".

Depois: `animate_image` com `first_frame_url` = o download da imagem
(idle 4 quadros, ataque 8), 1 geração cada, e `tools/monta_torre_religiosos_base.py`
monta. ~3 gerações por nível. Perde-se as 8 direções do character — pra
PORRADA (que vira tropa no ENVIAR TORRE) isso ainda precisa ser resolvido.
