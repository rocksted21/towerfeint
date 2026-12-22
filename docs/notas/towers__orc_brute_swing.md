# Notas de `scripts/towers/orc_brute_swing.gd`

<a id="cabecalho"></a>
## cabeçalho

```
2026-09-16: a Torre_Orc_MeleeEspecial nível 1 deixou de ser a caixa de
armas (tile_001/tile_002 + Weapon/Weapon2 de enfeite) e virou o orc em
pessoa — PixelLab character v3 "Torre Orc Elite N1 Ferreiro - C"
(id b3e613f3-d197-405d-8ff1-6e25df038130, tela 48, arte 42x44), humanoide
como o Cultista da Infernal. Pedido dele: torre humanoide, porque no futuro
a torre vai poder VIRAR TROPA e caminhar até o núcleo ("tudo ou nada") — as
8 direções do character já estão no PixelLab pra isso.

1ª tentativa (orc com cutelo, id 7543aa93…) foi rejeitada: "a arma tá
sumindo". A ideia dele: a ARMA fica deitada na bigorna e, no ataque, SAI
literalmente da torre voando pro alvo — que é o que o jogo já fazia por
baixo (WeaponBuffEffect voando da torre). Foram gerados 6 ferreiros A-F
(cores fixas no prompt: pele verde-oliva, couro/madeira marrom-escuro, aço
cinza, osso branco); ele escolheu o C.

Duas animações v3 (1 geração cada, só south), reduzidas juntas a 16 cores
com reduce_colors (0.1), montadas por tools/monta_torre_orc_elite.py:
  default  9 quadros, 6 fps, loop — respira parado, martelo em pé
  attack   7 quadros, 12 fps, sem loop — ergue o martelo (q1-3), bate na
           bigorna (q4), volta pra pose (q5-6). O v3 entregou 9 com o
           martelo PARADO na bigorna por 3 quadros ("parece 6 fps", queixa
           dele); o script tira quadro que muda menos de ATK_MIN_DIFF_PX.

Cena: Nivel1 tem o "Orc" (AnimatedSprite2D) e a "Arma" (instância do
WeaponBuffEffect1) deitada no tampo da bigorna — posição calculada pela
medida do tampo (ARMA_NA_BIGORNA no script de montagem), ajuste fino no
Inspector. O recorte dos quadros é UM retângulo comum (45x48), não por
quadro, pra o corpo não pular de lado. Pé em y=16 de torre1/Nivel1, o
mesmo da caixa antiga.

Golpe: _orc_brute_punch (orc_tower.gd) toca play_attack() e SEGURA tudo
até contact_frame (tuning/orc_brute_swing_tuning.tres, 4 = martelo na
bigorna), com timeout de segurança — mesmo desenho do pedregulho do Golem.
No contato: a Arma some (hide_weapon), os projéteis nascem da posição dela
(weapon_origin) e voam pros alvos; quem morreu enquanto o martelo subia
não leva. No animation_finished a Arma reaparece (forjou outra).
Nível 2 e 3 ainda são a caixa antiga: sem o nó "Orc" o soco sai na hora,
como antes, do centro da célula.

ONLINE: o cliente não roda _orc_brute_punch; o golpe viaja no retrato
como "tanim" (NetMatch.record_tower_anim -> net_vfx_replay
._replay_tower_anim), evento genérico: célula + nó + animação, e opcional
arma + frame de contato pra ela sumir/voltar igual ao host. Os projéteis
já vinham como "proj". Não testado ao vivo em 2 máquinas.

Backup da cena/arte antiga: ../backup_torres_2026-09-16/.
```

<a id="despixellab"></a>
## despixellab nas folhas (2026-09-16)

```
Pedido dele: "coloque o PY que colocamos na torre infernal melee base que
suaviza os contornos pretos". monta_torre_orc_elite.py passa
tools/pixelart/despixellab.tratar() em v3_idle/v3_attack de cada nível
(16 cores, as mesmas do reduce_colors). Medido: N1 borda preta 27%; N2
ficou 58% porque martelo/bigorna são aço escuro — o recolor pega a cor
vizinha, que já é quase preta.
```

