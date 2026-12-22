# Notas de `scripts/towers/vampire_mist_wisp.gd`

<a id="cabecalho"></a>
## cabeçalho

```
Um fio da névoa guiada (ver towers__vampire_mist_volley.md). Cena:
scenes/Projectiles/VampireMistWisp.tscn — raiz Node2D com este script, o
AnimatedSprite2D e um CPUParticles2D contínuo "Rastro" (local_coords falso:
o grão que já saiu fica pra trás no mundo e desenha o rastro). O script levanta
sprite e rastro 8 px acima da trajetória no chão.

HOST: `launch` guarda alvo, célula da torre e velocidade; `_process` persegue
o alvo em reta. `launch_ground` guarda um ponto aleatório e voa até ele. Na
chegada:
  - fere com `_apply_tower_hit(alvo, dano, célula)` — COM a célula, então
    passa pela régua da elite e pelo painel de dano (o esqueleto batia sem
    célula e fugia dos dois);
  - solta `MissileImpactEffect` no ponto de contato;
  - esconde o AnimatedSprite2D na hora para o projétil não ficar parado no
    chão, para o rastro e libera o nó depois que as partículas restantes apagam.
O tiro que voa até o chão chama `EliteVolley.ground_hit` e também mostra o
impacto no pouso. Alvo morto/trocado de time, virada nova (`beat` mudou) ou 3s
de voo: o fio teleguiado se desfaz sem impacto.

O `beat` de origem é passado pelo VampireMistVolley, inclusive quando o
disparo tem atraso. Assim, uma salva pendente não começa nem causa dano na
virada seguinte.

CLIENTE (online): `_record_online` manda o voo pelo
NetMatch.record_projectile, igual ao esqueleto. O NetVfxReplay instancia a
mesma cena, persegue o alvo em reta (o `embed_in_target` vazio é o opt-in
disso) e chama `play_impact` na chegada, que solta o mesmo impacto e esconde
o sprite. Dano só no host.

Camada: `metadata/above_actors` mantém o projétil e o rastro em z=0, acima das
tropas, mesmo quando o chamador e o NetVfxReplay usam
ProjectileVisualDepth.set_below_actors. O efeito de impacto fica em z=1.
```
