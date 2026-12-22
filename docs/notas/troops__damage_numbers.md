# Notas de `scripts/troops/damage_numbers.gd`

Pedido do usuário em 2026-09-13: *"sistema de life!! preciso que apareça
realmente o dano caindo das tropas... igual nos RPGs"*.

<a id="cabecalho"></a>
## `cabecalho`

```
damage_numbers.gd — o DANO SUBINDO da cabeça da tropa, igual RPG. Guarda a
lista de números vivos, funde golpes seguidos na mesma tropa e desenha tudo na
camada damage_number_layer.gd.
```

### POR QUE SÓ UM PONTO DE ENTRADA

`TroopCombatDamage._damage_group` é o funil de **todo** dano que uma tropa pode
levar neste jogo. Confirmado grepando os 30 e poucos chamadores:

- golpe corpo a corpo e tiro de tropa (`troop_combat.gd`, `troop_ranged_fire.gd`)
- respingo e acerto de projétil (`troop_projectile_hits.gd`, `projectile_spear.gd`,
  `projectile_caixao_vampire.gd`)
- **toda** torre (`infernal_tower.gd`, `vampire_tower.gd`, `slime_tower.gd`,
  `orbit_eye.gd`) — sempre via `tower_system._tower_damage(...)`
- **todo** ultimate (`orc/vampire/infernal/slime_ultimate.gd`, `infernal_meteor.gd`)
- queimadura, poça, ácido (`troop_combat_fire.gd`)
- estouro do Diabrete, pedra do Gnoll, ricochete do Slime, piscada do Beholder,
  sucção do Chefe

Então o número nasce **lá dentro**, numa chamada só. Nenhum sistema novo precisa
lembrar de "avisar a UI" — se o HP saiu, o número aparece.

### O QUE O NÚMERO MOSTRA

O dano que **realmente entrou**, `mini(final_damage, vida_do_grupo)`. Um golpe
de 900 numa tropa com 40 de vida escreve 40, não 900 — overkill não vira número
maior. Isso é de propósito: o jogador usa o número pra medir se vale a pena
manter a torre, e um overkill inflado mentiria pra ele.

A conta antes disso (na ordem em que `_damage_group` roda):

1. Chefe Slime bebe uma fatia do golpe **cru** (`_share_damage_with_slime_boss`)
2. Fúria do Orc entra mesmo se o escudo comer tudo (`_gain_fury`)
3. Defesa: escudo consumível engole o golpe inteiro; senão armadura da torre e
   célula do herói empilham dentro de 100% (`_apply_armor_defense`)
4. Maldição do Infernal multiplica o que sobrou
5. `roundi(dmg * DAMAGE_SCALE)` — só aqui vira inteiro
6. o dano come **membro por membro**, do mais ferido pro mais inteiro

<a id="display-scale"></a>
## `display_scale`

O HP interno roda multiplicado por `TroopCombatDamage.DAMAGE_SCALE` (x10): um
esqueleto nv1 tem 30 de vida, não 3. Isso existe desde 2026-08-29 pra dar
resolução ao percentual de defesa (+40% precisa valer 0.4, não sumir no
arredondamento).

`display_scale = 1.0` mostra esse número cheio — pancada grande, leitura de RPG.
`0.1` mostra a escala "de ficha" (3, 7, 12), que casa com os números do codex.
É knob porque só playtest decide.

<a id="font-size"></a>
## `font_size`

**Unidade de MUNDO**, não de tela. A câmera da partida está em zoom 2
(`CAMERA_ZOOM_CLASSIC`), então `font_size = 10` chega no olho do jogador como
20px — dentro do piso de celular da REGRA ZERO. Mexer aqui sem lembrar do zoom
dá número minúsculo.

<a id="pop"></a>
## `pop_seconds` / `pop_scale`

O número entra maior e encolhe. É `draw_set_transform`, **nunca** `font_size`
animado: `font_size` variando por frame rasteriza um atlas de glifo novo a cada
corpo e vaza memória (ver a nota do corpo de fonte animado / `ScaledText`).

<a id="merge-seconds"></a>
## `merge_seconds`

Golpe na MESMA tropa dentro da janela **soma** no número que já está no ar e faz
ele estourar de novo, em vez de abrir um segundo número por cima.

Sem isso um pelotão de 4 membros levando respingo de torre abre 4 números no
mesmo pixel e vira borrão. Com fusão, o jogador vê um número crescendo — que é
exatamente a leitura que ele quer ("essa torre bate forte?").

