# Notas de `scripts/towers/infernal_cauldron_pools.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
infernal_cauldron_pools.gd — as POÇAS DE LAVA que a Fornalha de Ossos deixa
no chão (infernal, melee_especial, 2026-09-05). Módulo próprio, não mais
uma seção de infernal_tower.gd, que já passa de 790 linhas.

Divisão de trabalho:
  - InfernalTower._infernal_cauldron_* escolhe as CÉLULAS e joga a borbulha;
  - este arquivo guarda a lista de poças vivas do HOST, conta o prazo de
    cada uma e acende quem estiver em cima;
  - infernal_lava_pool.gd é só o corpo desenhado (host E cliente).

A TORRE NÃO QUEIMA NADA (2026-09-05, 2ª rodada de balanceamento: "nerf!!
tá muito forte!! vamos tirar o burn! e vamos tirar o dano pontual dela,
vamos fazer com que cause dano DOT em quem estiver em cima ou passar em
cima. fica mais simples e melhor né?").

E ficou. A torre inteira é UMA regra agora: pisou na poça, perde vida por
tique enquanto estiver nela. Não existe mais dano no impacto da borbulha
(o pouso é só estouro, som e lampejo) e não existe mais nenhuma chamada
a _apply_burn — esta torre não toca no sistema de fogo do jogo.

Vale registrar o que ESTAVA aqui e por que saiu, porque a versão anterior
parecia segura e não era. A poça acendia o status "queimando" com
ignite_only/is_infernal=false/allow_explosion=false, três travas que de
fato impediam a torre de empilhar stack, de espalhar pro vizinho e de
estourar. O que elas NÃO impediam: a poça acendia o 1º stack de todo mundo
que passava, e o resto do exército Infernal (Demônio, Beholder) precisava
só de mais três aplicações em vez de quatro pra detonar o estouro. A torre
era fraca sozinha e adiantava a bomba dos outros de graça. DOT direto não
tem esse problema: ele não é um status, não conta escada de ninguém.

A IMUNIDADE DE QUEM VOA continua valendo e agora é explícita aqui (ver
"ground_immune" em _damage_troops_over). Antes ela vinha de brinde porque
_apply_burn testava isso lá dentro; tirando o _apply_burn, a cabeça-drone
do Vampiro voltaria a fritar em cima da lava se ninguém repetisse o teste.

ONLINE: a poça é estado HOST-ONLY, e o corpo dela chega no cliente como um
evento "ufx" decorativo com prazo próprio (HeroUltimateFx.spawn_ex ->
NetMatch.record_ultimate_fx). O cliente NÃO conta quem está em cima de nada
— a vida que a queimadura tira já viaja no retrato das tropas, e o fogo no
corpo da tropa já é desenhado por troop_visuals._sync_burning_effect a
partir do status sincronizado. Ver o padrão 2/4 do CLAUDE.md.
```

<a id="pools"></a>
## `_pools`

```
Poças vivas no HOST, mais velha primeiro. Cada entrada:
  cell    (Vector2i) — a célula que a borbulha alagou
  owner   (String)   — de quem é a torre; a poça nunca acende aliado dela
  until   (float)    — animation_clock em que ela seca
  next    (float)    — animation_clock da próxima varredura
```

<a id="tick"></a>
## `tick`

```
Um passo de TODAS as poças. Chamado por TowerCombat._update_tower_attacks,
ao lado de InfernalTower._update_vampire_beholder_casts — fora do laço de tiro de
propósito: a poça continua queimando quem pisa nela mesmo que a torre que a
criou já tenha caído, e é isso que faz o chão alagado ser uma ameaça e não
um enfeite da torre.
```

<a id="damage-troops-over"></a>
## `_damage_troops_over`

```
Cobra o tique de quem está em cima desta poça. Distância medida em GRIDS
nos dois eixos (mesma conta de TroopCombat._combat_distance, que virou
euclidiana de verdade no campo único) — a poça é redonda, não um retângulo
de lane.

ATÉ 2026-09-11 era dano CRU por _damage_group, sem passar por _tower_damage:
o que queima não é a torre, é o chão, e o chão não fica mais forte porque a
torre subiu de nível (o nível pagava em QUANTIDADE de poças, ver o
cabeçalho).

O LEQUE derrubou metade desse argumento no mesmo dia em que a régua nasceu:
com `elite_hits_all`, a quantidade de poças passou a ser ditada pelo NÚMERO
DE INIMIGOS no anel (shot_count = max(shots do nível, inimigos na janela)),
então uma Fornalha de nível 1 contra 3 inimigos já alaga as mesmas 3 células
que a de nível 3 — e o nível quase parou de pagar. Somado a isso, o tique
fixo de 1 deixava a torre inteira FORA da régua de dano: era a única elite
cujo dano real não vinha do arquétipo.

Agora a poça entrega UMA pancada do arquétipo elite repartida entre os
tiques da vida dela (_pool_tick_count = pool_duration / pool_dot_interval),
passando por core._tower_damage com a célula da TORRE dona — por isso a poça
guarda "tower" no registro dela desde o spawn. Armadura e maldição continuam
valendo, porque _damage_group segue sendo o mesmo caminho de sempre.

Pra voltar à filosofia antiga ("o chão não sobe de nível") é desligar
`pool_damage_from_ruler` no tuning: a célula vira -1, o funil devolve o
número cru e `pool_dot_damage` volta a mandar sozinho.
```