<a id="chibi"></a>
## Versão CHIBI, os 3 níveis (2026-09-16, final do dia)

```
Os ferreiros "C" (48) e "F" (56) foram descartados em campo: invadiam a
célula vizinha e a proporção era realista — "tem que ser chibi cabeçudo,
o CraftPix inteiro é". Regerados 3/3/3 em tela 36/44/52 com "CHIBI
proportions, oversized head ~1/3, TALL and NARROW" no prompt (v3 ignora o
parâmetro proportions), mesmas cores. Escolhidos:
  N1 = 99abdc55-2957-42ae-9fc6-fdfaf340b636  arte 34x34, caixa 36x37
  N2 = 09d7a465-5b6c-42ea-b9b7-1c522bb958ee  arte 36x40, caixa 38x44
  N3 = ce37138c-a4f7-474e-959c-3e78b81ca0fb  arte 42x50, caixa 48x53
Idle + martelada (1 geração cada), reduce_colors 16, SEM despixellab,
montados por tools/monta_torre_orc_elite.py <pasta> <nivel>. Faísca no
quadro 4 nos três (contact_frame_by_level = [4, 4, 4]). A altura não
espichou: o v3 é tela quadrada, "tall" no prompt não rende — N1 tem 1
célula de altura (a caixa antiga tinha 2).
```

## direcoes — ataque por direção do alvo (2026-09-16)

Pedido dele no Totem N1: "torre com direção". Ele gerou no PixelLab o take
`throwB` em north / west / south-east; olhando a arte, **west joga pra
ESQUERDA e south-east pra DIREITA** (ele tinha escrito o contrário — mapeado
pelo que a arte faz, e a tabela fica no `.tres` pra trocar). O montador
(`tools/monta_torre_orc_base.py`) lê subpastas `up/left/right` e gera
`attack_up/left/right` com a MESMA caixa comum do idle/attack.
`play_attack(..., anim)` cai em "attack" quando a cena não tem a animação
(N2/N3 só têm a sul). `anim_for_target`: vertical ganha da horizontal; "pra
baixo" é o "attack" normal. O alvo é escolhido no DISPARO
(`_orc_bastion_first_target`) e de novo no contato — pode ter morrido no meio,
aí o golpe pega o próximo mas a arte já virou.

N2 e N3 (mesmo dia): ele gerou os takes no site. N2: up = grupo
"attack_north" (sul), left = throwA WEST, right = throwA SOUTH-WEST espelhado
(ele escreveu o inverso; a arte joga assim). N3: up = grupo "North" (sul),
left = "Arremesso" south-west, right = o mesmo espelhado — aqui a leitura dele
bateu com a arte. Telas diferentes (60 vs 64) são igualadas pelo montador
(`iguala_tela`). Contato por animação em `contact_frame_by_anim`
("<anim>@<nível>"): N2 up = 4; N3 up/left/right = 6 (sul do N3 é 5).

## `speed_scale` (2026-09-18, Poça do Slime acelera por nível)

`play_attack` ganhou o parâmetro opcional `speed_scale` (padrão 1.0): a
torre que chama pode acelerar a ANIMAÇÃO junto com o cooldown (nv2/nv3 da
Poça do Slime atacam 2x/3.5x mais rápido, ver `slime_tower._slime_pool_fire`
/ `SLIME_POOL_STATS`). Aplicado em `sprite.speed_scale` antes do `play()`,
vai no retrato via `record_tower_anim(..., speed_scale)` (campo `"spd"`,
omitido quando é 1.0 pra não inchar o pacote) e o cliente aplica o mesmo
valor em `net_vfx_replay._replay_tower_anim` antes de tocar — sem isso o
cliente veria o golpe na velocidade normal enquanto o host já atirava mais
rápido (dano/goo do host sempre estavam certos, só o VISUAL do outro lado
que ficava incoerente). `_on_animation_finished` (aqui e no espelho do
`net_vfx_replay`) reseta pra 1.0 antes de voltar pro "default" — o idle
nunca herda a velocidade do golpe.
