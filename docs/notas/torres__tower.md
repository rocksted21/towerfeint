# Notas de `scenes/torres/tower.gd`

<a id="lazy-projectile-paths"></a>
## `lazy-projectile-paths`

```
2026-09-11, otimização de memória das torres: level_2_projectile_scene e
level_3_projectile_scene têm DEFAULT preload() no próprio script (herdado,
não mexido aqui) — então uma torre que só define level_2_projectile_scene
no .tscn pra um valor DIFERENTE do default troca o preload eager por outro
preload eager, sem ganho nenhum.

Os campos _path (String) existem só pra Torre_Vampire_Alcance
(Vamp1/Vamp2/Vamp3A/Vamp3B, todos distintos entre si E distintos dos
defaults do script). Nas outras torres reais não vale a pena: ou nível
1 = nível 2 = nível 3 (mesma cena, sem o que economizar), ou o campo
PackedScene direto (2026-09-12: essa análise de 2026-09-11 ficou
DESATUALIZADA — o "por coincidência" era na verdade o bug de munição
fallback do soco/carga da Torre_Orc_MeleeEspecial nível 3, que caía na
BestaPesada por NUNCA ter sido preenchido; a Torre_Orc_MeleeBase também
tinha o mesmo furo nos níveis 2/3 do ricochete de escudo. Os quatro
`level_2_projectile_scene`/`level_3_projectile_scene` que faltavam foram
preenchidos direto nos .tscn — WeaponBuffEffect2/3 na Especial,
Projectile_Torre_Orc_Base2/3_shield na Base — sem precisar de lazy path,
já que essas cenas já eram carregadas por outra torre da mesma família).

Prioridade em get_projectile_scene/get_projectile_scene_for_shot: se o
campo _path estiver preenchido, ele GANHA do campo PackedScene (que numa
torre migrada fica parado no default do script, sem ser usado — o preload
default ainda acontece, é do script, mas o combate nunca lê esse valor).
```
