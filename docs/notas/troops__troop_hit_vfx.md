# Notas de `scripts/troops/troop_hit_vfx.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
A FAÍSCA DE TODO HIT, criada em 2026-09-18. Nasceu de um acidente: testando a
skill do Gnoll o usuário ligou o X em TODO golpe (em vez de só no 3º) pra
enxergar o efeito, e o combate inteiro ficou melhor. Decisão: marca de impacto
em todo golpe fica pra sempre, e a skill ganha uma marca MAIOR.

POR QUE FAZIA FALTA
Até aqui só 4 tropas de 32 tinham marca de impacto ("melee_impact_vfx" em
troop_registry.gd: vômito do Zumbi, mordida do Fantasma, fogo do Demônio,
chama dos Ossos). Corpo-a-corpo não tinha nem tranco nem hit stop —
TroopHitJolt.kick e TroopHitStop.freeze só rodam em projétil de TORRE
(tower_damage.gd). O resto do exército batia sem nenhum retorno visual.

ESCOPO (pedido do usuário no mesmo dia)
Só PORRADA (melee base) e ELITE. Alcance e especial ficam de fora: o projétil
e a skill deles já trazem o próprio impacto, e a faísca só empilharia efeito
no mesmo ponto de contato.

COMO A TROPA ESCOLHE
Campo "hit_vfx" no troop_registry.gd, e o valor é uma CHAVE de
HIT_EFFECT_SCENE_NAMES — nunca um caminho de cena solto, pra arte nova entrar
em um lugar só. Tropa sem o campo continua exatamente como era.

QUEM JÁ ESTÁ LIGADO
orc_grunt (porrada do Orc, nos 3 níveis) -> "orc_base", Orc_hit1.tscn.
orc_berserker (Gnoll, elite do Orc) -> "x_slash_small", XSlashEffect_hit.tscn.

O GRANDE SUBSTITUI O PEQUENO
Em _resolve_pending_melee_impacts (troop_combat.gd) o golpe reforçado do combo
do Gnoll levanta `combo_finisher` e solta o X GRANDE. A faísca pequena só sai
quando esse é falso — uma pancada, uma marca. O X grande continua exclusivo do
combo e do ultimate do Orc (orc_ultimate.gd), que é o que dá peso a ele.

CENA COM 1 OU 2 EMISSORES
x_slash_effect.gd deixou de chamar $Scratch0/$Scratch90 pelo nome em 2026-09-18:
XSlashEffect_hit.tscn tem um emissor só e o script crashava. Agora ele varre os
CPUParticles2D filhos, liga todos e mede a vida pelo maior. Cena nova de faísca
não precisa ter nome de nó nenhum em comum.

PROFUNDIDADE
As duas cenas moram em scenes/Projectiles/ e por isso cairiam na faixa -3..-2 de
projétil, ATRÁS do corpo da tropa. Entraram em EXEMPT_SCENE_PATHS de
projectile_visual_depth.gd, igual o X grande já estava.

SÓ VISUAL
Não decide dano, alvo, status nem morte. Roda no mesmo passo em que o combate
aplica o golpe. A cena se autodestrói sozinha e carrega preguiçosamente pelo
EffectScenes, então a arte só entra na memória na primeira pancada.

A FAZER
- Som: play_troop_hurt já toca em TODO hit, por herói+arquétipo
  ("Tropas/OrcMeleeBase/Dano"), com jitter de volume, alternância de time e
  teto de 20 SFX (ver o cabeçalho de scenes/audio/audio_manager.gd, que conta
  a briga de 2026-08-21 com "parecendo música eletrônica"). Som curto novo
  entra NESSE slot, não como play() solto.
- Faltam as porradas e elites dos outros 3 heróis.
```