A âncora da fusão mora **no dicionário da tropa** (`dmg_number_ref`), igual
`hp_bar_display` / `damage_flash_until` já fazem. Dictionary em GDScript é
referência, então mexer no item pela âncora mexe no mesmo item que está na
lista. A checagem de "esse número ainda está vivo?" usa a bandeira `alive`, e
**não** `Array.has()` — Dictionary compara por VALOR, e dois números iguais no
ar dariam falso positivo.

<a id="crit-tag-seconds"></a>
## `crit_tag_seconds`

Compatibilidade documental: críticos e o carimbo `dmg_crit_at` foram removidos
do combate em 2026-09-15. Este ajuste não existe mais no tuning.

<a id="color-by-team"></a>
## `color_by_team` — UMA COR POR JOGADOR

Primeira versão (13/09, manhã) pintava por TIPO de dano: creme normal, dourado
crítico, laranja fogo, verde-limão ácido. O usuário no mesmo dia: *"ficou meio
bagunça... que acha de deixar uma cor de dano pro P1 e uma pro P2?"*. Ele está
certo: quatro cores de texto competindo com o VFX do corpo (que JÁ diz que é
fogo, que JÁ diz que é gosma) é informação repetida cobrando atenção duas
vezes.

Desde então a cor diz **de quem é a tropa que apanhou**, e só:

| cor | quem |
| --- | --- |
| azul claro (`color_p1`) | tropa azul levando dano |
| rosa/vermelho (`color_p2`) | tropa vermelha levando dano |
| verde, com `+` | suga-vida curando (`KIND_CURA`) |

O destaque visual de críticos também foi removido junto com a mecânica. A cor
agora comunica apenas o time da tropa que recebeu dano (ou cura, em verde).

A cura fica fora do esquema nos dois modos porque não é dano. O `+N` verde sai
no mesmo lugar em que o pulso roxo de suga-vida já nascia (`_apply_lifesteal`)
— antes o roubo de vida só tinha brilho, não tinha conta.

`color_by_team = false` devolve a paleta por tipo, que continua nos exports, pra
comparar as duas numa partida sem trocar de build.

### Corpo da fonte

O corpo usa `font_size` 8 e `outline_size` 4. Não existe tamanho separado
para crítico.

<a id="camada"></a>
## Camada (`scripts/rendering/damage_number_layer.gd`)

Mesmo motivo de `troop_hp_bar_layer.gd` e `world_alert_overlay.gd`:
`draw_string` desenha no CanvasItem do NÓ que chama. z_index **11** = teto do
tabuleiro, um acima do aviso flutuante (10), pra o número nunca sair atrás de
torre/tropa/cartaz.

O relógio é o `delta` do `_process`, ou seja **tempo do mundo**: com o mundo
congelado (interromper, pausa dramática) o número fica parado no ar — que é a
leitura certa, ele é parte da cena, não da HUD.

Teto de números vivos cai de `max_active` pra `max_active_low_end` assim que o
`PerformanceGovernor` rebaixa a qualidade, pelo mesmo motivo da barra de vida
redesenhar mais devagar em celular fraco.

<a id="source"></a>
## QUEM BATEU — `source` (2026-09-17)

Pedido do usuário: *"triar o botão DANO NA TELA: colocar DANO TROPAS e DANO
TORRES... cor do dano das tropas mais escuro, das torres mais claro, pra
diferenciar caso os dois estejam ligados"*.

Cada número carrega `source` = `tropa` | `torre`. A fonte sai do MESMO truque
da sonda de dano: `TowerDamage._tower_damage` (funil de todo golpe de torre)
carimba o quadro em `DamageNumbers.mark_tower_hit()`, e `_damage_group`
consome o carimbo na primeira linha (`take_source`) — vale um golpe só, e é
consumido ANTES da fatia do Chefe Slime, então a recursão dela lê "tropa".
Como `_damage_group(alvo, _tower_damage(...))` avalia o argumento e entra na
função no mesmo quadro, o carimbo nunca sobra pra um golpe de tropa.

Cor: a cor do time (ou do tipo, com `color_by_team` desligado) é a BASE;
tropa aplica `darkened(troop_darken)` e torre `lightened(tower_lighten)`
(`damage_number_tuning.tres`). Cura não tem fonte.

Fusão (`_merge`) NÃO soma tropa com torre: fontes diferentes abrem números
separados, senão a cor mentiria.

## Chaves do jogador

Opções → o bloco das barras de vida: **DANO TROPAS** e **DANO TORRES**
(`HealthBarSettings.show_damage_troops` / `show_damage_towers`, nascem
LIGADAS; a chave antiga `show_damage_numbers` do .cfg vira o padrão das duas).
Ficam ali porque é a mesma família de leitura — barra de vida e número de dano
são a mesma pergunta ("quanto de vida esse bicho tem?") em dois formatos.
